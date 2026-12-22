import { useSyncExternalStore } from 'react'
import { title, type Term } from '../content'
import { useContent, useTermText } from '../content/loader'
import { useI18n } from '../i18n'
import { go } from '../router'
import { progress, useProgress } from '../store'
import type { TermStatus } from '../store/progress'
import { Btn, Chip, Dialog, Icon, toast } from './kit'
import { Markdown, Rich } from './rich'

export const Dots = ({ level, label }: { level: number; label: string }) => <span className="dots" role="img" aria-label={label}>{[1, 2, 3].map((n) => <i key={n} className={n <= level ? 'on' : ''} />)}</span>
export function StatusChip({ status }: { status: TermStatus }) {
  const { t } = useI18n()
  return <Chip kind={status === 'mastered' ? 'good' : status === 'new' ? undefined : 'accent'}>{t(`status.${status}`)}</Chip>
}
/** The expansion, or in Russian the translation. */
export const useUnder = () => { const { lang } = useI18n(); return (x: Term) => x.exp ?? (lang === 'ru' ? x.tr : undefined) }

export function TermRow({ term, note }: { term: Term; note?: string }) {
  const { t } = useI18n()
  const p = useProgress()
  const under = useUnder()(term)
  const status = p.status(term.id)
  return (
    <a className="li" href={`#/term/${term.id}`}>
      <span className="grow"><span className={`strong ${term.mono ? 'mono' : ''}`}>{title(term)}</span>{(note ?? under) && <span className="muted small cut" style={{ display: 'block' }}>{note ?? under}</span>}</span>
      {status !== 'new' && <StatusChip status={status} />}
      <Dots level={term.level} label={t(`level.${Math.min(Math.max(term.level, 1), 3) as 1 | 2 | 3}`)} />
      <Icon name="next" size={16} />
    </a>
  )
}
export const TermList = ({ terms }: { terms: readonly Term[] }) => <div className="list">{terms.map((x) => <TermRow key={x.id} term={x} />)}</div>
export const TermTags = ({ terms }: { terms: readonly Term[] }) => <div className="tags">{terms.map((x) => <a key={x.id} className="tag" href={`#/term/${x.id}`}>{x.names[0]}</a>)}</div>

/** Puts a term at the head of the queue, or says that it is there. */
export function StudyBtn({ id }: { id: string }) {
  const { t } = useI18n()
  const p = useProgress()
  if (p.status(id) !== 'new') return null
  return p.shared.priorityTermIds.includes(id)
    ? <Btn icon="check" disabled>{t('term.queued')}</Btn>
    : <Btn icon="plus" onClick={() => { if (p.queue([id])) toast(t('term.added')) }}>{t('term.study')}</Btn>
}
export function StarBtn({ id }: { id: string }) {
  const { t } = useI18n()
  const on = useProgress().favorites.has(id)
  return <Btn icon="star" kind="plain" className={on ? 'starred accent' : ''} aria-pressed={on} aria-label={t(on ? 'term.unfavorite' : 'term.favorite')} onClick={() => progress.setFavorite(id, !on)} />
}

/* ---- A quick look at a term from an article or a diagram ---- */
let shown: string | null = null
const subs = new Set<() => void>()
export function openTerm(id: string | null) { shown = id; subs.forEach((f) => f()) }
export function TermSheet() {
  const id = useSyncExternalStore((f) => (subs.add(f), () => subs.delete(f)), () => shown)
  const term = useContent().terms.get(id ?? '')
  return term ? <Dialog open sheet onClose={() => openTerm(null)} label={title(term)} key={term.id}><SheetBody term={term} /></Dialog> : null
}
function SheetBody({ term }: { term: Term }) {
  const { t, l, lang } = useI18n()
  const text = useTermText(term, lang)
  return (<>
    <div className="row" style={{ alignItems: 'flex-start' }}>
      <div className="grow"><h1 className={term.mono ? 'mono' : ''} style={{ fontSize: 23 }}>{title(term)}</h1>{term.exp && <p className="muted">{term.exp}</p>}{lang === 'ru' && term.tr && <p className="faint small">{term.tr}</p>}</div>
      <StarBtn id={term.id} />
    </div>
    <p className="gist" style={{ fontSize: 17 }}><Rich text={l(term.gist)} self={term.id} /></p>
    {text?.example && <div className="stack xs"><span className="caps">{t('term.example')}</span><Markdown text={text.example} self={term.id} className="small" /></div>}
    <div className="row"><a className="btn primary grow" href={`#/term/${term.id}`} onClick={(e) => { e.preventDefault(); openTerm(null); go(`term/${term.id}`) }}>{t('open')}</a><StudyBtn id={term.id} /></div>
  </>)
}
