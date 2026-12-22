import Foundation

/// All UI strings (SPEC §6). Group by screen; add new keys next to related ones.
/// Russian typography: «ёлочки», em dash —, ё where it belongs.
enum Strings {
    static let appName = LText(ru: "Latent", en: "Latent")

    enum Nav {
        static let today = LText(ru: "Сегодня", en: "Today")
        static let study = LText(ru: "Учить", en: "Study")
        static let categories = LText(ru: "Категории", en: "Categories")
        static let articles = LText(ru: "Статьи", en: "Articles")
        static let diagrams = LText(ru: "Схемы", en: "Diagrams")
        static let exams = LText(ru: "Экзамены", en: "Exams")
        static let library = LText(ru: "Библиотека", en: "Library")
        static let stats = LText(ru: "Статистика", en: "Statistics")
        static let achievements = LText(ru: "Достижения", en: "Achievements")
        static let settings = LText(ru: "Настройки", en: "Settings")
    }

    enum Menu {
        static let settings = LText(ru: "Настройки…", en: "Settings…")
        static let go = LText(ru: "Перейти", en: "Go")
        static let back = LText(ru: "Назад", en: "Back")
        static let search = LText(ru: "Поиск", en: "Search")
        static let toggleSidebar = LText(ru: "Показать или скрыть боковую панель", en: "Show or Hide Sidebar")
        static let newTerm = LText(ru: "Новый термин", en: "New Term")
    }

    enum Common {
        static let back = LText(ru: "Назад", en: "Back")
        static let search = LText(ru: "Поиск", en: "Search")
        static let clear = LText(ru: "Очистить", en: "Clear")
        static let collapseSidebar = LText(ru: "Свернуть панель", en: "Collapse sidebar")
        static let expandSidebar = LText(ru: "Развернуть панель", en: "Expand sidebar")
        static let noContent = LText(ru: "Материалов пока нет", en: "No content yet")
        static let noContentHint = LText(
            ru: "Если это неожиданно — на экране «Сегодня» видно, что не загрузилось.",
            en: "If that's unexpected, the Today screen shows what failed to load.")
        static let notFound = LText(ru: "Не найдено", en: "Not found")
        static let notFoundHint = LText(
            ru: "Этого материала больше нет в приложении.", en: "This item is no longer in the app.")
    }

    enum Content {
        static let loading = LText(ru: "Загружаю материалы…", en: "Loading content…")
        static let issuesTitle = LText(
            ru: "В материалах есть ошибки", en: "Some content has errors")
        static let issuesHint = LText(
            ru: "Приложение работает, но часть терминов, статей или схем может быть недоступна.",
            en: "The app works, but some terms, articles or diagrams may be missing.")
        static let missingFolder = LText(
            ru: "Папка с материалами не найдена в приложении.",
            en: "The content folder is missing from the app.")
        static let summary = LText(
            ru: "Версия материалов %@", en: "Content version %@")
    }

    enum Count {
        static let answers = LPlural(
            ruOne: "%d ответ", ruFew: "%d ответа", ruMany: "%d ответов",
            enOne: "%d answer", enOther: "%d answers")
        static let terms = LPlural(
            ruOne: "%d термин", ruFew: "%d термина", ruMany: "%d терминов",
            enOne: "%d term", enOther: "%d terms")
        static let categories = LPlural(
            ruOne: "%d категория", ruFew: "%d категории", ruMany: "%d категорий",
            enOne: "%d category", enOther: "%d categories")
        static let articles = LPlural(
            ruOne: "%d статья", ruFew: "%d статьи", ruMany: "%d статей",
            enOne: "%d article", enOther: "%d articles")
        static let diagrams = LPlural(
            ruOne: "%d схема", ruFew: "%d схемы", ruMany: "%d схем",
            enOne: "%d diagram", enOther: "%d diagrams")
        static let minutes = LPlural(
            ruOne: "%d минута", ruFew: "%d минуты", ruMany: "%d минут",
            enOne: "%d minute", enOther: "%d minutes")
        static let days = LPlural(
            ruOne: "%d день", ruFew: "%d дня", ruMany: "%d дней",
            enOne: "%d day", enOther: "%d days")
    }

    enum Categories {
        static let subtitle = LText(ru: "%@ в 12 темах", en: "%@ across 12 topics")
        static let soon = LText(ru: "Скоро", en: "Soon")
        static let focus = LText(ru: "В фокус", en: "Focus")
        static let statusNew = LText(ru: "Новый", en: "New")
        static let statusLearning = LText(ru: "Учу", en: "Learning")
        static let statusKnown = LText(ru: "Знаю", en: "Known")
        static let statusMastered = LText(ru: "Освоен", en: "Mastered")
        static let tabTerms = LText(ru: "Термины", en: "Terms")
        static let tabArticles = LText(ru: "Статьи", en: "Articles")
        static let tabDiagrams = LText(ru: "Схемы", en: "Diagrams")
        static let tabExam = LText(ru: "Экзамен", en: "Exam")
        static let allLevels = LText(ru: "Все", en: "All")
        static let sortCurriculum = LText(ru: "По программе", en: "Curriculum")
        static let sortAlphabet = LText(ru: "А–Я", en: "A–Z")
        static let noTerms = LText(ru: "Термины появятся позже", en: "Terms are coming")
        static let noTermsHint = LText(
            ru: "Материалы для этой темы ещё пишутся.", en: "The content for this topic is still being written.")
        static let noMatches = LText(ru: "Ничего не подходит под фильтр", en: "Nothing matches the filter")
        static let progress = LText(ru: "Выучено %@ · освоено %@", en: "Learned %@ · mastered %@")
        static let noArticles = LText(ru: "Статей пока нет", en: "No articles yet")
        static let noDiagrams = LText(ru: "Схем пока нет", en: "No diagrams yet")
    }

