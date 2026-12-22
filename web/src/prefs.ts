import { useSyncExternalStore } from 'react'

export type Lang = 'ru' | 'en'
export type Theme = 'system' | 'light' | 'dark'
export const ACCENTS = ['burgundy', 'turquoise', 'navy', 'paleYellow', 'powderPink', 'sage', 'emerald'] as const
export type Accent = (typeof ACCENTS)[number]
export type FontSize = 'small' | 'medium' | 'large'

/** Look and habits belong to a device and are not synced. */
export interface Prefs { lang: Lang; theme: Theme; accent: Accent; motion: boolean; font: FontSize; recent: string[]; installHidden: boolean }
export const DEFAULT_PREFS: Prefs = { lang: 'ru', theme: 'system', accent: 'burgundy', motion: true, font: 'medium', recent: [], installHidden: false }
/** The page shares its address with other apps of the same owner, so every name of ours starts with "latent". */
const KEY = 'latent.prefs'
const RECENT = 40

export function cleanPrefs(x: unknown): Prefs {
  const p = { ...DEFAULT_PREFS }
  if (!x || typeof x !== 'object') return p
  const o = x as Record<string, unknown>
  if (o.lang === 'en') p.lang = 'en'
  if (o.theme === 'light' || o.theme === 'dark') p.theme = o.theme
  if (ACCENTS.includes(o.accent as Accent)) p.accent = o.accent as Accent
  if (o.font === 'small' || o.font === 'large') p.font = o.font
  if (o.motion === false) p.motion = false
  if (o.installHidden === true) p.installHidden = true
  if (Array.isArray(o.recent)) p.recent = o.recent.filter((id) => typeof id === 'string').slice(0, RECENT)
  return p
}
const read = (): unknown => { try { return JSON.parse(localStorage.getItem(KEY) ?? 'null') } catch { return null } }

let prefs = cleanPrefs(read())
const subs = new Set<() => void>()
export const getPrefs = (): Prefs => prefs
export function setPrefs(patch: Partial<Prefs>): void {
  prefs = cleanPrefs({ ...prefs, ...patch })
  try { localStorage.setItem(KEY, JSON.stringify(prefs)) } catch { /* a private window: keep for this visit */ }
  applyLook()
  subs.forEach((f) => f())
}
export const usePrefs = (): Prefs => useSyncExternalStore((f) => (subs.add(f), () => subs.delete(f)), getPrefs, getPrefs)
export function noteViewed(term: string) { if (prefs.recent[0] !== term) setPrefs({ recent: [term, ...prefs.recent.filter((x) => x !== term)] }) }

const darkNow = () => prefs.theme === 'dark' || (prefs.theme === 'system' && matchMedia('(prefers-color-scheme: dark)').matches)
export function applyLook(): void {
  if (typeof document === 'undefined') return
  const d = document.documentElement
  const dark = darkNow()
  d.dataset.theme = dark ? 'dark' : 'light'
  d.dataset.accent = prefs.accent
  d.dataset.motion = prefs.motion ? 'on' : 'off'
  d.lang = prefs.lang
  // The bar above the app follows the chosen theme.
  const color = getComputedStyle(d).getPropertyValue('--bg').trim()
  document.querySelector<HTMLMetaElement>('meta[name="theme-color"]')?.setAttribute('content', color || (dark ? '#0E0E10' : '#F4F4F6'))
}
export function watchLook() { matchMedia('(prefers-color-scheme: dark)').addEventListener('change', applyLook) }
export const motionOn = () => prefs.motion && !matchMedia('(prefers-reduced-motion: reduce)').matches
