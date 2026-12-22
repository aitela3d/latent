import { SCHEMA, fromFile, toFile, type CustomTermRec, type Rec, type ReviewRec, type SettingValue, type StudyMode } from '../store/types'
import { isCardRow, type CardRow, type Grade, type State } from '../srs/fsrs'

export interface ExportFile { app: 'latent'; v: number; exportedAt: string; records: object[] }
/** Everything the user has made. The sync key is never part of it. */
export const exportJson = (records: readonly Rec[], now = new Date()): string =>
  JSON.stringify({ app: 'latent', v: SCHEMA, exportedAt: now.toISOString(), records: records.map(toFile) } satisfies ExportFile)

export type ImportResult = { ok: true; records: Rec[] } | { ok: false; reason: 'format' | 'newer' }
/** Reads the web app's own file and the backup of the Mac app. */
export function parseImport(text: string): ImportResult {
  let x: Record<string, unknown>
  try { x = JSON.parse(text) as Record<string, unknown> } catch { return { ok: false, reason: 'format' } }
  if (!x || typeof x !== 'object') return { ok: false, reason: 'format' }
  if (x.app === 'latent' && typeof x.v === 'number' && Array.isArray(x.records)) {
    if (x.v > SCHEMA) return { ok: false, reason: 'newer' }
    return { ok: true, records: x.records.map((r) => fromFile(r, '')).filter((r) => r !== null) }
  }
  if (typeof x.schemaVersion === 'string' && typeof x.format === 'number' && Array.isArray(x.cards) && Array.isArray(x.reviews)) {
    if (x.format > 1) return { ok: false, reason: 'newer' }
    return { ok: true, records: fromMac(x as unknown as MacBackup) }
  }
  return { ok: false, reason: 'format' }
}

/** BackupFile.swift. */
interface MacBackup {
  exportedAt: string
  settings?: Record<string, SettingValue>
  cards: { termId: string; state: number; stability: number; difficulty: number; due: string; lastReview?: string; elapsedDays: number; scheduledDays: number; learningSteps: number; reps: number; lapses: number; introducedAt?: string; isSuspended?: boolean; isFavorite?: boolean; note?: string }[]
  reviews: { termId: string; date: string; rating: number; mode: string; elapsedMs: number; scheduledDays: number; stateBefore: number; isPractice: boolean }[]
  customTerms?: (Record<string, unknown> & { termId: string; categoryId: string; createdAt: string; updatedAt: string })[]
  articles?: { articleId: string; readPercent: number; completedAt?: string; lastOpened: string }[]
  diagrams?: { diagramId: string; completedAt: string }[]
  exams?: { scopeId: string; date: string; score: number; total: number; wrongTermIds: string[]; difficulty: string }[]
  days?: { day: string; goalMet: boolean }[]
}
const SHARED_KEYS = ['newPerDay', 'maxReviewsPerDay', 'desiredRetention', 'sessionSize', 'classicOnly', 'focusCategoryIds', 'priorityTermIds', 'trackId']

export function fromMac(b: MacBackup): Rec[] {
  const out: unknown[] = []
  const saved = Date.parse(b.exportedAt)
  const add = (id: string, type: string, payload: object, updatedAt = (payload as { at?: number }).at ?? saved) => out.push({ id, type, updatedAt, payload })
  const cards = new Map(b.cards.map((c) => [c.termId, c]))
  const row = (c: MacBackup['cards'][number]): CardRow => [Date.parse(c.due), c.stability, c.difficulty, c.elapsedDays, c.scheduledDays, c.learningSteps, c.reps, c.lapses, c.state, c.lastReview ? Date.parse(c.lastReview) : 0]
  const last = new Map<string, { id: string; payload: { card?: CardRow } }>()
  for (const r of [...b.reviews].sort((x, y) => Date.parse(x.date) - Date.parse(y.date))) {
    const at = Date.parse(r.date)
    const id = `r:${r.termId}:${at}`
    const prev = last.get(r.termId)?.id
    const payload: ReviewRec = { term: r.termId, at, grade: r.rating as Grade, mode: r.mode as StudyMode, ms: r.elapsedMs, days: r.scheduledDays, before: r.stateBefore as State, ...(r.isPractice ? { practice: true } : prev && prev !== id ? { prev } : {}) }
    if (!r.isPractice) last.set(r.termId, { id, payload })
    add(id, 'review', payload)
  }
  for (const [term, c] of cards) {
    if (c.state !== 0 && isCardRow(row(c))) {
      const end = last.get(term)
      // The saved card belongs to the last answer; without answers it stands by itself.
      if (end) end.payload.card = row(c)
      else add(`b:${term}`, 'base', { term, at: Date.parse(c.introducedAt ?? c.lastReview ?? b.exportedAt), card: row(c) })
    }
    if (c.isFavorite) add(`f:${term}`, 'favorite', { term, on: true })
    if (c.isSuspended) add(`s:${term}`, 'paused', { term, on: true })
    if (c.note) add(`n:${term}`, 'note', { term, text: c.note })
  }
  for (const a of b.articles ?? []) {
    add(`o:${a.articleId}`, 'opened', { article: a.articleId, at: Date.parse(a.lastOpened), percent: a.readPercent })
    if (a.completedAt) add(`a:${a.articleId}`, 'read', { article: a.articleId, at: Date.parse(a.completedAt) })
  }
  for (const d of b.diagrams ?? []) add(`d:${d.diagramId}`, 'diagram', { diagram: d.diagramId, at: Date.parse(d.completedAt) })
  for (const e of b.exams ?? []) add(`e:${e.scopeId}:${Date.parse(e.date)}`, 'exam', { scope: e.scopeId, at: Date.parse(e.date), score: e.score, total: e.total, wrong: e.wrongTermIds, difficulty: e.difficulty })
  for (const d of b.days ?? []) if (d.goalMet) add(`g:${d.day}`, 'goal', { day: d.day })
  for (const { termId, categoryId, createdAt, updatedAt, ...rest } of b.customTerms ?? []) {
    add(`t:${termId}`, 'term', { term: termId, custom: { ...rest, category: categoryId, createdAt: Date.parse(createdAt) } as unknown as CustomTermRec }, Date.parse(updatedAt))
  }
  for (const k of SHARED_KEYS) if (b.settings?.[k] !== undefined) add(`p:${k}`, 'setting', { key: k, value: b.settings[k] })
  return out.map((r) => fromFile(r, '')).filter((r) => r !== null)
}

/** Returns false when the user changed their mind. */
export async function saveFile(name: string, content: string, type: string): Promise<boolean> {
  const file = new File([content], name, { type })
  // An app on the iPhone Home Screen cannot download, but it can share to Files.
  if (matchMedia('(pointer: coarse)').matches && navigator.canShare?.({ files: [file] })) {
    try { await navigator.share({ files: [file] }); return true } catch (e) { if ((e as Error).name === 'AbortError') return false }
  }
  const url = URL.createObjectURL(file)
  const a = document.createElement('a')
  a.href = url
  a.download = name
  a.click()
  setTimeout(() => URL.revokeObjectURL(url), 10_000)
  return true
}
