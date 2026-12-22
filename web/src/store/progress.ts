import { dayEnd, dayKey, streakOf, type Streak } from '../srs/day'
import { DEFAULT_RETENTION, fold, graded, type Folded } from '../srs/fold'
import { LEECH_LAPSES, newCard, packCard, review, type Card, type Grade } from '../srs/fsrs'
import { isDue } from '../srs/queue'
import type { Store } from './store'
import type { CustomTermRec, Payloads, Rec, SettingValue, StudyMode } from './types'

export type TermStatus = 'new' | 'learning' | 'known' | 'mastered'
export const GOAL_ANSWERS = 10
const MATURE_DAYS = 21

export interface DayStats { answers: number; fresh: number; reviews: number; correct: number; ms: number }
const NO_DAY: DayStats = { answers: 0, fresh: 0, reviews: 0, correct: 0, ms: 0 }

/** Learning settings shared by all devices (the look belongs to each device). Defaults are those of the Mac app. */
export interface Shared {
  newPerDay: number
  maxReviewsPerDay: number
  desiredRetention: number
  sessionSize: 'twenty' | 'forty' | 'allDue'
  classicOnly: boolean
  focusCategoryIds: string[]
  priorityTermIds: string[]
  /** Empty: no track. */
  trackId: string
}
export const SHARED: Shared = { newPerDay: 10, maxReviewsPerDay: 200, desiredRetention: DEFAULT_RETENTION, sessionSize: 'twenty', classicOnly: false, focusCategoryIds: ['comfyui', 'agents', 'weights'], priorityTermIds: [], trackId: '' }
const int = (x: SettingValue, lo: number, hi: number) => (typeof x === 'number' ? Math.min(Math.max(Math.round(x), lo), hi) : null)
const strs = (x: SettingValue) => (Array.isArray(x) ? x : null)
const CLEAN: { [K in keyof Shared]: (x: SettingValue) => Shared[K] | null } = {
  newPerDay: (x) => int(x, 1, 100), maxReviewsPerDay: (x) => int(x, 10, 9999),
  desiredRetention: (x) => (typeof x === 'number' ? Math.min(Math.max(x, 0.85), 0.95) : null),
  sessionSize: (x) => (x === 'twenty' || x === 'forty' || x === 'allDue' ? x : null),
  classicOnly: (x) => (typeof x === 'boolean' ? x : null),
  focusCategoryIds: strs, priorityTermIds: strs, trackId: (x) => (typeof x === 'string' ? x : null),
}

const EMPTY: Folded = { card: null, last: null, introducedAt: null }

/** What the records mean: cards, days, settings. Counted from the records as they come in, nothing is stored twice. */
export class Progress {
  private byTerm = new Map<string, Map<string, Rec>>()
  private dirty = new Set<string>()
  private folded = new Map<string, Folded>()
  private counted = new Map<string, [day: string, s: DayStats][]>()
  private days = new Map<string, DayStats>()
  private flags = { favorite: new Set<string>(), paused: new Set<string>() }
  private cardsCache: ReadonlyMap<string, Card> = new Map()
  readonly notes = new Map<string, string>()
  readonly read = new Map<string, number>()
  readonly opened = new Map<string, Payloads['opened']>()
  readonly diagrams = new Set<string>()
  readonly goals = new Set<string>()
  readonly exams = new Map<string, Payloads['exam']>()
  own: ReadonlyMap<string, CustomTermRec> = new Map()
  shared: Shared = SHARED

  constructor(private store: Store, private now: () => number = Date.now) {
    store.onHold = (r) => this.take(r)
    store.onReset = () => this.reset()
  }

  private reset() {
    for (const m of [this.byTerm, this.folded, this.counted, this.days, this.notes, this.read, this.opened, this.exams]) m.clear()
    for (const s of [this.dirty, this.flags.favorite, this.flags.paused, this.diagrams, this.goals]) s.clear()
    this.cardsCache = new Map()
    this.own = new Map()
    this.shared = SHARED
  }

