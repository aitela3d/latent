#!/usr/bin/env python3
"""Validates Resources/Content (docs/CONTENT.md §10).

Errors (exit code 1): broken JSON, missing/invalid fields, unresolved references, missing translations,
duplicate or deleted ids. Warnings: length limits, related count, style hints.
Usage: python3 scripts/validate_content.py [--quiet]
"""
import json
import os
import re
import sys
from collections import Counter, defaultdict

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CONTENT = os.path.normpath(os.path.join(ROOT, "Resources", "Content"))
ID_LOCK = os.path.normpath(os.path.join(ROOT, "scripts", "term_ids.lock"))

ID_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
ASOF_RE = re.compile(r"^\d{4}-(0[1-9]|1[0-2])$")
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
LINK_RE = re.compile(r"\[\[([^\]|]+)(?:\|[^\]]+)?\]\]")
DIAGRAM_EMBED_RE = re.compile(r"\{\{diagram:([^}]+)\}\}")
CORE_REQUIRED = {"comfyui", "agents", "weights", "ai-basics"}
MAX_TERMS_PER_FILE = 40

RU_FIELDS = {
    "id", "category", "subcategory", "order", "level", "names", "mono", "expansion", "translation", "gist",
    "deeper", "core", "example", "code", "analogy", "etymology", "confusedWith", "related", "diagramIds",
    "volatility", "asOf", "sources", "retired",
}
RU_REQUIRED = {
    "id", "category", "subcategory", "order", "level", "names", "mono", "expansion", "translation", "gist",
    "deeper", "example", "volatility",
}
EN_FIELDS = {"gist", "deeper", "core", "example", "analogy", "etymology", "confusedWithNotes"}
TEXT_FIELDS = ["gist", "deeper", "core", "example", "analogy", "etymology"]
# Word limits (min, max): warnings only.
LIMITS = {"gist": (3, 35), "deeper": (60, 160), "core": (120, 320)}
ARTICLE_WORDS = (700, 1300)
DIAGRAM_TYPES = {
    "flow": ["nodes", "edges"],
    "stack": ["layers"],
    "compare": ["items"],
    "sequence": ["frames"],
    "matrix": ["rows", "columns", "cells"],
}
ROLES = {"input", "model", "process", "output", "note"}
MARKS = {"yes", "no", "partial"}

errors = []
warnings = []


def err(where, message):
    errors.append("%s: %s" % (where, message))


def warn(where, message):
    warnings.append("%s: %s" % (where, message))


def rel(path):
    return os.path.relpath(path, CONTENT)


def words(text):
    return len(re.findall(r"[\w\-]+", text or ""))


def load_json(path):
    try:
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)
    except Exception as exc:  # noqa: BLE001 - report any parse problem
        err(rel(path), "invalid JSON: %s" % exc)
        return None


def walk(folder, suffix):
    found = []
    for base, _, names in os.walk(folder):
        for name in names:
            if name.endswith(suffix) and not name.startswith("."):
                found.append(os.path.join(base, name))
    return sorted(found)


def check_no_empty_strings(where, value, path=""):
    if isinstance(value, str):
        if not value.strip():
            err(where, "empty string at %s" % (path or "value"))
    elif isinstance(value, list):
        for index, item in enumerate(value):
            check_no_empty_strings(where, item, "%s[%d]" % (path, index))
    elif isinstance(value, dict):
        for key, item in value.items():
            check_no_empty_strings(where, item, "%s.%s" % (path, key) if path else key)


def check_bilingual(where, value, field, required=True):
    if value is None:
        if required:
            err(where, "%s is required" % field)
        return
    if not isinstance(value, dict) or not isinstance(value.get("ru"), str) or not isinstance(value.get("en"), str):
        err(where, "%s must be {\"ru\": \"…\", \"en\": \"…\"}" % field)


# ---------------------------------------------------------------- categories & meta

