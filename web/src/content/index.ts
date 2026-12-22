import type { Lang } from '../prefs'
import type { CustomTermRec } from '../store/types'

export interface L10n { ru: string; en?: string }
export interface Term {
  id: string; cat: string; sub: string; order: number; level: number; names: string[]; mono?: boolean
  exp?: string; tr?: string; confused?: string[]; related?: string[]; diagrams?: string[]
  volatile?: boolean; asOf?: string; retired?: boolean; core?: boolean; gist: L10n
  /** Own terms carry their texts with them. */
  own?: { ru: TermText; en?: TermText }
}
export interface TermText { deeper?: string; core?: string; example?: string; analogy?: string; etymology?: string; notes?: Record<string, string>; code?: string; sources?: string[] }
export interface Sub { id: string; order: number; name: L10n }
export interface Category { id: string; order: number; sfSymbol: string; name: L10n; description: L10n; subcategories: Sub[] }
export interface Track { id: string; categoryId: string; sfSymbol: string; name: L10n; description: L10n; sections: { name: L10n; termIds: string[] }[] }
export interface ArticleHead { title: string; summary: string; minutes: number }
export interface Article { id: string; cat: string; level: number; ru: ArticleHead; en: ArticleHead; terms: string[] }
export interface DiagramHead { id: string; cat: string; type: string; title: L10n; caption: L10n }
export interface Core { meta: { contentVersion: string; asOf: string }; categories: Category[]; tracks: Track[]; terms: Term[]; articles: Article[]; diagrams: DiagramHead[] }

export const pick = (x: L10n, lang: Lang): string => (lang === 'en' ? x.en ?? x.ru : x.ru)
const by = <T>(...keys: ((x: T) => number | string)[]) => (a: T, b: T) => { for (const k of keys) { const x = k(a), y = k(b); if (x !== y) return x < y ? -1 : 1 } return 0 }

const MY = 'my'
const MINE: L10n = { ru: 'Мои термины', en: 'My terms' }
const MY_SUB: Sub = { id: MY, order: 10_000, name: MINE }
const MY_CATEGORY: Category = { id: MY, order: 10_000, sfSymbol: 'person.crop.square', name: MINE, description: { ru: 'Термины, добавленные вручную', en: 'Terms you added yourself' }, subcategories: [MY_SUB] }

/** All content in memory, read-only. Own terms from the Mac app are merged in like CustomTerms.swift does. */
export class Content {
  readonly categories: Category[]
  readonly terms: ReadonlyMap<string, Term>
  readonly articles: ReadonlyMap<string, Article>
  readonly diagrams: ReadonlyMap<string, DiagramHead>
  readonly tracks: Track[]
  private bySub = new Map<string, Term[]>()
  private mentions = new Map<string, Article[]>()

  constructor(readonly core: Core, own: ReadonlyMap<string, CustomTermRec> = new Map()) {
    const mine = [...own].map(([id, c]) => ownTerm(id, c))
    const used = new Set(mine.map((t) => t.cat))
    this.categories = [...core.categories].sort(by((c) => c.order)).map((c) => {
      const subs = [...c.subcategories].sort(by((s) => s.order))
      return { ...c, subcategories: used.has(c.id) ? [...subs, MY_SUB] : subs }
    })
    if (used.has(MY)) this.categories.push(MY_CATEGORY)
    const known = new Set(this.categories.map((c) => c.id))
    this.terms = new Map([...core.terms, ...mine.filter((t) => known.has(t.cat))].map((t) => [t.id, t]))
    for (const t of this.terms.values()) if (!t.retired) push(this.bySub, `${t.cat}/${t.sub}`, t)
    for (const list of this.bySub.values()) list.sort(by((t) => t.order, (t) => t.level, (t) => t.id))
    this.articles = new Map(core.articles.map((a) => [a.id, a]))
    this.diagrams = new Map(core.diagrams.map((d) => [d.id, d]))
    this.tracks = core.tracks
    for (const a of [...core.articles].sort(by((x) => x.id))) for (const t of a.terms) push(this.mentions, t, a)
  }
  category(id: string) { return this.categories.find((c) => c.id === id) }
  track(id: string | null | undefined) { return this.tracks.find((t) => t.id === id) }
  termsInSub(cat: string, sub: string): Term[] { return this.bySub.get(`${cat}/${sub}`) ?? [] }
  termsIn(cat: string): Term[] { return this.category(cat)?.subcategories.flatMap((s) => this.termsInSub(cat, s.id)) ?? [] }
  articlesIn(cat: string): Article[] { return [...this.articles.values()].filter((a) => a.cat === cat).sort(by((a) => a.level, (a) => a.id)) }
  diagramsIn(cat: string): DiagramHead[] { return [...this.diagrams.values()].filter((d) => d.cat === cat).sort(by((d) => d.id)) }
  articlesWith(term: string): Article[] { return this.mentions.get(term) ?? [] }
  get activeTerms() { let n = 0; for (const t of this.terms.values()) if (!t.retired) n++; return n }
}
function push<K, V>(m: Map<K, V[]>, k: K, v: V) { const list = m.get(k); if (list) list.push(v); else m.set(k, [v]) }

export const title = (t: Term) => t.names.join(' / ')
export const trackTerms = (t: Track): string[] => t.sections.flatMap((s) => s.termIds)

function ownTerm(id: string, c: CustomTermRec): Term {
  const has = (x?: string) => x?.trim() || undefined
  return {
    id, cat: c.category, sub: MY, order: Math.trunc(c.createdAt / 1000), level: Math.min(Math.max(c.level, 1), 3), names: c.names, exp: has(c.expansion), tr: has(c.translation),
    core: !!has(c.coreRU), gist: { ru: c.gistRU, en: has(c.gistEN) },
    own: { ru: { deeper: has(c.deeperRU), core: has(c.coreRU), example: has(c.exampleRU) }, ...(has(c.gistEN) ? { en: { deeper: has(c.deeperEN), core: has(c.coreEN), example: has(c.exampleEN) } } : {}) },
  }
}