  private take(rec: Rec) {
    const on = !rec.deleted
    const r = rec as { [T in keyof Payloads]: Rec<T> }[keyof Payloads]
    switch (r.type) {
      case 'review': case 'base': {
        const { term } = r.payload
        let list = this.byTerm.get(term)
        if (!list) this.byTerm.set(term, (list = new Map()))
        list.set(r.id, r)
        this.dirty.add(term)
        break
      }
      case 'favorite': case 'paused': this.flags[r.type][on && r.payload.on ? 'add' : 'delete'](r.payload.term); break
      case 'note': if (on && r.payload.text) this.notes.set(r.payload.term, r.payload.text); else this.notes.delete(r.payload.term); break
      case 'read': this.read.set(r.payload.article, r.payload.at); break
      case 'opened': this.opened.set(r.payload.article, r.payload); break
      case 'diagram': this.diagrams.add(r.payload.diagram); break
      case 'goal': this.goals.add(r.payload.day); break
      case 'exam': this.exams.set(r.id, r.payload); break
      case 'term': {
        const own = new Map(this.own)
        if (on && r.payload.custom) own.set(r.payload.term, r.payload.custom); else own.delete(r.payload.term)
        this.own = own
        break
      }
      case 'setting': {
        const key = r.payload.key as keyof Shared
        const value = CLEAN[key]?.(r.payload.value) ?? null
        if (value !== null) this.shared = { ...this.shared, [key]: value }
      }
    }
  }

  /** Brings cards and day counters up to date with the answers that came in. */
  private settle() {
    if (!this.dirty.size) return
    const cards = new Map(this.cardsCache)
    for (const term of this.dirty) {
      const recs = this.byTerm.get(term)!.values()
      const list = [...recs]
      const f = fold(list)
      this.folded.set(term, f)
      if (f.card && f.card.state !== 0) cards.set(term, f.card); else cards.delete(term)
      for (const [day, s] of this.counted.get(term) ?? []) this.count(day, s, -1)
      const mine: [string, DayStats][] = []
      for (const e of graded(list)) if (e.type === 'review') {
        const p = e.payload
        const s: DayStats = { answers: 1, fresh: p.before === 0 ? 1 : 0, reviews: p.before === 2 ? 1 : 0, correct: p.grade > 1 ? 1 : 0, ms: p.ms ?? 0 }
        const day = dayKey(p.at)
        mine.push([day, s])
        this.count(day, s, 1)
      }
      this.counted.set(term, mine)
    }
    this.dirty.clear()
    this.cardsCache = cards
  }
  private count(day: string, s: DayStats, sign: 1 | -1) {
    const d = { ...(this.days.get(day) ?? NO_DAY) }
    for (const k of ['answers', 'fresh', 'reviews', 'correct', 'ms'] as const) d[k] += sign * s[k]
    this.days.set(day, d)
  }

  /* ---- Reading ---- */

  /** Started cards. */
  get cards(): ReadonlyMap<string, Card> { this.settle(); return this.cardsCache }
  get suspended(): ReadonlySet<string> { return this.flags.paused }
  get favorites(): ReadonlySet<string> { return this.flags.favorite }
  state(term: string): Folded { this.settle(); return this.folded.get(term) ?? EMPTY }
  day(key = dayKey(this.now())): DayStats { this.settle(); return this.days.get(key) ?? NO_DAY }
  status(term: string): TermStatus {
    const c = this.cards.get(term)
    return !c ? 'new' : c.state !== 2 ? 'learning' : c.stability >= MATURE_DAYS ? 'mastered' : 'known'
  }
  isHard(term: string) { return (this.cards.get(term)?.lapses ?? 0) >= LEECH_LAPSES }
  goalDays(): string[] {
    this.settle()
    const out = new Set(this.goals)
    for (const [day, s] of this.days) if (s.answers >= GOAL_ANSWERS) out.add(day)
    return [...out]
  }
  streak(): Streak { return streakOf(this.goalDays(), dayKey(this.now())) }
  dueToday(): number {
    const now = this.now()
    const end = dayEnd(now)
    let n = 0
    for (const [id, c] of this.cards) if (!this.suspended.has(id) && isDue(c, now, end)) n++
    return n
  }