    enum Term {
        static let gist = LText(ru: "Суть", en: "Gist")
        static let deeper = LText(ru: "Глубже", en: "Deeper")
        static let core = LText(ru: "К ядру", en: "To the core")
        static let depthHint = LText(ru: "Клавиша D — на уровень глубже", en: "Press D to go one level deeper")
        static let example = LText(ru: "Пример", en: "Example")
        static let analogy = LText(ru: "Аналогия", en: "Analogy")
        static let etymology = LText(ru: "Откуда название", en: "Where the name comes from")
        static let confusedWith = LText(ru: "Не путать с", en: "Don't confuse with")
        static let related = LText(ru: "Связанные", en: "Related")
        static let inArticles = LText(ru: "В статьях", en: "In articles")
        static let diagrams = LText(ru: "Схемы", en: "Diagrams")
        static let sources = LText(ru: "Источники", en: "Sources")
        static let volatile = LText(ru: "Меняется быстро · актуально на %@", en: "Changes fast · as of %@")
        static let level1 = LText(ru: "Основа", en: "Basic")
        static let level2 = LText(ru: "Полезно", en: "Useful")
        static let level3 = LText(ru: "Продвинутое", en: "Advanced")
        static let peek = LText(ru: "Показать на английском", en: "Show in Russian")
        static let peeking = LText(ru: "Просмотр на английском", en: "Viewing in Russian")
        static let fallbackBadge = LText(
            ru: "Текста на английском пока нет", en: "No English text yet — showing Russian")
        static let noCore = LText(
            ru: "Для этого термина хватает первых двух уровней.",
            en: "The first two levels cover this term.")

        static func level(_ level: Int) -> LText {
            switch level {
            case 1: level1
            case 2: level2
            default: level3
            }
        }
    }

    enum Search {
        static let placeholder = LText(ru: "Термины, статьи, схемы…", en: "Terms, articles, diagrams…")
        static let noResults = LText(ru: "Ничего не найдено", en: "Nothing found")
        static let noResultsHint = LText(
            ru: "Попробуй другое написание или часть слова.", en: "Try another spelling or part of the word.")
        static let hint = LText(
            ru: "Ищет на русском и английском, по названиям, расшифровкам и сути.",
            en: "Searches Russian and English names, expansions and gists.")
        static let keys = LText(ru: "↑↓ выбрать · ↩ открыть · esc закрыть", en: "↑↓ select · ↩ open · esc close")
    }

    enum Study {
        static let subtitle = LText(
            ru: "Повторения по расписанию FSRS и новые термины из фокус-тем.",
            en: "FSRS-scheduled reviews and new terms from your focus topics.")
        static let due = LText(ru: "К повторению", en: "Due")
        static let newToday = LText(ru: "Новых сегодня", en: "New today")
        static let start = LText(ru: "Начать занятие", en: "Start session")
        static let startCategory = LText(ru: "Учить сейчас", en: "Study now")
        static let moreNew = LText(ru: "Ещё 5 новых", en: "5 more new")
        static let allDone = LText(ru: "На сегодня всё", en: "All done for today")
        static let allDoneHint = LText(
            ru: "Повторения закончились, лимит новых терминов на сегодня выбран.",
            en: "No reviews left and today's new-term limit is used up.")
        static let focus = LText(ru: "Фокус: %@", en: "Focus: %@")
        static let end = LText(ru: "Завершить", en: "End")
        static let introLabel = LText(ru: "Знакомство", en: "New term")
        static let gotIt = LText(ru: "Понятно, дальше", en: "Got it, next")
        static let showAnswer = LText(ru: "Показать ответ", en: "Show answer")
        static let spaceHint = LText(ru: "Пробел — перевернуть", en: "Space to flip")
        static let rateHint = LText(ru: "Клавиши 1–4", en: "Keys 1–4")
        static let again = LText(ru: "Снова", en: "Again")
        static let hard = LText(ru: "Трудно", en: "Hard")
        static let good = LText(ru: "Хорошо", en: "Good")
        static let easy = LText(ru: "Легко", en: "Easy")
        static let quizTermToGist = LText(ru: "Что это значит?", en: "What does it mean?")
        static let quizGistToTerm = LText(ru: "О каком термине речь?", en: "Which term is it?")
        static let quizExpansion = LText(ru: "Как расшифровывается?", en: "What does it stand for?")
        static let correct = LText(ru: "Верно", en: "Correct")
        static let wrong = LText(ru: "Неверно", en: "Not quite")
        static let next = LText(ru: "Дальше", en: "Next")
        static let matchTitle = LText(ru: "Разминка: найди пары", en: "Warm-up: match the pairs")
        static let matchHint = LText(
            ru: "Не влияет на расписание повторений.", en: "Doesn't affect your review schedule.")
        static let skip = LText(ru: "Пропустить", en: "Skip")
        static let summaryTitle = LText(ru: "Занятие окончено", en: "Session complete")
        static let accuracy = LText(ru: "Точность", en: "Accuracy")
        static let reviewed = LText(ru: "Повторено", en: "Reviewed")
        static let learnedNew = LText(ru: "Новых", en: "New")
        static let time = LText(ru: "Время", en: "Time")
        static let hardest = LText(ru: "Сложные сегодня", en: "Hardest today")
        static let open = LText(ru: "Открыть", en: "Open")
        static let done = LText(ru: "Готово", en: "Done")
        static let again2 = LText(ru: "Ещё занятие", en: "Another session")

