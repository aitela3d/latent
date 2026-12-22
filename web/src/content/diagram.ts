import { pick, type L10n } from './index'
import type { Lang } from '../prefs'

export type Role = 'input' | 'process' | 'model' | 'output' | 'note'
export interface FlowNode { id: string; label: L10n; sublabel?: L10n; role?: Role; x: number; y: number; termId?: string }
export interface FlowEdge { from: string; to: string; animated?: boolean; label?: L10n }
export interface Layer { id: string; label: L10n; sublabel?: L10n; role?: Role; termId?: string; children?: Layer[] }
export interface Axis { id: string; label: L10n; termId?: string }
export interface Cell { row: string; column: string; mark?: 'yes' | 'no' | 'partial'; label?: L10n; termId?: string }
export interface Frame { id: string; label: L10n; text: L10n; progress?: number; items?: { id: string; label: L10n; termId?: string; highlight?: boolean }[] }
export interface Bar { id: string; label: L10n; value: number; role?: Role; valueLabel?: L10n; termId?: string }
export interface Diagram {
  id: string; category: string; type: 'flow' | 'stack' | 'sequence' | 'matrix' | 'compare'; title: L10n; caption: L10n
  nodes?: FlowNode[]; edges?: FlowEdge[]; layers?: Layer[]; frames?: Frame[]; rows?: Axis[]; columns?: Axis[]; cells?: Cell[]; unit?: L10n; items?: Bar[]
  steps?: { highlight: string[]; text: L10n }[]
}

/** Step rules of the Mac app: a sequence walks its frames, the other types open with an overview (−1). */
export const stepCount = (d: Diagram) => (d.type === 'sequence' ? d.frames?.length : d.steps?.length) ?? 0
export const firstStep = (d: Diagram) => (d.type === 'sequence' ? 0 : -1)
export const litAt = (d: Diagram, i: number): ReadonlySet<string> => new Set(d.type === 'sequence' ? [] : d.steps?.[i]?.highlight)
export const stepText = (d: Diagram, i: number, lang: Lang): string => {
  const x = d.type === 'sequence' ? d.frames?.[i]?.text : d.steps?.[i]?.text
  return pick(x ?? d.caption, lang)
}
