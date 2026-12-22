import { useEffect, useRef, useState, type ReactNode } from 'react'
import { version } from '../../package.json'
import { useContent } from '../content/loader'
import { exportJson, parseImport, saveFile } from '../data/transfer'
import { useI18n } from '../i18n'
import { isInstalled } from '../platform'
import { ACCENTS, setPrefs, usePrefs } from '../prefs'
import { useOffline, useUpdate } from '../pwa'
import { progress, store, useProgress } from '../store'
import type { Shared } from '../store/progress'
import { closeSession } from '../study/current'
import { sync, syncNow, useSync } from '../sync'
import { PASSING } from '../sync/engine'
import { Btn, Dialog, Icon, Page, Section, Seg, Switch, toast } from '../ui/kit'
import { topicIcon } from '../ui/icons'

/** Name, rights and a year of validity are filled in; the owner picks the repository. */
const NEW_KEY = 'https://github.com/settings/personal-access-tokens/new?name=Latent&description=Latent+sync&expires_in=366&contents=write'
const CODE = 'https://github.com/aitela3d/latent'

const Row = ({ label, note, tall, children }: { label: string; note?: string; tall?: boolean; children: ReactNode }) => (
  <div className={`li ${tall ? 'tall' : ''}`}><div className="grow"><div>{label}</div>{note && <div className="muted small">{note}</div>}</div>{children}</div>
)
const Group = ({ title, note, children }: { title: string; note?: string; children: ReactNode }) => <Section title={title}>{note && <p className="muted small">{note}</p>}<div className="list">{children}</div></Section>

export function SettingsScreen() {
  const { t } = useI18n()
  const p = usePrefs()
  return (
    <Page up="more" title={t('nav.settings')}>
      <Group title={t('set.look')}>
        <Row tall label={t('set.lang')}><Seg label={t('set.lang')} value={p.lang} onChange={(lang) => setPrefs({ lang })} options={[{ value: 'ru', label: 'Русский' }, { value: 'en', label: 'English' }]} /></Row>
        <Row tall label={t('set.theme')}><Seg label={t('set.theme')} value={p.theme} onChange={(theme) => setPrefs({ theme })} options={(['system', 'light', 'dark'] as const).map((v) => ({ value: v, label: t(`theme.${v}`) }))} /></Row>
        <Row tall label={t('set.accent')} note={t(`accent.${p.accent}`)}>
          <div className="swatches" role="radiogroup" aria-label={t('set.accent')}>{ACCENTS.map((a) => <button key={a} type="button" role="radio" data-swatch={a} aria-checked={p.accent === a} aria-label={t(`accent.${a}`)} onClick={() => setPrefs({ accent: a })} />)}</div>
        </Row>
        <Row tall label={t('set.font')}><Seg label={t('set.font')} value={p.font} onChange={(font) => setPrefs({ font })} options={(['small', 'medium', 'large'] as const).map((v) => ({ value: v, label: t(`font.${v}`) }))} /></Row>
        <Row label={t('set.motion')} note={t('set.motionHint')}><Switch label={t('set.motion')} value={p.motion} onChange={(motion) => setPrefs({ motion })} /></Row>
      </Group>
      <SyncGroup />
      <StudyGroup />
      <DataGroup />
      <About />
    </Page>
  )
}

function Stepper({ label, value, text, step, min, max, onChange }: { label: string; value: number; text: string; step: number; min: number; max: number; onChange: (v: number) => void }) {
  const { t } = useI18n()
  const move = (d: number) => onChange(Math.min(Math.max(Math.round((value + d) / step) * step, min), max))
  return (
    <div className="stepper" role="group" aria-label={label}>
      <Btn kind="plain" icon="minus" aria-label={t('set.less')} disabled={value <= min} onClick={() => move(-step)} />
      <output className="num" aria-live="polite">{text}</output>
      <Btn kind="plain" icon="plus" aria-label={t('set.more')} disabled={value >= max} onClick={() => move(step)} />
    </div>
  )
}

