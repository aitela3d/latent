import { useEffect, useMemo, useRef, useState } from 'react'
import type { Article } from '../content'
import { useArticleBody, useContent } from '../content/loader'
import { useI18n } from '../i18n'
import { usePrefs } from '../prefs'
import { progress, useProgress } from '../store'
import { Btn, Chip, Icon, Page, Section, toast } from '../ui/kit'
import { FileState } from '../ui/diagram'
import { topicIcon } from '../ui/icons'
import { Markdown } from '../ui/rich'
import { Dots, TermTags } from '../ui/term'
import { Missing } from './Topics'

export function ArticleList({ articles }: { articles: readonly Article[] }) {
  const { t, lang, count } = useI18n()
  const p = useProgress()
  return <div className="list">{articles.map((a) => (
    <a key={a.id} className="li" href={`#/article/${a.id}`}>
      <span className="grow stack xs"><span className="strong" style={{ lineHeight: 1.3 }}>{a[lang].title}</span><span className="muted small two">{a[lang].summary}</span><span className="row faint small" style={{ gap: 8 }}><Dots level={a.level} label={t(`level.${a.level as 1 | 2 | 3}`)} />{count('minutes', a[lang].minutes)}</span></span>
      {p.read.has(a.id) && <span style={{ color: 'var(--good)' }} role="img" aria-label={t('read.read')}><Icon name="check" /></span>}
      <Icon name="next" size={16} />
    </a>
  ))}</div>
}

export function ArticlesScreen() {
  const { t, l, count } = useI18n()
  const content = useContent()
  return (
    <Page title={t('nav.articles')} sub={count('articles', content.articles.size)}>
      {content.categories.map((c) => ({ c, list: content.articlesIn(c.id) })).filter((x) => x.list.length).map(({ c, list }) => (
        <section key={c.id} className="stack sm"><h2 className="row"><span className="lead"><Icon name={topicIcon(c.id)} /></span>{l(c.name)}</h2><ArticleList articles={list} /></section>
      ))}
    </Page>
  )
}

const DONE_AT = 0.9
const DONE_AFTER = 30_000
export function ArticleScreen({ id }: { id: string }) {
  const a = useContent().articles.get(id)
  return a ? <Reader a={a} key={id} /> : <Missing up="articles" />
}

function Reader({ a }: { a: Article }) {
  const { t, l, lang, count, num } = useI18n()
  const content = useContent()
  const p = useProgress()
  const { font } = usePrefs()
  const body = useArticleBody(a.cat, a.id, lang)
  const ref = useRef<HTMLDivElement>(null)
  const [share, setShare] = useState(0)
  const ready = !!body
  useEffect(() => {
    if (!ready) return
    const scroller = ref.current!.closest('main')!
    const opened = Date.now()
    let top = 0
    let done: ReturnType<typeof setTimeout> | undefined
    progress.openArticle(a.id)
    const look = () => {
      const text = ref.current
      if (!text) return
      const box = text.getBoundingClientRect()
      const seen = Math.min(Math.max((scroller.clientHeight - box.top) / Math.max(box.height, 1), 0), 1)
      setShare(seen)
      top = Math.max(top, seen)
      // Read means scrolled to the end, and not in a couple of seconds.
      if (top >= DONE_AT && !done) done = setTimeout(() => progress.readArticle(a.id), Math.max(DONE_AFTER - (Date.now() - opened), 0))
    }
    look()
    const save = () => progress.openArticle(a.id, top)
    scroller.addEventListener('scroll', look, { passive: true })
    document.addEventListener('visibilitychange', save)
    return () => { scroller.removeEventListener('scroll', look); document.removeEventListener('visibilitychange', save); clearTimeout(done); save() }
  }, [a.id, ready])
  const terms = useMemo(() => a.terms.flatMap((x) => content.terms.get(x) ?? []), [a, content])
  const fresh = terms.filter((x) => p.status(x.id) === 'new' && !p.shared.priorityTermIds.includes(x.id))
  const all = content.articlesIn(a.cat)
  const next = all[all.indexOf(a) + 1]
  const cat = content.category(a.cat)
  return (<>
    <div className="read-line" aria-hidden="true"><span style={{ transform: `scaleX(${share})` }} /></div>
    <Page up="articles" title={a[lang].title}>
      <div className="tags" style={{ gap: 6, marginTop: -8 }}>
        {cat && <Chip kind="accent" icon={topicIcon(cat.id)}><span className="cut">{l(cat.name)}</span></Chip>}
        <Chip icon="clock">{t('read.minutes', { x: num(a[lang].minutes) })}</Chip>
        {p.read.has(a.id) && <Chip kind="good" icon="check">{t('read.read')}</Chip>}
      </div>
      <div ref={ref}>{body ? <Markdown text={body} className={`reader ${font}`} /> : <FileState failed={body === null} />}</div>
      {terms.length > 0 && (
        <Section title={t('read.terms')}>
          <TermTags terms={terms} />
          {fresh.length ? <Btn icon="plus" onClick={() => { const n = progress.queue(fresh.map((x) => x.id)); toast(t('read.addedMany', { x: num(n) })) }}>{t('read.addAll')}</Btn> : <p className="muted small">{t('read.allQueued')}</p>}
        </Section>
      )}
      {next && <a className="card stack xs" href={`#/article/${next.id}`}><span className="caps">{t('read.next')}</span><h3>{next[lang].title}</h3><span className="muted small">{count('minutes', next[lang].minutes)}</span></a>}
    </Page>
  </>)
}