        static func grade(_ grade: Grade) -> LText {
            switch grade {
            case .again: again
            case .hard: hard
            case .good: good
            case .easy: easy
            }
        }
    }

    enum Stats {
        static let best = LText(ru: "лучшая %@", en: "best %@")
        static let levelXP = LText(ru: "Уровень · %@ XP", en: "Level · %@ XP")
        static let learned = LText(ru: "Выучено терминов", en: "Terms learned")
        static let retention = LText(ru: "Удержание за 30 дней", en: "30-day retention")
        static let heatmap = LText(ru: "Активность за год", en: "Activity this year")
        static let week = LText(ru: "Последние 7 дней", en: "Last 7 days")
        /// Two-letter weekday labels, indexed by `Calendar.component(.weekday)` − 1 (Sunday first).
        /// Two letters so «П» (Monday) and «П» (Friday) can't be confused.
        static func weekdayShort(_ weekday: Int, _ lang: Lang) -> String {
            let ru = ["Вс", "Пн", "Вт", "Ср", "Чт", "Пт", "Сб"]
            let en = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
            let names = lang == .ru ? ru : en
            return names[(weekday - 1 + 7) % 7]
        }
        static let reviews30 = LText(ru: "Ответы за 30 дней", en: "Answers, last 30 days")
        static let newSeries = LText(ru: "Новые", en: "New")
        static let reviewSeries = LText(ru: "Повторения", en: "Reviews")
        static let forecast = LText(ru: "Повторения на 14 дней вперёд", en: "Reviews due, next 14 days")
        static let weekly = LText(ru: "Минут в неделю", en: "Minutes per week")
        static let buttons = LText(ru: "Кнопки ответов за 30 дней", en: "Answer buttons, last 30 days")
        static let retentionTrend = LText(ru: "Удержание по неделям", en: "Retention by week")
        static let states = LText(ru: "Карточки по состояниям", en: "Cards by state")
        static let stateNew = LText(ru: "Новые", en: "New")
        static let stateLearning = LText(ru: "Учу", en: "Learning")
        static let stateYoung = LText(ru: "Молодые", en: "Young")
        static let stateMature = LText(ru: "Зрелые", en: "Mature")
        static let categories = LText(ru: "Прогресс по темам", en: "Progress by topic")
        static let learnedOf = LText(ru: "выучено %@ из %@", en: "%@ of %@ learned")
        static let matureCount = LText(ru: "зрелых %@", en: "%@ mature")
        static let examScore = LText(ru: "экзамен %@", en: "exam %@")
        static let articlesRead = LText(ru: "Статей прочитано", en: "Articles read")
        static let diagramsDone = LText(ru: "Схем пройдено", en: "Diagrams completed")
        static let examsPassed = LText(ru: "Экзаменов сдано", en: "Exams passed")
        static let noData = LText(ru: "Появится после пары недель повторений", en: "Shows up after a couple of weeks of reviews")
    }

    enum Today {
        static let morning = LText(ru: "Доброе утро", en: "Good morning")
        static let day = LText(ru: "Добрый день", en: "Good afternoon")
        static let evening = LText(ru: "Добрый вечер", en: "Good evening")
        static let night = LText(ru: "Доброй ночи", en: "Good night")
        static let sessionTitle = LText(ru: "Занятие на сегодня", en: "Today's session")
        static let estimate = LText(ru: "≈ %@ мин", en: "≈ %@ min")
        static let resume = LText(ru: "Продолжить занятие", en: "Resume session")
        static let allDone = LText(ru: "На сегодня всё сделано", en: "All done for today")
        static let ring = LText(ru: "%@ из %@ ответов", en: "%@ of %@ answers")
        static let continueReading = LText(ru: "Продолжить чтение", en: "Continue reading")
        static let termOfDay = LText(ru: "Термин дня", en: "Term of the day")
        static let focus = LText(ru: "Фокус-темы", en: "Focus topics")
    }

