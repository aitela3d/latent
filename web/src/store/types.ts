import { isCardRow, type CardRow, type Grade, type State } from '../srs/fsrs'

export type StudyMode = 'intro' | 'classic' | 'quiz' | 'expansion' | 'match'
export interface ReviewRec {
  term: string
  at: number
  grade: Grade
  mode: StudyMode
  ms?: number
  days?: number
  before: State
  practice?: boolean
  /** The moment the card was scheduled at, when it differs from `at`. */
  sat?: number
  ret?: number
  /** The answer this card was built on. */
  prev?: string
  card?: CardRow
}
export interface CustomTermRec {
  category: string; level: number; names: string[]; expansion?: string; translation?: string
  gistRU: string; deeperRU: string; coreRU?: string; exampleRU: string
  gistEN?: string; deeperEN?: string; coreEN?: string; exampleEN?: string; createdAt: number
}
export type SettingValue = boolean | number | string | string[]

export interface Payloads {
  review: ReviewRec
  /** A card without a single answer (from an old import). */
  base: { term: string; at: number; card: CardRow }
  favorite: { term: string; on: boolean }
  paused: { term: string; on: boolean }
  note: { term: string; text: string }
  read: { article: string; at: number }
  opened: { article: string; at: number; percent?: number }
  diagram: { diagram: string; at: number }
  goal: { day: string }
  exam: { scope: string; at: number; score: number; total: number; wrong?: string[]; difficulty?: string }
  term: { term: string; custom?: CustomTermRec }
  setting: { key: string; value: SettingValue }
}
export type RecType = keyof Payloads
export const REC_TYPES: readonly RecType[] = ['review', 'base', 'favorite', 'paused', 'note', 'read', 'opened', 'diagram', 'goal', 'exam', 'term', 'setting']

/** The unit of storage and sync, the same as SyncRecord in the Mac app. `dev` is the device that wrote this version. */
export interface Rec<T extends RecType = RecType> { id: string; type: T; updatedAt: number; deleted: boolean; dev: string; payload: Payloads[T] }
export const SCHEMA = 1

const isNum = (x: unknown): x is number => typeof x === 'number' && Number.isFinite(x)
const isTime = (x: unknown): x is number => isNum(x) && Math.abs(x) < 8.64e15
const isStr = (x: unknown): x is string => typeof x === 'string'
const isObj = (x: unknown): x is Record<string, unknown> => !!x && typeof x === 'object' && !Array.isArray(x)
const isStrs = (x: unknown): x is string[] => Array.isArray(x) && x.every(isStr)
const maybe = (x: unknown, ok: (x: unknown) => boolean) => x === undefined || ok(x)
const isCustom = (c: unknown) => isObj(c) && isStr(c.category) && isNum(c.level) && isStrs(c.names) && c.names.length > 0 && isStr(c.gistRU) && isStr(c.deeperRU) && isStr(c.exampleRU) && isTime(c.createdAt)
  && ['expansion', 'translation', 'coreRU', 'gistEN', 'deeperEN', 'coreEN', 'exampleEN'].every((k) => maybe(c[k], isStr))

const PAYLOAD_OK: Record<RecType, (p: Record<string, unknown>, deleted: boolean) => boolean> = {
  review: (p) => isStr(p.term) && isTime(p.at) && [1, 2, 3, 4].includes(p.grade as number) && isStr(p.mode) && [0, 1, 2, 3].includes(p.before as number)
    && maybe(p.ms, isNum) && maybe(p.sat, isTime) && maybe(p.ret, isNum) && maybe(p.prev, isStr) && maybe(p.card, isCardRow) && maybe(p.practice, (x) => typeof x === 'boolean'),
  base: (p) => isStr(p.term) && isTime(p.at) && isCardRow(p.card),
  favorite: (p) => isStr(p.term) && typeof p.on === 'boolean',
  paused: (p) => isStr(p.term) && typeof p.on === 'boolean',
  note: (p) => isStr(p.term) && isStr(p.text),
  read: (p) => isStr(p.article) && isTime(p.at),
  opened: (p) => isStr(p.article) && isTime(p.at) && maybe(p.percent, isNum),
  diagram: (p) => isStr(p.diagram) && isTime(p.at),
  goal: (p) => isStr(p.day) && /^\d{4}-\d\d-\d\d$/.test(p.day),
  exam: (p) => isStr(p.scope) && isTime(p.at) && isNum(p.score) && isNum(p.total) && maybe(p.wrong, isStrs),
  term: (p, deleted) => isStr(p.term) && (deleted ? maybe(p.custom, isCustom) : isCustom(p.custom)),
  setting: (p) => isStr(p.key) && (typeof p.value === 'boolean' || isNum(p.value) || isStr(p.value) || isStrs(p.value)),
}

/** Everything that comes from the disk, a file or the network goes through here. */
export function isRec(x: unknown): x is Rec {
  return isObj(x) && isStr(x.id) && x.id.length > 0 && x.id.length < 200 && REC_TYPES.includes(x.type as RecType) && isTime(x.updatedAt)
    && typeof x.deleted === 'boolean' && isStr(x.dev) && isObj(x.payload) && PAYLOAD_OK[x.type as RecType](x.payload, x.deleted)
}

/** Files leave out what is obvious (they travel over mobile data): the device, "not deleted" and a time equal to `at`. */
export function toFile(r: Rec): object {
  const at = (r.payload as { at?: number }).at
  return { id: r.id, type: r.type, ...(r.updatedAt === at ? {} : { updatedAt: r.updatedAt }), ...(r.deleted ? { deleted: true } : {}), payload: r.payload }
}
export function fromFile(x: unknown, dev: string): Rec | null {
  if (!isObj(x) || !isObj(x.payload)) return null
  const r = { id: x.id, type: x.type, updatedAt: x.updatedAt ?? x.payload.at, deleted: x.deleted ?? false, dev: isStr(x.dev) && x.dev ? x.dev : dev, payload: x.payload }
  return isRec(r) ? r : null
}

const hasCard = (r: Rec) => (r.payload as { card?: unknown }).card !== undefined
/** Last writer wins. Equal times are settled the same way on every device. */
export function newer(a: Rec, b: Rec): Rec {
  if (a.updatedAt !== b.updatedAt) return a.updatedAt > b.updatedAt ? a : b
  if (hasCard(a) !== hasCard(b)) return hasCard(a) ? a : b
  return a.dev >= b.dev ? a : b
}

export const monthOf = (ms: number): string => {
  const d = new Date(ms)
  return Number.isNaN(d.getTime()) ? '1970-01' : `${String(d.getUTCFullYear()).padStart(4, '0')}-${String(d.getUTCMonth() + 1).padStart(2, '0')}`
}
