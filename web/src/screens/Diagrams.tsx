import type { DiagramHead } from '../content'
import { useContent, useDiagram } from '../content/loader'
import { useI18n } from '../i18n'
import { useProgress } from '../store'
import { Chip, Icon, Page } from '../ui/kit'
import { DiagramPlayer, FileState } from '../ui/diagram'
import { topicIcon } from '../ui/icons'
import { Missing } from './Topics'

export function DiagramList({ diagrams }: { diagrams: readonly DiagramHead[] }) {
  const { t, l } = useI18n()
  const p = useProgress()
  return <div className="list">{diagrams.map((d) => (
    <a key={d.id} className="li" href={`#/diagram/${d.id}`}>
      <span className="lead"><Icon name="diagrams" /></span>
      <span className="grow"><span className="strong" style={{ lineHeight: 1.3, display: 'block' }}>{l(d.title)}</span><span className="muted small two">{l(d.caption)}</span></span>
      {p.diagrams.has(d.id) && <span style={{ color: 'var(--good)' }} role="img" aria-label={t('dia.done')}><Icon name="check" /></span>}
      <Icon name="next" size={16} />
    </a>
  ))}</div>
}
export function DiagramsScreen() {
  const { t, l } = useI18n()
  const content = useContent()
  return (
    <Page up="more" title={t('nav.diagrams')} sub={t('dia.sub')}>
      {content.categories.map((c) => ({ c, list: content.diagramsIn(c.id) })).filter((x) => x.list.length).map(({ c, list }) => (
        <section key={c.id} className="stack sm"><h2 className="row"><span className="lead"><Icon name={topicIcon(c.id)} /></span>{l(c.name)}</h2><DiagramList diagrams={list} /></section>
      ))}
    </Page>
  )
}
export function DiagramScreen({ id }: { id: string }) {
  const { t, l } = useI18n()
  const content = useContent()
  const p = useProgress()
  const head = content.diagrams.get(id)
  const d = useDiagram(id)
  if (!head) return <Missing up="diagrams" />
  const cat = content.category(head.cat)
  return (
    <Page up="diagrams" title={l(head.title)} sub={l(head.caption)}>
      <div className="tags" style={{ gap: 6, marginTop: -8 }}>{cat && <Chip kind="accent" icon={topicIcon(cat.id)}><span className="cut">{l(cat.name)}</span></Chip>}{p.diagrams.has(id) && <Chip kind="good" icon="check">{t('dia.done')}</Chip>}</div>
      <div className="card">{d ? <DiagramPlayer d={d} captionAbove key={id} /> : <FileState failed={d === null} />}</div>
    </Page>
  )
}