    enum Library {
        static let favorites = LText(ru: "Избранное", en: "Favorites")
        static let hard = LText(ru: "Трудные", en: "Hard")
        static let notes = LText(ru: "Заметки", en: "Notes")
        static let recent = LText(ru: "Недавние", en: "Recent")
        static let favorite = LText(ru: "В избранное", en: "Add to favorites")
        static let unfavorite = LText(ru: "Убрать из избранного", en: "Remove from favorites")
        static let note = LText(ru: "Заметка", en: "Note")
        static let notePlaceholder = LText(
            ru: "Своими словами, пример из своей работы, ассоциация…", en: "In your own words, an example from your work, a hook…")
        static let noteSaved = LText(ru: "Сохраняется сама", en: "Saves automatically")
        static let leech = LText(ru: "Трудный термин", en: "Hard term")
        static let leechHint = LText(
            ru: "Эти термины забывались 6 раз и больше. Открой «К ядру» или напиши заметку своими словами — так запоминается лучше.",
            en: "You have forgotten these terms 6 times or more. Open “To the core” or write a note in your own words — it helps them stick.")
        static let emptyFavorites = LText(ru: "Отмечай термины звёздочкой на их странице", en: "Star terms on their page")
        static let emptyHard = LText(ru: "Трудных терминов нет — так держать", en: "No hard terms — keep it up")
        static let emptyNotes = LText(ru: "Заметки к терминам появятся здесь", en: "Your term notes will appear here")
        static let emptyRecent = LText(ru: "Здесь появятся недавно открытые термины", en: "Terms you open will appear here")
        static let clearRecent = LText(ru: "Очистить", en: "Clear")
        static let myTerms = LText(ru: "Мои термины", en: "My terms")
        static let myTermsHint = LText(ru: "Термины, добавленные вручную", en: "Terms you added yourself")
        static let emptyMine = LText(ru: "Добавьте термин, которого нет в приложении", en: "Add a term the app doesn't have")
        static let newTerm = LText(ru: "Новый термин", en: "New term")
        static let editTerm = LText(ru: "Изменить", en: "Edit")
        static let names = LText(ru: "Названия", en: "Names")
        static let namesHint = LText(ru: "Через запятую: LoRA, Low-Rank Adaptation", en: "Comma-separated: LoRA, Low-Rank Adaptation")
        static let expansion = LText(ru: "Расшифровка", en: "Expansion")
        static let translation = LText(ru: "Перевод", en: "Translation")
        static let category = LText(ru: "Категория", en: "Category")
        static let level = LText(ru: "Уровень", en: "Level")
        static let example = LText(ru: "Пример", en: "Example")
        static let russian = LText(ru: "По-русски", en: "In Russian")
        static let english = LText(ru: "По-английски (можно не заполнять)", en: "In English (optional)")
        static let required = LText(ru: "Нужны название и «Суть»", en: "A name and the gist are required")
        static let save = LText(ru: "Сохранить", en: "Save")
        static let cancel = LText(ru: "Отмена", en: "Cancel")
        static let delete = LText(ru: "Удалить термин", en: "Delete term")
        static let deleteTitle = LText(ru: "Удалить термин «%@»?", en: "Delete “%@”?")
        static let deleteMessage = LText(
            ru: "Термин и его карточка повторений исчезнут. Статистика прошлых ответов останется.",
            en: "The term and its review card will be removed. Past answers stay in your statistics.")
        static let saved = LText(ru: "Термин сохранён", en: "Term saved")
        static let deleted = LText(ru: "Термин удалён", en: "Term deleted")
    }

    enum WhatsNew {
        static let title = LText(ru: "Что нового", en: "What's new")
        static let version = LText(ru: "Версия материалов %@ · %@", en: "Content version %@ · %@")
        static let added = LText(ru: "Добавлено", en: "Added")
        static let updated = LText(ru: "Обновлено", en: "Updated")
        static let done = LText(ru: "Понятно", en: "Got it")
    }

