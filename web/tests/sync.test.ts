import { describe, expect, it } from 'vitest'
import { packCard } from '../src/srs/fsrs'
import { MemoryBackend } from '../src/store/backend'
import { Progress } from '../src/store/progress'
import { Store } from '../src/store/store'
import { SyncEngine } from '../src/sync/engine'
import { FakeHub, KEY } from './hub'

let clock = Date.UTC(2026, 11, 20, 9)
const now = () => (clock += 10)
async function device(hub: FakeHub, back = new MemoryBackend()) {
  const store = new Store(back, now)
  const progress = new Progress(store, now)
  await store.init()
  const sync = new SyncEngine(store, hub.fetch, now, async () => {})
  await sync.init()
  return { store, sync, back, progress }
}
type Device = Awaited<ReturnType<typeof device>>
const ids = (d: Device) => d.store.everything().filter((r) => !r.deleted).map((r) => r.id).sort()
const inFiles = (hub: FakeHub) => [...hub.files.values()].flatMap((t) => (JSON.parse(t) as { records: { id: string }[] }).records.map((r) => r.id)).sort()
const same = (a: Device, b: Device) => {
  expect(ids(a)).toEqual(ids(b))
  const cards = (d: Device) => Object.fromEntries([...d.progress.cards].map(([k, c]) => [k, packCard(c)] as const).sort(([x], [y]) => (x < y ? -1 : 1)))
  expect(cards(a)).toEqual(cards(b))
  expect(a.progress.day()).toEqual(b.progress.day())
}
const DAY = 86_400_000

