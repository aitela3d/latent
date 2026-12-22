import { useEffect, useRef, useState } from 'react'
import { title, type Term } from '../content'
import { useContent, useTermText } from '../content/loader'
import { useI18n, type Key } from '../i18n'
import { go } from '../router'
import { newCard, preview, type Grade } from '../srs/fsrs'
import { useProgress } from '../store'
import { closeSession, start, useSession } from '../study/current'
import type { Question } from '../study/quiz'
import type { Pair, Session } from '../study/session'
import { Btn, Chip, Empty, Icon, Page, Section } from '../ui/kit'
import { topicIcon } from '../ui/icons'
import { Markdown, Rich } from '../ui/rich'
import { TermList, openTerm } from '../ui/term'
import './study.css'

const GRADES: readonly Grade[] = [1, 2, 3, 4]
export function StudyScreen() {
  const { t } = useI18n()
  const session = useSession()
  if (!session) return <div className="study"><Page up="today"><Empty icon="check" title={t('today.done')}><a className="btn" href="#/today">{t('nav.today')}</a></Empty></Page></div>
  return session.over ? <Summary s={session} /> : <Running s={session} />
}

function Running({ s }: { s: Session }) {
  const { t } = useI18n()
  const { step } = s
  useEffect(() => {
    const press = (e: KeyboardEvent) => {
      if (e.metaKey || e.ctrlKey || e.altKey || document.querySelector('dialog[open]')) return
      const n = Number(e.key)
      const forward = e.key === ' ' || e.key === 'Enter'
      if (step.t === 'classic' && !s.flipped && forward) s.flip()
      else if (step.t === 'classic' && s.flipped && n >= 1 && n <= 4) s.rate(n as Grade)
      else if (step.t === 'quiz' && s.choice === null && n >= 1 && n <= step.q.options.length) s.choose(n - 1)
      else if (step.t === 'quiz' && s.choice !== null && forward) s.next()
      else if (step.t === 'intro' && forward) s.meet()
      else return
      e.preventDefault()
    }
    window.addEventListener('keydown', press)
    return () => window.removeEventListener('keydown', press)
  }, [s, step])
  return (
    <div className="study">
      <div className="study-top">
        <Btn icon="close" kind="plain" aria-label={t('study.end')} onClick={() => { if (s.stats.answered) s.end(); else { closeSession(); go('today', true) } }} />
        <div className="progress"><span style={{ transform: `scaleX(${s.done / Math.max(s.done + s.left, 1)})` }} /></div>
        <span className="num small muted">{s.left}</span>
      </div>
      {step.t === 'intro' && <Intro s={s} id={step.term} key={s.count} />}
      {step.t === 'classic' && <Classic s={s} id={step.term} key={s.count} />}
      {step.t === 'quiz' && <Quiz s={s} q={step.q} key={s.count} />}
      {step.t === 'match' && <Match s={s} pairs={step.pairs} key={s.count} />}
    </div>
  )
}

function Names({ term, big }: { term: Term; big?: boolean }) {
  const { lang } = useI18n()
  return <div className="stack xs"><h1 className={term.mono ? 'mono' : ''} style={{ fontSize: big ? 28 : 22 }}>{title(term)}</h1>{term.exp && <p className="muted">{term.exp}</p>}{lang === 'ru' && term.tr && <p className="faint small">{term.tr}</p>}</div>
}

function Intro({ s, id }: { s: Session; id: string }) {
  const { t, l, lang } = useI18n()
  const term = useContent().terms.get(id)!
  const text = useTermText(term, lang)
  const [more, setMore] = useState(false)
  return (<>
    <div className="study-body"><section className="card face stack">
      <div><Chip kind="accent" icon="agents">{t('study.intro')}</Chip></div>
      <Names term={term} big />
      <p className="gist"><Rich text={l(term.gist)} self={id} /></p>
      {more && text?.deeper && <Markdown text={text.deeper} self={id} />}
      {text?.example && <div className="stack xs"><span className="caps">{t('term.example')}</span><Markdown text={text.example} self={id} /></div>}
      {!more && text?.deeper && <div><Btn onClick={() => setMore(true)}>{t('term.deeper')}</Btn></div>}
    </section></div>
    <div className="study-foot"><Btn kind="primary" size="big" onClick={() => s.meet()}>{t('study.gotIt')}</Btn></div>
  </>)
}

function Classic({ s, id }: { s: Session; id: string }) {
  const { t, l, lang, span } = useI18n()
  const content = useContent()
  const p = useProgress()
  const term = content.terms.get(id)!
  const text = useTermText(term, lang)
  const cat = content.category(term.cat)
  // The same moment the answer is scheduled at, so the promise on the button is kept.
  const next = preview(p.cards.get(id) ?? newCard(s.shownAt), s.shownAt, p.shared.desiredRetention)
  return (<>
    <div className="study-body">
      {!s.flipped
        ? <button type="button" className="card face front" onClick={() => s.flip()}>{cat && <Chip kind="accent" icon={topicIcon(cat.id)}><span className="cut">{l(cat.name)}</span></Chip>}<span className={`front-name ${term.mono ? 'mono' : ''}`}>{title(term)}</span></button>
        : <section className="card face back stack"><Names term={term} /><p className="gist" style={{ fontSize: 18 }}><Rich text={l(term.gist)} self={id} /></p>{text?.example && <div className="stack xs"><span className="caps">{t('term.example')}</span><Markdown text={text.example} self={id} /></div>}</section>}
    </div>
    <div className="study-foot">
      {!s.flipped ? <Btn size="big" onClick={() => s.flip()}>{t('study.show')}</Btn>
        : <div className="grades">{GRADES.map((g) => <button key={g} type="button" className={`grade g${g}`} onClick={() => s.rate(g)}><b>{t(`grade.${g}`)}</b><span className="num">{span(next[g].due - s.shownAt)}</span></button>)}</div>}
    </div>
  </>)
}

