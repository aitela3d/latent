import Foundation

/// Everything the achievement rules look at, gathered once per check.
struct AchievementSnapshot: Sendable {
    var answers = 0
    var streak = Streak()
    var learned = 0
    var mature = 0
    var articlesRead = 0
    var diagramsDone = 0
    /// A category whose diagrams (at least 2) were all stepped through.
    var diagramCategoryDone = false
    var examsPassed = 0
    var examExcellent = false
    var level = 1
    var ownTerms = 0
    /// Every level 1–2 ComfyUI term is mature (and there is at least one).
    var comfyCoreMature = false
    /// Every term of some category (at least 10) is learned.
    var categoryLearned = false
    /// Set only by the check right after a session of ≥ 20 answers with no mistakes.
    var cleanSession = false
    /// Hour of the answer that triggered the check.
    var answerHour: Int?
}

/// An achievement: ids are stored in `AchievementUnlock` and must never change.
struct Achievement: Identifiable, Sendable {
    let id: String
    let symbol: String
    let title: LText
    let detail: LText
    let isMet: @Sendable (AchievementSnapshot) -> Bool
}

extension Achievement {
    static let all: [Achievement] = [
        Achievement(
            id: "first-step", symbol: "figure.walk", title: LText(ru: "Первый шаг", en: "First step"),
            detail: LText(ru: "Ответить на первую карточку", en: "Answer your first card")
        ) { $0.answers >= 1 },
        streak(3, symbol: "flame", title: LText(ru: "Разгон", en: "Warming up")),
        streak(7, symbol: "flame.fill", title: LText(ru: "Неделя подряд", en: "A week in a row")),
        streak(30, symbol: "calendar", title: LText(ru: "Месяц подряд", en: "A month in a row")),
        streak(100, symbol: "bolt.fill", title: LText(ru: "Сто дней", en: "A hundred days")),
        streak(365, symbol: "crown.fill", title: LText(ru: "Целый год", en: "A whole year")),
        learned(10, symbol: "leaf", title: LText(ru: "Первые десять", en: "First ten")),
        learned(100, symbol: "leaf.fill", title: LText(ru: "Сотня", en: "A hundred")),
        learned(500, symbol: "tree", title: LText(ru: "Пятьсот", en: "Five hundred")),
        learned(1000, symbol: "tree.fill", title: LText(ru: "Тысяча терминов", en: "A thousand terms")),
        Achievement(
            id: "mature-50", symbol: "seal", title: LText(ru: "Прочная память", en: "Solid memory"),
            detail: LText(ru: "50 терминов в долгой памяти (интервал от 21 дня)", en: "50 terms in long-term memory (21+ day interval)")
        ) { $0.mature >= 50 },
        Achievement(
            id: "mature-250", symbol: "seal.fill", title: LText(ru: "Фундамент", en: "Foundation"),
            detail: LText(ru: "250 терминов в долгой памяти", en: "250 terms in long-term memory")
        ) { $0.mature >= 250 },
        Achievement(
            id: "clean-session", symbol: "sparkles", title: LText(ru: "Чистая сессия", en: "Clean session"),
            detail: LText(ru: "Занятие от 20 ответов без единой ошибки", en: "A session of 20+ answers without a mistake")
        ) { $0.cleanSession },
        Achievement(
            id: "answers-1000", symbol: "rectangle.stack", title: LText(ru: "Тысяча ответов", en: "A thousand answers"),
            detail: LText(ru: "Дать 1000 ответов на карточки", en: "Give 1,000 answers")
        ) { $0.answers >= 1000 },
        Achievement(
            id: "answers-10000", symbol: "rectangle.stack.fill", title: LText(ru: "Десять тысяч", en: "Ten thousand"),
            detail: LText(ru: "Дать 10 000 ответов на карточки", en: "Give 10,000 answers")
        ) { $0.answers >= 10000 },
        articles(1, symbol: "doc.text", title: LText(ru: "Первая статья", en: "First article")),
        articles(10, symbol: "books.vertical", title: LText(ru: "Книжный червь", en: "Bookworm")),
        articles(50, symbol: "books.vertical.fill", title: LText(ru: "Библиотекарь", en: "Librarian")),
        Achievement(
            id: "diagram-1", symbol: "point.3.connected.trianglepath.dotted", title: LText(ru: "Первая схема", en: "First diagram"),
            detail: LText(ru: "Пройти схему до последнего шага", en: "Step through a diagram to the end")
        ) { $0.diagramsDone >= 1 },
        Achievement(
            id: "diagrams-category", symbol: "point.3.filled.connected.trianglepath.dotted",
            title: LText(ru: "Схемотехник", en: "Schematic mind"),
            detail: LText(ru: "Пройти все схемы одной темы", en: "Step through every diagram of a topic")
        ) { $0.diagramCategoryDone },
        Achievement(
            id: "diagrams-10", symbol: "square.grid.3x3.fill", title: LText(ru: "Наглядно", en: "Seeing it"),
            detail: LText(ru: "Пройти 10 схем", en: "Step through 10 diagrams")
        ) { $0.diagramsDone >= 10 },
        Achievement(
            id: "exam-pass", symbol: "checkmark.seal", title: LText(ru: "Экзаменатор", en: "Examiner"),
            detail: LText(ru: "Сдать первый экзамен (от 80%)", en: "Pass your first exam (80%+)")
        ) { $0.examsPassed >= 1 },
        Achievement(
            id: "exam-ace", symbol: "checkmark.seal.fill", title: LText(ru: "Отличник", en: "Top marks"),
            detail: LText(ru: "Сдать экзамен на 95% и выше", en: "Score 95% or more in an exam")
        ) { $0.examExcellent },
        Achievement(
            id: "exams-5", symbol: "graduationcap.fill", title: LText(ru: "Пять тем", en: "Five topics"),
            detail: LText(ru: "Сдать экзамены по пяти разным темам", en: "Pass exams in five different topics")
        ) { $0.examsPassed >= 5 },
        Achievement(
            id: "comfy-master", symbol: "point.3.connected.trianglepath.dotted", title: LText(ru: "Мастер ComfyUI", en: "ComfyUI master"),
            detail: LText(ru: "Все базовые термины ComfyUI в долгой памяти", en: "Every core ComfyUI term in long-term memory")
        ) { $0.comfyCoreMature },
        Achievement(
            id: "category-learned", symbol: "square.stack.3d.up.fill", title: LText(ru: "Тема закрыта", en: "Topic covered"),
            detail: LText(ru: "Выучить все термины одной темы", en: "Learn every term of a topic")
        ) { $0.categoryLearned },
        Achievement(
            id: "own-terms-10", symbol: "character.book.closed", title: LText(ru: "Свой словарь", en: "My own dictionary"),
            detail: LText(ru: "Добавить 10 своих терминов", en: "Add 10 terms of your own")
        ) { $0.ownTerms >= 10 },
        Achievement(
            id: "night-shift", symbol: "moon.stars.fill", title: LText(ru: "Ночная смена", en: "Night shift"),
            detail: LText(ru: "Позаниматься между полуночью и четырьмя утра", en: "Study between midnight and 4 a.m.")
        ) { (0..<4).contains($0.answerHour ?? -1) },
        Achievement(
            id: "early-bird", symbol: "sunrise.fill", title: LText(ru: "Ранняя пташка", en: "Early bird"),
            detail: LText(ru: "Позаниматься между пятью и семью утра", en: "Study between 5 and 7 a.m.")
        ) { (5..<7).contains($0.answerHour ?? -1) },
        level(5, symbol: "star", title: LText(ru: "Пятый уровень", en: "Level five")),
        level(10, symbol: "star.leadinghalf.filled", title: LText(ru: "Десятый уровень", en: "Level ten")),
        level(25, symbol: "star.fill", title: LText(ru: "Двадцать пятый уровень", en: "Level twenty-five")),
    ]

