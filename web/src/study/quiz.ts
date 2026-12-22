import { title, type Content, type Term } from '../content'
import { normalize } from '../content/search'
import type { Lang } from '../prefs'
import type { Grade, State } from '../srs/fsrs'
import { maskedGist } from './mask'

/** QuizBuilder.swift: modes, questions and grades of the Mac app. */
export type QuizKind = 'termToGist' | 'gistToTerm' | 'expansion'
export interface Question { term: string; kind: QuizKind; prompt: string; mono: boolean; options: { term: string; text: string }[]; correct: number }
export type Random = () => number
const OPTIONS = 4
const FAST_MS = 15_000

export const quizGrade = (correct: boolean, ms: number): Grade => (!correct ? 1 : ms < FAST_MS ? 3 : 2)
/** Cards in review: about 60 % flip cards, 30 % quizzes, 10 % expansions. New and learning cards are always flipped. */
export function pickMode(state: State, term: Term, classicOnly: boolean, rnd: Random): 'classic' | 'quiz' | 'expansion' {
  if (state !== 2 || classicOnly) return 'classic'
  const roll = rnd()
  return roll < 0.6 ? 'classic' : roll < 0.9 || !term.exp ? 'quiz' : 'expansion'
}
export function shuffled<T>(list: readonly T[], rnd: Random): T[] {
  const out = [...list]
  for (let i = out.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [out[i], out[j]] = [out[j]!, out[i]!] }
  return out
}
/** Look-alikes first, then the same section and level, the section, the topic, anything. */
export function pool(term: Term, content: Content, rnd: Random): Term[] {
  const others = [...content.terms.values()].filter((x) => x.id !== term.id && !x.retired)
  const near = (x: Term) => x.cat === term.cat && x.sub === term.sub
  const tiers = [(x: Term) => !!term.confused?.includes(x.id), (x: Term) => near(x) && x.level === term.level, near, (x: Term) => x.cat === term.cat, () => true]
  const out = new Set<Term>()
  for (const tier of tiers) for (const x of shuffled(others.filter((x) => !out.has(x) && tier(x)), rnd)) out.add(x)
  return [...out]
}
/** Null when there are not enough different answers: the card is then flipped. */
export function question(term: Term, kind: QuizKind, content: Content, lang: Lang, rnd: Random): Question | null {
  const answer = (x: Term) => (kind === 'termToGist' ? maskedGist(x, content, lang) : kind === 'gistToTerm' ? title(x) : x.exp)
  const right = answer(term)
  if (!right) return null
  const seen = new Set([normalize(right).trim()])
  const options = [{ term: term.id, text: right }]
  for (const x of pool(term, content, rnd)) {
    const text = answer(x)
    if (!text || seen.has(normalize(text).trim())) continue
    seen.add(normalize(text).trim())
    options.push({ term: x.id, text })
    if (options.length === OPTIONS) break
  }
  if (options.length < OPTIONS) return null
  const mixed = shuffled(options, rnd)
  return { term: term.id, kind, prompt: kind === 'termToGist' ? title(term) : kind === 'gistToTerm' ? maskedGist(term, content, lang) : term.names[0]!, mono: kind !== 'gistToTerm' && !!term.mono, options: mixed, correct: mixed.findIndex((x) => x.term === term.id) }
}