def load_categories():
    data = load_json(os.path.join(CONTENT, "categories.json"))
    categories = {}
    if not isinstance(data, dict) or not isinstance(data.get("categories"), list):
        err("categories.json", "must be {\"categories\": [...]}")
        return categories
    for cat in data["categories"]:
        cid = cat.get("id")
        where = "categories.json:%s" % cid
        if not isinstance(cid, str) or not ID_RE.match(cid):
            err(where, "bad category id")
            continue
        if cid == "my":
            err(where, "category id 'my' is reserved for the owner's own terms")
        if cid in categories:
            err(where, "duplicate category id")
        for field in ("order", "sfSymbol"):
            if field not in cat:
                err(where, "missing %s" % field)
        check_bilingual(where, cat.get("name"), "name")
        check_bilingual(where, cat.get("description"), "description")
        subs = set()
        for sub in cat.get("subcategories") or []:
            sid = sub.get("id")
            if not isinstance(sid, str) or not ID_RE.match(sid):
                err(where, "bad subcategory id %r" % sid)
                continue
            if sid in subs:
                err(where, "duplicate subcategory %s" % sid)
            subs.add(sid)
            check_bilingual("%s/%s" % (where, sid), sub.get("name"), "name")
            check_bilingual("%s/%s" % (where, sid), sub.get("description"), "description", required=False)
        if not subs:
            err(where, "no subcategories")
        categories[cid] = subs
    return categories


def check_meta(all_ids):
    meta = load_json(os.path.join(CONTENT, "meta.json"))
    if not isinstance(meta, dict):
        err("meta.json", "missing or invalid")
        return None
    if not isinstance(meta.get("contentVersion"), str) or not re.match(r"^\d+(\.\d+)*$", meta["contentVersion"]):
        err("meta.json", "contentVersion must look like \"1.0\"")
    if not ASOF_RE.match(str(meta.get("asOf", ""))):
        err("meta.json", "asOf must be YYYY-MM")
    for entry in meta.get("changelog") or []:
        where = "meta.json changelog %s" % entry.get("version")
        if not DATE_RE.match(str(entry.get("date", ""))):
            err(where, "date must be YYYY-MM-DD")
        for key in ("added", "updated"):
            for ref in entry.get(key) or []:
                if ref not in all_ids:
                    err(where, "%s id %r does not exist" % (key, ref))
        check_bilingual(where, entry.get("notes"), "notes", required=False)
    return meta


def check_tracks(categories, term_ids):
    """Optional tracks.json: ordered term selections («Подборка»)."""
    path = os.path.join(CONTENT, "tracks.json")
    if not os.path.exists(path):
        return
    data = load_json(path)
    if not isinstance(data, dict) or not isinstance(data.get("tracks"), list):
        err("tracks.json", "must be {\"tracks\": [...]}")
        return
    seen_tracks = set()
    for track in data["tracks"]:
        where = "tracks.json %s" % track.get("id")
        if not ID_RE.match(str(track.get("id", ""))) or track.get("id") in seen_tracks:
            err(where, "missing, invalid or duplicate id")
        seen_tracks.add(track.get("id"))
        if track.get("categoryId") not in categories:
            err(where, "unknown categoryId %r" % track.get("categoryId"))
        if not track.get("sfSymbol"):
            err(where, "sfSymbol is missing")
        check_bilingual(where, track.get("name"), "name")
        check_bilingual(where, track.get("description"), "description")
        if not track.get("sections"):
            err(where, "sections are missing")
        seen = set()
        for section in track.get("sections") or []:
            check_bilingual(where, section.get("name"), "section name")
            for tid in section.get("termIds") or []:
                if tid not in term_ids:
                    err(where, "term %r does not exist" % tid)
                if tid in seen:
                    err(where, "term %r is listed twice" % tid)
                seen.add(tid)


# ---------------------------------------------------------------- terms

def load_terms(categories):
    terms = {}  # id -> (ru record, en record or None, file)
    files_by_cat = defaultdict(int)
    for ru_path in walk(os.path.join(CONTENT, "terms"), ".ru.json"):
        where_file = rel(ru_path)
        parts = where_file.split(os.sep)
        if len(parts) != 3:
            err(where_file, "must be terms/<category>/<subcategory>.ru.json")
            continue
        file_cat, file_sub = parts[1], parts[2][: -len(".ru.json")]
        records = load_json(ru_path)
        if not isinstance(records, list):
            err(where_file, "must be a JSON array")
            continue
        if len(records) > MAX_TERMS_PER_FILE:
            err(where_file, "%d terms; the limit is %d per file" % (len(records), MAX_TERMS_PER_FILE))
        en_path = ru_path[: -len(".ru.json")] + ".en.json"
        en_records = {}
        if os.path.exists(en_path):
            loaded = load_json(en_path)
            if isinstance(loaded, dict):
                en_records = loaded
            elif loaded is not None:
                err(rel(en_path), "must be an object keyed by term id")
        else:
            err(where_file, "no matching .en.json")
        ru_ids = set()
        for index, record in enumerate(records):
            if not isinstance(record, dict) or not isinstance(record.get("id"), str):
                err(where_file, "[%d] is not a term object with an id" % index)
                continue
            tid = record["id"]
            ru_ids.add(tid)
            if tid in terms:
                err(where_file, "duplicate term id %s" % tid)
                continue
            if record.get("category") != file_cat or record.get("subcategory") != file_sub:
                err("%s:%s" % (where_file, tid), "category/subcategory must match the file location")
            terms[tid] = (record, en_records.get(tid), where_file)
            files_by_cat[file_cat] += 1
        for tid in en_records:
            if tid not in ru_ids:
                err(rel(en_path), "EN entry %s has no RU term in %s" % (tid, where_file))
    return terms


