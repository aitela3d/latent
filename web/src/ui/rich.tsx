import { useMemo, type ReactNode } from 'react'
import { useI18n } from '../i18n'
import { inline, parse, type Block, type Callout, type Inline } from '../content/markdown'
import { useContent } from '../content/loader'
import { DiagramFigure } from './diagram'
import { Icon, type IconName } from './icons'
import { openTerm } from './term'

/** One line of text with marks and links to terms. A term cannot be a link to itself. */
export function Rich({ text, self }: { text: string; self?: string }) {
  const content = useContent()
  const draw = (parts: Inline[]): ReactNode => parts.map((x, i) => {
    switch (x.t) {
      case 'text': return x.text
      case 'code': return <code key={i}>{x.text}</code>
      case 'b': return <strong key={i}>{draw(x.kids)}</strong>
      case 'i': return <em key={i}>{draw(x.kids)}</em>
      case 'link': return <a key={i} href={x.url} target="_blank" rel="noreferrer">{x.text}</a>
      case 'term': {
        const term = content.terms.get(x.id)
        const label = x.text ?? term?.names[0] ?? x.id
        return term && x.id !== self ? <a key={i} href={`#/term/${x.id}`} className="term-link" onClick={(e) => { e.preventDefault(); openTerm(x.id) }}>{label}</a> : <span key={i}>{label}</span>
      }
    }
  })
  return <>{draw(inline(text))}</>
}

const SIGN: Record<Callout, IconName> = { note: 'info', tip: 'tip', warn: 'warn', analogy: 'quote', summary: 'sum' }
function Blocks({ blocks, self }: { blocks: Block[]; self?: string }) {
  const { t } = useI18n()
  const line = (text: string) => <Rich text={text} self={self} />
  return <>{blocks.map((b, i) => {
    switch (b.t) {
      case 'heading': return b.level < 3 ? <h2 key={i}>{line(b.text)}</h2> : <h3 key={i}>{line(b.text)}</h3>
      case 'p': return <p key={i} className="lines">{line(b.text)}</p>
      case 'quote': return <blockquote key={i} className="lines">{line(b.text)}</blockquote>
      case 'code': return <pre key={i} tabIndex={0}>{b.text}</pre>
      case 'formula': return <p key={i} className="formula">{b.text}</p>
      case 'diagram': return <DiagramFigure key={i} id={b.text} />
      case 'ul': return <ul key={i}>{b.items.map((x, k) => <li key={k}>{line(x)}</li>)}</ul>
      case 'ol': return <ol key={i}>{b.items.map((x, k) => <li key={k}>{line(x)}</li>)}</ol>
      case 'callout': return <div key={i} className={`callout ${b.kind}`}><div className="row"><Icon name={SIGN[b.kind]} size={17} />{t(`call.${b.kind}`)}</div><Blocks blocks={b.blocks} self={self} /></div>
      case 'table': return <div key={i} className="table" tabIndex={0}><table><thead><tr>{b.head.map((h, k) => <th key={k}>{line(h)}</th>)}</tr></thead><tbody>{b.rows.map((r, k) => <tr key={k}>{r.map((c, n) => <td key={n}>{line(c)}</td>)}</tr>)}</tbody></table></div>
    }
  })}</>
}
export function Markdown({ text, self, className = '' }: { text: string; self?: string; className?: string }) {
  const blocks = useMemo(() => parse(text), [text])
  return <div className={`rich ${className}`}><Blocks blocks={blocks} self={self} /></div>
}
