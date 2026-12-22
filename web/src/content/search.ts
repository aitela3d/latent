import type { Content } from './index'
import { plainText } from './markdown'

/** The search of the Mac app (SearchIndex.swift): both languages, any case, «ё» = «е», one typo in words of 5 letters and more. */
export const normalize = (text: string) => text.normalize('NFKD').replace(/\p{M}/gu, '').toLowerCase().normalize('NFC')
const words = (t: string) => t.match(/[\p{L}\p{N}]+/gu) ?? []

interface Field { text: string; words: string[]; chars: string[][]; weight: number; fuzzy: boolean }
interface Entry { kind: 'term' | 'article' | 'diagram'; id: string; fields: Field[]; names: string[] }
export interface Found { terms: string[]; articles: string[]; diagrams: string[] }

const field = (raw: string, weight: number, fuzzy: boolean): Field => {
  const text = normalize(raw)
  const list = words(text)
  return { text, words: list, chars: fuzzy ? list.map((w) => [...w]) : [], weight, fuzzy }
}
export class SearchIndex {
  private entries: Entry[] = []
  constructor(c: Pick<Content, 'terms' | 'articles' | 'diagrams'>) {
    const label = (id: string) => c.terms.get(id)?.names[0] ?? id
    for (const t of c.terms.values()) if (!t.retired) {
      const fields = t.names.map((n) => field(n, 10, true))
      if (t.exp) fields.push(field(t.exp, 7, true))
      if (t.tr) fields.push(field(t.tr, 7, true))
      fields.push(field(plainText(t.gist.ru, label), 2, false))
      if (t.gist.en) fields.push(field(plainText(t.gist.en, label), 2, false))
      this.entries.push({ kind: 'term', id: t.id, fields, names: t.names.map(normalize) })
    }
    for (const a of c.articles.values()) this.entries.push({ kind: 'article', id: a.id, names: [], fields: [a.ru, a.en].flatMap((x) => [field(x.title, 6, true), field(x.summary, 2, false)]) })
    for (const d of c.diagrams.values()) this.entries.push({ kind: 'diagram', id: d.id, names: [], fields: [d.title.ru, d.title.en].filter(Boolean).map((x) => field(x!, 6, true)).concat([d.caption.ru, d.caption.en].filter(Boolean).map((x) => field(x!, 2, false))) })
  }

  search(query: string, limit = 8): Found {
    const q = normalize(query)
    const tokens = words(q).map((text) => ({ text, chars: [...text] }))
    const found: Found = { terms: [], articles: [], diagrams: [] }
    if (!tokens.length) return found
    const hits: { e: Entry; score: number }[] = []
    entry: for (const e of this.entries) {
      let score = 0
      for (const t of tokens) {
        let best = 0
        for (const f of e.fields) best = Math.max(best, match(t.text, t.chars, f) * f.weight)
        if (!best) continue entry
        score += best
      }
      if (e.names.includes(q)) score += 50
      // The query opening a name beats the same words further in.
      if (e.fields.some((f) => f.fuzzy && f.text.startsWith(q))) score += 3
      hits.push({ e, score })
    }
    hits.sort((a, b) => b.score - a.score || (a.e.id < b.e.id ? -1 : 1))
    for (const { e } of hits) {
      if (e.kind === 'term') { if (found.terms.length < limit) found.terms.push(e.id) }
      else { const list = e.kind === 'article' ? found.articles : found.diagrams; if (list.length < limit / 2) list.push(e.id) }
    }
    return found
  }
}
function match(token: string, chars: string[], f: Field): number {
  let best = 0
  for (const w of f.words) {
    if (w === token) return 1
    if (w.startsWith(token)) best = 0.8
  }
  if (best) return best
  if (chars.length >= 2 && f.text.includes(token)) return 0.5
  if (f.fuzzy && chars.length >= 5 && f.chars.some((w) => Math.abs(w.length - chars.length) <= 1 && oneEdit(w, chars))) return 0.3
  return 0
}
/** At most one inserted, missing, wrong or swapped letter. */
export function oneEdit(a: string[], b: string[]): boolean {
  let i = 0
  while (i < Math.min(a.length, b.length) && a[i] === b[i]) i++
  const same = (x: string[], from: number, y: string[], to: number) => x.length - from === y.length - to && x.slice(from).every((c, k) => c === y[to + k])
  if (a.length === b.length) return i === a.length || same(a, i + 1, b, i + 1) || (i + 1 < a.length && a[i] === b[i + 1] && a[i + 1] === b[i] && same(a, i + 2, b, i + 2))
  return a.length > b.length ? same(a, i + 1, b, i) : same(b, i + 1, a, i)
}