def check_links(where, text, term_ids):
    for target in LINK_RE.findall(text or ""):
        if target.strip() not in term_ids:
            err(where, "link [[%s]] does not resolve to a term" % target)


def check_term(tid, record, en, where_file, categories, term_ids, diagram_ids, terms):
    where = "%s:%s" % (where_file, tid)
    if not ID_RE.match(tid):
        err(where, "id must be kebab-case")
    if tid.startswith("my-"):
        err(where, "ids starting with 'my-' are reserved for the owner's own terms")
    for key in record:
        if key not in RU_FIELDS:
            warn(where, "unknown field %r" % key)
    for key in RU_REQUIRED:
        if key not in record:
            err(where, "missing field %r" % key)
    check_no_empty_strings(where, record)
    category, subcategory = record.get("category"), record.get("subcategory")
    if category not in categories:
        err(where, "unknown category %r" % category)
    elif subcategory not in categories[category]:
        err(where, "unknown subcategory %r" % subcategory)
    level = record.get("level")
    if level not in (1, 2, 3):
        err(where, "level must be 1, 2 or 3")
    if not isinstance(record.get("order"), int):
        err(where, "order must be an integer")
    names = record.get("names")
    if not isinstance(names, list) or not 1 <= len(names) <= 3 or not all(isinstance(n, str) for n in names):
        err(where, "names must be 1–3 strings")
        names = []
    if not isinstance(record.get("mono"), bool):
        err(where, "mono must be true or false")
    elif any(n.startswith((".", "-")) for n in names) and not record["mono"]:
        err(where, "names starting with '.' or '-' need mono: true")
    for field in ("expansion", "translation", "code", "core", "analogy", "etymology", "asOf"):
        if field in record and record[field] is not None and not isinstance(record[field], str):
            err(where, "%s must be a string or null" % field)
    for field in ("gist", "deeper", "example"):
        if not isinstance(record.get(field), str):
            err(where, "%s must be a string" % field)
    if category in CORE_REQUIRED and level in (1, 2) and not record.get("core"):
        err(where, "core (К ядру) is required for level %s in %s" % (level, category))
    for field, (low, high) in LIMITS.items():
        if record.get(field):
            count = words(record[field])
            if not low <= count <= high:
                warn(where, "RU %s has %d words (target %d–%d)" % (field, count, low, high))
    for field in TEXT_FIELDS:
        check_links(where, record.get(field), term_ids)

    # references
    confused_ids = []
    for item in record.get("confusedWith") or []:
        if not isinstance(item, dict) or not isinstance(item.get("id"), str) or not isinstance(item.get("note"), str):
            err(where, "confusedWith entries must be {id, note}")
            continue
        confused_ids.append(item["id"])
        if item["id"] not in term_ids:
            err(where, "confusedWith %r does not exist" % item["id"])
        if item["id"] == tid:
            err(where, "confusedWith points to itself")
    related = record.get("related") or []
    for ref in related:
        if ref not in term_ids:
            err(where, "related %r does not exist" % ref)
        elif ref == tid:
            err(where, "related points to itself")
        elif terms[ref][0].get("retired"):
            warn(where, "related %r is retired" % ref)
    if len(set(related)) != len(related):
        err(where, "related has duplicates")
    if not 3 <= len(related) <= 8:
        warn(where, "related has %d ids (target 3–8)" % len(related))
    for ref in record.get("diagramIds") or []:
        if ref not in diagram_ids:
            err(where, "diagram %r does not exist" % ref)

    volatility = record.get("volatility")
    if volatility not in ("evergreen", "volatile"):
        err(where, "volatility must be evergreen or volatile")
    if volatility == "volatile":
        if not ASOF_RE.match(str(record.get("asOf") or "")):
            err(where, "volatile terms need asOf YYYY-MM")
        sources = record.get("sources") or []
        if not sources or not all(isinstance(s, str) and s.startswith("http") for s in sources):
            err(where, "volatile terms need at least one source URL")
    for source in record.get("sources") or []:
        if not isinstance(source, str) or not source.startswith("http"):
            err(where, "source %r is not a URL" % source)

    # English
    if en is None:
        err(where, "missing EN entry")
        return
    where_en = where + " [en]"
    if not isinstance(en, dict):
        err(where_en, "must be an object")
        return
    for key in en:
        if key not in EN_FIELDS:
            warn(where_en, "unknown field %r" % key)
    check_no_empty_strings(where_en, en)
    for field in ("gist", "deeper", "example"):
        if not isinstance(en.get(field), str):
            err(where_en, "%s is required" % field)
    for field in ("core", "analogy", "etymology"):
        if bool(record.get(field)) != bool(en.get(field)):
            (err if field == "core" else warn)(where_en, "%s present in one language only" % field)
    notes = en.get("confusedWithNotes") or {}
    if set(notes) != set(confused_ids):
        err(where_en, "confusedWithNotes keys must match RU confusedWith ids")
    for field in TEXT_FIELDS:
        check_links(where_en, en.get(field), term_ids)
    for field, (low, high) in LIMITS.items():
        if en.get(field):
            count = words(en[field])
            if not low <= count <= high * 1.15:
                warn(where_en, "EN %s has %d words (target %d–%d)" % (field, count, low, high))


