import { useEffect, useState } from 'react'
import { title, type Content } from '../content'
import { useContent } from '../content/loader'
import { useI18n, type I18n } from '../i18n'
import { go } from '../router'
import { progress, useProgress } from '../store'
import { EXCELLENT, PASS, closeExam, correctOf, examScopes, examSize, startExam, termOf, useExam, type Difficulty, type Exam, type ExamQuestion, type ScopeId } from '../study/exam'
import { Btn, Chip, Empty, Icon, Page, Section, Seg, Switch, toast } from '../ui/kit'
import { topicIcon } from '../ui/icons'
import { openTerm } from '../ui/term'
import './study.css'

const save = (e: Exam) => progress.saveExam({ scope: e.scope, score: e.score, total: e.questions.length, wrong: e.wrong.map((x) => termOf(x.q)), difficulty: e.difficulty })
const nameOf = (scope: ScopeId, content: Content, l: I18n['l']) => {
  const [cat = '', sub] = scope.split('/')
  const c = content.category(cat)
  const s = c?.subcategories.find((x) => x.id === sub)
  return c ? (sub ? `${l(c.name)} · ${s ? l(s.name) : sub}` : l(c.name)) : scope
}
let kept: { difficulty: Difficulty; timed: boolean } = { difficulty: 'normal', timed: false }

function Verdict({ part }: { part: number }) {
  const { t } = useI18n()
  return <Chip kind={part >= PASS ? 'accent' : undefined} icon={part >= PASS ? 'check' : 'close'}>{t(part >= EXCELLENT ? 'exam.excellent' : part >= PASS ? 'exam.passed' : 'exam.failed')} · {Math.round(part * 100)}%</Chip>
}

