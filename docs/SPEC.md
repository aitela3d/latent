# Latent — Product & Technical Spec (v1)

## 1. What it is
Latent is a personal macOS app for learning the terms and concepts of the AI world the owner works in. There are three ways to learn, all organised by category:
1. **Flashcards** with FSRS spaced repetition, plus quiz modes.
2. **Articles** of 5–10 minutes with clickable terms.
3. **Animated diagrams** that show how things work.

Around these: stats, streak, XP, achievements, category exams, the owner's own terms, and optional AI explanations via OpenRouter.

The goal is daily use for a year or more. Content is mostly evergreen; volatile facts are dated and sourced.

## 2. Constraints
- macOS 27 only (MacBook Pro M2 Pro, 16 GB). Native SwiftUI. Not on the App Store; "Sign to Run Locally"; no paid-account features.
- Fully offline except two optional features, both off by default: OpenRouter (§5.13) and sync through GitHub (§4.1).
- A phone version as a web app (§5.15): no native iOS app, because that needs a paid Apple Developer account.
- Everything in RU and EN: UI and content. Default is RU.
- Out of scope: Liquid Glass look, mascot, pronunciation/TTS, menu-bar quick search, ComfyUI workflow export, native iOS app, notifications. Content files stay platform-neutral (JSON/Markdown); the phone version uses them as they are.

## 3. Architecture
```
project.yml                  XcodeGen → Latent.xcodeproj
Latent/
  App/            LatentApp, AppState, Router, Commands (menus, shortcuts)
  DesignSystem/   Colors, AccentPalette, Typography, Spacing, Radii, Motion, Sounds,
                  Components/ (LButton, LCard, LSegmented, LToggle, LChip, LProgressRing,
                  LSidebar, LSearchField, LPopover, LSheet, LToast, LEmptyState, LBadge)
  L10n/           Lang, Strings (ru/en), plural rules
  Content/        Models (Category, Term, Article, Diagram), ContentStore, SearchIndex, MarkdownLite
  SRS/            FSRS, Scheduler, QueueBuilder, Grading
  Study/          SessionView, modes (Classic, Quiz, Expansion, Match), Introduction, Summary
  Library/        Categories, CategoryDetail, TermDetail, Favorites, Hard, MyTerms, Notes
  Reader/         ArticleList, ArticleReader, TermPopover, Callouts
  Diagrams/       DiagramView + renderers (Flow, Stack, Compare, Sequence, Matrix), DiagramLibrary
  Exams/          ExamBuilder, ExamView, ExamResult, History
  Stats/          StatsView, Heatmap, Charts, Achievements, Streak, XP
  AI/             OpenRouterClient, KeychainStore, ExplainSheet, AskThread, FillTermService
  Sync/           SyncRecord, CardLog, SyncMirror, SyncCapture, SyncApply, GitHubClient, SyncService (§4.1)
  Persistence/    SwiftData models (VersionedSchema), Backup, Export/Import
  Settings/
Resources/Content/            bundled content (CONTENT.md §2)
web/                          phone version: Vite + React + TypeScript (§5.15)
scripts/  validate_content.py, check.sh, install.sh, release.sh, e2e_sync.sh, make_fixtures.sh, publish_web.sh
LatentTests/  FSRS, QueueBuilder, ContentLoader, MarkdownLite, ExamBuilder, Streak/XP
```
- At launch, a background task decodes all content into an immutable `ContentStore` (Sendable) and builds the `SearchIndex`. If an EN text is missing, show the RU text with a small "RU" badge (validation should prevent this).
- Term ids are kebab-case and permanent. To retire a term, set `"retired": true`; never delete it.
- App Sandbox: ON, with outgoing network (client) and user-selected file read/write (for export/import).