# ---------------------------------------------------------------- articles

def parse_front_matter(path):
    with open(path, encoding="utf-8") as handle:
        text = handle.read().replace("\r\n", "\n")
    lines = text.split("\n")
    if not lines or lines[0].strip() != "---":
        err(rel(path), "must start with front matter ---")
        return None, ""
    fields = {}
    for index in range(1, len(lines)):
        line = lines[index].strip()
        if line == "---":
            return fields, "\n".join(lines[index + 1:])
        if not line:
            continue
        if ":" not in line:
            err(rel(path), "bad front matter line %r" % line)
            continue
        key, value = line.split(":", 1)
        value = value.strip()
        if value.startswith("[") and value.endswith("]"):
            fields[key.strip()] = [v.strip() for v in value[1:-1].split(",") if v.strip()]
        else:
            fields[key.strip()] = value
    err(rel(path), "front matter is not closed with ---")
    return None, ""


def load_articles():
    articles = {}
    folder = os.path.join(CONTENT, "articles")
    ru_files = walk(folder, ".ru.md")
    en_files = set(walk(folder, ".en.md"))
    for ru_path in ru_files:
        en_path = ru_path[: -len(".ru.md")] + ".en.md"
        if en_path not in en_files:
            err(rel(ru_path), "no matching .en.md")
        en_files.discard(en_path)
        articles[ru_path] = en_path if os.path.exists(en_path) else None
    for orphan in sorted(en_files):
        err(rel(orphan), "no matching .ru.md")
    return articles


def check_articles(article_files, categories, term_ids, diagram_ids):
    ids = {}
    for ru_path, en_path in article_files.items():
        where = rel(ru_path)
        parts = where.split(os.sep)
        file_id = os.path.basename(ru_path)[: -len(".ru.md")]
        ru_front, ru_body = parse_front_matter(ru_path)
        if ru_front is None:
            continue
        for key in ("id", "category", "title", "summary", "minutes", "level", "diagrams"):
            if key not in ru_front:
                err(where, "front matter needs %r" % key)
        aid = ru_front.get("id")
        if aid != file_id:
            err(where, "id %r must match the file name" % aid)
        if len(parts) != 3 or ru_front.get("category") != parts[1]:
            err(where, "category must match the folder")
        if ru_front.get("category") not in categories:
            err(where, "unknown category %r" % ru_front.get("category"))
        if str(ru_front.get("level")) not in ("1", "2", "3"):
            err(where, "level must be 1, 2 or 3")
        if not str(ru_front.get("minutes", "")).isdigit():
            err(where, "minutes must be a number")
        for ref in ru_front.get("diagrams") or []:
            if ref not in diagram_ids:
                err(where, "diagram %r does not exist" % ref)
        if aid:
            ids[aid] = where
        count = words(ru_body)
        if not ARTICLE_WORDS[0] <= count <= ARTICLE_WORDS[1]:
            warn(where, "RU body has %d words (target %d–%d)" % (count, ARTICLE_WORDS[0], ARTICLE_WORDS[1]))
        bodies = [(where, ru_body)]
        if en_path:
            en_front, en_body = parse_front_matter(en_path)
            if en_front is not None:
                for key in ("id", "category", "level", "diagrams"):
                    if en_front.get(key) != ru_front.get(key):
                        err(rel(en_path), "front matter %r differs from RU" % key)
                for key in ("title", "summary", "minutes"):
                    if not en_front.get(key):
                        err(rel(en_path), "front matter needs %r" % key)
                bodies.append((rel(en_path), en_body))
        for where_body, body in bodies:
            check_links(where_body, body, term_ids)
            for ref in DIAGRAM_EMBED_RE.findall(body):
                if ref.strip() not in diagram_ids:
                    err(where_body, "{{diagram:%s}} does not exist" % ref)
            if not body.strip():
                err(where_body, "empty body")
    return ids


