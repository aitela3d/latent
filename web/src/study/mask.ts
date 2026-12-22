import { plainText } from '../content/markdown'
import type { Content, Term } from '../content'
import type { Lang } from '../prefs'

/** Hides a term's own names in its gist, like AnswerMask.swift: otherwise "gist → term" would contain its answer. */
export const MARK = '•••'
export function maskedGist(term: Term, content: Pick<Content, 'terms'>, lang: Lang): string {
  const text = plainText(term.gist[lang] ?? term.gist.ru, (id) => content.terms.get(id)?.names[0] ?? id)
  return hide(term.exp ? [...term.names, term.exp] : term.names, text)
}
/** Longest names first, so "LoRA weights" is hidden whole. */
export function hide(names: readonly string[], text: string): string {
  return [...names].sort((a, b) => [...b].length - [...a].length).reduce((t, name) => {
    const re = pattern(name)
    return re ? t.replace(re, MARK) : t
  }, text)
}
const cache = new Map<string, RegExp | null>()
function pattern(name: string): RegExp | null {
  let re = cache.get(name)
  if (re === undefined) {
    const words = name.split(/\s+/).filter(Boolean)
    // Whole words only. Names of up to three letters must match the case ("Go" is not "go").
    re = [...name].length < 2 || !words.length ? null : new RegExp(`(?<![\\p{L}\\p{N}])${words.map(word).join('\\s+')}(?![\\p{L}\\p{N}])`, [...name].length > 3 ? 'giu' : 'gu')
    cache.set(name, re)
  }
  return re
}
const escape = (s: string) => s.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&')
/** Russian words also match with other endings: «Эпоха» hides «эпохи». */
function word(w: string): string {
  const last = w.at(-1)!.toLowerCase()
  if ([...w].length < 4 || !/[а-яё]/.test(last)) return escape(w)
  return `${escape('аеёиоуыэюяьй'.includes(last) ? w.slice(0, -1) : w)}[а-яё]{0,3}`
}