    enum AI {
        static let explain = LText(ru: "Объяснить через ИИ", en: "Explain with AI")
        static let fill = LText(ru: "Заполнить через ИИ", en: "Fill with AI")
        static let filling = LText(ru: "Заполняю…", en: "Filling…")
        static let filled = LText(ru: "Заполнено полей: %@ — проверь и сохрани", en: "Fields filled: %@ — review, then save")
        static let fillNothing = LText(ru: "ИИ не добавил ничего нового", en: "The AI added nothing new")
        static let presetSimpler = LText(ru: "Проще", en: "Simpler")
        static let presetAnalogy = LText(ru: "Аналогия", en: "Analogy")
        static let presetExample = LText(ru: "Пример из ComfyUI или RunPod", en: "Example from ComfyUI or RunPod")
        static let presetCompare = LText(ru: "Сравни с похожим", en: "Compare with similar")
        static let askSimpler = LText(ru: "Объясни проще, как другу, в 3–5 предложениях.", en: "Explain it more simply, like to a friend, in 3–5 sentences.")
        static let askAnalogy = LText(
            ru: "Дай одну яркую аналогию из жизни и скажи, где она перестаёт работать.",
            en: "Give one vivid real-life analogy and say where it stops working.")
        static let askExample = LText(
            ru: "Приведи практический пример из работы в ComfyUI или на RunPod, где встречается этот термин.",
            en: "Give a practical example from working in ComfyUI or on RunPod where this term comes up.")
        static let askCompare = LText(
            ru: "Сравни с похожими терминами (%@): в чём разница и когда что использовать.",
            en: "Compare it with similar terms (%@): what's the difference and when to use which.")
        static let askCompareAny = LText(
            ru: "С какими терминами его часто путают? Коротко: в чём разница.",
            en: "Which terms is it often confused with? Briefly: what's the difference.")
        static let customPlaceholder = LText(ru: "Свой вопрос…", en: "Your question…")
        static let send = LText(ru: "Спросить", en: "Ask")
        static let stop = LText(ru: "Стоп", en: "Stop")
        static let retry = LText(ru: "Повторить", en: "Retry")
        static let toNote = LText(ru: "В заметку", en: "To note")
        static let addedToNote = LText(ru: "Добавлено в заметку", en: "Added to the note")
        static let clearThread = LText(ru: "Очистить", en: "Clear")
        static let cost = LText(ru: "≈ %@", en: "≈ %@")
        static let notReady = LText(
            ru: "Добавьте ключ OpenRouter и модель в Настройках → ИИ.", en: "Add an OpenRouter key and a model in Settings → AI.")
        static let openSettings = LText(ru: "Открыть настройки", en: "Open Settings")
        // Settings
        static let section = LText(ru: "ИИ-объяснения", en: "AI explanations")
        static let toggle = LText(ru: "Объяснения через ИИ", en: "AI explanations")
        static let toggleHint = LText(
            ru: "Через OpenRouter, за твой счёт. Без этого приложение работает полностью.",
            en: "Through OpenRouter, paid by you. The app works fully without it.")
        static let key = LText(ru: "Ключ OpenRouter", en: "OpenRouter key")
        static let keyHint = LText(ru: "Хранится в Связке ключей macOS. Создать: openrouter.ai → Keys.", en: "Stored in the macOS Keychain. Create one at openrouter.ai → Keys.")
        static let keySaved = LText(ru: "Ключ сохранён", en: "Key saved")
        static let keyPlaceholder = LText(ru: "sk-or-…", en: "sk-or-…")
        static let saveKey = LText(ru: "Сохранить", en: "Save")
        static let deleteKey = LText(ru: "Удалить ключ", en: "Delete key")
        static let keyFailed = LText(ru: "Не удалось сохранить ключ в Связку ключей", en: "Couldn't save the key to the Keychain")
        static let model = LText(ru: "Модель", en: "Model")
        static let modelHint = LText(
            ru: "Выбери из списка моделей OpenRouter. Работает и при выключенном ИИ.",
            en: "Pick from the OpenRouter model list. Works with AI switched off too.")
        static let pickModel = LText(ru: "Выбрать модель", en: "Choose a model")
        static let searchModels = LText(ru: "Поиск: claude, gemini, qwen…", en: "Search: claude, gemini, qwen…")
        static let loadingModels = LText(ru: "Загружаю список моделей…", en: "Loading the model list…")
        static let noModels = LText(ru: "Ничего не найдено", en: "Nothing found")
        static let modelCount = LText(ru: "Моделей: %@", en: "Models: %@")
        static let manualModel = LText(
            ru: "Или впиши id модели вручную:", en: "Or type a model id by hand:")
        static let useModel = LText(ru: "Выбрать", en: "Use")
        static let free = LText(ru: "бесплатно", en: "free")
        static let pricePerMillion = LText(ru: "%@ / %@ за 1M токенов", en: "%@ / %@ per 1M tokens")
        static let context = LText(ru: "контекст %@", en: "%@ context")
        static let check = LText(ru: "Проверить", en: "Check")
        static let checking = LText(ru: "Проверяю…", en: "Checking…")
        static let checkOK = LText(ru: "Работает · тестовый вызов %@", en: "Works · test call %@")
        static let spent = LText(ru: "Потрачено в этом месяце", en: "Spent this month")
        static let spentHint = LText(
            ru: "По данным OpenRouter о стоимости каждого ответа", en: "From OpenRouter's cost of each answer")
        // Errors
        static let errorKey = LText(ru: "Ключ не принят. Проверьте его в Настройках → ИИ.", en: "The key was rejected. Check it in Settings → AI.")
        static let errorCredits = LText(ru: "На счёте OpenRouter закончились кредиты.", en: "Your OpenRouter credits have run out.")
        static let errorRate = LText(ru: "Слишком много запросов. Подожди минуту.", en: "Too many requests. Wait a minute.")
        static let errorHTTP = LText(ru: "Ошибка OpenRouter %@: %@", en: "OpenRouter error %@: %@")
        static let errorAPI = LText(ru: "Ошибка: %@", en: "Error: %@")
        static let errorNetwork = LText(ru: "Нет связи с OpenRouter: %@", en: "Can't reach OpenRouter: %@")
        static let errorFormat = LText(ru: "Непонятный ответ от OpenRouter", en: "Unexpected response from OpenRouter")
        static let errorEmpty = LText(
            ru: "Модель не вернула текст: похоже, весь лимит ушёл на размышления. Попробуй ещё раз или выбери модель попроще",
            en: "The model returned no text: it probably spent the whole limit on reasoning. Try again or pick a simpler model")
    }

