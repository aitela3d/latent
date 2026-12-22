import { getPrefs, usePrefs, type Lang } from '../prefs'
import { pick, type L10n } from '../content'
import { DICT } from './dict'

export type Key = keyof typeof DICT
export type Vars = Record<string, string | number>
const locale = (lang: Lang) => (lang === 'ru' ? 'ru-RU' : 'en-US')

/** {name} takes a value, {n|один|два|пять} or {n|one|many} the form for the number n. */
export function format(lang: Lang, text: string, vars: Vars = {}): string {
  return text.replace(/\{(\w+)((?:\|[^|}]*)*)\}/g, (_, name: string, forms: string) => {
    const v = vars[name]
    if (!forms) return String(v ?? '')
    const list = forms.slice(1).split('|')
    const rule = new Intl.PluralRules(lang).select(Number(v))
    return (rule === 'one' ? list[0] : rule === 'few' ? list[1] : list.at(-1)) ?? ''
  })
}
export const translate = (lang: Lang, key: Key, vars?: Vars): string => format(lang, DICT[key][lang === 'ru' ? 0 : 1], vars)
export const t = (key: Key, vars?: Vars): string => translate(getPrefs().lang, key, vars)

const MONTHS = ['январь', 'февраль', 'март', 'апрель', 'май', 'июнь', 'июль', 'август', 'сентябрь', 'октябрь', 'ноябрь', 'декабрь']
export function i18n(lang: Lang) {
  const num = (x: number, digits = 0) => x.toLocaleString(locale(lang), { maximumFractionDigits: digits })
  const tr = (key: Key, vars?: Vars) => translate(lang, key, vars)
  return {
    lang,
    other: (lang === 'ru' ? 'en' : 'ru') as Lang,
    t: tr,
    l: (x: L10n) => pick(x, lang),
    num,
    /** "5 терминов". */
    count: (what: 'terms' | 'articles' | 'diagrams' | 'minutes' | 'days', n: number) => tr(`n.${what}`, { n, x: num(n) }),
    percent: (x: number) => x.toLocaleString(locale(lang), { style: 'percent', maximumFractionDigits: 0 }),
    date: (ms: number, o: Intl.DateTimeFormatOptions) => new Date(ms).toLocaleDateString(locale(lang), o),
    /** «декабрь 2026» from "2026-12". */
    month: (asOf: string) => {
      const [y, m] = asOf.split('-').map(Number)
      return !m ? asOf : lang === 'ru' ? `${MONTHS[m - 1]} ${y}` : new Date(y!, m - 1).toLocaleDateString('en-US', { month: 'long', year: 'numeric' })
    },
    /** «10 мин», «3 дн», «2 мес». */
    span: (ms: number) => {
      const min = Math.max(ms / 60_000, 1)
      const days = min / 1440
      const x = (n: number) => ({ x: num(Math.round(n)) })
      return min < 60 ? tr('int.min', x(min)) : days < 1 ? tr('int.hour', x(min / 60)) : days < 30 ? tr('int.day', x(days)) : days < 365 ? tr('int.month', x(days / 30.4)) : tr('int.year', x(days / 365))
    },
  }
}
export type I18n = ReturnType<typeof i18n>
const both = { ru: i18n('ru'), en: i18n('en') }
export const useI18n = (): I18n => both[usePrefs().lang]
