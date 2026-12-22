import { title, type Content } from '../content'
import { useContent } from '../content/loader'
import { useI18n } from '../i18n'
import { isIOS, isInstalled } from '../platform'
import { setPrefs, usePrefs } from '../prefs'
import { dayKey, dayNumber, dayStart } from '../srs/day'
import { useProgress } from '../store'
import type { Progress } from '../store/progress'
import { start, useSession } from '../study/current'
import { plan } from '../study/session'
import { Bar, Btn, Icon, Page } from '../ui/kit'
import { topicIcon } from '../ui/icons'
import { Rich } from '../ui/rich'
import { TrackCard } from './Topics'
import './today.css'

export const learnedIn = (content: Content, p: Progress, cat: string) => {
  const terms = content.termsIn(cat)
  let learned = 0
  let mastered = 0
  for (const x of terms) { const s = p.status(x.id); if (s === 'known' || s === 'mastered') learned++; if (s === 'mastered') mastered++ }
  return { total: terms.length, learned, mastered }
}

export function TodayScreen() {
  const { t, date } = useI18n()
  const content = useContent()
  const p = useProgress()
  const now = Date.now()
  const hour = new Date(now).getHours()
  const queue = plan(content, p, { limited: false })
  const fresh = queue.filter((x) => x.isNew).length
  const hello = hour >= 5 && hour < 12 ? 'today.morning' : hour >= 12 && hour < 18 ? 'today.day' : hour >= 18 && hour < 23 ? 'today.evening' : 'today.night'
  const track = content.track(p.shared.trackId)
  return (
    <Page title={t(hello)} sub={<span className="cap1">{date(now, { weekday: 'long', day: 'numeric', month: 'long' })}</span>}>
      <SessionCard due={queue.length - fresh} fresh={fresh} />
      <InstallCard />
      <DayCard left={queue.length} />
      {track && <TrackCard track={track} />}
      <Reading />
      <TermOfDay />
      <Focus />
      <Week />
    </Page>
  )
}

function SessionCard({ due, fresh }: { due: number; fresh: number }) {
  const { t, num } = useI18n()
  const session = useSession()
  const running = session && !session.over
  // About 10 s for a review and 45 s for a new term: meeting it and two questions.
  const minutes = Math.max(Math.round((due * 10 + fresh * 45) / 60), 1)
  const some = due + fresh > 0
  return (
    <section className="card stack">
      <h2 className="muted">{t('today.session')}</h2>
      {some && <div className="today-nums">
        <div><b className="num">{num(due)}</b><span>{t('today.due')}</span></div>
        <div><b className="num">{num(fresh)}</b><span>{t('today.new')}</span></div>
        <div className="num est">{t('today.estimate', { x: num(minutes) })}</div>
      </div>}
      {running ? <LinkBig href="#/study">{t('today.resume')}</LinkBig>
        : some ? <Btn kind="primary" size="big" icon="play" onClick={() => start()}>{t('today.start')}</Btn>
        : <><p className="row strong" style={{ color: 'var(--good)' }}><Icon name="check" />{t('today.done')}</p><Btn icon="plus" onClick={() => start({ extraNew: 5 })}>{t('today.moreNew')}</Btn></>}
    </section>
  )
}
const LinkBig = ({ href, children }: { href: string; children: string }) => <a className="btn primary big" href={href}><Icon name="play" />{children}</a>

function InstallCard() {
  const { t } = useI18n()
  const { installHidden } = usePrefs()
  if (installHidden || isInstalled() || !matchMedia('(pointer: coarse)').matches) return null
  return (
    <section className="card stack sm">
      <h2 className="row"><Icon name="phone" />{t('install.title')}</h2>
      <p className="muted">{t(isIOS() ? 'install.ios' : 'install.other')}</p>
      <div><Btn onClick={() => setPrefs({ installHidden: true })}>{t('install.hide')}</Btn></div>
    </section>
  )
}