    enum Exam {
        static let subtitle = LText(
            ru: "20 вопросов по теме, 10 — по большому разделу. От 80% — «Сдано», от 95% — «Отлично». На расписание повторений экзамен не влияет.",
            en: "20 questions per topic, 10 per large section. 80% passes, 95% is excellent. Exams don't change your review schedule.")
        static let normal = LText(ru: "Обычный", en: "Normal")
        static let hard = LText(ru: "Сложный", en: "Hard")
        static let hardHint = LText(ru: "Сложный добавляет термины уровня «К ядру».", en: "Hard adds core-level terms.")
        static let timer = LText(ru: "С таймером", en: "Timed")
        static let start = LText(ru: "Начать", en: "Start")
        static let tooFew = LText(ru: "Нужно хотя бы %@", en: "Needs at least %@")
        static let passed = LText(ru: "Сдано", en: "Passed")
        static let excellent = LText(ru: "Отлично", en: "Excellent")
        static let failed = LText(ru: "Не сдано", en: "Not passed")
        static let best = LText(ru: "лучший %@", en: "best %@")
        static let section = LText(ru: "Раздел «%@»", en: "Section “%@”")
        static let history = LText(ru: "История", en: "History")
        static let stop = LText(ru: "Завершить экзамен", en: "Finish exam")
        static let trueFalse = LText(ru: "Верно ли это описание?", en: "Is this description right?")
        static let yes = LText(ru: "Верно", en: "True")
        static let no = LText(ru: "Неверно", en: "False")
        static let yourAnswer = LText(ru: "Твой ответ: %@", en: "Your answer: %@")
        static let rightAnswer = LText(ru: "Правильно: %@", en: "Correct: %@")
        static let noAnswer = LText(ru: "нет ответа", en: "no answer")
        static let mistakes = LText(ru: "Ошибки", en: "Mistakes")
        static let noMistakes = LText(ru: "Ни одной ошибки", en: "No mistakes")
        static let addMistakes = LText(ru: "Добавить ошибки в изучение", en: "Add mistakes to study")
        static let retake = LText(ru: "Пересдать", en: "Retake")
        static let score = LText(ru: "%@ из %@", en: "%@ of %@")
        static let questions = LText(ru: "Вопросов: %@", en: "Questions: %@")
        static let empty = LText(ru: "Экзамены появятся, когда в темах будет больше терминов", en: "Exams appear once topics have more terms")
    }

    enum Motivation {
        static let level = LText(ru: "Уровень %@", en: "Level %@")
        static let xp = LText(ru: "%@ XP", en: "%@ XP")
        static let xpGained = LText(ru: "+%@ XP", en: "+%@ XP")
        static let xpEarned = LText(ru: "Опыт за занятие", en: "XP earned")
        static let streak = LText(ru: "Серия", en: "Streak")
        static let bestStreak = LText(ru: "Лучшая серия", en: "Best streak")
        static let goalMet = LText(ru: "Цель дня выполнена", en: "Daily goal met")
        static let levelUp = LText(ru: "Новый уровень", en: "Level up")
        static let unlocked = LText(ru: "Достижение открыто", en: "Achievement unlocked")
        static let todayCounted = LText(ru: "Сегодня засчитано", en: "Today counts")
        static let todayNotCounted = LText(ru: "Сегодня ещё не засчитано", en: "Today doesn't count yet")
        static let achievementsCount = LText(ru: "Открыто %@ из %@", en: "%@ of %@ unlocked")
        static let unlockedOn = LText(ru: "Открыто %@", en: "Unlocked %@")
        static let locked = LText(ru: "Закрыто", en: "Locked")
        static let toNextLevel = LText(ru: "%@ XP до уровня %@", en: "%@ XP to level %@")
    }

