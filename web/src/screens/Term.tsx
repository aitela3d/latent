import { useEffect, useRef, useState } from 'react'
import { title, type Term } from '../content'
import { useContent, useTermText } from '../content/loader'
import { useI18n, type Key } from '../i18n'
import { noteViewed } from '../prefs'
import { dayEnd } from '../srs/day'
import { progress, useProgress } from '../store'
import { Btn, Chip, Icon, Page, Section, Seg } from '../ui/kit'
import { topicIcon } from '../ui/icons'
import { FileState } from '../ui/diagram'
import { Markdown, Rich } from '../ui/rich'
import { Dots, StarBtn, StatusChip, StudyBtn, TermTags } from '../ui/term'
import { ArticleList } from './Articles'
import { DiagramList } from './Diagrams'
import { Missing } from './Topics'

type Depth = 'gist' | 'deeper' | 'core'
export function TermScreen({ id }: { id: string }) {
  const term = useContent().terms.get(id)
  useEffect(() => { if (term) noteViewed(id) }, [id, !term])
  return term ? <Card term={term} key={id} /> : <Missing up="topics" />
}

function Card({ term }: { term: Term }) {
  const { t, l, lang, other, month } = useI18n()
  const content = useContent()
  const p = useProgress()
  const [peek, setPeek] = useState(false)
  const [depth, setDepth] = useState<Depth>('gist')
  const shown = peek ? other : lang
  const text = useTermText(term, shown)
  const cat = content.category(term.cat)
  const level = Math.min(Math.max(term.level, 1), 3) as 1 | 2 | 3
  const depths: Depth[] = ['gist', ...(!term.own || term.own.ru.deeper ? ['deeper' as const] : []), ...(term.core ? ['core' as const] : [])]
  const list = (ids?: string[]) => (ids ?? []).flatMap((x) => content.terms.get(x) ?? [])
  const confused = list(term.confused)
  const articles = content.articlesWith(term.id)
  const diagrams = (term.diagrams ?? []).flatMap((x) => content.diagrams.get(x) ?? [])
  const gist = shown === 'en' ? term.gist.en ?? term.gist.ru : term.gist.ru
  const extra = (key: Key, x?: string) => x && <Section title={t(key)}><p className="muted"><Rich text={x} self={term.id} /></p></Section>
  return (
    <Page up="topics" right={<><Btn kind="plain" on={peek} aria-pressed={peek} aria-label={t('term.peek')} onClick={() => setPeek(!peek)}>{other.toUpperCase()}</Btn><StarBtn id={term.id} /></>}>
      <header className="stack sm">
        <div className="stack xs"><h1 className={term.mono ? 'mono' : ''}>{title(term)}</h1>{term.exp && <p className="muted" style={{ fontSize: 17 }}>{term.exp}</p>}{shown === 'ru' && term.tr && <p className="faint">{term.tr}</p>}</div>
        <div className="tags" style={{ gap: 6 }}>
          <StatusChip status={p.status(term.id)} />
          <Chip><Dots level={level} label="" />{t(`level.${level}`)}</Chip>
          {p.isHard(term.id) && <Chip kind="again" icon="warn">{t('term.hard')}</Chip>}
          {term.volatile && term.asOf && <Chip icon="clock">{t('term.volatile', { x: month(term.asOf) })}</Chip>}
        </div>
        <Due id={term.id} />
      </header>
      <section className="card stack">
        {depths.length > 1 && <Seg label={t('term.gist')} value={depth} onChange={setDepth} options={depths.map((d) => ({ value: d, label: t(`term.${d}`) }))} />}
        {depth === 'gist' ? <p className="gist"><Rich text={gist} self={term.id} /></p> : text ? <Markdown text={text[depth] ?? ''} self={term.id} /> : <FileState failed={text === null} />}
      </section>
      {p.status(term.id) === 'new' && <StudyBtn id={term.id} />}
      {depth === 'gist' && !text && <FileState failed={text === null} />}
      {text && (text.example || text.code) && <Section title={t('term.example')}><div className="card">{text.example && <Markdown text={text.example} self={term.id} />}{text.code && <div className="rich" style={{ marginTop: text.example ? 12 : 0 }}><pre tabIndex={0}>{text.code}</pre></div>}</div></Section>}
      {extra('term.analogy', text?.analogy)}
      {extra('term.etymology', text?.etymology)}
      {confused.length > 0 && <Section title={t('term.confused')}><div className="list">{confused.map((x) => <a key={x.id} className="li" href={`#/term/${x.id}`}><span className="grow"><span className="strong accent">{x.names[0]}</span>{text?.notes?.[x.id] && <span className="muted small" style={{ display: 'block' }}>{strip(text.notes[x.id]!)}</span>}</span></a>)}</div></Section>}
      <Note id={term.id} />
      {!!term.related?.length && <Section title={t('term.related')}><TermTags terms={list(term.related)} /></Section>}
      {diagrams.length > 0 && <Section title={t('nav.diagrams')}><DiagramList diagrams={diagrams} /></Section>}
      {articles.length > 0 && <Section title={t('term.inArticles')}><ArticleList articles={articles} /></Section>}
      {!!text?.sources?.length && <Section title={t('term.sources')}><ul className="sources small">{text.sources.map((x) => <li key={x}><a href={x} target="_blank" rel="noreferrer">{x.replace(/^https?:\/\/(www\.)?/, '').replace(/\/$/, '')}</a></li>)}</ul></Section>}
      {cat && <a className="tag" style={{ alignSelf: 'flex-start' }} href={`#/topic/${cat.id}`}><Icon name={topicIcon(cat.id)} />{l(cat.name)}</a>}
    </Page>
  )
}
const strip = (s: string) => s.replace(/\[\[([^\]|]+)\|([^\]]*)\]\]/g, '$2').replace(/\[\[([^\]|]+)\]\]/g, '$1').replace(/[*`]/g, '')

function Due({ id }: { id: string }) {
  const { t, date } = useI18n()
  const p = useProgress()
  const card = p.cards.get(id)
  if (!card || p.suspended.has(id)) return null
  const now = Date.now()
  return <p className="muted small">{card.due < (card.state === 2 ? dayEnd(now) : now) ? t('term.dueNow') : t('term.due', { x: date(card.due, { day: 'numeric', month: 'long' }) })}</p>
}

function Note({ id }: { id: string }) {
  const { t } = useI18n()
  const saved = useProgress().notes.get(id) ?? ''
  const [text, setText] = useState(saved)
  const last = useRef({ text, saved })
  // A note that came from the other device replaces the shown one, unless it is being edited.
  if (saved !== last.current.saved) { if (last.current.text === last.current.saved) setText(saved); last.current.saved = saved }
  last.current.text = text
  useEffect(() => {
    if (text === saved) return
    const w = setTimeout(() => progress.setNote(id, text), 700)
    return () => clearTimeout(w)
  }, [text])
  useEffect(() => () => progress.setNote(id, last.current.text), [id])
  return <Section title={t('term.note')}><textarea className="field" value={text} placeholder={t('term.noteHint')} aria-label={t('term.note')} rows={Math.min(Math.max(text.split('\n').length + Math.floor(text.length / 42), 3), 12)} onChange={(e) => setText(e.target.value)} onBlur={() => progress.setNote(id, text)} />{text && <span className="faint small">{t('term.noteSaved')}</span>}</Section>
}
