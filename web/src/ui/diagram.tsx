import { useLayoutEffect, useRef, useState, type CSSProperties, type ReactNode } from 'react'
import { firstStep, litAt, stepCount, stepText, type Diagram, type FlowNode, type Layer } from '../content/diagram'
import { retryFiles, useDiagram } from '../content/loader'
import { useI18n } from '../i18n'
import { progress } from '../store'
import { Btn, Icon } from './kit'
import { openTerm } from './term'
import './diagram.css'

type Lit = ReadonlySet<string>
const look = (lit: Lit, id: string, also = false) => (lit.has(id) ? 'ring' : lit.size && !also ? 'dim' : '')
/** A part with a term opens it; the others are plain boxes. */
function Part({ term, className, style, children, id }: { term?: string; className: string; style?: CSSProperties; children: ReactNode; id?: string }) {
  return term
    ? <button type="button" className={className} style={style} data-node={id} onClick={() => openTerm(term)}>{children}</button>
    : <div className={className} style={style} data-node={id}>{children}</div>
}

/* ---- Boxes on a grid with arrows ---- */
interface Box { x: number; y: number; w: number; h: number }
const NARROW = 560
const MIN_CELL = 88
function Flow({ d, lit }: { d: Diagram; lit: Lit }) {
  const { l } = useI18n()
  const ref = useRef<HTMLDivElement>(null)
  const [wide, setWide] = useState(true)
  const [boxes, setBoxes] = useState<{ w: number; h: number; by: Map<string, Box> } | null>(null)
  const nodes = d.nodes ?? []
  const cols = Math.max(...nodes.map((n) => n.x)) + 1
  const rows = Math.max(...nodes.map((n) => n.y)) + 1
  // A wide diagram is turned on its side for a phone: left to right becomes top to bottom.
  const turned = !wide && cols > 3 && rows < cols
  const at = (n: FlowNode) => (turned ? { gridColumn: n.y + 1, gridRow: n.x + 1 } : { gridColumn: n.x + 1, gridRow: n.y + 1 })
  const across = turned ? rows : cols

  useLayoutEffect(() => {
    const el = ref.current!
    const measure = () => {
      setWide(el.parentElement!.clientWidth >= NARROW)
      const by = new Map<string, Box>()
      for (const n of el.querySelectorAll<HTMLElement>('[data-node]')) by.set(n.dataset.node!, { x: n.offsetLeft + n.offsetWidth / 2, y: n.offsetTop + n.offsetHeight / 2, w: n.offsetWidth, h: n.offsetHeight })
      setBoxes({ w: el.offsetWidth, h: el.offsetHeight, by })
    }
    measure()
    const watch = new ResizeObserver(measure)
    watch.observe(el)
    watch.observe(el.parentElement!)
    return () => watch.disconnect()
  }, [turned, l])

  const edges = (d.edges ?? []).flatMap((e) => {
    const a = boxes?.by.get(e.from)
    const b = boxes?.by.get(e.to)
    if (!a || !b) return []
    const dx = b.x - a.x
    const dy = b.y - a.y
    const far = Math.hypot(dx, dy) || 1
    // A pair of opposite arrows is pushed apart.
    const off = d.edges!.some((o) => o.from === e.to && o.to === e.from) ? 7 : 0
    const sx = (-dy / far) * off
    const sy = (dx / far) * off
    const cut = (box: Box) => Math.min(Math.abs(dx) > 0.1 ? (box.w / 2 + 3) / Math.abs(dx) : Infinity, Math.abs(dy) > 0.1 ? (box.h / 2 + 3) / Math.abs(dy) : Infinity, 0.48)
    const p = { x: a.x + sx + dx * cut(a), y: a.y + sy + dy * cut(a) }
    const q = { x: b.x + sx - dx * cut(b), y: b.y + sy - dy * cut(b) }
    const len = Math.hypot(q.x - p.x, q.y - p.y)
    const turn = Math.atan2(q.y - p.y, q.x - p.x)
    const head = [0.45, -0.45].map((s) => `${q.x - 8 * Math.cos(turn + s)},${q.y - 8 * Math.sin(turn + s)}`)
    const text = e.label && l(e.label)
    const flat = Math.abs(dy) < Math.abs(dx) * 0.3
    const top = flat && len < (text?.length ?? 0) * 6.6 + 14 ? Math.max(a.h, b.h) / 2 + 11 : 0
    const on = !lit.size || (lit.has(e.from) && lit.has(e.to))
    return [{ key: `${e.from}>${e.to}`, p, q, len, head, text, label: { x: (p.x + q.x) / 2, y: (p.y + q.y) / 2 - top }, on, hot: on && lit.size > 0, runs: e.animated && on }]
  })
  return (
    <div className="d-scroll">
      <div className="flow" ref={ref} style={{ gridTemplateColumns: `repeat(${across}, minmax(${across > 3 && !wide ? MIN_CELL : 0}px, 1fr))` }}>
        {boxes && (
          <svg width={boxes.w} height={boxes.h} aria-hidden="true">
            {edges.map((e) => (
              <g key={e.key} className={e.hot ? 'hot' : e.on ? '' : 'off'}>
                <line x1={e.p.x} y1={e.p.y} x2={e.q.x} y2={e.q.y} /><polygon points={`${e.q.x},${e.q.y} ${e.head.join(' ')}`} />
                {e.runs && [0, 1].map((k) => { const s = Math.max(e.len / 60, 1.1); return <circle key={k} cx={e.p.x} cy={e.p.y} r="3.2" style={{ '--dx': `${e.q.x - e.p.x}px`, '--dy': `${e.q.y - e.p.y}px`, animationDuration: `${s}s`, animationDelay: `${(-k * s) / 2}s` } as CSSProperties} /> })}
              </g>
            ))}
          </svg>
        )}
        {nodes.map((n) => (
          <Part key={n.id} id={n.id} term={n.termId} className={`box ${n.role ?? 'process'} ${look(lit, n.id)}`} style={at(n)}><b>{l(n.label)}</b>{n.sublabel && <span>{l(n.sublabel)}</span>}</Part>
        ))}
        {edges.map((e) => e.text && <i key={e.key} className={`edge-label ${e.on ? '' : 'dim'}`} style={{ left: e.label.x, top: e.label.y }}>{e.text}</i>)}
      </div>
    </div>
  )
}

