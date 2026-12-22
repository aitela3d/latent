import { useSyncExternalStore } from 'react'
import { title, type Category, type Content, type Term } from '../content'
import type { Lang } from '../prefs'
import { maskedGist } from './mask'
import { pool, question, shuffled, type Question, type QuizKind, type Random } from './quiz'

/** ExamBuilder.swift and ExamSession.swift of the Mac app. Exams never change the schedule of reviews. */
export type Difficulty = 'normal' | 'hard'
/** "comfyui" or "comfyui/sampling": stored in the results, never change the form. */
export type ScopeId = string
export type ExamQuestion = { t: 'choice'; q: Question } | { t: 'truth'; term: string; name: string; mono: boolean; statement: string; isTrue: boolean }

export const PASS = 0.8
export const EXCELLENT = 0.95
const MIN_TERMS = 5
const MIN_SECTION = 15
const MS_PER_QUESTION = 40_000
const ROTATION: readonly (QuizKind | null)[] = ['termToGist', 'gistToTerm', null, 'expansion']

const terms = (content: Content, scope: ScopeId) => {
  const [cat, sub] = scope.split('/')
  return [...content.terms.values()].filter((x) => !x.retired && x.cat === cat && (!sub || x.sub === sub))
}
const target = (scope: ScopeId) => (scope.includes('/') ? 10 : 20)
const eligible = (content: Content, scope: ScopeId, difficulty: Difficulty) => terms(content, scope).filter((x) => x.level <= (difficulty === 'hard' ? 3 : 2))
/** How many questions there will be, 0 when there are too few terms. */
export const examSize = (content: Content, scope: ScopeId, difficulty: Difficulty) => { const n = eligible(content, scope, difficulty).length; return n < MIN_TERMS ? 0 : Math.min(n, target(scope)) }
/** The topic itself, then its large sections. */
export const examScopes = (content: Content, cat: Category): ScopeId[] => [cat.id, ...[...cat.subcategories].sort((a, b) => a.order - b.order).map((s) => `${cat.id}/${s.id}`).filter((id) => terms(content, id).length >= MIN_SECTION)]

const truth = (term: Term, content: Content, lang: Lang, rnd: Random): ExamQuestion => {
  const shown = rnd() < 0.5 ? term : pool(term, content, rnd)[0] ?? term
  return { t: 'truth', term: term.id, name: title(term), mono: !!term.mono, statement: maskedGist(shown, content, lang), isTrue: shown === term }
}
export function buildExam(scope: ScopeId, difficulty: Difficulty, content: Content, lang: Lang, rnd: Random = Math.random): ExamQuestion[] {
  return shuffled(eligible(content, scope, difficulty), rnd).slice(0, target(scope)).map((term, i) => {
    let kind = ROTATION[i % ROTATION.length]!
    if (kind === 'expansion' && !term.exp) kind = 'termToGist'
    const q = kind && question(term, kind, content, lang, rnd)
    return q ? { t: 'choice', q } : truth(term, content, lang, rnd)
  })
}
/** Option 0 is "true", 1 is "false". */
export const correctOf = (q: ExamQuestion) => (q.t === 'choice' ? q.q.correct : q.isTrue ? 0 : 1)
export const termOf = (q: ExamQuestion) => (q.t === 'choice' ? q.q.term : q.term)

export class Exam {
  answers: (number | null)[]
  index = 0
  over = false
  readonly endsAt: number | null
  constructor(readonly scope: ScopeId, readonly difficulty: Difficulty, readonly questions: ExamQuestion[], readonly timed: boolean, private save: (e: Exam) => void, private changed: () => void = () => {}, now = Date.now()) {
    this.answers = questions.map(() => null)
    this.endsAt = timed ? now + questions.length * MS_PER_QUESTION : null
  }
  get score() { return this.questions.filter((q, i) => correctOf(q) === this.answers[i]).length }
  get part() { return this.questions.length ? this.score / this.questions.length : 0 }
  get wrong() { return this.questions.flatMap((q, i) => (correctOf(q) === this.answers[i] ? [] : [{ q, answer: this.answers[i] ?? null }])) }
  answer(option: number) {
    if (this.over) return
    this.answers[this.index] = option
    if (this.index + 1 < this.questions.length) { this.index++; this.changed() } else this.finish()
  }
  /** The time ran out or the user stopped: what is not answered counts as wrong. */
  finish() {
    if (this.over) return
    this.over = true
    this.save(this)
    this.changed()
  }
}

/** The running exam waits while the user looks at another screen. */
let exam: Exam | null = null
let rev = 0
const subs = new Set<() => void>()
const emit = () => { rev++; subs.forEach((f) => f()) }
export function startExam(scope: ScopeId, difficulty: Difficulty, timed: boolean, content: Content, lang: Lang, save: (e: Exam) => void) {
  exam = new Exam(scope, difficulty, buildExam(scope, difficulty, content, lang), timed, save, emit)
  emit()
}
export const closeExam = () => { exam = null; emit() }
export function useExam(): Exam | null { useSyncExternalStore((f) => (subs.add(f), () => subs.delete(f)), () => rev); return exam }
