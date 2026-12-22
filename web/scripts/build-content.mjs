// Turns Resources/Content (the Mac app's own files) into the files the web app loads. Nothing is written by hand:
//   core.json              everything lists, cards, quizzes and search need: names, gists, tracks, article and diagram titles
//   terms-<topic>.<lang>   the long texts of the term pages, topic by topic
//   articles-<topic>.<lang>  article texts
//   diagrams.json          all diagrams
import { mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { join } from 'node:path'

const root = fileURLToPath(new URL('../../Resources/Content/', import.meta.url))
const out = fileURLToPath(new URL('../generated/', import.meta.url))
const json = (path) => JSON.parse(readFileSync(join(root, path), 'utf8'))
const files = (dir, end) => readdirSync(join(root, dir), { recursive: true }).map(String).filter((f) => f.endsWith(end)).sort().map((f) => `${dir}/${f}`)
const clean = (o) => Object.fromEntries(Object.entries(o).filter(([, v]) => v !== undefined && v !== null && v !== false && v !== '' && !(Array.isArray(v) && !v.length)))
const fail = (text) => { throw new Error(`content: ${text}`) }

/** `key: value` and `key: [a, b]` between two `---` lines, like FrontMatter in the Mac app. */
export function frontMatter(text) {
  const m = /^---\n([\s\S]*?)\n---\n?([\s\S]*)$/.exec(text.replace(/\r\n/g, '\n')) ?? fail('no front matter')
  const fields = {}
  for (const line of m[1].split('\n')) {
    if (!line.trim()) continue
    const at = line.indexOf(':')
    const value = line.slice(at + 1).trim()
    fields[line.slice(0, at).trim()] = /^\[.*\]$/.test(value) ? value.slice(1, -1).split(',').map((x) => x.trim()).filter(Boolean)
      : /^".*"$/.test(value) ? value.slice(1, -1).replace(/\\(.)/g, '$1') : value
  }
  return { fields, body: m[2].trim() }
}
export const termLinks = (text) => [...text.matchAll(/\[\[([^\]|]+)(?:\|[^\]]*)?\]\]/g)].map((m) => m[1].trim())

function build() {
  const meta = json('meta.json')
  const { categories } = json('categories.json')
  const tracks = json('tracks.json').tracks
  const terms = []
  const texts = {}
  const bucket = (name) => (texts[name] ??= {})
  for (const file of files('terms', '.ru.json')) {
    const en = json(file.replace('.ru.json', '.en.json'))
    for (const t of json(file)) {
      const e = en[t.id]
      const notes = Object.fromEntries((t.confusedWith ?? []).map((c) => [c.id, c.note]))
      terms.push(clean({
        id: t.id, cat: t.category, sub: t.subcategory, order: t.order, level: t.level, names: t.names, mono: t.mono,
        exp: t.expansion, tr: t.translation, confused: (t.confusedWith ?? []).map((c) => c.id), related: t.related, diagrams: t.diagramIds,
        volatile: t.volatility === 'volatile', asOf: t.asOf, retired: t.retired, core: !!t.core, gist: clean({ ru: t.gist, en: e?.gist }),
      }))
      bucket(`terms-${t.category}.ru`)[t.id] = clean({ deeper: t.deeper, core: t.core, example: t.example, analogy: t.analogy, etymology: t.etymology, notes, code: t.code, sources: t.sources })
      if (e) bucket(`terms-${t.category}.en`)[t.id] = clean({ deeper: e.deeper, core: e.core, example: e.example, analogy: e.analogy, etymology: e.etymology, notes: e.confusedWithNotes, code: t.code, sources: t.sources })
    }
  }
  const articles = []
  for (const file of files('articles', '.ru.md')) {
    const ru = frontMatter(readFileSync(join(root, file), 'utf8'))
    const en = frontMatter(readFileSync(join(root, file.replace('.ru.md', '.en.md')), 'utf8'))
    const f = ru.fields
    const text = (x) => ({ title: x.fields.title, summary: x.fields.summary, minutes: Number(x.fields.minutes ?? 5) })
    articles.push({ id: f.id, cat: f.category, level: Number(f.level ?? 1), ru: text(ru), en: text(en), terms: [...new Set([...termLinks(ru.body), ...termLinks(en.body)])] })
    bucket(`articles-${f.category}.ru`)[f.id] = ru.body
    bucket(`articles-${f.category}.en`)[f.id] = en.body
  }
  const diagrams = Object.fromEntries(files('diagrams', '.json').map((f) => json(f)).map((d) => [d.id, d]))
  const titles = Object.values(diagrams).map((d) => ({ id: d.id, cat: d.category, type: d.type, title: d.title, caption: d.caption }))

  const known = new Set(terms.map((t) => t.id))
  for (const t of tracks) for (const s of t.sections) for (const id of s.termIds) if (!known.has(id)) fail(`track ${t.id}: no term ${id}`)
  if (known.size !== terms.length) fail('two terms with one id')

  rmSync(out, { recursive: true, force: true })
  mkdirSync(out, { recursive: true })
  const save = (name, value) => writeFileSync(join(out, `${name}.json`), JSON.stringify(value))
  save('core', { meta, categories, tracks, terms, articles, diagrams: titles })
  save('diagrams', diagrams)
  for (const [name, value] of Object.entries(texts)) save(name, value)
  console.log(`content ${meta.contentVersion}: ${terms.length} terms, ${articles.length} articles, ${titles.length} diagrams`)
}
if (process.argv[1] === fileURLToPath(import.meta.url)) build()
