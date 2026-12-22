import { useSyncExternalStore } from 'react'
import { IdbBackend, MemoryBackend } from './backend'
import { Progress } from './progress'
import { Store } from './store'

/** Tests of single screens run without a browser database. */
export const store = new Store(typeof indexedDB === 'undefined' ? new MemoryBackend() : new IdbBackend())
export const progress = new Progress(store)
/** Redraws the component after any change of the data. */
export function useProgress(): Progress {
  useSyncExternalStore(store.subscribe, () => store.rev)
  return progress
}
export const useSaveError = () => useSyncExternalStore(store.subscribe, () => store.saveError)
