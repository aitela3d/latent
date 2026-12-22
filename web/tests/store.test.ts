import 'fake-indexeddb/auto'
import { describe, expect, it } from 'vitest'
import { exportJson, parseImport } from '../src/data/transfer'
import { dayKey } from '../src/srs/day'
import { packCard } from '../src/srs/fsrs'
import { IdbBackend, MemoryBackend, type Backend } from '../src/store/backend'
import { Progress } from '../src/store/progress'
import { NewerDataError, Store } from '../src/store/store'
import { fromFile, isRec, newer, toFile, type Rec } from '../src/store/types'

const open = async (back: Backend = new MemoryBackend(), now?: () => number) => {
  const store = new Store(back, now)
  const progress = new Progress(store, now)
  await store.init()
  return { store, progress }
}
const cardsOf = (p: Progress) => Object.fromEntries([...p.cards].map(([k, c]) => [k, packCard(c)]))

let n = 0
describe.each<[string, () => () => Backend]>([
  ['browser', () => { const name = `t${n++}`; return () => new IdbBackend(name) }],
  ['memory', () => { const b = new MemoryBackend(); return () => b }],
])('storage: %s', (_, kind) => {
  it('keeps everything after a restart', async () => {
    const make = kind()
    const a = await open(make())
    a.progress.answer('lora', 3, 'classic', 4000)
    a.progress.answer('lora', 3, 'classic', 4000)
    a.progress.setNote('lora', 'привет')
    expect(await a.store.flush()).toBe(true)
    const b = await open(make())
    expect(b.store.deviceId).toBe(a.store.deviceId)
    expect(cardsOf(b.progress)).toEqual(cardsOf(a.progress))
    expect(b.progress.cards.get('lora')).toMatchObject({ state: 2, reps: 2 })
    expect(b.progress.notes.get('lora')).toBe('привет')
    expect(b.store.dirtyMonths().length).toBe(1)
  })
  it('wipe clears the data and becomes a new device', async () => {
    const make = kind()
    const a = await open(make())
    const id = a.store.deviceId
    a.progress.setFavorite('lora', true)
    await a.store.wipe()
    expect(a.progress.favorites.size).toBe(0)
    const b = await open(make())
    expect(b.store.everything()).toEqual([])
    expect(b.store.deviceId).not.toBe(id)
  })
})

describe('store', () => {
  it('a failed write is kept and repeated', async () => {
    const back = new MemoryBackend()
    const { store, progress } = await open(back)
    await store.flush()
    back.fail = true
    progress.setFavorite('lora', true)
    expect(await store.flush()).toBe(false)
    expect(store.saveError).toBe(true)
    progress.setFavorite('lora', false)
    back.fail = false
    expect(await store.flush()).toBe(true)
    expect(store.saveError).toBe(false)
    expect((back.records.get('f:lora')!.payload as { on: boolean }).on).toBe(false)
  })
  it('does not touch data of a newer version', async () => {
    const back = new MemoryBackend()
    back.kv = { schema: 99 }
    await expect(new Store(back).init()).rejects.toBeInstanceOf(NewerDataError)
    expect(back.kv).toEqual({ schema: 99 })
  })
  it('a change is always newer than what it replaces, even with a slow clock', async () => {
    let now = 1000
    const { store, progress } = await open(new MemoryBackend(), () => now)
    progress.setNote('a', '1')
    now = 500
    progress.setNote('a', '2')
    expect(store.get('n:a')!.updatedAt).toBe(1001)
  })
  it('damaged entries are ignored', () => {
    const good = { id: 'r:a:1', type: 'review', updatedAt: 1, deleted: false, dev: 'd', payload: { term: 'a', at: 1, grade: 3, mode: 'classic', before: 0 } }
    expect(isRec(good)).toBe(true)
    const p = good.payload
    for (const bad of [null, 1, {}, { ...good, type: 'x' }, { ...good, payload: { at: 1 } }, { ...good, updatedAt: 'now' }, { ...good, payload: { ...p, grade: 5 } }, { ...good, payload: { ...p, card: [1, 2] } }, { ...good, payload: { ...p, at: 1e20 } }])
      expect(isRec(bad)).toBe(false)
  })
  it('files leave out the obvious and read back the same', () => {
    const r: Rec = { id: 'r:a:5', type: 'review', updatedAt: 5, deleted: false, dev: 'me', payload: { term: 'a', at: 5, grade: 3, mode: 'classic', before: 0 } }
    expect(Object.keys(toFile(r))).toEqual(['id', 'type', 'payload'])
    expect(fromFile(toFile(r), 'me')).toEqual(r)
    const gone: Rec = { ...r, id: 't:x', type: 'term', updatedAt: 9, deleted: true, payload: { term: 'x' } }
    expect(fromFile(toFile(gone), 'me')).toEqual(gone)
  })
  it('the winner does not depend on the order', () => {
    const a: Rec = { id: 'n:a', type: 'note', updatedAt: 5, deleted: false, dev: 'one', payload: { term: 'a', text: '1' } }
    const b: Rec = { ...a, dev: 'two' }
    expect(newer(a, b)).toBe(newer(b, a))
    expect(newer(a, { ...b, updatedAt: 6 }).updatedAt).toBe(6)
  })
})