function DayCard({ left }: { left: number }) {
  const { t, num, count } = useI18n()
  const p = useProgress()
  const { current, today } = p.streak()
  const done = p.day().answers
  const share = done / Math.max(done + left, 1)
  return (
    <section className="card row" style={{ gap: 16 }}>
      <div className="ring-box">
        <svg viewBox="0 0 62 62" aria-hidden="true"><circle cx="31" cy="31" r="27" /><circle className="on" cx="31" cy="31" r="27" pathLength="1" style={{ strokeDashoffset: 1 - share }} /></svg>
        <span className={today ? 'accent lit' : 'faint'}><Icon name="flame" size={24} /></span>
      </div>
      <div className="stack xs">
        <b className="num" style={{ fontSize: 20, lineHeight: 1.2 }}>{count('days', current)}</b>
        <span className="small" style={{ color: today ? 'var(--good)' : 'var(--text2)' }}>{t(today ? 'today.counted' : 'today.notCounted')}</span>
        <span className="small faint">{t('today.ring', { a: num(done), b: num(done + left) })}</span>
      </div>
    </section>
  )
}

function Reading() {
  const { t, lang, count, percent } = useI18n()
  const content = useContent()
  const p = useProgress()
  const last = [...p.opened.values()].filter((x) => !p.read.has(x.article) && content.articles.has(x.article)).sort((a, b) => b.at - a.at)[0]
  if (!last) return null
  const a = content.articles.get(last.article)!
  return (
    <a className="card stack xs" href={`#/article/${a.id}`}>
      <span className="caps">{t('today.reading')}</span><h3>{a[lang].title}</h3>
      <span className="muted small">{t('read.percent', { x: percent(last.percent ?? 0) })} · {count('minutes', a[lang].minutes)}</span>
    </a>
  )
}

/** One studied term, the same all day. */
function TermOfDay() {
  const { t, l } = useI18n()
  const content = useContent()
  const p = useProgress()
  const ids = [...p.cards.keys()].filter((id) => content.terms.has(id)).sort()
  const term = content.terms.get(ids[(dayNumber(dayKey(Date.now())) * 7919) % Math.max(ids.length, 1)] ?? '')
  if (!term) return null
  return (
    <a className="card stack xs" href={`#/term/${term.id}`}>
      <span className="caps accent">{t('today.termOfDay')}</span>
      <h2 className={term.mono ? 'mono' : ''}>{title(term)}</h2>
      {term.exp && <span className="muted small">{term.exp}</span>}
      <p className="clamp"><Plain text={l(term.gist)} /></p>
    </a>
  )
}
/** Links inside a card that is itself a link would clash: the text goes without them. */
const Plain = ({ text }: { text: string }) => <span style={{ pointerEvents: 'none' }}><Rich text={text.replace(/\[\[([^\]|]+)\|([^\]]*)\]\]/g, '$2').replace(/\[\[([^\]|]+)\]\]/g, '$1')} /></span>

function Focus() {
  const { t, l, num } = useI18n()
  const content = useContent()
  const p = useProgress()
  const focus = p.shared.focusCategoryIds.flatMap((id) => content.category(id) ?? [])
  if (!focus.length) return null
  return (
    <section className="stack sm">
      <h2>{t('today.focus')}</h2>
      <div className="list">{focus.map((c) => {
        const { total, learned } = learnedIn(content, p, c.id)
        return (
          <a key={c.id} className="li tall" href={`#/topic/${c.id}`}>
            <span className="row"><span className="lead"><Icon name={topicIcon(c.id)} /></span><span className="grow strong cut">{l(c.name)}</span><span className="muted small">{t('today.learnedOf', { a: num(learned), b: num(total) })}</span></span>
            <Bar value={total ? learned / total : 0} />
          </a>
        )
      })}</div>
    </section>
  )
}

function Week() {
  const { t, date, num } = useI18n()
  const p = useProgress()
  const today = new Date(dayStart(Date.now()))
  const goals = new Set(p.goalDays())
  const days = Array.from({ length: 7 }, (_, i) => new Date(today.getFullYear(), today.getMonth(), today.getDate() - 6 + i, 12).getTime())
  const top = Math.max(...days.map((d) => p.day(dayKey(d)).answers), 10)
  return (
    <section className="stack sm">
      <h2>{t('today.week')}</h2>
      <div className="card week">{days.map((d) => {
        const n = p.day(dayKey(d)).answers
        const day = date(d, { weekday: 'long', day: 'numeric', month: 'long' })
        return (
          <div key={d} role="img" aria-label={t('today.weekAnswers', { day, n, x: num(n) })}>
            <span className="num small muted">{n ? num(n) : ''}</span>
            <span className="col"><i className={goals.has(dayKey(d)) ? 'met' : ''} style={{ height: `${n ? Math.max((n / top) * 100, 6) : 0}%` }} /></span>
            <span className="small muted">{date(d, { weekday: 'short' })}</span>
          </div>
        )
      })}</div>
    </section>
  )
}