describe('sync', () => {
  it('answers of two devices add up, each writes only its own file', async () => {
    const hub = new FakeHub()
    const [a, b] = [await device(hub), await device(hub)]
    for (const t of ['lora', 'cfg', 'seed']) a.progress.answer(t, 3, 'classic', 2000)
    for (const t of ['api', 'vae']) b.progress.answer(t, 4, 'classic', 2000)
    a.progress.setNote('lora', 'Ёлка 🎄')
    expect(await a.sync.connect(KEY)).toBeNull()
    expect(await b.sync.connect(` ${KEY}\n`)).toBeNull()
    expect(a.back.backups).toEqual(['before-sync'])
    expect(await a.sync.sync()).toBe(true)
    expect(await b.sync.sync()).toBe(true)
    expect(await a.sync.sync()).toBe(true)
    same(a, b)
    expect(b.progress.cards.size).toBe(5)
    expect(b.progress.day().fresh).toBe(5)
    expect(b.progress.notes.get('lora')).toBe('Ёлка 🎄')
    expect([...hub.files.keys()].sort()).toEqual([`devices/${a.store.deviceId}/2026-12.json`, `devices/${b.store.deviceId}/2026-12.json`].sort())
  })
  it('one term answered on both devices without a connection: both end with the same card', async () => {
    const hub = new FakeHub()
    const [a, b] = [await device(hub), await device(hub)]
    await a.sync.connect(KEY); await b.sync.connect(KEY)
    a.progress.answer('lora', 4, 'classic', 2000)
    await a.sync.sync(); await b.sync.sync()
    clock += 9 * DAY
    b.progress.answer('lora', 1, 'classic', 2000)
    clock += 600_000
    b.progress.answer('lora', 3, 'classic', 2000)
    clock += DAY
    a.progress.answer('lora', 3, 'quiz', 2000)
    await a.sync.sync(); await b.sync.sync(); await a.sync.sync()
    same(a, b)
    expect(a.progress.cards.get('lora')).toMatchObject({ reps: 4, lapses: 1 })
    // The next answer builds on the common card.
    clock += 3 * DAY
    b.progress.answer('lora', 3, 'classic', 2000)
    await b.sync.sync(); await a.sync.sync()
    same(a, b)
    const c = await device(hub)
    await c.sync.connect(KEY); await c.sync.sync()
    same(a, c)
  })
  it('the later change of a note, a star or a setting wins on both devices', async () => {
    const hub = new FakeHub()
    const [a, b] = [await device(hub), await device(hub)]
    await a.sync.connect(KEY); await b.sync.connect(KEY)
    a.progress.setNote('lora', 'one'); a.progress.setFavorite('lora', true); a.progress.set('newPerDay', 15)
    await a.sync.sync(); await b.sync.sync()
    expect(b.progress.shared.newPerDay).toBe(15)
    a.progress.setNote('lora', 'two'); b.progress.setNote('lora', 'three')
    b.progress.setFavorite('lora', false); b.progress.set('newPerDay', 20); b.progress.set('trackId', 'self-checking-pipelines')
    await a.sync.sync(); await b.sync.sync(); await a.sync.sync()
    for (const d of [a, b]) {
      expect(d.progress.notes.get('lora')).toBe('three')
      expect(d.progress.favorites.has('lora')).toBe(false)
      expect(d.progress.shared).toMatchObject({ newPerDay: 20, trackId: 'self-checking-pipelines' })
    }
  })
  it('nothing new: one conditional request and no writes', async () => {
    const hub = new FakeHub()
    const a = await device(hub)
    await a.sync.connect(KEY)
    a.progress.answer('lora', 3, 'classic', 1)
    await a.sync.sync(); await a.sync.sync()
    hub.log = []
    await a.sync.sync()
    expect(hub.log).toEqual(['GET /repos/me/latent-data/git/trees/main?recursive=1'])
  })
  it('409 from a simultaneous write is repeated', async () => {
    const hub = new FakeHub()
    const a = await device(hub)
    await a.sync.connect(KEY)
    a.progress.setFavorite('lora', true)
    hub.next = { status: 409, on: /^PUT/, times: 2 }
    expect(await a.sync.sync()).toBe(true)
    expect(hub.files.size).toBe(1)
  })
  it('own file changed behind our back (restored copy): read first, nothing lost', async () => {
    const hub = new FakeHub()
    const back = new MemoryBackend()
    const a = await device(hub, back)
    await a.sync.connect(KEY)
    a.progress.setFavorite('one', true)
    await a.sync.sync(); await a.store.flush()
    const old = { records: new Map(back.records), kv: structuredClone(back.kv) }
    a.progress.setFavorite('two', true)
    await a.sync.sync()
    const back2 = Object.assign(new MemoryBackend(), old, { token: KEY })
    const a2 = await device(hub, back2)
    a2.progress.setFavorite('three', true)
    expect(await a2.sync.sync({ pushOnly: true })).toBe(true)
    expect(inFiles(hub)).toEqual(['f:one', 'f:three', 'f:two'])
  })
  it('records rolled back on disk: everything is read again before a shorter file could replace the full one', async () => {
    const hub = new FakeHub()
    const back = new MemoryBackend()
    const a = await device(hub, back)
    await a.sync.connect(KEY)
    a.progress.setFavorite('one', true); await a.sync.sync(); await a.store.flush()
    const old = new Map(back.records)
    a.progress.setFavorite('two', true); a.progress.setFavorite('three', true)
    await a.sync.sync(); await a.store.flush()
    back.records = old
    const a2 = await device(hub, back)
    a2.progress.setFavorite('four', true)
    expect(await a2.sync.sync({ pushOnly: true })).toBe(true)
    expect(inFiles(hub)).toEqual(['f:four', 'f:one', 'f:three', 'f:two'])
  })
  it('a wrong or expired key: clear message, data and queue stay', async () => {
    const hub = new FakeHub()
    const a = await device(hub)
    expect(await a.sync.connect('nope')).toBe('token')
    expect(await a.sync.connect('wrong-key-000000000000000')).toBe('token')
    expect(a.sync.connected).toBe(false)
    expect(a.back.token).toBeNull()
    await a.sync.connect(KEY)
    a.progress.setFavorite('one', true)
    hub.key = 'other'
    expect(await a.sync.sync()).toBe(false)
    expect(a.sync.status).toMatchObject({ state: 'error', error: 'token' })
    expect(a.store.dirtyMonths().length).toBe(1)
    hub.key = KEY
    expect(await a.sync.sync({ force: true })).toBe(true)
    expect(a.sync.status.error).toBeNull()
  })
  it('refuses a public or missing repository and sends nothing', async () => {
    const hub = new FakeHub()
    const a = await device(hub)
    a.progress.setFavorite('one', true)
    hub.private = false
    expect(await a.sync.connect(KEY)).toBe('public')
    hub.private = true; hub.exists = false
    expect(await a.sync.connect(KEY)).toBe('no-repo')
    expect(await a.sync.sync({ force: true })).toBe(false)
    expect(hub.files.size).toBe(0)
  })
  it('a repository opened to everybody later is noticed within the hour and gets nothing more', async () => {
    const hub = new FakeHub()
    const a = await device(hub)
    await a.sync.connect(KEY)
    expect(await a.sync.sync()).toBe(true)
    hub.private = false
    clock += 3_700_000
    a.progress.answer('lora', 3, 'classic', 2000)
    const files = JSON.stringify([...hub.files])
    expect(await a.sync.sync()).toBe(false)
    expect(a.sync.status.error).toBe('public')
    expect(await a.sync.sync({ pushOnly: true, force: true })).toBe(false)
    expect(JSON.stringify([...hub.files])).toBe(files)
    hub.private = true
    expect(await a.sync.sync({ force: true })).toBe(true)
    expect(inFiles(hub).some((id) => id.startsWith('r:lora:'))).toBe(true)
  })

  it('limit, no rights, server trouble, no network: waits and does not hammer the server', async () => {
    const hub = new FakeHub()
    const a = await device(hub)
    await a.sync.connect(KEY)
    a.progress.setFavorite('one', true)
    const reset = Math.floor(clock / 1000) + 600
    const cases: [NonNullable<FakeHub['next']>, string][] = [
      [{ status: 403, headers: { 'x-ratelimit-remaining': '0', 'x-ratelimit-reset': String(reset) } }, 'limit'],
      [{ status: 429, headers: { 'retry-after': '30' } }, 'limit'],
      [{ status: 403, on: /^PUT/ }, 'access'],
      [{ status: 500 }, 'server'],
    ]
    for (const [next, code] of cases) {
      hub.next = next
      expect(await a.sync.sync({ force: true })).toBe(false)
      expect(a.sync.status.error).toBe(code)
      hub.log = []
      expect(await a.sync.sync()).toBe(false)
      expect(hub.log).toEqual([])
    }
    hub.offline = true
    await a.sync.sync({ force: true })
    expect(a.sync.status.error).toBe('offline')
    hub.offline = false
    expect(await a.sync.sync({ force: true })).toBe(true)
    expect(a.store.dirtyMonths()).toEqual([])
  })
  it('the queue survives a restart; an answer given while sending is not lost', async () => {
    const hub = new FakeHub()
    const back = new MemoryBackend()
    const a = await device(hub, back)
    await a.sync.connect(KEY)
    hub.offline = true
    a.progress.setFavorite('one', true)
    await a.sync.sync(); await a.store.flush()
    hub.offline = false
    const again = await device(hub, back)
    hub.beforePut = () => { hub.beforePut = null; again.progress.answer('lora', 3, 'classic', 1) }
    expect(await again.sync.sync()).toBe(true)
    expect(again.store.dirtyMonths().length).toBe(1)
    await again.sync.sync()
    expect(inFiles(hub).length).toBe(2)
  })
  it('broken, foreign and strange files are skipped, newer ones are reported', async () => {
    const hub = new FakeHub()
    hub.files.set('devices/x/2026-01.json', '{broken')
    hub.files.set('devices/w/2026-01.json', '[]')
    hub.files.set('devices/y/2026-01.json', JSON.stringify({ v: 1, records: [{ junk: 1 }, null, { id: 'r:a:1', type: 'review', payload: { term: 'a', at: 1, grade: 9, mode: 'classic', before: 0 } }, { id: 'n:a', type: 'note', updatedAt: 5, payload: { term: 'a', text: 'ok' } }] }))
    hub.files.set('README.md', 'hi')
    const a = await device(hub)
    await a.sync.connect(KEY)
    expect(await a.sync.sync()).toBe(true)
    expect(ids(a)).toEqual(['n:a'])
    hub.files.set('devices/z/2026-01.json', JSON.stringify({ v: 2, records: [] }))
    expect(await a.sync.sync()).toBe(false)
    expect(a.sync.status.error).toBe('newer')
  })
  it('the key is never written next to the data', async () => {
    const hub = new FakeHub()
    const a = await device(hub)
    await a.sync.connect(KEY)
    a.progress.setFavorite('one', true)
    await a.sync.sync(); await a.store.flush()
    expect(JSON.stringify([...a.back.records.values(), a.back.kv, [...hub.files]])).not.toContain(KEY)
  })
  it('repository cleared or made anew: own history is sent again', async () => {
    const hub = new FakeHub()
    const a = await device(hub)
    await a.sync.connect(KEY)
    a.progress.setFavorite('one', true); a.progress.setFavorite('two', true)
    await a.sync.sync()
    hub.files.clear()
    expect(await a.sync.sync()).toBe(true)
    expect(inFiles(hub)).toEqual(['f:one', 'f:two'])
  })
  it('turned off or wiped in the middle: the old run writes nothing more', async () => {
    const hub = new FakeHub()
    const b = await device(hub)
    await b.sync.connect(KEY); b.progress.answer('lora', 3, 'classic', 1); await b.sync.sync()
    const a = await device(hub)
    await a.sync.connect(KEY)
    const run = a.sync.sync()
    await a.sync.disconnect()
    await a.store.wipe()
    expect(await run).toBe(false)
    await a.store.flush()
    expect(a.sync.status).toEqual({ state: 'off', error: null, lastSync: null })
    expect(a.store.everything()).toEqual([])
    expect(a.progress.cards.size).toBe(0)
    expect(await a.sync.connect(KEY)).toBeNull()
    expect(await a.sync.sync()).toBe(true)
    expect(a.progress.cards.size).toBe(1)
  })
  it('repeated server trouble: pauses grow up to half an hour', async () => {
    const hub = new FakeHub()
    const a = await device(hub)
    await a.sync.connect(KEY)
    const waits: number[] = []
    for (let i = 0; i < 6; i++) { hub.next = { status: 500 }; await a.sync.sync({ force: true }); waits.push(Math.round((a.sync.retryAt - clock) / 60_000)) }
    expect(waits).toEqual([2, 4, 8, 16, 30, 30])
  })
})
