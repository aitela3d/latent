---
id: formats-data
category: formats
title: "CSV, JSON, YAML, .env: the languages of data exchange"
summary: How the text data formats you meet every day when working with neural networks differ: tables, structures, configs and secrets. How to read them, edit them and not break them with one stray comma.
minutes: 8
level: 1
diagrams: []
---

## Why you need to know this

Working with neural networks is not only about images and chats. There are always text files nearby: a [[comfyui|ComfyUI]] workflow in JSON, a list of models in YAML, a fine-tuning dataset in JSONL, API keys in .env, a table of results in CSV. You have to open them, read them and sometimes edit them by hand.

The good news: all of these formats are plain text, and you can figure them out in an evening. The bad news: each has its own strict rules, and one extra comma or space breaks the whole file.

:::analogy
Data formats are like different forms in one office. CSV is a ledger with columns. JSON is a questionnaire with labeled fields and nested sections. YAML is the same questionnaire, but laid out with indentation, like a table of contents. And .env is a sealed envelope of keys that sits next to the documents but is not glued into them.
:::

## Tables: CSV and Parquet

[[csv|CSV]] is a table as text: one line is one record, values are separated by commas, and the first line holds the column names. Excel, Numbers, Google Sheets and any programming language can open it.

In AI work, CSV shows up in prompt lists for batch generation, exports of results and small datasets. The main traps are commas inside the text, which have to be wrapped in quotes, and the Russian locale of Excel, which expects a semicolon.

When the rows number in the millions, [[parquet|Parquet]] steps in: a compressed binary format that stores a table by columns. Many datasets on [[hugging-face|Hugging Face]] are stored in it. You can't open it in a text editor, but the pandas library reads it with a single command.

## Structures: JSON and JSONL

[[json|JSON]] is the main language programs use to exchange data. It has "key: value" pairs, lists in square brackets and nested objects in curly braces. Neural network APIs talk through JSON, ComfyUI workflows are stored in it, and so is the config.json that sits next to a model's weights.

The rules are strict:

- double quotes only;
- no comments;
- no comma after the last item of a list.

[[jsonl|JSONL]] is the same JSON, but with one object per line. Such a file can be read line by line and appended to at the end, which is why fine-tuning datasets are stored in JSONL: one line is one example conversation. The main mistake is to neatly format a record across several lines: for JSONL that breaks it.

## Settings: YAML and TOML

[[yaml|YAML]] stores the same data as JSON, but without brackets and quotes: the structure is set by indentation, and comments are written with a hash sign. That makes it handy for files that a person edits. An example from ComfyUI is extra_model_paths.yaml, where you point to model folders on another drive.

The trap with YAML is spaces. Tabs are forbidden, and one extra space moves a line into another block. If a program stopped launching after you edited a config, first check the indentation around the line you changed.

[[toml|TOML]] is another config format, but with sections in square brackets and lines of the form "key = value". Indentation doesn't matter in it. You will most often see it in pyproject.toml, the description of a Python project and its dependencies.

## Secrets: .env

The [[env-file|.env]] file stores API keys, tokens and paths as NAME=value lines. The program reads it at startup, and the code itself contains no keys, so you can show and publish the code without risk.

Three rules:

1. .env never goes into [[git|git]] or any public place. That is what adding it to .gitignore is for.
2. The repository holds a .env.example with empty values, so it is clear what to fill in.
3. You don't paste the contents of .env into a chat with a neural network and don't show it in screenshots. If a key leaks, revoke it right away on the service's website.

The name starts with a dot, so Finder hides such a file. You can show hidden files with the shortcut Cmd+Shift+period.

## How to edit files without breaking anything

1. Open text files in a code editor, for example VS Code, not in TextEdit: it highlights errors and doesn't swap straight quotes for curly ones.
2. Make a copy of the file before editing.
3. Save in [[utf-8|UTF-8]], so that Russian text doesn't turn into gibberish.
4. After editing, check the file with a validator: there are online checkers and editor extensions for JSON and YAML.
5. Don't open a CSV with important data in Excel just to look at it: when saving, it may turn numbers into dates.

## Common mistakes and myths

**"JSON and YAML are different data."** The data is the same: keys, values, lists. Only the formatting differs, and programs easily convert one into the other.

**"The extension tells you what's inside."** The [[file-extension|extension]] is just part of the name. If you rename config.json to config.yaml, you won't change the contents, and the program simply won't be able to read it.

**".env is protected by itself."** It is an ordinary text file. It is protected only by the fact that it doesn't end up in git, in archives or in someone else's hands.

**"A comment in JSON won't hurt."** It will: a line with // or # makes the JSON invalid. Write explanations in a separate README, or switch to YAML.

:::summary
1. CSV and Parquet are for tables, JSON and JSONL for structures and datasets, YAML and TOML for settings, .env for secrets.
2. Each format has strict rules: quotes and commas in JSON, indentation in YAML, delimiters in CSV.
3. Edit in a code editor, save in UTF-8, and keep .env away from git and chats.
:::

Current as of December 2026. Sources: RFC 8259 — JSON (https://www.rfc-editor.org/rfc/rfc8259.html); RFC 4180 — CSV (https://www.rfc-editor.org/rfc/rfc4180.html); JSON Lines (https://jsonlines.org/); YAML 1.2.2 (https://yaml.org/spec/1.2.2/); TOML (https://toml.io/en/); Python Packaging — pyproject.toml (https://packaging.python.org/en/latest/guides/writing-pyproject-toml/); dotenv (https://github.com/motdotla/dotenv); Apache Parquet (https://parquet.apache.org/); Hugging Face — Parquet (https://huggingface.co/docs/dataset-viewer/parquet); W3Techs — website character encodings (https://w3techs.com/technologies/overview/character_encoding).
