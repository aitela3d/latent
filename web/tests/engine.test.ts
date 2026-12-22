import { describe, expect, it } from 'vitest'
import coreJson from '../generated/core.json'
import { Content, trackTerms, type Core } from '../src/content'
import { SearchIndex } from '../src/content/search'
import { dayEnd, dayKey, dayStart, streakOf } from '../src/srs/day'
import { fold } from '../src/srs/fold'
import { newCard, packCard, review, unpackCard, type CardRow, type Grade } from '../src/srs/fsrs'
import { buildQueue, newCandidates } from '../src/srs/queue'
import { fromFile } from '../src/store/types'
import { hide, maskedGist } from '../src/study/mask'
import cards from './fixtures/cards.json'
import days from './fixtures/days.json'
import folds from './fixtures/folds.json'
import masks from './fixtures/masks.json'
import queues from './fixtures/queues.json'
import search from './fixtures/search.json'

const content = new Content(coreJson as unknown as Core)

/** The examples are computed by the Swift code of the Mac app: scripts/make_fixtures.sh. */
describe('the same as the Mac app', () => {
  it('cards: 240 terms, 14 answers each, number for number', () => {
    for (const c of cards) {
      let card = null as ReturnType<typeof newCard> | null
      for (const s of c.steps) {
        card = review(card ?? newCard(s.now), s.grade as Grade, s.now, c.retention)
        expect(packCard(card)).toEqual(s.card)
      }
    }
  })
  it('one term answered on two devices', () => {
    for (const f of folds) {
      const r = fold(f.records.map((x) => fromFile(x, '')!))
      expect({ card: r.card && packCard(r.card), last: r.last, at: r.introducedAt ?? undefined }).toEqual({ card: f.card, last: f.last, at: (f as { introducedAt?: number }).introducedAt })
    }
  })
  it('queues of a session', () => {
    for (const q of queues) {
      const states = new Map(Object.entries(q.cards).map(([id, c]) => [id, unpackCard(c as CardRow)]))
      const track = 'track' in q ? content.track(q.track) : undefined
      const queue = buildQueue({
        now: q.now, dayEnd: q.dayEnd, cards: states, suspended: new Set(q.suspended), newLeft: q.newRemaining, reviewsLeft: q.reviewRemaining,
        limit: 'limit' in q ? q.limit! : null, scope: 'scope' in q ? new Set(content.termsIn(q.scope!).map((t) => t.id)) : null,
        candidates: newCandidates(content, { focus: q.focus, introduced: states, priority: q.priority, track: track ? trackTerms(track) : [] }),
      })
      expect(queue.map((i) => (i.isNew ? '+' : '') + i.id)).toEqual(q.queue)
    }
  })
  it('names hidden in all gists, both languages', () => {
    const fnv = (s: string) => { let h = 2166136261; for (const b of new TextEncoder().encode(s)) h = Math.imul(h ^ b, 16777619) >>> 0; return h }
    const wrong = Object.entries(masks).filter(([id, [ru, en]]) => { const t = content.terms.get(id)!; return fnv(maskedGist(t, content, 'ru')) !== ru || fnv(maskedGist(t, content, 'en')) !== en })
    expect(wrong.map(([id]) => id)).toEqual([])
    expect(Object.keys(masks).length).toBe(content.terms.size)
  })
  it('study days through clock changes', () => {
    const zone = process.env.TZ
    try {
      for (const d of days) {
        process.env.TZ = d.zone
        expect({ ...d, start: dayStart(d.now), end: dayEnd(d.now), key: dayKey(d.now) }).toEqual(d)
      }
    } finally { process.env.TZ = zone }
  })
  it('search', () => {
    const index = new SearchIndex(content)
    for (const s of search) expect({ query: s.query, ...index.search(s.query) }).toEqual(s)
  })
})

describe('small rules', () => {
  it('mask: endings, short names, whole words', () => {
    expect(hide(['Эпоха'], 'За эпохи и эпохой')).toBe('За ••• и •••')
    expect(hide(['Go'], 'Go и go')).toBe('••• и go')
    expect(hide(['LoRA', 'LoRA weights'], 'LoRA weights, lora')).toBe('•••, •••')
  })
  it('streak: alive until the end of today', () => {
    expect(streakOf(['2026-12-20', '2026-12-21'], '2026-12-22')).toEqual({ current: 2, best: 2, today: false })
    expect(streakOf(['2026-12-01', '2026-12-02', '2026-12-03', '2026-12-22'], '2026-12-22')).toEqual({ current: 1, best: 3, today: true })
    expect(streakOf(['2026-12-20'], '2026-12-22')).toEqual({ current: 0, best: 1, today: false })
  })
})
