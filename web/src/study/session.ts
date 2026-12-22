import type { Content } from '../content'
import { trackTerms } from '../content'
import type { Lang } from '../prefs'
import { dayEnd } from '../srs/day'
import type { Grade } from '../srs/fsrs'
import { buildQueue, newCandidates, type QueueItem } from '../srs/queue'
import type { Progress } from '../store/progress'
import { maskedGist } from './mask'
import { pickMode, question, quizGrade, shuffled, type Question, type Random } from './quiz'

export interface Pair { term: string; name: string; mono: boolean; gist: string }
export type Step = { t: 'intro' | 'classic'; term: string } | { t: 'quiz'; q: Question } | { t: 'match'; pairs: Pair[] } | { t: 'summary' }
export interface Scope { terms?: readonly string[]; extraNew?: number; limited?: boolean }

/** Learning cards come back after this many others. */
const REASK_GAP = 3
const MATCH = 5
/** Longer pauses are not study time. */
const MAX_COUNTED = 120_000

export function plan(content: Content, p: Progress, { terms, extraNew = 0, limited = true }: Scope = {}, now = Date.now()): QueueItem[] {
  const s = p.shared
  const day = p.day()
  const track = content.track(s.trackId)
  return buildQueue({
    now, dayEnd: dayEnd(now), cards: p.cards, suspended: p.suspended,
    candidates: newCandidates(content, { focus: s.focusCategoryIds, introduced: p.cards, priority: s.priorityTermIds, track: terms ?? (track ? trackTerms(track) : []) }),
    newLeft: Math.max(s.newPerDay - day.fresh, 0) + extraNew, reviewsLeft: Math.max(s.maxReviewsPerDay - day.reviews, 0),
    limit: limited && s.sessionSize !== 'allDue' ? (s.sessionSize === 'forty' ? 40 : 20) : null, scope: terms ? new Set(terms) : null,
  })
}

/** One session, step by step like StudySession.swift. Every answer is saved at once: leaving early loses nothing. */
export class Session {
  step: Step = { t: 'summary' }
  flipped = false
  choice: number | null = null
  done = 0
  goalMet = false
  readonly stats = { answered: 0, correct: 0, fresh: 0, reviewed: 0, again: new Map<string, number>(), started: 0, ended: 0 }
  /** The moment the intervals on the buttons were computed: the answer is scheduled at the same one. */
  shownAt = 0
  /** Changes with every step, so the screen can tell two cards of one term apart. */
  count = 0
  rev = 0
  private later: { term: string; from: number }[] = []
  private reviewed: string[] = []
  private matched = false
  private subs = new Set<() => void>()

  constructor(private queue: QueueItem[], private content: Content, private p: Progress, readonly lang: Lang, private rnd: Random = Math.random, private now: () => number = Date.now) {
    this.stats.started = now()
    this.advance()
  }
  subscribe = (f: () => void) => { this.subs.add(f); return () => { this.subs.delete(f) } }
  private emit() { this.rev++; this.subs.forEach((f) => f()) }

  get left() { return this.queue.length + this.later.length + (this.over ? 0 : 1) }
  get over() { return this.step.t === 'summary' }
  get hardest(): string[] { return [...this.stats.again].sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1)).slice(0, 5).map(([id]) => id) }

  meet() {
    if (this.step.t !== 'intro') return
    this.later.push({ term: this.step.term, from: this.count + REASK_GAP })
    this.next(true)
  }
  flip() { if (this.step.t === 'classic' && !this.flipped) { this.flipped = true; this.emit() } }
  rate(grade: Grade) {
    if (this.step.t !== 'classic' || !this.flipped) return
    this.record(this.step.term, grade, 'classic')
    this.next(true)
  }
  /** The screen shows what was right, then calls `next`. */
  choose(i: number) {
    if (this.step.t !== 'quiz' || this.choice !== null) return
    const { q } = this.step
    this.choice = i
    this.record(q.term, quizGrade(i === q.correct, this.elapsed()), q.kind === 'expansion' ? 'expansion' : 'quiz')
    this.emit()
  }
  next(force = false) {
    if (!force && this.choice === null) return
    this.done++
    this.advance()
    this.emit()
  }
  /** Pairs are practice: the schedule stays as it is. */
  finishMatch(wrong: ReadonlySet<string> | null) {
    if (this.step.t !== 'match') return
    const { pairs } = this.step
    if (wrong) for (const x of pairs) this.p.practice(x.term, !wrong.has(x.term), this.elapsed() / pairs.length)
    this.end()
  }
  end() {
    if (!this.over || !this.stats.ended) { this.stats.ended = this.now(); this.step = { t: 'summary' } }
    this.emit()
  }

  private elapsed() { return Math.min(Math.max(this.now() - this.shownAt, 0), MAX_COUNTED) }
  private record(term: string, grade: Grade, mode: 'classic' | 'quiz' | 'expansion') {
    const { card, before, goalMet } = this.p.answer(term, grade, mode, this.elapsed(), this.shownAt)
    const s = this.stats
    s.answered++
    if (grade > 1) s.correct++; else s.again.set(term, (s.again.get(term) ?? 0) + 1)
    if (before === 0) s.fresh++
    if (before === 2) { s.reviewed++; this.reviewed.push(term) }
    if (goalMet) this.goalMet = true
    if (card.state === 1 || card.state === 3) this.later.push({ term, from: this.count + REASK_GAP })
  }
  private advance() {
    this.flipped = false
    this.choice = null
    this.count++
    this.shownAt = this.now()
    this.step = this.pick()
    if (this.over) this.stats.ended = this.now()
  }
  private pick(): Step {
    const known = (id: string) => this.content.terms.has(id)
    this.later = this.later.filter((x) => known(x.term))
    const i = this.later.findIndex((x) => x.from <= this.count)
    if (i >= 0) return { t: 'classic', term: this.later.splice(i, 1)[0]!.term }
    for (let x = this.queue.shift(); x; x = this.queue.shift()) {
      const term = this.content.terms.get(x.id)
      if (!term || term.retired) continue
      if (x.isNew) return { t: 'intro', term: x.id }
      const mode = pickMode(this.p.cards.get(x.id)?.state ?? 2, term, this.p.shared.classicOnly, this.rnd)
      const kind = mode === 'expansion' ? 'expansion' : this.rnd() < 0.5 ? 'termToGist' : 'gistToTerm'
      const q = mode === 'classic' ? null : question(term, kind, this.content, this.lang, this.rnd)
      return q ? { t: 'quiz', q } : { t: 'classic', term: x.id }
    }
    const last = this.later.shift()
    if (last) return { t: 'classic', term: last.term }
    const pairs = this.matched ? null : this.pairs()
    this.matched = true
    return pairs ? { t: 'match', pairs } : { t: 'summary' }
  }
  /** Five known terms: from this session first, then any others. */
  private pairs(): Pair[] | null {
    const others = shuffled([...this.p.cards].filter(([, c]) => c.state === 2).map(([id]) => id).sort(), this.rnd)
    const terms = [...new Set([...this.reviewed, ...others])].flatMap((id) => this.content.terms.get(id) ?? []).slice(0, MATCH)
    return terms.length < MATCH ? null : terms.map((x) => ({ term: x.id, name: x.names[0]!, mono: !!x.mono, gist: maskedGist(x, this.content, this.lang) }))
  }
}