# ---------------------------------------------------------------- diagrams

def load_diagrams():
    diagrams = {}
    for path in walk(os.path.join(CONTENT, "diagrams"), ".json"):
        data = load_json(path)
        if not isinstance(data, dict):
            continue
        did = data.get("id")
        if did != os.path.basename(path)[: -len(".json")]:
            err(rel(path), "id %r must match the file name" % did)
        if did in diagrams:
            err(rel(path), "duplicate diagram id")
        diagrams[did] = (data, path)
    return diagrams


def check_diagram(data, path, categories, term_ids):
    where = rel(path)
    check_no_empty_strings(where, data)
    parts = where.split(os.sep)
    if len(parts) != 3 or data.get("category") != parts[1]:
        err(where, "category must match the folder")
    if data.get("category") not in categories:
        err(where, "unknown category %r" % data.get("category"))
    kind = data.get("type")
    if kind not in DIAGRAM_TYPES:
        err(where, "type must be one of %s" % ", ".join(sorted(DIAGRAM_TYPES)))
        return
    check_bilingual(where, data.get("title"), "title")
    check_bilingual(where, data.get("caption"), "caption")
    for field in DIAGRAM_TYPES[kind]:
        if not isinstance(data.get(field), list) or not data[field]:
            err(where, "%s diagrams need a non-empty %r" % (kind, field))
    element_ids = set()

    def element(item, label_field="label", required_id=True):
        if not isinstance(item, dict):
            err(where, "element must be an object")
            return
        eid = item.get("id")
        if required_id:
            if not isinstance(eid, str):
                err(where, "element without id")
            elif eid in element_ids:
                err(where, "duplicate element id %r" % eid)
            else:
                element_ids.add(eid)
        check_bilingual("%s:%s" % (where, eid), item.get(label_field), label_field)
        if item.get("termId") is not None and item["termId"] not in term_ids:
            err(where, "termId %r does not exist" % item["termId"])
        if item.get("role") is not None and item["role"] not in ROLES:
            err(where, "role %r must be one of %s" % (item["role"], ", ".join(sorted(ROLES))))

    if kind == "flow":
        positions = set()
        for node in data.get("nodes") or []:
            element(node)
            if not isinstance(node.get("x"), int) or not isinstance(node.get("y"), int):
                err(where, "node %r needs integer x and y" % node.get("id"))
            elif (node["x"], node["y"]) in positions:
                err(where, "two nodes share the cell %s,%s" % (node["x"], node["y"]))
            else:
                positions.add((node["x"], node["y"]))
            check_bilingual(where, node.get("sublabel"), "sublabel", required=False)
        for edge in data.get("edges") or []:
            for end in ("from", "to"):
                if edge.get(end) not in element_ids:
                    err(where, "edge %s %r is not a node" % (end, edge.get(end)))
            check_bilingual(where, edge.get("label"), "edge label", required=False)
    elif kind == "stack":
        def layers(items):
            for layer in items:
                element(layer)
                check_bilingual(where, layer.get("sublabel"), "sublabel", required=False)
                layers(layer.get("children") or [])
        layers(data.get("layers") or [])
    elif kind == "compare":
        check_bilingual(where, data.get("unit"), "unit", required=False)
        for item in data.get("items") or []:
            element(item)
            if not isinstance(item.get("value"), (int, float)) or isinstance(item.get("value"), bool):
                err(where, "item %r needs a numeric value" % item.get("id"))
            check_bilingual(where, item.get("valueLabel"), "valueLabel", required=False)
    elif kind == "sequence":
        for frame in data.get("frames") or []:
            element(frame)
            check_bilingual(where, frame.get("text"), "text")
            progress = frame.get("progress")
            if progress is not None and not (isinstance(progress, (int, float)) and 0 <= progress <= 1):
                err(where, "progress must be 0…1")
            for item in frame.get("items") or []:
                element(item, required_id=False)
    elif kind == "matrix":
        rows = {r.get("id") for r in data.get("rows") or [] if isinstance(r, dict)}
        cols = {c.get("id") for c in data.get("columns") or [] if isinstance(c, dict)}
        for axis in (data.get("rows") or []) + (data.get("columns") or []):
            element(axis)
        for cell in data.get("cells") or []:
            if cell.get("row") not in rows or cell.get("column") not in cols:
                err(where, "cell %s×%s is outside the matrix" % (cell.get("row"), cell.get("column")))
            if cell.get("mark") is not None and cell["mark"] not in MARKS:
                err(where, "mark must be yes, no or partial")
            if cell.get("termId") is not None and cell["termId"] not in term_ids:
                err(where, "termId %r does not exist" % cell["termId"])
            check_bilingual(where, cell.get("label"), "cell label", required=False)
    for step in data.get("steps") or []:
        check_bilingual(where, step.get("text"), "step text")
        for ref in step.get("highlight") or []:
            if ref not in element_ids:
                err(where, "step highlights unknown element %r" % ref)


