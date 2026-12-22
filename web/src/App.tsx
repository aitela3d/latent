import { useEffect, useLayoutEffect, useRef } from 'react'
import { useI18n } from './i18n'
import { keepScroll, scrollOf, useRoute, type Section } from './router'
import { ArticleScreen, ArticlesScreen } from './screens/Articles'
import { DiagramScreen, DiagramsScreen } from './screens/Diagrams'
import { ExamScreen, ExamsScreen } from './screens/Exams'
import { LibraryScreen } from './screens/Library'
import { SearchScreen } from './screens/Search'
import { SettingsScreen } from './screens/Settings'
import { StudyScreen } from './screens/Study'
import { TermScreen } from './screens/Term'
import { TodayScreen } from './screens/Today'
import { TopicScreen, TopicsScreen, TrackScreen } from './screens/Topics'
import { useSaveError } from './store'
import { useSync } from './sync'
import { needsUser } from './sync/engine'
import { Icon, Page, ToastHost } from './ui/kit'
import { TermSheet, openTerm } from './ui/term'

const TABS = ['today', 'topics', 'search', 'articles', 'more'] as const
const HOME: Partial<Record<Section, (typeof TABS)[number]>> = { topic: 'topics', term: 'topics', track: 'topics', article: 'articles', diagrams: 'more', diagram: 'more', library: 'more', settings: 'more', exams: 'more', exam: 'more' }
const MORE = ['diagrams', 'exams', 'library', 'settings'] as const

function More({ stopped }: { stopped: boolean }) {
  const { t } = useI18n()
  return (
    <Page title={t('nav.more')}>
      <div className="list">{MORE.map((s) => <a key={s} className="li" href={`#/${s}`}><span className="badge"><Icon name={s} size={22} /></span><span className="grow strong">{t(`nav.${s}`)}</span>{stopped && s === 'settings' && <span className="flag"><span className="vh">{t('sync.attention')}</span></span>}<Icon name="next" size={16} /></a>)}</div>
    </Page>
  )
}
function Screen({ section, id, stopped }: { section: Section; id: string; stopped: boolean }) {
  switch (section) {
    case 'topics': return <TopicsScreen />
    case 'topic': return <TopicScreen id={id} key={id} />
    case 'track': return <TrackScreen id={id} />
    case 'term': return <TermScreen id={id} />
    case 'search': return <SearchScreen />
    case 'articles': return <ArticlesScreen />
    case 'article': return <ArticleScreen id={id} />
    case 'diagrams': return <DiagramsScreen />
    case 'diagram': return <DiagramScreen id={id} />
    case 'library': return <LibraryScreen />
    case 'exams': return <ExamsScreen />
    case 'exam': return <ExamScreen />
    case 'settings': return <SettingsScreen />
    case 'more': return <More stopped={stopped} />
    case 'study': return <StudyScreen />
    default: return <TodayScreen />
  }
}

export function App() {
  const { t } = useI18n()
  const { section, args, path } = useRoute()
  const main = useRef<HTMLElement>(null)
  const saveError = useSaveError()
  // Back returns to the same place of a page, any other move starts from the top.
  useLayoutEffect(() => { openTerm(null); main.current?.scrollTo(0, scrollOf()) }, [path])
  useEffect(() => {
    const el = main.current!
    const keep = () => keepScroll(path, el.scrollTop)
    el.addEventListener('scroll', keep, { passive: true })
    return () => el.removeEventListener('scroll', keep)
  }, [path])
  // A stopped sync must not stay unnoticed until somebody looks into the settings.
  const stopped = needsUser(useSync().error)
  const tab = HOME[section] ?? section
  return (<>
    <div className="top-strip" aria-hidden="true" />
    <div className="app">
      <main className="main" ref={main} tabIndex={-1}>
        {saveError && <p className="banner" role="alert">{t('error.save')}</p>}
        <Screen section={section} id={args[0] ?? ''} stopped={stopped} />
      </main>
      {section !== 'study' && section !== 'exam' && <nav className="tabs" aria-label={t('nav.label')}>{TABS.map((s) => (
        <a key={s} href={`#/${s}`} aria-current={s === tab ? 'page' : undefined} onClick={(e) => { if (s === section) { e.preventDefault(); main.current?.scrollTo({ top: 0, behavior: 'smooth' }) } }}><Icon name={s} />{t(`nav.${s}`)}{stopped && s === 'more' && <span className="flag"><span className="vh">{t('sync.attention')}</span></span>}</a>
      ))}</nav>}
    </div>
    <TermSheet />
    <ToastHost />
  </>)
}
