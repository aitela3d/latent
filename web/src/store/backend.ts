import { isRec, type Rec } from './types'

export type KV = Record<string, unknown>
export interface Loaded { records: Rec[]; kv: KV; rejected: number }
/** The one interface between the app and the place where data is kept. */
export interface Backend {
  load(): Promise<Loaded>
  /** kv values of undefined delete the entry. Records and kv are written together. */
  save(records: Rec[], kv: KV): Promise<void>
  /** A copy of everything, made before anything risky. */
  backup(label: string): Promise<void>
  wipe(): Promise<void>
  getToken(): Promise<string | null>
  setToken(token: string | null): Promise<void>
}

/* ---------- Browser ---------- */

const done = (tx: IDBTransaction) => new Promise<void>((ok, no) => {
  tx.oncomplete = () => ok()
  tx.onerror = () => no(tx.error)
  tx.onabort = () => no(tx.error ?? new Error('aborted'))
})
const result = <T>(r: IDBRequest<T>) => new Promise<T>((ok, no) => { r.onsuccess = () => ok(r.result); r.onerror = () => no(r.error) })

export class IdbBackend implements Backend {
  private db: Promise<IDBDatabase> | null = null
  constructor(private name = 'latent') {}

  private open(): Promise<IDBDatabase> {
    this.db ??= new Promise<IDBDatabase>((ok, no) => {
      const r = indexedDB.open(this.name, 1)
      r.onupgradeneeded = () => {
        r.result.createObjectStore('records', { keyPath: 'id' })
        r.result.createObjectStore('kv')
        r.result.createObjectStore('backups')
        r.result.createObjectStore('secret')
      }
      r.onsuccess = () => {
        const db = r.result
        db.onclose = () => { this.db = null }
        db.onversionchange = () => { db.close(); this.db = null }
        ok(db)
      }
      r.onerror = () => no(r.error)
    }).catch((e) => { this.db = null; throw e })
    return this.db
  }

  /** iPhone sometimes drops the connection of a sleeping app: reopen once and repeat. */
  private async run<T>(job: (db: IDBDatabase) => Promise<T>): Promise<T> {
    try { return await job(await this.open()) } catch {
      this.db = null
      return job(await this.open())
    }
  }

  load() {
    return this.run(async (db) => {
      const tx = db.transaction(['records', 'kv'])
      const kvStore = tx.objectStore('kv')
      const [all, keys, values] = await Promise.all([result(tx.objectStore('records').getAll()), result(kvStore.getAllKeys()), result(kvStore.getAll())])
      const records = all.filter(isRec)
      return { records, kv: Object.fromEntries(keys.map((k, i) => [String(k), values[i]])), rejected: all.length - records.length }
    })
  }
  save(records: Rec[], kv: KV) {
    return this.run(async (db) => {
      const tx = db.transaction(['records', 'kv'], 'readwrite', { durability: 'strict' })
      const end = done(tx)
      const rs = tx.objectStore('records')
      for (const r of records) rs.put(r)
      const ks = tx.objectStore('kv')
      for (const [k, v] of Object.entries(kv)) if (v === undefined) ks.delete(k); else ks.put(v, k)
      await end
    })
  }
  backup(label: string) {
    return this.run(async (db) => {
      const tx = db.transaction(['records', 'backups'], 'readwrite')
      const end = done(tx)
      const all = tx.objectStore('records').getAll()
      const store = tx.objectStore('backups')
      all.onsuccess = () => { store.put(all.result, `${Date.now()}-${label}`) }
      // The last five copies are enough, a phone has little room.
      const keys = store.getAllKeys()
      keys.onsuccess = () => { for (const k of keys.result.slice(0, -4)) store.delete(k) }
      await end
    })
  }
  wipe() {
    return this.run(async (db) => {
      const tx = db.transaction(['records', 'kv', 'backups', 'secret'], 'readwrite')
      const end = done(tx)
      for (const s of ['records', 'kv', 'backups', 'secret']) tx.objectStore(s).clear()
      await end
    })
  }
  getToken() { return this.run(async (db) => ((await result(db.transaction('secret').objectStore('secret').get('token'))) as string | undefined) ?? null) }
  setToken(token: string | null) {
    return this.run(async (db) => {
      const tx = db.transaction('secret', 'readwrite')
      const end = done(tx)
      if (token) tx.objectStore('secret').put(token, 'token'); else tx.objectStore('secret').delete('token')
      await end
    })
  }
}

/* ---------- Tests ---------- */

export class MemoryBackend implements Backend {
  records = new Map<string, Rec>()
  kv: KV = {}
  token: string | null = null
  backups: string[] = []
  fail = false
  async load() { return { records: structuredClone([...this.records.values()]), kv: structuredClone(this.kv), rejected: 0 } }
  async save(records: Rec[], kv: KV) {
    if (this.fail) throw new Error('disk full')
    for (const r of records) this.records.set(r.id, structuredClone(r))
    for (const [k, v] of Object.entries(kv)) if (v === undefined) delete this.kv[k]; else this.kv[k] = structuredClone(v)
  }
  async backup(label: string) { this.backups.push(label) }
  async wipe() { this.records.clear(); this.kv = {}; this.token = null }
  async getToken() { return this.token }
  async setToken(t: string | null) { this.token = t }
}