## 4. User data (SwiftData, `VersionedSchema` v1 from day one)
- **CardState**: termId (unique), state (new/learning/review/relearning), stability, difficulty, due, lastReview, reps, lapses, introducedAt, isSuspended, isFavorite, note, isLeech
- **ReviewLog**: termId, date, rating, mode, elapsedMs, scheduledDays, stateBefore
- **CustomTerm**: same fields as a content term (id prefix `my-`), createdAt, updatedAt
- **ArticleProgress**: articleId, readPercent, completedAt, lastOpened
- **DiagramProgress**: diagramId, completedAt
- **ExamResult**: scopeId, date, score, total, wrongTermIds, difficulty
- **DailyStat**: date, reviews, newIntroduced, correct, secondsStudied, xp, goalMet
- **AchievementUnlock**: id, unlockedAt
- **AIMessage**: termId, role, text, createdAt, costUSD
- **Settings** (`@AppStorage`): language, theme, accent, soundsOn, soundVolume, animationsOn, newPerDay, maxReviewsPerDay, desiredRetention, focusCategoryIds (ordered), sessionSize, readerFontSize, aiEnabled, aiModelId, userName, lastSeenContentVersion

**Backups:** on the first launch each day, export all user data to `~/Library/Application Support/Latent/Backups/latent-YYYY-MM-DD.json` and keep the last 14. Always back up before a schema migration. Settings → Export / Import progress via a file panel.

### 4.1 Sync between devices (optional, off by default)
- Through the owner's **private** GitHub repository `latent-data` with a fine-grained key (Contents: read and write, this repository only). No server of our own. Without a key there are no network calls and everything works as before.
- **The key** lives in the Keychain on the Mac (service `app.latent.Latent.github`) and in IndexedDB on the phone. Never logged, exported, backed up or sent anywhere but `api.github.com`.
- **Private only:** `private` is checked when connecting, on the first exchange of each run and then hourly. A public repository is refused, nothing is sent.
- **Files:** each device writes only `devices/<device>/<YYYY-MM>.json` = `{v: 1, device, month, records}` and reads everybody's, so two devices never edit one file. A file with a higher `v` stops the sync with a request to update.
- **Records** `{id, type, updatedAt, dev, deleted?, payload}`. Ids: `r:<term>:<ms>` answer, `b:<term>` card without a log, `f:` favourite, `s:` paused, `n:` note, `a:` article read, `o:` article opened, `d:` diagram, `g:<day>` goal, `e:<scope>:<ms>` exam, `t:` own term, `p:<key>` setting. Answers are append-only; everything else: the later `updatedAt` wins, then `dev`.
- **Cards are not synced as state, they are folded from answers.** Each answer keeps the card it produced (`card`) and the answer it was built on (`prev`). Fold: sort by time and id; if `prev` is the previous answer, take `card` as it is, otherwise (two devices answered apart) recalculate this step with FSRS. So every device gets the same card.
- **Shared settings:** newPerDay, maxReviewsPerDay, desiredRetention, sessionSize, classicOnly, focusCategoryIds, priorityTermIds, trackId. Not shared: look, language, sounds, name, AI chats, achievements, any key.
- **First meeting** on the Mac: a backup `before-sync-*` first, then a merge. The repository wins for settings, local values fill the gaps, two different notes are joined. Nothing is deleted.
- **Mac store:** SwiftData stays `SchemaV1`. `Application Support/Latent/Sync/` holds a mirror of all records; differences between it and SwiftData are what gets sent. Fewer rows than last time mean a lost store: the Mac meets the repository anew and never reports deletions.
- **When:** at launch, on becoming active, a few seconds after a change, on leaving the app; quitting waits at most 5 s. Errors that pass by themselves are retried with growing pauses. Errors that need the owner (key, rights, public repository) show a dot on «Настройки».
- Import of a backup merges with the repository. Reset of the progress on the Mac turns sync off on this Mac.
- Tests: `web/tests/fixtures` are made by the Swift code (`scripts/make_fixtures.sh`) and checked on both sides; `scripts/e2e_sync.sh` runs the real Mac code against the web app in WebKit.

## 5. Screens & features

### 5.1 Window & navigation
- Hidden title bar, solid background, custom collapsible sidebar: Сегодня, Учить, Категории, Статьи, Схемы, Экзамены, Библиотека, Статистика, Достижения; Настройки at the bottom.
- Shortcuts: ⌘1…⌘9 for sections, ⌘K search, ⌘, settings, Esc to close overlays. Minimum window 1100×720; the frame is remembered.