  /* ---- Writing ---- */

  /** `shownAt` is when the intervals on the buttons were computed: the card gets exactly the promised one. */
  answer(term: string, grade: Grade, mode: StudyMode, ms: number, shownAt = this.now()): { card: Card; before: Card['state']; goalMet: boolean } {
    const { card, last } = this.state(term)
    const before = card?.state ?? 0
    // Later than the answer it builds on, even if another device's clock runs ahead.
    const at = Math.max(this.now(), last && last.startsWith('r:') ? Number(last.slice(last.lastIndexOf(':') + 1)) + 1 : 0)
    const when = Math.max(at - shownAt <= 15 * 60_000 ? shownAt : at, card?.last ?? 0)
    const retention = this.shared.desiredRetention
    const next = review(card ?? newCard(when), grade, when, retention)
    this.store.put('review', {
      term, at, grade, mode, ms: Math.round(ms), days: next.scheduled, before, ...(when === at ? {} : { sat: when }), ret: retention, ...(last ? { prev: last } : {}), card: packCard(next),
    }, `r:${term}:${at}`, at)
    return { card: next, before, goalMet: this.checkGoal() }
  }
  /** Warm-ups: kept in the history, the schedule stays. */
  practice(term: string, correct: boolean, ms: number) {
    let at = this.now()
    while (this.store.get(`r:${term}:${at}`)) at++
    const c = this.cards.get(term)
    this.store.put('review', { term, at, grade: correct ? 3 : 1, mode: 'match', ms: Math.round(ms), days: c?.scheduled ?? 0, before: c?.state ?? 0, practice: true }, `r:${term}:${at}`, at)
  }
  /** A day counts after ten answers, or when everything due is done (with at least one review). */
  private checkGoal(): boolean {
    const key = dayKey(this.now())
    if (this.goals.has(key)) return false
    const d = this.day(key)
    if (d.answers < GOAL_ANSWERS && !(d.reviews > 0 && this.dueToday() === 0)) return false
    this.store.put('goal', { day: key }, `g:${key}`)
    return true
  }
  setFavorite(term: string, on: boolean) { this.store.put('favorite', { term, on }, `f:${term}`) }
  setNote(term: string, text: string) { if (text !== (this.notes.get(term) ?? '')) this.store.put('note', { term, text }, `n:${term}`) }
  set<K extends keyof Shared>(key: K, value: Shared[K]) {
    if (JSON.stringify(this.shared[key]) !== JSON.stringify(value)) this.store.put('setting', { key, value: value as SettingValue }, `p:${key}`)
  }
  /** Puts terms at the head of the queue of new ones. Returns how many were added. */
  queue(ids: readonly string[]): number {
    const cards = this.cards
    const list = this.shared.priorityTermIds.filter((id) => !cards.has(id))
    const add = ids.filter((id) => !list.includes(id) && !cards.has(id))
    if (add.length) this.set('priorityTermIds', [...list, ...add])
    return add.length
  }
  openArticle(article: string, percent?: number) {
    const old = this.opened.get(article)
    const p = Math.max(percent ?? 0, old?.percent ?? 0)
    if (percent !== undefined && old && p <= (old.percent ?? 0) + 0.05) return
    this.store.put('opened', { article, at: this.now(), percent: Math.round(p * 100) / 100 }, `o:${article}`)
  }
  readArticle(article: string): boolean {
    if (this.read.has(article)) return false
    const at = this.now()
    this.store.put('read', { article, at }, `a:${article}`, at)
    return true
  }
  finishDiagram(diagram: string) {
    if (this.diagrams.has(diagram)) return
    const at = this.now()
    this.store.put('diagram', { diagram, at }, `d:${diagram}`, at)
  }
  saveExam(e: Omit<Payloads['exam'], 'at'>) {
    const at = this.now()
    this.store.put('exam', { ...e, at }, `e:${e.scope}:${at}`, at)
  }
}
