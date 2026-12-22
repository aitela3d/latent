import { useState } from 'react'
import { trackTerms, type Track } from '../content'
import { useContent } from '../content/loader'
import { useI18n } from '../i18n'
import { progress, useProgress } from '../store'
import { start } from '../study/current'
import { Bar, Btn, Chip, Empty, Icon, Page, Seg, Switch, toast } from '../ui/kit'
import { topicIcon } from '../ui/icons'
import { TermList } from '../ui/term'
import { ArticleList } from './Articles'
import { DiagramList } from './Diagrams'
import { learnedIn } from './Today'

export function TopicsScreen() {
  const { t, l, num, count } = useI18n()
  const content = useContent()
  const p = useProgress()
  return (
    <Page title={t('nav.topics')} sub={t('topics.sub', { terms: count('terms', content.activeTerms), x: num(content.categories.length) })}>
      {content.tracks.map((x) => <TrackCard key={x.id} track={x} />)}
      <div className="list">{content.categories.map((c) => {
        const { total, learned } = learnedIn(content, p, c.id)
        return (
          <a key={c.id} className="li" href={`#/topic/${c.id}`}>
            <span className="badge"><Icon name={topicIcon(c.id)} size={22} /></span>
            <span className="grow stack xs"><span className="strong" style={{ lineHeight: 1.3 }}>{l(c.name)}</span><span className="muted small">{count('terms', total)}{learned > 0 && ` · ${t('today.learnedOf', { a: num(learned), b: num(total) })}`}</span>{learned > 0 && <Bar value={learned / total} />}{p.shared.focusCategoryIds.includes(c.id) && <span className="row" style={{ marginTop: 4 }}><Chip kind="accent">{t('topics.inFocus')}</Chip></span>}</span>
            <Icon name="next" size={16} />
          </a>
        )
      })}</div>
    </Page>
  )
}

export function TrackCard({ track }: { track: Track }) {
  const { t, l } = useI18n()
  const p = useProgress()
  const ids = trackTerms(track)
  const started = ids.filter((id) => p.cards.has(id)).length
  return (
    <a className="card stack sm" href={`#/track/${track.id}`}>
      <span className="row between"><span className="caps">{t('track.caption')}</span>{p.shared.trackId === track.id && <Chip kind="accent" icon="check">{t('track.on')}</Chip>}</span>
      <span className="row"><span className="badge"><Icon name="track" size={22} /></span><h3 className="grow">{l(track.name)}</h3><Icon name="next" size={16} /></span>
      <Bar value={started / Math.max(ids.length, 1)} />
      <TrackLine ids={ids} />
    </a>
  )
}
function TrackLine({ ids }: { ids: string[] }) {
  const { t, num } = useI18n()
  const p = useProgress()
  const known = ids.filter((id) => ['known', 'mastered'].includes(p.status(id))).length
  return <span className="muted small">{t('track.progress', { a: num(ids.filter((id) => p.cards.has(id)).length), b: num(ids.length), c: num(known) })}</span>
}

export function TrackScreen({ id }: { id: string }) {
  const { t, l, num, count } = useI18n()
  const content = useContent()
  const p = useProgress()
  const track = content.track(id)
  if (!track) return <Missing up="topics" />
  const ids = trackTerms(track)
  const left = ids.filter((x) => !p.cards.has(x)).length
  const on = p.shared.trackId === id
  return (
    <Page up="topics" title={l(track.name)} sub={l(track.description)}>
      <section className="card stack">
        <div className="stack sm"><Bar value={1 - left / Math.max(ids.length, 1)} /><TrackLine ids={ids} /></div>
        <label className="row"><span className="grow"><span className="strong">{t('track.first')}</span><span className="muted small" style={{ display: 'block' }}>{left ? t('track.estimate', { terms: count('terms', left), x: num(p.shared.newPerDay), days: count('days', Math.ceil(left / p.shared.newPerDay)) }) : t('track.allStarted')}</span></span>
          <Switch label={t('track.first')} value={on} onChange={(v) => { progress.set('trackId', v ? id : ''); toast(t(v ? 'track.on' : 'track.off')) }} /></label>
        <Btn kind="primary" icon="play" onClick={() => { if (!start({ terms: ids })) toast(t('topics.nothingNow')) }}>{t('track.only')}</Btn>
      </section>
      {track.sections.map((s) => <section key={s.name.ru} className="stack sm"><h2>{l(s.name)}</h2><TermList terms={s.termIds.flatMap((x) => content.terms.get(x) ?? [])} /></section>)}
    </Page>
  )
}