### 5.2 Сегодня (Home)
- Main card "Начать занятие": due count, new count, estimated minutes, big button (Enter).
- Streak (current/best), level + XP bar, today ring (done vs planned), and a hint "сегодня ещё не засчитано" until the streak goal is met.
- "Продолжить чтение" (last unfinished article), "Термин дня" (rotates daily among studied terms), focus categories with progress, a 7-day mini heatmap.
- First run: onboarding sheet to choose focus categories in priority order (default: ComfyUI → Агенты → Веса), new terms per day, accent and theme.
- After a content update (`meta.json` version > lastSeenContentVersion): a "Что нового" sheet listing added and updated terms and articles.

### 5.3 Учить (study session)
- **Queue:** due reviews first (most overdue first, capped by maxReviewsPerDay; learning steps are never cut by the cap), then new terms up to today's remaining newPerDay. New terms come from the active track first (§ below), then from focus categories in order; within a category, by `order` (curriculum) then level. One new term is interleaved after every 3–4 reviews.
- **Track («Подборка»):** an ordered selection of terms from any categories for one goal, from `tracks.json` (`LearningTrack`). It is offered on its category page; «Учить в первую очередь» stores `trackId` in settings (one track at a time, off by default, part of the backup). While it is on: its unstarted terms lead the new-term queue in track order, a card with progress shows on «Сегодня», and its page can start a session limited to the track. Reviews are not affected. When every term is started, new terms follow the usual order again.
- **New term:** an "Знакомство" screen shows the full card (names, expansion, translation, Суть, Пример, "Глубже" button). The same term is asked again later in the session (learning step).
- **One FSRS item per term.** The presentation mode is chosen per review:
  - **Classic:** front = names (+ category chip). Space flips the card (3D). Back = expansion, translation, Суть, example. Rate 1 Снова / 2 Трудно / 3 Хорошо / 4 Легко (keys 1–4); each button shows its next interval.
  - **Quiz:** term → pick the correct Суть out of 4, or Суть → pick the term. The term's own names are hidden as «•••» in every gist shown in a question (quiz, exam, match), so the question never contains its answer. Distractors come from the same subcategory and level; `confusedWith` terms are preferred. Correct and < 15 s → Good, correct but slower → Hard, wrong → Again.
  - **Expansion** (abbreviations only): abbreviation → pick the correct expansion.
  - **Match:** 5 term↔gist pairs as an optional warm-up block at the end. Review-state terms only; logged as practice and does not change FSRS state.
  - **Mix:** new/learning → Classic; review → ~60% Classic, 30% Quiz, 10% Expansion where applicable. A setting "Только классика" turns quizzes off.
- Session size 20 / 40 / all due. Exit at any time; progress is saved after every answer.
- **Summary:** accuracy, reviewed/new counts, time, XP earned (animated counter), streak status, hardest items with an "Открыть" link.
- "Учить сейчас" on a category page starts a session from that category only. It respects the daily new limit unless the owner taps "ещё 5 новых".
- **Leech:** lapses ≥ 6 → marked "Трудный", listed in Библиотека → Трудные, with a hint to open "К ядру" or ask the AI.

### 5.4 Категории
- Grid of the 12 category cards: SF Symbol icon, name, term count, learned %, mature %, exam badge.
- Category page with custom tabs Термины / Статьи / Схемы / Экзамен. Terms are grouped by subcategory. Each row shows names, a small expansion, level dots and a state chip (Новый / Учу / Знаю / Освоен). Filters by level and state; sort by curriculum or A–Z. Buttons "В фокус" and "Учить сейчас".

### 5.5 Term page (the core screen — make it beautiful)
- **Header:** names joined with " / " in large type (SF Mono when `mono: true`), the expansion below, and the RU translation below that (RU UI only, only if one exists). Example:
  ```
  API
  Application Programming Interface
  Программный интерфейс приложения
  ```