export function ExamsScreen() {
  const { t, l, lang } = useI18n()
  const content = useContent()
  const p = useProgress()
  const running = useExam()
  const [opts, setOpts] = useState(kept)
  kept = opts
  const results = [...p.exams.values()].filter((e) => e.total > 0).sort((a, b) => b.at - a.at)
  const best = new Map<ScopeId, number>()
  for (const e of results) best.set(e.scope, Math.max(best.get(e.scope) ?? 0, e.score / e.total))
  const begin = (scope: ScopeId) => { startExam(scope, opts.difficulty, opts.timed, content, lang, save); go('exam') }
  return (
    <Page up="more" title={t('nav.exams')}>
      <p className="muted">{t('exam.about')}</p>
      {running && !running.over && <a className="btn primary" href="#/exam">{t('exam.resume')}</a>}
      <div className="card stack sm">
        <Seg label={t('exam.difficulty')} value={opts.difficulty} onChange={(difficulty) => setOpts({ ...opts, difficulty })} options={[{ value: 'normal', label: t('exam.normal') }, { value: 'hard', label: t('exam.hard') }]} />
        {opts.difficulty === 'hard' && <p className="muted small">{t('exam.hardHint')}</p>}
        <div className="row"><span className="grow">{t('exam.timer')}</span><Switch label={t('exam.timer')} value={opts.timed} onChange={(timed) => setOpts({ ...opts, timed })} /></div>
      </div>
      {content.categories.map((c) => (
        <div className="list" key={c.id}>{examScopes(content, c).map((scope, i) => {
          const size = examSize(content, scope, opts.difficulty)
          const top = best.get(scope)
          return (
            <button key={scope} type="button" className="li" disabled={!size} onClick={() => begin(scope)}>
              {i === 0 && <span className="badge"><Icon name={topicIcon(c.id)} size={22} /></span>}
              <span className="grow"><span className={i === 0 ? 'strong' : ''} style={{ display: 'block' }}>{i === 0 ? l(c.name) : l(c.subcategories.find((s) => `${c.id}/${s.id}` === scope)!.name)}</span><span className="muted small">{size ? t('exam.questions', { n: size }) : t('exam.tooFew')}</span></span>
              {top !== undefined ? <Verdict part={top} /> : <Icon name="next" size={16} />}
            </button>
          )
        })}</div>
      ))}
      {results.length > 0 && <Section title={t('exam.history')}><div className="list">{results.slice(0, 12).map((e) => (
        <div className="li" key={`${e.scope}:${e.at}`}><span className="grow"><span style={{ display: 'block' }}>{nameOf(e.scope, content, l)}</span><span className="muted small">{new Date(e.at).toLocaleString(lang, { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' })}{e.difficulty === 'hard' && ` · ${t('exam.hard')}`}</span></span><Verdict part={e.score / e.total} /></div>
      ))}</div></Section>}
    </Page>
  )
}

export function ExamScreen() {
  const { t } = useI18n()
  const exam = useExam()
  if (!exam) return <div className="study"><Page up="exams"><Empty icon="exams" title={t('exam.none')}><a className="btn" href="#/exams">{t('nav.exams')}</a></Empty></Page></div>
  return exam.over ? <Result exam={exam} /> : <Running exam={exam} />
}

function Clock({ exam, endsAt }: { exam: Exam; endsAt: number }) {
  const [now, setNow] = useState(Date.now)
  useEffect(() => { const id = setInterval(() => setNow(Date.now()), 500); return () => clearInterval(id) }, [])
  const left = Math.max(Math.ceil((endsAt - now) / 1000), 0)
  useEffect(() => { if (!left) exam.finish() }, [left, exam])
  return <span className="num small strong" role="timer" style={{ color: left < 30 ? 'var(--again)' : undefined }}>{Math.floor(left / 60)}:{String(left % 60).padStart(2, '0')}</span>
}

function Running({ exam }: { exam: Exam }) {
  const { t } = useI18n()
  const content = useContent()
  const q = exam.questions[exam.index]!
  const total = exam.questions.length
  const options = q.t === 'choice' ? q.q.options.map((o) => ({ text: o.text, mono: q.q.kind === 'gistToTerm' && !!content.terms.get(o.term)?.mono })) : [{ text: t('exam.yes'), mono: false }, { text: t('exam.no'), mono: false }]
  return (
    <div className="study">
      <div className="study-top">
        <Btn icon="close" kind="plain" aria-label={t('exam.stop')} onClick={() => { if (exam.answers.some((x) => x !== null)) exam.finish(); else { closeExam(); go('exams', true) } }} />
        <div className="progress"><span style={{ transform: `scaleX(${exam.index / total})` }} /></div>
        {exam.endsAt && <Clock exam={exam} endsAt={exam.endsAt} />}
        <span className="num small muted">{exam.index + 1} / {total}</span>
      </div>
      <div className="study-body" key={exam.index}>
        <section className="stack">
          <div className="stack sm">
            <span className="caps">{t(q.t === 'choice' ? `quiz.${q.q.kind}` : 'exam.truth')}</span>
            {q.t === 'truth' ? <><h1 className={q.mono ? 'mono' : ''}>{q.name}</h1><p className="gist">{q.statement}</p></>
              : q.q.kind === 'gistToTerm' ? <p className="gist">{q.q.prompt}</p> : <h1 className={q.q.mono ? 'mono' : ''}>{q.q.prompt}</h1>}
          </div>
          <div className="stack sm">{options.map((o, i) => <button key={i} type="button" className={`option ${o.mono ? 'mono' : ''}`} onClick={() => exam.answer(i)}><span className="grow">{o.text}</span></button>)}</div>
        </section>
      </div>
    </div>
  )
}

function Result({ exam }: { exam: Exam }) {
  const { t, l, lang } = useI18n()
  const content = useContent()
  const p = useProgress()
  const wrong = exam.wrong
  const waiting = new Set(p.shared.priorityTermIds)
  const toAdd = [...new Set(wrong.map((x) => termOf(x.q)))].filter((id) => !p.cards.has(id) && !waiting.has(id))
  const said = (q: ExamQuestion, i: number | null) => (i === null ? t('exam.noAnswer') : q.t === 'choice' ? q.q.options[i]?.text ?? '—' : `${t(i === 0 ? 'exam.yes' : 'exam.no')}: «${q.statement}»`)
  return (
    <div className="study"><div className="study-body"><section className="stack" style={{ paddingTop: 'calc(14px + var(--safe-t))' }}>
      <div className="stack sm"><div><Verdict part={exam.part} /></div><h1>{t('exam.score', { n: exam.score, total: exam.questions.length })}</h1><p className="muted">{nameOf(exam.scope, content, l)}{exam.difficulty === 'hard' && ` · ${t('exam.hard')}`}</p></div>
      {toAdd.length > 0 && <Btn icon="plus" onClick={() => toast(t('exam.added', { n: p.queue(toAdd) }))}>{t('exam.addMistakes')}</Btn>}
      <Section title={t(wrong.length ? 'exam.mistakes' : 'exam.noMistakes')}>
        {wrong.length > 0 && <div className="list">{wrong.map(({ q, answer }, i) => {
          const term = content.terms.get(termOf(q))
          return <button key={i} type="button" className="li tall" onClick={() => openTerm(termOf(q))}><span className="grow stack xs"><span className={`strong ${term?.mono ? 'mono' : ''}`}>{term ? title(term) : termOf(q)}</span><span className="small" style={{ color: 'var(--again)' }}>{t('exam.your', { a: said(q, answer) })}</span><span className="small" style={{ color: 'var(--good)' }}>{t('exam.right', { a: said(q, correctOf(q)) })}</span></span></button>
        })}</div>}
      </Section>
    </section></div>
    <div className="study-foot"><div className="row"><Btn size="big" className="grow" onClick={() => startExam(exam.scope, exam.difficulty, exam.timed, content, lang, save)}>{t('exam.retake')}</Btn><Btn kind="primary" size="big" className="grow" onClick={() => { closeExam(); go('exams', true) }}>{t('exam.done')}</Btn></div></div></div>
  )
}
