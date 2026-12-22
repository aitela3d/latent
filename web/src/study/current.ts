import { useSyncExternalStore } from 'react'
import { getContent } from '../content/loader'
import { getPrefs } from '../prefs'
import { go } from '../router'
import { progress } from '../store'
import { Session, plan, type Scope } from './session'

/** The running session lives outside the screens: it waits while the user looks something up. */
let session: Session | null = null
const subs = new Set<() => void>()
let stop: (() => void) | undefined
let rev = 0
const emit = () => { rev++; subs.forEach((f) => f()) }
function put(s: Session | null) { stop?.(); session = s; stop = s?.subscribe(emit); emit() }

export function start(scope?: Scope): boolean {
  const content = getContent()
  const queue = plan(content, progress, scope)
  if (!queue.length) return false
  put(new Session(queue, content, progress, getPrefs().lang))
  go('study')
  return true
}
export const closeSession = () => put(null)
export function useSession(): Session | null { useSyncExternalStore((f) => (subs.add(f), () => subs.delete(f)), () => rev); return session }