# ---------------------------------------------------------------- id lock

def check_id_lock(term_ids):
    """Term ids are permanent: every id ever published must still exist (retire, never delete)."""
    locked = []
    if os.path.exists(ID_LOCK):
        with open(ID_LOCK, encoding="utf-8") as handle:
            locked = [line.strip() for line in handle if line.strip() and not line.startswith("#")]
    for tid in locked:
        if tid not in term_ids:
            err("scripts/term_ids.lock", "term id %r was deleted or renamed; set \"retired\": true instead" % tid)
    return set(locked)


def update_id_lock(term_ids, locked):
    new = sorted(term_ids - locked)
    if not new:
        return
    exists = os.path.exists(ID_LOCK)
    with open(ID_LOCK, "a", encoding="utf-8") as handle:
        if not exists:
            handle.write("# Every published term id. Appended by validate_content.py. Never remove lines.\n")
        for tid in new:
            handle.write(tid + "\n")


# ---------------------------------------------------------------- main

def main():
    quiet = "--quiet" in sys.argv
    if not os.path.isdir(CONTENT):
        print("Content folder not found: %s" % CONTENT)
        return 1
    categories = load_categories()
    terms = load_terms(categories)
    diagrams = load_diagrams()
    article_files = load_articles()
    term_ids = set(terms)
    diagram_ids = set(diagrams)

    for tid, (record, en, where_file) in sorted(terms.items()):
        check_term(tid, record, en, where_file, categories, term_ids, diagram_ids, terms)
    for did, (data, path) in sorted(diagrams.items(), key=lambda kv: str(kv[0])):
        check_diagram(data, path, categories, term_ids)
    article_ids = check_articles(article_files, categories, term_ids, diagram_ids)

    # Ids are unique across all content.
    seen = Counter(list(term_ids) + list(diagram_ids) + list(article_ids))
    for item_id, count in seen.items():
        if count > 1:
            err("ids", "%r is used by more than one term/article/diagram" % item_id)
    check_meta(term_ids | diagram_ids | set(article_ids))
    check_tracks(categories, term_ids)
    locked = check_id_lock(term_ids)

    # Report
    per_cat = defaultdict(Counter)
    for record, _, _ in terms.values():
        if not record.get("retired"):
            per_cat[record.get("category")][record.get("level")] += 1
    print("Content: %d terms, %d articles, %d diagrams" % (len(terms), len(article_ids), len(diagrams)))
    for cid in categories:
        levels = per_cat.get(cid, Counter())
        total = sum(levels.values())
        if total:
            print("  %-10s %4d  (L1 %d · L2 %d · L3 %d)" % (cid, total, levels[1], levels[2], levels[3]))
    if warnings and not quiet:
        print("\nWarnings (%d):" % len(warnings))
        for line in warnings:
            print("  ! " + line)
    elif warnings:
        print("Warnings: %d (run without --quiet to list)" % len(warnings))
    if errors:
        print("\nErrors (%d):" % len(errors))
        for line in errors:
            print("  ✗ " + line)
        return 1
    update_id_lock(term_ids, locked)
    print("\nOK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
