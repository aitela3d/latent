import { useSyncExternalStore } from 'react'
import coreUrl from '../../generated/core.json?url'
import diagramsUrl from '../../generated/diagrams.json?url'
import type { Lang } from '../prefs'
import { progress, useProgress } from '../store'
import type { Diagram } from './diagram'
import { Content, type Core, type Term, type TermText } from './index'
import { SearchIndex } from './search'

const TEXTS = import.meta.glob<string>('../../generated/{terms,articles}-*.json', { query: '?url', import: 'default', eager: true })

async function json<T>(url: string): Promise<T> {
  const r = await fetch(url)
  if (!r.ok) throw new Error(`${r.status}`)
  return r.json() as Promise<T>
}

/* ---- Names, gists, lists: everything the app needs at once ---- */
let core: Core | null = null
let built: { own: unknown; content: Content; index: SearchIndex | null } | null = null
export async function loadCore() { core = await json<Core>(coreUrl) }
export function getContent(): Content {
  if (!core) throw new Error('content is not loaded')
  if (!built || built.own !== progress.own) built = { own: progress.own, content: new Content(core, progress.own), index: null }
  return built.content
}
export function useContent(): Content { useProgress(); return getContent() }
export function searchIndex(): SearchIndex { const content = getContent(); return (built!.index ??= new SearchIndex(content)) }

/* ---- Long texts: one file per topic and language, read when first needed ---- */
type Loaded<T> = { state: 'busy' } | { state: 'ready'; data: T } | { state: 'failed' }
const files = new Map<string, Loaded<unknown>>()
const subs = new Set<() => void>()
const BUSY: Loaded<never> = { state: 'busy' }
function load(url: string) {
  files.set(url, BUSY)
  const done = (x: Loaded<unknown>) => { files.set(url, x); subs.forEach((f) => f()) }
  json(url).then((data) => done({ state: 'ready', data }), () => done({ state: 'failed' }))
}
export function retryFiles() { for (const [url, x] of files) if (x.state === 'failed') files.delete(url); subs.forEach((f) => f()) }
function useFile<T>(url: string | undefined): Loaded<T> {
  const x = useSyncExternalStore((f) => (subs.add(f), () => subs.delete(f)), () => {
    if (!url) return undefined
    if (!files.has(url)) load(url)
    return files.get(url)
  })
  return (x ?? { state: 'failed' }) as Loaded<T>
}
const textUrl = (kind: 'terms' | 'articles', cat: string, lang: Lang) => TEXTS[`../../generated/${kind}-${cat}.${lang}.json`]

const NO_TEXT: TermText = {}
/** Undefined while loading, null when the file cannot be read. */
export function useTermText(term: Term, lang: Lang): TermText | null | undefined {
  const file = useFile<Record<string, TermText>>(term.own ? undefined : textUrl('terms', term.cat, lang))
  if (term.own) return term.own[lang] ?? term.own.ru
  return file.state === 'ready' ? file.data[term.id] ?? NO_TEXT : file.state === 'busy' ? undefined : null
}
export function useArticleBody(cat: string, id: string, lang: Lang): string | null | undefined {
  const file = useFile<Record<string, string>>(textUrl('articles', cat, lang))
  return file.state === 'ready' ? file.data[id] ?? null : file.state === 'busy' ? undefined : null
}
export function useDiagram(id: string): Diagram | null | undefined {
  const file = useFile<Record<string, Diagram>>(diagramsUrl)
  return file.state === 'ready' ? file.data[id] ?? null : file.state === 'busy' ? undefined : null
}