- **Badges:** category, level (1 Основа / 2 Полезно / 3 Продвинутое), and for volatile terms "Меняется быстро · актуально на <месяц год>".
- **Depth switcher:** custom segmented control with a sliding indicator — **Суть · Глубже · К ядру** (EN: **Gist · Deeper · To the core**). Smooth height animation; the D key goes one level deeper.
- **Sections:** Пример (may contain a code block), Аналогия, Откуда название, Не путать с (each with a one-line difference), Связанные (chips that navigate), В статьях, Схема, Источники (volatile terms).
- **Actions:** Учить / В фокус, ★ Избранное, Заметка (inline editor), Объяснить через ИИ (if enabled), and an RU/EN peek toggle that shows this term in the other language without changing the global setting.

### 5.6 Статьи
- List by category with reading time and read state. Covers are generated (gradient in the accent family + SF Symbol); no images needed.
- **Reader:** text width ~680 pt, comfortable line height, font size S/M/L. Markdown-lite blocks: headings, paragraphs, lists, bold/italic, inline code, code blocks, quotes, callouts (`:::note`, `:::tip`, `:::warn`, `:::analogy`), simple tables, embedded diagrams `{{diagram:id}}`, and term links `[[id]]` / `[[id|label]]`, underlined in the accent colour. Clicking a term opens a popover (names, expansion, Суть, buttons Открыть / Учить).
- Top reading-progress bar. At the end: an "Итог" box, the article's terms as chips with "Добавить все в изучение", and the next article. The article counts as read at 90% scroll after at least 30 s. RU/EN peek toggle.

### 5.7 Схемы
- Library grid with live mini renders as thumbnails; filter by category. The full view shows the diagram, a caption and step controls (← → / play). Nodes with a `termId` open the term popover.
- Animation: pulses flowing along edges, highlighted steps, gentle fades. Crisp in both themes, using the accent plus neutrals.

### 5.8 Экзамены
- Available per category, and per subcategory when it has ≥ 15 terms. 20 questions (10 for a subcategory): quiz in both directions, expansion questions and "верно/неверно". Questions come from level 1–2 terms; a "Сложный экзамен" variant adds level 3. The timer is optional and off by default.
- ≥ 80% → category badge "Сдано"; ≥ 95% → "Отлично". The result screen shows a score ring, wrong answers with the correct ones, and "Добавить ошибки в изучение". History is kept.
- Exams don't change FSRS state.

### 5.9 Поиск (⌘K)
- Our own solid overlay palette. Searches names, variants, expansion, RU translation and gist in both languages regardless of UI language, plus articles, diagrams and the owner's own terms. Case- and diacritic-insensitive; prefix + substring + light fuzzy matching (1 typo for words of ≥ 5 chars). Results are grouped, keyboard-navigable, Enter opens.

### 5.10 Библиотека
- Sections: Избранное, Трудные, Мои термины, Заметки, Недавние.
- **Мои термины:** create/edit/delete. Form fields: names (comma-separated), expansion, translation, category (any existing one or "Мои"), level, Суть / Глубже / К ядру / Пример in RU (EN optional). "Заполнить через ИИ" fills the empty fields in both languages from the names and category; the owner reviews, then saves. Custom terms take part in SRS, search and exams.

### 5.11 Статистика
- **Hero row:** current/best streak, level + XP, total learned, 30-day retention.
- 12-month activity heatmap (accent intensity scale, hover tooltip).
- Swift Charts: reviews per day for 30 days (new vs review stacked), due forecast for the next 14 days, time studied per week, answer-button distribution, retention trend.
- Cards-by-state donut (Новые / Учу / Молодые / Зрелые), progress bars per category (learned / mature / exam), counts of articles read, diagrams completed and exams passed.
- Charts animate in; numbers use `.contentTransition(.numericText())`.

