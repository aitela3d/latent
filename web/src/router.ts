import { useSyncExternalStore } from 'react'

export const SECTIONS = ['today', 'topics', 'topic', 'term', 'track', 'search', 'articles', 'article', 'diagrams', 'diagram', 'library', 'exams', 'exam', 'study', 'settings', 'more'] as const
export type Section = (typeof SECTIONS)[number]
export interface Route { section: Section; args: string[]; path: string }

export function parseHash(hash: string): Route {
  const [s = '', ...args] = hash.replace(/^#\/?/, '').split('/').map((x) => { try { return decodeURIComponent(x) } catch { return '' } })
  const section = SECTIONS.includes(s as Section) ? (s as Section) : 'today'
  return { section, args: args.filter(Boolean), path: [section, ...args.filter(Boolean)].join('/') }
}
export const href = (path: string) => `#/${path}`
export const go = (path: string, replace = false) => {
  if (replace) location.replace(href(path))
  else location.hash = href(path)
}

/** Pages walked through since the start and how far each was scrolled: going back returns to the same place. */
interface Visit { path: string; top: number }
let trail: Visit[] = []
let cameBack = false
export function follow(path: string): void {
  if (trail.at(-1)?.path === path) return
  cameBack = trail.at(-2)?.path === path
  if (cameBack) trail.pop()
  else trail = [...trail.slice(-60), { path, top: 0 }]
}
export const keepScroll = (path: string, top: number) => { const v = trail.at(-1); if (v?.path === path) v.top = top }
export const scrollOf = (): number => (cameBack ? trail.at(-1)!.top : 0)
/** Back inside the app, or to the parent page when the app was opened right here. */
export function back(parent: string) { if (trail.length > 1) history.back(); else go(parent, true) }

const sub = (f: () => void) => { window.addEventListener('hashchange', f); return () => window.removeEventListener('hashchange', f) }
const read = () => { const { path } = parseHash(location.hash); follow(path); return path }
export function useRoute(): Route { return parseHash(useSyncExternalStore(sub, read)) }