function StudyGroup() {
  const { t, l, num, percent } = useI18n()
  const content = useContent()
  const { shared: s } = useProgress()
  const set = <K extends keyof Shared>(k: K) => (v: Shared[K]) => progress.set(k, v)
  const focus = s.focusCategoryIds
  return (
    <Group title={t('set.study')} note={t('set.studyHint')}>
      <Row label={t('set.newPerDay')}><Stepper label={t('set.newPerDay')} value={s.newPerDay} text={num(s.newPerDay)} step={1} min={1} max={50} onChange={set('newPerDay')} /></Row>
      <Row label={t('set.maxReviews')} note={t('set.maxReviewsHint')}><Stepper label={t('set.maxReviews')} value={s.maxReviewsPerDay} text={num(s.maxReviewsPerDay)} step={10} min={10} max={1000} onChange={set('maxReviewsPerDay')} /></Row>
      <Row label={t('set.retention')} note={t('set.retentionHint')}><Stepper label={t('set.retention')} value={Math.round(s.desiredRetention * 100)} text={percent(s.desiredRetention)} step={1} min={85} max={95} onChange={(v) => progress.set('desiredRetention', v / 100)} /></Row>
      <Row tall label={t('set.size')}><Seg label={t('set.size')} value={s.sessionSize} onChange={set('sessionSize')} options={[{ value: 'twenty', label: num(20) }, { value: 'forty', label: num(40) }, { value: 'allDue', label: t('set.sizeAll') }]} /></Row>
      <Row label={t('set.classic')} note={t('set.classicHint')}><Switch label={t('set.classic')} value={s.classicOnly} onChange={set('classicOnly')} /></Row>
      <Row tall label={t('today.focus')} note={t('set.focusHint')}>
        <div className="tags">{content.categories.map((c) => {
          const i = focus.indexOf(c.id)
          return <button key={c.id} type="button" aria-pressed={i >= 0} className={`tag ${i >= 0 ? 'on' : ''}`} onClick={() => progress.set('focusCategoryIds', i >= 0 ? focus.filter((x) => x !== c.id) : [...focus, c.id])}><Icon name={topicIcon(c.id)} />{l(c.name)}{i >= 0 && <b className="num accent">{i + 1}</b>}</button>
        })}</div>
      </Row>
    </Group>
  )
}

export function useAgo() {
  const { t } = useI18n()
  return (ms: number) => {
    const m = Math.floor(ms / 60_000)
    return m < 1 ? t('ago.now') : m < 60 ? t('ago.min', { n: m }) : m < 1440 ? t('ago.hour', { n: Math.floor(m / 60) }) : t('ago.day', { n: Math.floor(m / 1440) })
  }
}

function SyncGroup() {
  const { t } = useI18n()
  const ago = useAgo()
  const st = useSync()
  const [key, setKey] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [, tick] = useState(0)
  useEffect(() => { const i = setInterval(() => tick((n) => n + 1), 30_000); return () => clearInterval(i) }, [])
  const on = st.state !== 'off'
  const dead = st.error === 'token'
  const connect = async () => {
    setBusy(true)
    setError(null)
    const code = await sync.connect(key)
    if (code) setError(t(PASSING.includes(code) ? 'keyErr.passing' : `err.${code}`))
    else { setKey(''); toast(t('sync.connected')); void syncNow() }
    setBusy(false)
  }
  return (
    <Group title={t('sync.title')}>
      {on && (
        <div className="li tall">
          <div className="row"><span className="lead"><Icon name="sync" /></span><span className="grow">{st.state === 'busy' ? t('sync.busy') : st.lastSync ? t('sync.last', { when: ago(Date.now() - st.lastSync) }) : t('sync.never')}</span></div>
          {st.error && <p className="small bad" role="alert">{t(`err.${st.error}`)}</p>}
          {!dead && <Btn disabled={st.state === 'busy'} onClick={() => void syncNow()}>{t('sync.go')}</Btn>}
        </div>
      )}
      {(!on || dead) && (
        <div className="li tall">
          <p>{t(dead ? 'sync.newKey' : 'sync.about')}</p>
          <form className="stack sm" onSubmit={(e) => { e.preventDefault(); if (key.trim() && !busy) void connect() }}>
            <input className="field" type="password" name="latent-key" autoComplete="off" autoCapitalize="off" autoCorrect="off" spellCheck={false} value={key} onChange={(e) => { setKey(e.target.value); setError(null) }} placeholder={t('sync.key')} aria-label={t('sync.key')} />
            {error && <p role="alert" className="bad small">{error}</p>}
            <button className="btn primary" type="submit" disabled={!key.trim() || busy}>{t(busy ? 'sync.checking' : 'sync.connect')}</button>
          </form>
          <a href={NEW_KEY} target="_blank" rel="noreferrer" className="center" style={{ padding: 8 }}>{t('sync.create')}</a>
        </div>
      )}
      {on && <button type="button" className="li muted" onClick={() => { void sync.disconnect(); toast(t('sync.off')) }}>{t('sync.disconnect')}</button>}
    </Group>
  )
}