describe('progress', () => {
  it('the button promises exactly the interval the card gets; a long pause counts from the real time', async () => {
    let now = Date.UTC(2026, 11, 20, 12)
    const { progress, store } = await open(new MemoryBackend(), () => now)
    const shown = now
    now += 40_000
    const { card } = progress.answer('lora', 4, 'classic', 1000, shown)
    expect(card.last).toBe(shown)
    now += 3_600_000
    expect(progress.answer('cfg', 4, 'classic', 1000, shown).card.last).toBe(now)
    expect(store.everything().filter((r) => 'sat' in r.payload).length).toBe(1)
  })
  it('the day counts after ten answers or when everything due is done', async () => {
    let now = Date.UTC(2026, 11, 20, 12)
    const { progress } = await open(new MemoryBackend(), () => (now += 1000))
    for (let i = 0; i < 9; i++) expect(progress.answer(`t${i}`, 4, 'classic', 1000).goalMet).toBe(false)
    expect(progress.answer('t9', 4, 'classic', 1000).goalMet).toBe(true)
    expect(progress.answer('t10', 4, 'classic', 1000).goalMet).toBe(false)
    expect(progress.day()).toMatchObject({ answers: 11, fresh: 11, reviews: 0 })
    const other = await open(new MemoryBackend(), () => (now += 1000))
    other.progress.answer('a', 4, 'classic', 1)
    now += 20 * 86_400_000
    expect(other.progress.answer('a', 3, 'classic', 1).goalMet).toBe(true)
  })
  it('own export: wipe and import give everything back, twice changes nothing', async () => {
    const { store, progress } = await open()
    for (const t of ['a', 'b', 'c']) { progress.answer(t, 3, 'classic', 10); progress.answer(t, 4, 'classic', 10) }
    progress.setNote('a', 'x'); progress.set('newPerDay', 7); progress.practice('a', true, 5)
    const before = cardsOf(progress)
    const file = exportJson(store.everything())
    expect(file).not.toContain(store.deviceId)
    await store.wipe()
    const r = parseImport(file)
    expect(r.ok && store.merge(r.records, { own: true })).toBe(9)
    expect(cardsOf(progress)).toEqual(before)
    expect(progress.shared.newPerDay).toBe(7)
    expect(r.ok && store.merge(r.records, { own: true })).toBe(0)
  })
  it('refuses files that are not ours or are newer', () => {
    expect(parseImport('{')).toEqual({ ok: false, reason: 'format' })
    expect(parseImport('null')).toEqual({ ok: false, reason: 'format' })
    expect(parseImport('{"app":"facet","v":1,"records":[]}')).toEqual({ ok: false, reason: 'format' })
    expect(parseImport('{"app":"latent","v":9,"records":[]}')).toEqual({ ok: false, reason: 'newer' })
  })
  it('reads a backup of the Mac app, and the exact history arriving later does not double it', async () => {
    const at = (s: string) => Date.parse(s)
    const mac = {
      format: 1, schemaVersion: '1.0.0', appVersion: '1.1.0', exportedAt: '2026-12-20T10:00:00Z', settings: { newPerDay: 15, trackId: 'self-checking-pipelines', theme: 'dark' },
      cards: [{ termId: 'lora', state: 2, stability: 8.2956, difficulty: 1, due: '2026-12-27T09:00:01Z', lastReview: '2026-12-19T09:00:01Z', elapsedDays: 0, scheduledDays: 8, learningSteps: 0, reps: 2, lapses: 0, isSuspended: false, isFavorite: true, note: 'моя' },
        { termId: 'cfg', state: 2, stability: 5, difficulty: 5, due: '2026-12-27T09:00:01Z', elapsedDays: 0, scheduledDays: 8, learningSteps: 0, reps: 2, lapses: 0 }],
      reviews: [{ termId: 'lora', date: '2026-12-19T09:00:01Z', rating: 3, mode: 'classic', elapsedMs: 5000, scheduledDays: 8, stateBefore: 1, isPractice: false }, { termId: 'lora', date: '2026-12-19T08:50:01Z', rating: 3, mode: 'classic', elapsedMs: 5000, scheduledDays: 0, stateBefore: 0, isPractice: false }],
      customTerms: [], articles: [{ articleId: 'ai-map', readPercent: 1, completedAt: '2026-12-19T09:30:00Z', lastOpened: '2026-12-19T09:30:00Z' }], diagrams: [], exams: [], days: [{ day: '2026-12-19', goalMet: true }], achievements: [], aiMessages: [],
    }
    const { store, progress } = await open()
    const r = parseImport(JSON.stringify(mac))
    expect(r.ok && store.merge(r.records, { own: true })).toBeGreaterThan(8)
    expect(progress.cards.get('lora')).toMatchObject({ stability: 8.2956, reps: 2, due: at('2026-12-27T09:00:01Z') })
    expect(progress.cards.get('cfg')).toMatchObject({ stability: 5 })
    expect(progress.day('2026-12-19')).toMatchObject({ answers: 2, fresh: 1 })
    expect(progress.shared).toMatchObject({ newPerDay: 15, trackId: 'self-checking-pipelines' })
    expect([progress.favorites.has('lora'), progress.notes.get('lora'), progress.read.has('ai-map'), progress.goalDays()]).toEqual([true, 'моя', true, ['2026-12-19']])
    const exact = (ms: number, before: 0 | 1) => ({ id: `r:lora:${ms}`, type: 'review' as const, updatedAt: ms, deleted: false, dev: 'mac', payload: { term: 'lora', at: ms, grade: 3 as const, mode: 'classic' as const, before } })
    store.merge([exact(at('2026-12-19T08:50:01Z') + 420, 0), exact(at('2026-12-19T09:00:01Z') + 77, 1)])
    expect(progress.day('2026-12-19')).toMatchObject({ answers: 2, fresh: 1 })
    expect(progress.cards.get('lora')!.reps).toBe(2)
    expect(dayKey(at('2026-12-19T09:00:01Z'))).toBe('2026-12-19')
  })
})