/** What the lists of a topic were set to, for the way back. */
const remembered = new Map<string, unknown>()
function useKept<T>(key: string, start: T): [T, (v: T) => void] {
  const [v, set] = useState<T>(() => (remembered.has(key) ? (remembered.get(key) as T) : start))
  return [v, (x) => { remembered.set(key, x); set(x) }]
}

export function TopicScreen({ id }: { id: string }) {
  const { t, l, num } = useI18n()
  const content = useContent()
  const p = useProgress()
  const [tab, setTab] = useKept<'terms' | 'articles' | 'diagrams'>(`${id}/tab`, 'terms')
  const c = content.category(id)
  if (!c) return <Missing up="topics" />
  const { total, learned, mastered } = learnedIn(content, p, id)
  const focus = p.shared.focusCategoryIds
  const on = focus.includes(id)
  return (
    <Page up="topics" title={l(c.name)} sub={l(c.description)}>
      <div className="stack sm"><Bar value={total ? learned / total : 0} /><span className="muted small">{t('topics.progress', { a: num(learned), b: num(mastered) })}</span></div>
      <div className="row">
        <span className="grow"><Btn kind="primary" icon="play" onClick={() => { if (!start({ terms: content.termsIn(id).map((x) => x.id) })) toast(t('topics.nothingNow')) }}>{t('topics.studyNow')}</Btn></span>
        <Btn on={on} icon={on ? 'check' : 'plus'} aria-pressed={on} onClick={() => progress.set('focusCategoryIds', on ? focus.filter((x) => x !== id) : [...focus, id])}>{t(on ? 'topics.inFocus' : 'topics.focus')}</Btn>
      </div>
      {content.tracks.filter((x) => x.categoryId === id).map((x) => <TrackCard key={x.id} track={x} />)}
      <Seg label={l(c.name)} value={tab} onChange={setTab} options={[{ value: 'terms', label: t('topics.terms') }, { value: 'articles', label: t('nav.articles') }, { value: 'diagrams', label: t('nav.diagrams') }]} />
      {tab === 'terms' && <Terms cat={id} />}
      {tab === 'articles' && (content.articlesIn(id).length ? <ArticleList articles={content.articlesIn(id)} /> : <Empty icon="articles" title={t('topics.noArticles')} />)}
      {tab === 'diagrams' && (content.diagramsIn(id).length ? <DiagramList diagrams={content.diagramsIn(id)} /> : <Empty icon="diagrams" title={t('topics.noDiagrams')} />)}
    </Page>
  )
}

function Terms({ cat }: { cat: string }) {
  const { t, l, num, lang } = useI18n()
  const content = useContent()
  const [level, setLevel] = useKept(`${cat}/level`, 0)
  const [az, setAz] = useKept(`${cat}/az`, false)
  const groups = content.category(cat)!.subcategories.map((s) => {
    const terms = content.termsInSub(cat, s.id).filter((x) => !level || x.level === level)
    return { s, terms: az ? terms.sort((a, b) => a.names[0]!.localeCompare(b.names[0]!, lang, { sensitivity: 'base' })) : terms }
  }).filter((g) => g.terms.length)
  return (<>
    <div className="stack sm">
      <Seg label={t('topics.terms')} value={level} onChange={setLevel} options={[{ value: 0, label: t('topics.all') }, { value: 1, label: t('level.1') }, { value: 2, label: t('level.2') }, { value: 3, label: t('level.3') }]} />
      <Seg label={t('topics.order')} value={az} onChange={setAz} options={[{ value: false, label: t('topics.order') }, { value: true, label: t('topics.alphabet') }]} />
    </div>
    {!groups.length && <Empty title={t('topics.noMatches')} />}
    {groups.map(({ s, terms }) => <section key={s.id} className="stack sm"><h2 className="caps">{l(s.name)} · {num(terms.length)}</h2><TermList terms={terms} /></section>)}
  </>)
}
export function Missing({ up }: { up: string }) {
  const { t } = useI18n()
  return <Page up={up}><Empty title={t('notFound')}>{t('notFoundHint')}</Empty></Page>
}