function Quiz({ s, q }: { s: Session; q: Question }) {
  const { t, l } = useI18n()
  const content = useContent()
  const term = content.terms.get(q.term)!
  const answered = s.choice !== null
  const right = s.choice === q.correct
  const foot = useRef<HTMLDivElement>(null)
  return (<>
    <div className="study-body">
      <section className="stack">
        <div className="stack sm"><span className="caps">{t(`quiz.${q.kind}`)}</span>{q.kind === 'gistToTerm' ? <p className="gist">{q.prompt}</p> : <h1 className={q.mono ? 'mono' : ''}>{q.prompt}</h1>}</div>
        <div className="stack sm">{q.options.map((o, i) => {
          const state = !answered ? '' : i === q.correct ? 'right' : i === s.choice ? 'wrong' : 'dim'
          return <button key={o.term} type="button" className={`option ${state} ${q.kind === 'gistToTerm' && content.terms.get(o.term)?.mono ? 'mono' : ''}`} onClick={() => (answered ? openTerm(o.term) : s.choose(i))}><span className="grow">{o.text}</span>{state === 'right' && <Icon name="check" />}{state === 'wrong' && <Icon name="close" />}</button>
        })}</div>
        {answered && q.kind !== 'termToGist' && <p className="muted"><b style={{ color: 'var(--text)' }}>{term.names[0]}</b>: <Rich text={l(term.gist)} self={term.id} /></p>}
      </section>
    </div>
    <div className="study-foot" ref={foot}>{answered && <div className="row"><p className="grow strong" role="status" style={{ color: right ? 'var(--good)' : 'var(--again)' }}>{t(right ? 'quiz.correct' : 'quiz.wrong')}</p><Btn kind="primary" size="big" className="half" onClick={() => s.next()}>{t('quiz.next')}</Btn></div>}</div>
  </>)
}

function Match({ s, pairs }: { s: Session; pairs: Pair[] }) {
  const { t } = useI18n()
  const [picked, setPicked] = useState<string | null>(null)
  const [found, setFound] = useState<ReadonlySet<string>>(new Set())
  const [miss, setMiss] = useState<string | null>(null)
  const wrong = useRef(new Set<string>())
  const [gists] = useState(() => [...pairs].sort((a, b) => (a.gist < b.gist ? -1 : 1)))
  const pick = (id: string) => {
    if (!picked || found.has(id)) return
    if (id !== picked) { wrong.current.add(picked); setMiss(id); setTimeout(() => setMiss(null), 500); return }
    const all = new Set(found).add(id)
    setFound(all)
    setPicked(null)
    if (all.size === pairs.length) setTimeout(() => s.finishMatch(wrong.current), 450)
  }
  return (<>
    <div className="study-body"><section className="stack">
      <div className="stack xs"><h1>{t('match.title')}</h1><p className="muted">{t('match.hint')}</p></div>
      <div className="tags">{pairs.map((x) => <button key={x.term} type="button" disabled={found.has(x.term)} aria-pressed={picked === x.term} className={`tag ${picked === x.term ? 'on' : ''} ${x.mono ? 'mono' : ''}`} onClick={() => setPicked(x.term)}>{x.name}</button>)}</div>
      <div className="stack sm">{gists.map((x) => <button key={x.term} type="button" disabled={found.has(x.term)} className={`option small ${found.has(x.term) ? 'right' : miss === x.term ? 'wrong' : ''}`} onClick={() => pick(x.term)}><span className="grow clamp">{x.gist}</span></button>)}</div>
    </section></div>
    <div className="study-foot"><Btn size="big" kind="plain" onClick={() => s.finishMatch(null)}>{t('match.skip')}</Btn></div>
  </>)
}

function Summary({ s }: { s: Session }) {
  const { t, num, percent, count } = useI18n()
  const content = useContent()
  const p = useProgress()
  const { stats } = s
  const time = Math.max(Math.round((stats.ended - stats.started) / 60_000), 1)
  const cells: [Key, string][] = [['sum.accuracy', stats.answered ? percent(stats.correct / stats.answered) : '—'], ['sum.time', t('int.min', { x: num(time) })], ['sum.reviewed', num(stats.reviewed)], ['sum.new', num(stats.fresh)]]
  const hard = s.hardest.flatMap((id) => content.terms.get(id) ?? [])
  const leave = () => { closeSession(); go('today', true) }
  return (
    <div className="study">
      <div className="study-body"><section className="stack" style={{ gap: 22 }}>
        <div className="stack xs center" style={{ paddingTop: 28 }}><h1>{t('sum.title')}</h1>{(s.goalMet || p.streak().today) && <p className="row strong" style={{ color: 'var(--good)', justifyContent: 'center' }}><Icon name="flame" />{t('today.goalMet')} · {count('days', p.streak().current)}</p>}</div>
        <div className="sum-grid">{cells.map(([k, v]) => <div key={k} className="card"><b className="num">{v}</b><span className="muted small">{t(k)}</span></div>)}</div>
        {hard.length > 0 && <Section title={t('sum.hardest')}><TermList terms={hard} /></Section>}
      </section></div>
      <div className="study-foot row"><Btn size="big" onClick={() => { closeSession(); if (!start()) go('today', true) }}>{t('sum.again')}</Btn><Btn kind="primary" size="big" onClick={leave}>{t('sum.done')}</Btn></div>
    </div>
  )
}