    static let byId: [String: Achievement] = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

    private static func streak(_ days: Int, symbol: String, title: LText) -> Achievement {
        Achievement(
            id: "streak-\(days)", symbol: symbol, title: title,
            detail: LText(ru: "Заниматься \(days) \(days == 3 ? "дня" : "дней") подряд", en: "Study \(days) days in a row")
        ) { $0.streak.best >= days }
    }

    private static func learned(_ count: Int, symbol: String, title: LText) -> Achievement {
        Achievement(
            id: "learned-\(count)", symbol: symbol, title: title,
            detail: LText(ru: "Выучить \(count) терминов", en: "Learn \(count) terms")
        ) { $0.learned >= count }
    }

    private static func articles(_ count: Int, symbol: String, title: LText) -> Achievement {
        Achievement(
            id: "articles-\(count)", symbol: symbol, title: title,
            detail: count == 1
                ? LText(ru: "Дочитать первую статью", en: "Finish your first article")
                : LText(ru: "Дочитать \(count) статей", en: "Finish \(count) articles")
        ) { $0.articlesRead >= count }
    }

    private static func level(_ value: Int, symbol: String, title: LText) -> Achievement {
        Achievement(
            id: "level-\(value)", symbol: symbol, title: title,
            detail: LText(ru: "Дойти до уровня \(value)", en: "Reach level \(value)")
        ) { $0.level >= value }
    }
}
