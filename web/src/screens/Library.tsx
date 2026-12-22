import { useState } from 'react'
import type { Term } from '../content'
import { useContent } from '../content/loader'
import { useI18n, type Key } from '../i18n'
import { usePrefs } from '../prefs'
import { useProgress } from '../store'
import { Empty, Page } from '../ui/kit'
import { TermList, TermRow } from '../ui/term'

const TABS = ['favorites', 'hard', 'notes', 'recent', 'mine'] as const
type Tab = (typeof TABS)[number]
const NONE: Record<Tab, Key> = { favorites: 'lib.noFavorites', hard: 'lib.noHard', notes: 'lib.noNotes', recent: 'lib.noRecent', mine: 'lib.noMine' }
let kept: Tab = 'favorites'

export function LibraryScreen() {
  const { t, lang, num } = useI18n()
  const content = useContent()
  const p = useProgress()
  const { recent } = usePrefs()
  const [tab, setTab] = useState<Tab>(kept)
  kept = tab
  const az = (ids: Iterable<string>) => [...ids].flatMap((id) => content.terms.get(id) ?? []).sort((a, b) => a.names[0]!.localeCompare(b.names[0]!, lang, { sensitivity: 'base' }))
  const lists: Record<Tab, Term[]> = {
    favorites: az(p.favorites), hard: az([...p.cards.keys()].filter((id) => p.isHard(id))), notes: az(p.notes.keys()),
    recent: recent.flatMap((id) => content.terms.get(id) ?? []), mine: az(p.own.keys()),
  }
  const list = lists[tab]
  return (
    <Page up="more" title={t('nav.library')}>
      <div className="tags" role="radiogroup" aria-label={t('nav.library')}>{TABS.map((x) => <button key={x} type="button" role="radio" aria-checked={tab === x} className={`tag ${tab === x ? 'on' : ''}`} onClick={() => setTab(x)}>{t(`lib.${x}`)}{lists[x].length > 0 && <span className="muted">{num(lists[x].length)}</span>}</button>)}</div>
      {tab === 'hard' && list.length > 0 && <p className="muted">{t('lib.hardHint')}</p>}
      {!list.length ? <Empty icon="library" title={t(`lib.${tab}`)}>{t(NONE[tab])}</Empty>
        : tab === 'notes' ? <div className="list">{list.map((x) => <TermRow key={x.id} term={x} note={p.notes.get(x.id)} />)}</div> : <TermList terms={list} />}
    </Page>
  )
}
