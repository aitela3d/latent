import type { Rec } from '../store/types'
import { newCard, review, unpackCard, type Card } from './fsrs'

/**
 * Turns the answers to one term, given on any devices, into its card. The same records always give the same card,
 * so two devices cannot drift apart. The Mac app has the same rules in CardLog.swift.
 */
export const DEFAULT_RETENTION = 0.9
export interface Folded { card: Card | null; last: string | null; introducedAt: number | null }
type Event = Rec<'review'> | Rec<'base'>

export function fold(records: Iterable<Rec>): Folded {
  const events = graded(records)
  const known = new Set(events.map((e) => e.id))
  const out: Folded = { card: null, last: null, introducedAt: null }
  for (const e of events) {
    if (e.type === 'base') {
      // A card without answers (an old import) only matters when nothing else is known.
      out.card ??= unpackCard(e.payload.card)
    } else {
      const p = e.payload
      out.introducedAt ??= p.at
      const prev = p.prev ?? null
      // Built on the previous answer, or on one we cannot see: the saved card is exact.
      if (p.card && (prev === out.last || (prev !== null && !known.has(prev)))) out.card = unpackCard(p.card)
      else {
        // Another device answered in between: repeat this answer on top of that.
        const now = Math.max(p.sat ?? p.at, out.card?.last ?? 0)
        out.card = review(out.card ?? newCard(now), p.grade, now, Math.min(Math.max(p.ret ?? DEFAULT_RETENTION, 0.7), 0.99))
      }
    }
    out.last = e.id
  }
  return out
}

/**
 * Graded answers in the order they were given. Backups of the Mac app before 1.2 cut times to whole seconds:
 * such a copy is dropped when the exact record of the same answer is here too.
 */
export function graded(records: Iterable<Rec>): Event[] {
  const events: Event[] = []
  for (const r of records) if (!r.deleted && (r.type === 'base' || (r.type === 'review' && !(r as Rec<'review'>).payload.practice))) events.push(r as Event)
  const isCut = (e: Event) => e.type === 'review' && e.payload.at % 1000 === 0
  const second = (e: Event) => { const p = e.payload as Partial<Rec<'review'>['payload']>; return `${Math.trunc(p.at! / 1000)}|${p.grade ?? 0}|${p.mode ?? ''}` }
  const exact = new Map<string, number>()
  if (events.some(isCut)) for (const e of events) if (!isCut(e)) exact.set(second(e), (exact.get(second(e)) ?? 0) + 1)
  return events.sort((a, b) => a.payload.at - b.payload.at || (a.id < b.id ? -1 : 1)).filter((e) => {
    const copies = isCut(e) ? exact.get(second(e)) ?? 0 : 0
    if (copies > 0) exact.set(second(e), copies - 1)
    return copies === 0
  })
}