function DataGroup() {
  const { t, num } = useI18n()
  const [ask, setAsk] = useState(false)
  const [kept, setKept] = useState<boolean | null>(null)
  const synced = useSync().state !== 'off'
  const file = useRef<HTMLInputElement>(null)
  useEffect(() => { void navigator.storage?.persisted?.().then(setKept, () => {}) }, [])
  const save = async () => {
    try { if (await saveFile(`latent-${new Date().toLocaleDateString('sv')}.json`, exportJson(store.everything()), 'application/json')) toast(t('data.saved')) } catch { toast(t('data.failed')) }
  }
  const load = async (f: File | undefined) => {
    if (!f) return
    const r = parseImport(await f.text())
    if (!r.ok) { toast(t(r.reason === 'newer' ? 'data.newer' : 'data.format')); return }
    try { await store.backend.backup('before-import') } catch { toast(t('data.failed')); return }
    toast(t('data.imported', { x: num(store.merge(r.records, { own: true })) }))
  }
  const wipe = async () => { setAsk(false); closeSession(); await sync.disconnect(); await store.wipe(); setPrefs({ recent: [] }); toast(t('data.wiped')) }
  const line = (title: string, note: string, run: () => void) => <button type="button" className="li" onClick={run}><span className="grow">{title}<span className="muted small" style={{ display: 'block' }}>{note}</span></span><Icon name="next" size={16} /></button>
  return (
    <Group title={t('data.title')}>
      <Row label={t('data.kept')} note={t(synced ? 'data.synced' : kept || isInstalled() ? 'data.persisted' : 'data.risky')}>{null}</Row>
      {line(t('data.export'), t('data.exportHint'), () => void save())}
      {line(t('data.import'), t('data.importHint'), () => file.current?.click())}
      <button type="button" className="li bad" onClick={() => setAsk(true)}>{t('data.wipe')}</button>
      <input ref={file} type="file" accept="application/json,.json" hidden onChange={(e) => { void load(e.target.files?.[0]); e.target.value = '' }} />
      <Dialog open={ask} onClose={() => setAsk(false)} label={t('data.wipeTitle')}>
        <h2>{t('data.wipeTitle')}</h2><p className="muted">{t('data.wipeText')}</p>
        <div className="actions"><Btn onClick={() => setAsk(false)}>{t('cancel')}</Btn><Btn kind="danger" onClick={() => void wipe()}>{t('data.wipeGo')}</Btn></div>
      </Dialog>
    </Group>
  )
}

function About() {
  const { t } = useI18n()
  const install = useUpdate()
  const offline = useOffline()
  const { core } = useContent()
  return (
    <div className="stack sm center">
      {install && <Btn kind="primary" onClick={install}>{t('app.updateGo')}</Btn>}
      {import.meta.env.PROD && <p className="small muted">{t(offline ? 'app.offline' : 'app.offlineNo')}</p>}
      <p className="small muted">{t('app.macOnly')}</p>
      <p className="small faint">{t('app.version', { v: version, c: core.meta.contentVersion })}</p>
      <p className="small"><a href={CODE} target="_blank" rel="noreferrer">{t('app.code')}</a> · <a href="licenses.txt" target="_blank" rel="noreferrer">{t('app.licenses')}</a></p>
    </div>
  )
}