/* ---- Layers, at any depth ---- */
const holds = (x: Layer, lit: Lit): boolean => !!x.children?.some((c) => lit.has(c.id) || holds(c, lit))
function LayerBox({ x, lit, under }: { x: Layer; lit: Lit; under: boolean }) {
  const { l } = useI18n()
  const words = <><b>{l(x.label)}</b>{x.sublabel && <span>{l(x.sublabel)}</span>}</>
  return (
    <div className={`box layer ${x.role ?? 'process'} ${look(lit, x.id, under || holds(x, lit))}`}>
      <Part term={x.termId} className="layer-head">{words}</Part>
      {!!x.children?.length && <div className="layer-kids">{x.children.map((c) => <LayerBox key={c.id} x={c} lit={lit} under={under || lit.has(x.id)} />)}</div>}
    </div>
  )
}

/* ---- One frame at a time ---- */
function Sequence({ d, index }: { d: Diagram; index: number }) {
  const { l } = useI18n()
  const f = d.frames?.[index]
  if (!f) return null
  return (
    <div className="stack sequence">
      <div className="frames" aria-hidden="true">{d.frames!.map((x, i) => <i key={x.id} className={i <= index ? 'on' : ''} />)}</div>
      <h3>{l(f.label)}</h3>
      {f.progress !== undefined && <div className="track-bar"><span style={{ transform: `scaleX(${Math.min(Math.max(f.progress, 0.02), 1)})` }} /></div>}
      {!!f.items?.length && <div className="tags">{f.items.map((x) => <Part key={x.id} term={x.termId} className={`piece ${x.highlight ? 'on' : ''}`}>{l(x.label)}</Part>)}</div>}
    </div>
  )
}