### 5.12 Streak, XP, levels, achievements
- **Streak:** a day counts when ≥ 10 answers are given or all due cards are cleared, whichever comes first. A missed day resets the streak to 0 (best streak is kept).
- **XP:** Again 1, Hard 2, Good 3, Easy 3; new term introduced +5; article finished +20; diagram fully stepped through +5; exam passed +40 (≥ 95%: +60); daily goal met +10. Level n needs `150·n^1.4` cumulative XP (rounded to 10). Level titles are optional and must not be cringe.
- **Achievements (~30):** a custom badge component (SF Symbol in an accent-tinted rounded hexagon; grey with a lock when locked). Examples: Первый шаг; streaks of 7 / 30 / 100 / 365 days; 100 / 500 / 1000 terms learned; Чистая сессия (100% in a session of ≥ 20); Книжный червь (10 / 50 articles); Схемотехник (all diagrams of a category); Экзаменатор; Отличник (≥ 95%); Мастер ComfyUI (all L1–L2 ComfyUI terms mature); Полиглот (5 articles read in EN); Свой словарь (10 own terms); Копатель (opened "К ядру" 50 times); Ночная смена; Ранняя пташка.
- Unlocking shows a subtle scale + glow animation, a sound and a toast.

### 5.13 ИИ-объяснения (OpenRouter; optional, off by default)
- **Settings → ИИ:** toggle; API key stored in Keychain; model id text field with a "Проверить" button that makes one cheap test call. The default is empty: at implementation time, check openrouter.ai for a current cheap, fast model and suggest it as a placeholder (the owner mentioned a Gemini Flash–class model). Don't hardcode guessed ids. Answers are capped at 2000 tokens (the cap also covers hidden reasoning of thinking models; the answer itself stays short through the prompt). An empty answer is shown as an error, never saved. Show the approximate cost per answer and a monthly total (check the OpenRouter docs for usage/cost fields).
- **Term page → "Объяснить через ИИ":** presets Проще / Аналогия / Пример из ComfyUI или RunPod / Сравни с похожим / Свой вопрос. The context sent is the term's data in the current language plus the preset. Answers stream in, render as Markdown-lite, are saved in the term's thread, and can be saved as a note.
- Answer language = UI language. System prompt: precise and concise, for a non-programmer creator working in AI/3D; say "не уверен" instead of guessing.
- Graceful errors; the app works fully without this feature.

### 5.14 Настройки
Язык (Русский / English, instant) · Тема (Система / Тёмная / Светлая) · Акцентный цвет (6 swatches, live preview) · Звуки (on/off + volume) · Анимации (on/off; also respects Reduce Motion) · Новых терминов в день (5 / 10 / 15 / 20 / 25 / Своё 1–100; default 10) · Лимит повторений в день (default 200) · Целевая запоминаемость (85–95%, default 90%) · Размер сессии · Фокус-категории (drag to reorder) · Шрифт статей · ИИ · Резервные копии (export/import, open folder) · Имя для приветствия (optional) · Сбросить прогресс (double confirmation).

### 5.15 Phone version (`web/`)
- A web app (PWA) at `https://aitela3d.github.io/latent/`: opens in any phone browser, installs through «На экран „Домой“», works offline. Main device: iPhone 13 Pro, 390 × 844.
- Content is packed from `Resources/Content` by `web/scripts/build-content.mjs`; never copy or edit it by hand.
- Tabs: Сегодня, Темы, Поиск, Статьи, Ещё (Схемы, Экзамены, Библиотека, Настройки). The session and the exam take the whole screen.
- Same rules as on the Mac: queue (§7), day from 04:00, answer mask, quiz modes, exams, FSRS dates. FSRS is a TypeScript rewrite of what swift-fsrs computes: `ts-fsrs` spreads intervals differently.
- Not in the phone version: AI explanations, editing own terms (they are shown and studied), statistics, achievements and XP, sounds.
- Look: the same tokens, solid surfaces, no blur or translucency, Reduce Motion respected, safe areas for the notch and the home indicator.
- The address is shared with the owner's other web apps: IndexedDB, localStorage and caches have `latent` in the name, the service worker is limited to `/latent/`.
- `scripts/publish_web.sh` builds and publishes it to the `gh-pages` branch.

