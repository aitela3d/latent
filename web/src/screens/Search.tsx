import { useDeferredValue, useMemo, useRef, useState } from 'react'
import { searchIndex, useContent } from '../content/loader'
import { useI18n } from '../i18n'
import { usePrefs } from '../prefs'
import { Empty, Icon, Page, Section } from '../ui/kit'
import { TermList } from '../ui/term'
import { ArticleList } from './Articles'
import { DiagramList } from './Diagrams'

/** Kept for the way back from a found page. */
let kept = ''
export function SearchScreen() {
  const { t } = useI18n()
  const content = useContent()
  const { recent } = usePrefs()
  const [text, setText] = useState(kept)
  const field = useRef<HTMLInputElement>(null)
  kept = text
  const query = useDeferredValue(text.trim())
  const found = useMemo(() => (query ? searchIndex().search(query, 30) : null), [query, content])
  const terms = (found?.terms ?? []).flatMap((id) => content.terms.get(id) ?? [])
  const articles = (found?.articles ?? []).flatMap((id) => content.articles.get(id) ?? [])
  const diagrams = (found?.diagrams ?? []).flatMap((id) => content.diagrams.get(id) ?? [])
  const viewed = recent.slice(0, 8).flatMap((id) => content.terms.get(id) ?? [])
  return (
    <Page title={t('nav.search')}>
      <form className="search" role="search" onSubmit={(e) => { e.preventDefault(); field.current?.blur() }}>
        <Icon name="search" />
        <input ref={field} className="field" type="search" enterKeyHint="search" autoCapitalize="off" autoCorrect="off" spellCheck={false} placeholder={t('search.placeholder')} aria-label={t('search.placeholder')} value={text} onChange={(e) => setText(e.target.value)} />
        {text && <button type="button" className="btn plain icon-only" aria-label={t('search.clear')} onClick={() => { setText(''); field.current?.focus() }}><Icon name="close" /></button>}
      </form>
      {!found && <p className="muted">{t('search.hint')}</p>}
      {!found && viewed.length > 0 && <Section title={t('search.recent')}><TermList terms={viewed} /></Section>}
      {found && !terms.length && !articles.length && !diagrams.length && <Empty icon="search" title={t('search.none')}>{t('search.noneHint')}</Empty>}
      {terms.length > 0 && <Section title={t('topics.terms')}><TermList terms={terms} /></Section>}
      {articles.length > 0 && <Section title={t('nav.articles')}><ArticleList articles={articles} /></Section>}
      {diagrams.length > 0 && <Section title={t('nav.diagrams')}><DiagramList diagrams={diagrams} /></Section>}
    </Page>
  )
}
