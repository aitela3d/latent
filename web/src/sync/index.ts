import { useSyncExternalStore } from 'react'
import { store } from '../store'
import { PASSING, SyncEngine, needsUser } from './engine'

export const sync = new SyncEngine(store)
const QUIET = 60_000
const REREAD = 20_000
const WHILE_OPEN = 300_000
let idle: ReturnType<typeof setTimeout> | undefined
let retry: ReturnType<typeof setTimeout> | undefined
let lastPull = 0

async function full(force = false) {
  lastPull = Date.now()
  const mine = await locked(() => sync.sync({ force }))
  if (!mine && store.dirtyMonths().length) soon()
  planRetry()
}
/** After a trouble that passes by itself the next attempt comes without the user. */
function planRetry() {
  clearTimeout(retry)
  const { error } = sync.status
  if (sync.connected && error && PASSING.includes(error)) retry = setTimeout(() => void full(), Math.max(1000, sync.retryAt - Date.now() + 500))
}
function soon() {
  clearTimeout(idle)
  idle = setTimeout(() => void full(), QUIET)
}
/** Two open tabs must not send the same file at once. Returns false if another tab is busy with it. */
async function locked(job: () => Promise<unknown>): Promise<boolean> {
  if (!navigator.locks) { await job(); return true }
  return navigator.locks.request('latent-sync', { ifAvailable: true }, async (l) => { if (l) await job(); return !!l })
}

function leave() {
  clearTimeout(idle)
  if (store.dirtyMonths().length) void locked(() => sync.sync({ pushOnly: true })).then(planRetry)
}
function comeBack() { if (Date.now() - lastPull > REREAD) void full() }

export async function startSync() {
  await sync.init()
  store.onLocalChange = soon
  document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'hidden') leave(); else comeBack() })
  window.addEventListener('online', () => void full(true))
  // An app that simply stays open must also see what was done on the other device.
  setInterval(() => { if (document.visibilityState === 'visible' && !needsUser(sync.status.error)) void full() }, WHILE_OPEN)
  void full()
}
export const syncNow = () => full(true)
export const useSync = () => useSyncExternalStore(sync.subscribe, () => sync.status)