/* ---- Rows by columns ---- */
function Matrix({ d, lit }: { d: Diagram; lit: Lit }) {
  const { l, t } = useI18n()
  const rows = d.rows ?? []
  const cols = d.columns ?? []
  const cells = new Map((d.cells ?? []).map((c) => [`${c.row}|${c.column}`, c]))
  const some = (list: { id: string }[]) => list.some((x) => lit.has(x.id))
  const rowOn = (id: string) => !some(rows) || lit.has(id)
  const colOn = (id: string) => !some(cols) || lit.has(id)
  const name = (x: { label: Diagram['title']; termId?: string }) => <Part term={x.termId} className="axis">{l(x.label)}</Part>
  return (
    <div className="d-scroll" tabIndex={0}>
      <table className={`matrix ${cols.length < 5 ? 'few' : ''}`}>
        <thead><tr><td />{cols.map((c) => <th key={c.id} scope="col" className={colOn(c.id) ? '' : 'dim'}>{name(c)}</th>)}</tr></thead>
        <tbody>{rows.map((r) => (
          <tr key={r.id}><th scope="row"><div className={rowOn(r.id) ? '' : 'dim'}>{name(r)}</div></th>{cols.map((c) => {
            const x = cells.get(`${r.id}|${c.id}`)
            return <td key={c.id} className={rowOn(r.id) && colOn(c.id) ? (lit.size ? 'ring' : '') : 'dim'}><Part term={x?.termId} className="cell">
              {x?.mark && <span className={`mark ${x.mark}`} role="img" aria-label={t(`mark.${x.mark}`)}>{x.mark === 'yes' ? <Icon name="check" size={17} /> : x.mark === 'no' ? <Icon name="minus" size={15} /> : <i />}</span>}
              {x?.label && <span>{l(x.label)}</span>}
            </Part></td>
          })}</tr>
        ))}</tbody>
      </table>
    </div>
  )
}

/* ---- Bars ---- */
function Compare({ d, lit }: { d: Diagram; lit: Lit }) {
  const { l, num } = useI18n()
  const items = d.items ?? []
  const top = Math.max(...items.map((x) => x.value), 0.0001)
  return <div className="stack bars">{items.map((x) => (
    <Part key={x.id} term={x.termId} className={`bar-row ${lit.size && !lit.has(x.id) ? 'dim' : ''} ${lit.has(x.id) ? 'hot' : ''}`}>
      <span className="row between"><b>{l(x.label)}</b><span className="num strong">{x.valueLabel ? l(x.valueLabel) : num(x.value, 2)}{d.unit && `\u00A0${l(d.unit)}`}</span></span>
      <span className={`track-bar ${x.role ?? 'process'}`}><span style={{ transform: `scaleX(${Math.max(x.value / top, 0.015)})` }} /></span>
    </Part>
  ))}</div>
}

function Canvas({ d, index }: { d: Diagram; index: number }) {
  const lit = litAt(d, index)
  switch (d.type) {
    case 'flow': return <Flow d={d} lit={lit} />
    case 'stack': return <div className="stack sm">{d.layers?.map((x) => <LayerBox key={x.id} x={x} lit={lit} under={false} />)}</div>
    case 'compare': return <Compare d={d} lit={lit} />
    case 'sequence': return <Sequence d={d} index={index} />
    case 'matrix': return <Matrix d={d} lit={lit} />
  }
}

/** The diagram, its buttons and the text of the step. The buttons stand above the text, so they never move under the finger. */
export function DiagramPlayer({ d, captionAbove }: { d: Diagram; captionAbove?: boolean }) {
  const { t, lang } = useI18n()
  const first = firstStep(d)
  const last = stepCount(d) - 1
  const [index, setIndex] = useState(first)
  const step = (i: number) => { setIndex(i); if (i === last) progress.finishDiagram(d.id) }
  return (
    <div className="stack player">
      <Canvas d={d} index={index} />
      {last >= 0 && (
        <div className="row">
          <Btn icon="back" aria-label={t('dia.prev')} disabled={index <= first} onClick={() => step(index - 1)} />
          <span className="muted small grow center">{index < 0 ? t('dia.overview') : t('dia.step', { a: index + 1, b: last + 1 })}</span>
          {index < last ? <Btn kind="primary" onClick={() => step(index + 1)}>{t('dia.next')}</Btn> : <Btn onClick={() => step(first)}>{t('dia.again')}</Btn>}
        </div>
      )}
      <p aria-live="polite" className="step-text">{index < 0 && captionAbove ? t('dia.start') : stepText(d, index, lang)}</p>
    </div>
  )
}
export function FileState({ failed }: { failed: boolean }) {
  const { t } = useI18n()
  return failed ? <div className="empty"><p className="muted">{t('fatal.text')}</p><Btn onClick={retryFiles}>{t('fatal.retry')}</Btn></div> : <p className="muted small loading">{t('loading')}</p>
}
/** A diagram inside an article. */
export function DiagramFigure({ id }: { id: string }) {
  const { l } = useI18n()
  const d = useDiagram(id)
  return <figure className="card stack">{d ? <><figcaption><h3>{l(d.title)}</h3></figcaption><DiagramPlayer d={d} /></> : <FileState failed={d === null} />}</figure>
}
