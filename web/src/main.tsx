import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { App } from './App'
import { loadCore } from './content/loader'
import { t, type Key } from './i18n'
import { applyLook, watchLook } from './prefs'
import { register } from './pwa'
import { store } from './store'
import { NewerDataError } from './store/store'
import { startSync } from './sync'
import './ui/styles.css'

applyLook()
watchLook()
const root = createRoot(document.getElementById('root')!)
const fail = (text: Key) => root.render(<div className="fatal"><div className="stack"><h1>{t('fatal.title')}</h1><p className="muted">{t(text)}</p><p><button type="button" className="btn primary" onClick={() => location.reload()}>{t('fatal.retry')}</button></p></div></div>)

async function start() {
  try {
    await Promise.all([store.init('latent'), loadCore()])
  } catch (e) {
    // A waiting new version may be exactly what is needed.
    if (import.meta.env.PROD) register()
    return fail(e instanceof NewerDataError ? 'fatal.newer' : 'fatal.text')
  }
  root.render(<StrictMode><App /></StrictMode>)
  void startSync()
  // Asks the browser not to throw the progress away when space runs low.
  void navigator.storage?.persist?.().catch(() => false)
  if (import.meta.env.PROD) register()
}
void start()