    enum Diagram {
        static let subtitle = LText(
            ru: "Живые схемы: шаги, потоки данных, сравнения.", en: "Live diagrams: steps, data flows, comparisons.")
        static let all = LText(ru: "Все", en: "All")
        static let overview = LText(ru: "Обзор", en: "Overview")
        static let step = LText(ru: "Шаг %@ из %@", en: "Step %@ of %@")
        static let previous = LText(ru: "Назад", en: "Previous")
        static let next = LText(ru: "Дальше", en: "Next")
        static let done = LText(ru: "Пройдена", en: "Done")
        static let startHint = LText(
            ru: "Нажми «Дальше», → или D, чтобы пройти схему по шагам.",
            en: "Press Next, → or D to walk through the diagram step by step.")
        static let keysHint = LText(ru: "← → или A D — шаги", en: "← → or A D — steps")
        static let embedHint = LText(
            ru: "← → или A D — шаги · пробел — на весь экран", en: "← → or A D — steps · Space — full screen")
        static let fullscreenHint = LText(
            ru: "← → или A D — шаги · пробел или Esc — свернуть", en: "← → or A D — steps · Space or Esc — close")
        static let collapse = LText(ru: "Свернуть", en: "Close")
        static let collapseHint = LText(
            ru: "Вернуться к статье (пробел или Esc)", en: "Back to the article (Space or Esc)")
        static let empty = LText(ru: "Схемы появятся позже", en: "Diagrams are coming")
    }

    enum Reader {
        static let study = LText(ru: "Учить", en: "Study")
        static let queued = LText(ru: "В очереди", en: "Queued")
        static let addedOne = LText(ru: "Термин добавлен в изучение", en: "Term added to study")
        static let addedMany = LText(ru: "Добавлено в изучение: %@", en: "Added to study: %@")
        static let addAll = LText(ru: "Добавить все в изучение", en: "Add all to study")
        static let allQueued = LText(ru: "Все термины уже в изучении", en: "All terms are already in study")
        static let termsInArticle = LText(ru: "Термины статьи", en: "Terms in this article")
        static let next = LText(ru: "Следующая статья", en: "Next article")
        static let read = LText(ru: "Прочитано", en: "Read")
        static let readPercent = LText(ru: "Прочитано %@", en: "%@ read")
        static let minutes = LText(ru: "%@ мин чтения", en: "%@ min read")
        static let noArticles = LText(ru: "Статьи появятся позже", en: "Articles are coming")
        static let noArticlesHint = LText(
            ru: "Материалы ещё пишутся.", en: "The content is still being written.")
        static let peek = LText(ru: "Показать на другом языке", en: "Show in the other language")
    }

    enum Interval {
        static let minutes = LText(ru: "%@ мин", en: "%@m")
        static let hours = LText(ru: "%@ ч", en: "%@h")
        static let days = LText(ru: "%@ дн", en: "%@d")
        static let months = LText(ru: "%@ мес", en: "%@mo")
        static let years = LText(ru: "%@ г", en: "%@y")
    }

    enum Onboarding {
        static let title = LText(ru: "Добро пожаловать в Latent", en: "Welcome to Latent")
        static let subtitle = LText(
            ru: "Пара настроек — и можно учиться. Всё меняется потом в Настройках.",
            en: "A couple of settings and you're ready. You can change everything later in Settings.")
        static let focusTitle = LText(ru: "Фокус-темы", en: "Focus topics")
        static let focusHint = LText(
            ru: "Новые термины сначала берутся отсюда, по порядку нажатия.",
            en: "New terms come from these first, in the order you tap them.")
        static let begin = LText(ru: "Начать", en: "Start")
    }

    enum Backup {
        static let section = LText(ru: "Данные", en: "Data")
        static let backups = LText(ru: "Резервные копии", en: "Backups")
        static let backupsHint = LText(
            ru: "Каждый день сохраняется копия прогресса, хранятся последние 14.",
            en: "A copy of your progress is saved daily; the last 14 are kept.")
        static let export = LText(ru: "Экспорт…", en: "Export…")
        static let importFile = LText(ru: "Импорт…", en: "Import…")
        static let openFolder = LText(ru: "Открыть папку", en: "Open folder")
        static let exported = LText(ru: "Прогресс сохранён в файл.", en: "Progress saved to the file.")
        static let imported = LText(ru: "Прогресс восстановлен из файла.", en: "Progress restored from the file.")
        static let failed = LText(ru: "Не получилось: %@", en: "That didn't work: %@")
        static let unreadable = LText(
            ru: "файл не похож на резервную копию Latent", en: "the file doesn't look like a Latent backup")
        static let newerFormat = LText(
            ru: "файл из более новой версии Latent", en: "the file comes from a newer Latent version")
        static let importTitle = LText(ru: "Заменить прогресс?", en: "Replace your progress?")
        static let importMessage = LText(
            ru: "Текущий прогресс заменится данными из файла. Перед этим сохранится копия.",
            en: "Your current progress will be replaced by the file. A copy is saved first.")
        static let replace = LText(ru: "Заменить", en: "Replace")
        static let cancel = LText(ru: "Отмена", en: "Cancel")
        static let reset = LText(ru: "Сбросить прогресс", en: "Reset progress")
        static let resetHint = LText(
            ru: "Удаляет повторения, статистику и заметки. Материалы остаются.",
            en: "Deletes reviews, statistics and notes. The content stays.")
        static let resetButton = LText(ru: "Сбросить…", en: "Reset…")
        static let resetTitle = LText(ru: "Сбросить весь прогресс?", en: "Reset all progress?")
        static let resetMessage = LText(
            ru: "Все карточки снова станут новыми.", en: "Every card becomes new again.")
        static let resetConfirmTitle = LText(ru: "Точно сбросить?", en: "Really reset?")
        static let resetConfirmMessage = LText(
            ru: "Отменить нельзя. Копия на всякий случай останется в папке резервных копий.",
            en: "This can't be undone. A safety copy stays in the backups folder.")
        static let resetDone = LText(ru: "Прогресс сброшен.", en: "Progress reset.")
        static let openFailed = LText(
            ru: "Не удалось открыть базу прогресса. Её копия лежит в папке резервных копий; сейчас прогресс не сохраняется.",
            en: "Couldn't open the progress database. A copy is in the backups folder; progress isn't being saved now.")
        static let saveFailed = LText(
            ru: "Не удалось сохранить прогресс.", en: "Couldn't save progress.")
    }

