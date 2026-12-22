import type { Card } from './fsrs'

/** The rules of QueueBuilder.swift: due reviews first (most overdue first, up to the daily limit), one new term after every 3. */
export const REVIEWS_PER_NEW = 3
/** Learning cards this close to due are shown now. */
export const LEARN_AHEAD = 20 * 60_000

export interface QueueItem { id: string; isNew: boolean }
export interface QueueInput {
  now: number
  dayEnd: number
  cards: ReadonlyMap<string, Card>
  suspended?: ReadonlySet<string>
  /** In the order they should be introduced. */
  candidates: readonly string[]
  newLeft: number
  reviewsLeft: number
  /** Null: everything due. */
  limit: number | null
  /** Only these terms. */
  scope?: ReadonlySet<string> | null
}

export function isDue(c: Card, now: number, dayEnd: number): boolean {
  return c.state === 2 ? c.due < dayEnd : c.state !== 0 && c.due <= now + LEARN_AHEAD
}

export function buildQueue(q: QueueInput): QueueItem[] {
  const allowed = (id: string) => !q.suspended?.has(id) && (!q.scope || q.scope.has(id))
  let left = Math.max(q.reviewsLeft, 0)
  const due = [...q.cards].filter(([id, c]) => allowed(id) && isDue(c, q.now, q.dayEnd))
    .sort(([ai, a], [bi, b]) => a.due - b.due || (ai < bi ? -1 : 1))
    // The limit is for reviews only: a started card always gets its next step.
    .filter(([, c]) => c.state !== 2 || --left >= 0)
    .map(([id]) => ({ id, isNew: false }))
  const fresh = q.candidates.filter((id) => !q.cards.has(id) && allowed(id)).slice(0, Math.max(q.newLeft, 0)).map((id) => ({ id, isNew: true }))
  const queue: QueueItem[] = []
  for (let r = 0, n = 0; r < due.length || n < fresh.length;) {
    for (let i = 0; i < REVIEWS_PER_NEW && r < due.length; i++) queue.push(due[r++]!)
    if (n < fresh.length) queue.push(fresh[n++]!)
  }
  return q.limit === null ? queue : queue.slice(0, q.limit)
}

export interface CandidateSource { categories: readonly { id: string }[]; terms: ReadonlyMap<string, unknown>; termsIn(category: string): readonly { id: string }[] }
/** Queued by hand, then the active track, then the focus topics in their order, then the rest. */
export function newCandidates(content: CandidateSource, o: { focus: readonly string[]; introduced: { has(id: string): boolean }; priority?: readonly string[]; track?: readonly string[] }): string[] {
  const first = new Set<string>()
  for (const id of [...(o.priority ?? []), ...(o.track ?? [])]) if (!o.introduced.has(id) && content.terms.has(id)) first.add(id)
  const rest = content.categories.map((c) => c.id).filter((id) => !o.focus.includes(id))
  const others = [...o.focus, ...rest].flatMap((c) => content.termsIn(c).map((t) => t.id)).filter((id) => !o.introduced.has(id) && !first.has(id))
  return [...first, ...others]
}
