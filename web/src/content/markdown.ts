/** The Markdown subset of terms and articles, block for block as MarkdownLite.swift reads it. */
export const CALLOUTS = ['note', 'tip', 'warn', 'analogy', 'summary'] as const
export type Callout = (typeof CALLOUTS)[number]
export type Block =
  | { t: 'heading'; level: number; text: string }
  | { t: 'p' | 'quote' | 'code' | 'formula' | 'diagram'; text: string }
  | { t: 'ul' | 'ol'; items: string[] }
  | { t: 'callout'; kind: Callout; blocks: Block[] }
  | { t: 'table'; head: string[]; rows: string[][] }

const NUMBERED = /^\d+\. (.*)$/
export function parse(text: string): Block[] {
  const lines = text.replace(/\r\n/g, '\n').split('\n')
  let i = 0
  const line = () => lines[i]!.trim()
  const more = () => i < lines.length
  const blocks = (end: string | null): Block[] => {
    const out: Block[] = []
    let para: string[] = []
    const flush = () => {
      if (!para.length) return
      const whole = para.join('\n')
      const formula = /^`([^`\n]+)`$/.exec(whole)
      out.push(formula ? { t: 'formula', text: formula[1]! } : { t: 'p', text: whole })
      para = []
    }
    while (more()) {
      const l = line()
      if (end && l === end) { i++; break }
      const heading = /^(#{1,3}) (.*)$/.exec(l)
      const callout = l.startsWith(':::') ? CALLOUTS.find((k) => k === l.slice(3)) : undefined
      const diagram = /^\{\{diagram:(.+)\}\}$/.exec(l)
      if (!l) { flush(); i++ }
      else if (l.startsWith('```')) {
        flush(); i++
        const code: string[] = []
        while (more() && !line().startsWith('```')) code.push(lines[i++]!)
        i++
        out.push({ t: 'code', text: code.join('\n') })
      } else if (callout) { flush(); i++; out.push({ t: 'callout', kind: callout, blocks: blocks(':::') }) }
      else if (heading) { flush(); out.push({ t: 'heading', level: heading[1]!.length, text: heading[2]! }); i++ }
      else if (diagram) { flush(); out.push({ t: 'diagram', text: diagram[1]!.trim() }); i++ }
      else if (l.startsWith('|')) {
        flush()
        const rows: string[][] = []
        while (more() && line().startsWith('|')) {
          const row = line().replace(/^\|/, '').replace(/\|$/, '').split('|').map((c) => c.trim())
          if (!row.every((c) => /^[-:]+$/.test(c))) rows.push(row)
          i++
        }
        if (rows[0]) out.push({ t: 'table', head: rows[0], rows: rows.slice(1) })
      } else if (l.startsWith('> ')) {
        flush()
        const quote: string[] = []
        while (more() && line().startsWith('>')) { quote.push(line().slice(1).trim()); i++ }
        out.push({ t: 'quote', text: quote.join('\n') })
      } else if (l.startsWith('- ')) {
        flush()
        const items: string[] = []
        while (more() && line().startsWith('- ')) { items.push(line().slice(2)); i++ }
        out.push({ t: 'ul', items })
      } else if (NUMBERED.test(l)) {
        flush()
        const items: string[] = []
        while (more() && NUMBERED.test(line())) { items.push(NUMBERED.exec(line())![1]!); i++ }
        out.push({ t: 'ol', items })
      } else { para.push(l); i++ }
    }
    flush()
    return out
  }
  return blocks(null)
}

const LINK = /\[\[([^\]|]+)(?:\|([^\]]*))?\]\]/g
/** Text without marks, links replaced by their words: for quizzes and search. */
export const plainText = (text: string, label: (id: string) => string): string =>
  text.replace(LINK, (_, id: string, shown?: string) => shown?.trim() || label(id.trim())).replace(/[*`]/g, '')
export const termLinks = (text: string): string[] => [...new Set([...text.matchAll(LINK)].map((m) => m[1]!.trim()))]

export type Inline = { t: 'text' | 'code'; text: string } | { t: 'b' | 'i'; kids: Inline[] } | { t: 'term'; id: string; text: string | null } | { t: 'link'; url: string; text: string }
const TOKEN = /`([^`]+)`|\[\[([^\]|]+)(?:\|([^\]]*))?\]\]|\[([^\]]+)\]\((https?:\/\/[^)\s]+)\)|\*\*([\s\S]+?)\*\*(?!\*)|\*(?![\s*])([^*]*[^\s*])\*(?!\*)/
export function inline(text: string): Inline[] {
  const out: Inline[] = []
  let rest = text
  for (let m = TOKEN.exec(rest); m; m = TOKEN.exec(rest)) {
    if (m.index) out.push({ t: 'text', text: rest.slice(0, m.index) })
    if (m[1] !== undefined) out.push({ t: 'code', text: m[1] })
    else if (m[2] !== undefined) out.push({ t: 'term', id: m[2].trim(), text: m[3]?.trim() || null })
    else if (m[4] !== undefined) out.push({ t: 'link', text: m[4], url: m[5]! })
    else if (m[6] !== undefined) out.push({ t: 'b', kids: inline(m[6]) })
    else out.push({ t: 'i', kids: inline(m[7]!) })
    rest = rest.slice(m.index + m[0].length)
  }
  if (rest) out.push({ t: 'text', text: rest })
  return out
}