    enum Callout {
        static let note = LText(ru: "Заметка", en: "Note")
        static let tip = LText(ru: "Совет", en: "Tip")
        static let warn = LText(ru: "Осторожно", en: "Careful")
        static let analogy = LText(ru: "Аналогия", en: "Analogy")
        static let summary = LText(ru: "Итог", en: "Summary")
        static let diagram = LText(ru: "Схема", en: "Diagram")
    }

    enum Settings {
        static let language = LText(ru: "Язык", en: "Language")
        static let theme = LText(ru: "Тема", en: "Theme")
        static let accent = LText(ru: "Акцентный цвет", en: "Accent colour")
        static let themeSystem = LText(ru: "Система", en: "System")
        static let themeDark = LText(ru: "Тёмная", en: "Dark")
        static let themeLight = LText(ru: "Светлая", en: "Light")

        static let sectionAppearance = LText(ru: "Внешний вид", en: "Appearance")
        static let sectionStudy = LText(ru: "Обучение", en: "Study")
        static let sectionReading = LText(ru: "Чтение", en: "Reading")
        static let sectionProfile = LText(ru: "Профиль", en: "Profile")
        static let languageHint = LText(
            ru: "Интерфейс и материалы переключаются сразу.", en: "The interface and content switch at once.")
        static let accentHint = LText(
            ru: "Цвет кнопок, выделений и прогресса.", en: "The colour of buttons, highlights and progress.")
        static let animations = LText(ru: "Анимации", en: "Animations")
        static let animationsHint = LText(
            ru: "Системная настройка «Уменьшить движение» тоже учитывается.",
            en: "The system Reduce Motion setting is respected too.")
        static let sounds = LText(ru: "Звуки", en: "Sounds")
        static let soundsHint = LText(
            ru: "Тихие короткие сигналы при ответах и достижениях.",
            en: "Quiet short tones for answers and achievements.")
        static let volume = LText(ru: "Громкость", en: "Volume")
        static let soundPreset = LText(ru: "Набор звуков", en: "Sound set")
        static let soundPresetHint = LText(
            ru: "1 — мягкое дерево, 2 — капли, 3 — воздух. При выборе звучит пример.",
            en: "1 — soft wood, 2 — drops, 3 — air. Choosing one plays a sample.")
        static func presetName(_ number: Int, _ lang: Lang) -> String {
            lang == .ru ? "Пресет \(number)" : "Preset \(number)"
        }
        static let newPerDay = LText(ru: "Новых терминов в день", en: "New terms per day")
        static let newPerDayHint = LText(
            ru: "Сколько новых карточек добавлять в занятия каждый день.",
            en: "How many new cards to add to your sessions each day.")
        static let custom = LText(ru: "Своё", en: "Custom")
        static let maxReviews = LText(ru: "Лимит повторений в день", en: "Daily review limit")
        static let maxReviewsHint = LText(
            ru: "Если накопится больше, остальные перейдут на следующие дни.",
            en: "If more pile up, the rest move to the next days.")
        static let retention = LText(ru: "Целевая запоминаемость", en: "Target retention")
        static let retentionHint = LText(
            ru: "Выше — чаще повторения, но крепче память. 90 % — хороший баланс.",
            en: "Higher means more reviews but stronger memory. 90% is a good balance.")
        static let sessionSize = LText(ru: "Размер занятия", en: "Session size")
        static let sessionAllDue = LText(ru: "Все на сегодня", en: "All due today")
        static let classicOnly = LText(ru: "Только классика", en: "Classic only")
        static let classicOnlyHint = LText(
            ru: "Без тестов с вариантами ответа — только карточки с переворотом.",
            en: "No multiple-choice quizzes — flip cards only.")
        static let readerFont = LText(ru: "Шрифт статей", en: "Article text size")
        static let fontSmall = LText(ru: "Мелкий", en: "Small")
        static let fontMedium = LText(ru: "Средний", en: "Medium")
        static let fontLarge = LText(ru: "Крупный", en: "Large")
        static let userName = LText(ru: "Имя для приветствия", en: "Name for the greeting")
        static let optional = LText(ru: "Необязательно", en: "Optional")
    }
}