## 6. Localization
- `Lang` (.ru / .en) lives in AppState. UI strings are in `L10n/Strings` (key → ru/en). Switching re-renders everything instantly, independent of the system locale.
- Content text comes from the per-language files (CONTENT.md §2). Dates and numbers are formatted with the selected locale.
- RU typography: «ёлочки», em dash —, correct plurals (1 термин / 2 термина / 5 терминов).

## 7. FSRS
- Prefer the official Swift implementation from the open-spaced-repetition GitHub org if it exists and builds with Swift 6. Otherwise implement the latest stable FSRS from the official algorithm description — fetch it, don't rely on memory.
- Default parameters, desired retention 0.90 (setting), fuzz on, maximum interval 365 days, same-day learning steps 1 min and 10 min, relearning 10 min.
- Unit tests against reference values. Parameter optimisation is out of scope for v1.

## 8. Design system
**Feel:** calm, premium Apple-like minimalism with personality from the accent colour, typography and micro-motion. Generous spacing, few borders, depth from tone (not glass).

**Neutrals (dark / light):**
- background #0E0E10 / #F4F4F6
- surface #16161A / #FFFFFF
- surface-2 #1E1E23 / #EEEEF1
- stroke white 7% / black 8%
- text-1 #F2F2F4 / #111114
- text-2 #A3A3AD / #5D5D66
- text-3 #6C6C75 / #9A9AA3

**Semantic (muted):** again #D9665B, hard #D9A441, good #5FB37A, easy #5B9BD9 — tune per theme.

**Accents (dark-theme value / light-theme value):** tint = accent at ~14% for chips, selection and heatmap.
- Бордо / Burgundy #C04A5E / #8C1D33 (default)
- Бирюза / Turquoise #3FC1B9 / #0E8A86
- Тёмно-синий / Navy #6E8FE0 / #1F3B8C
- Бледно-жёлтый / Pale yellow #E8D28A / #A8862A
- Пудровый розовый / Powder pink #E8B3BF / #B86C80
- Шалфейный / Sage #9DBA9F / #5A7D61

Tune lightness for WCAG AA where text sits on the accent (use dark text on pale yellow and pink).

**Type:** SF Pro (system). Large title 32 bold, Title 22 semibold, Headline 16 semibold, Body 14, Reading 17 with ~1.55 line height, Caption 12. SF Pro Rounded for numbers (stats, XP). SF Mono for code-like names, flags, file extensions and code blocks.

**Layout:** spacing 4/8/12/16/24/32/48; radii 8/12/16/24 continuous. Cards are surface + 1 px stroke; in the light theme add a soft shadow (y 2, blur 12, 6%); no shadows in the dark theme. Icons: SF Symbols, hierarchical, accent-tinted when active.

**Motion:** springs (response ~0.35, damping ~0.86). Card flip 0.45 s in 3D. Hover: lift 1–2 pt + brighter stroke. Screen changes: fade + 8 pt slide. Depth switch: crossfade + height. Progress rings and counters animate. No bouncy overshoot except for achievements. Everything respects Reduce Motion and the in-app toggle.

**Sounds:** synthesized in code (AVAudioEngine; soft sine/triangle tones with short envelopes), quiet by default (~35%): flip tick, correct (two rising notes), wrong (one soft low note), session done (three notes), achievement (soft sparkle). Never harsh.

**App icon:** dark graphite rounded square, a centred bold "L" (SF Pro Rounded, off-white) and a small four-pointed sparkle star at the upper right in burgundy. Render it with `scripts/make_icon.swift` into the asset catalog at all sizes. Check which icon format Xcode 27 expects. The owner may replace it later.

## 9. Install & update
`scripts/install.sh` builds Release with xcodebuild and copies `Latent.app` to `/Applications`, replacing the old copy. The owner runs it after each update. User data lives in Application Support, so reinstalling never loses progress.

## 10. Quality bar
- No crashes. The content validator and all tests pass.
- Cold start < 1 s with full content; search results < 50 ms; smooth scrolling.
- Key screens look right in both languages × both themes × all accents.
- Keyboard navigation everywhere, VoiceOver labels on controls, AA contrast.
