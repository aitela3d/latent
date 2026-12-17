import Foundation

/// What an exam covers: a whole category, or one subcategory (when it has ≥ 15 terms).
struct ExamScope: Hashable, Sendable, Identifiable {
    let categoryId: String
    let subcategoryId: String?

    /// Stored in `ExamResult.scopeId`: "comfyui" or "comfyui/sampling".
    var id: String { subcategoryId.map { categoryId + "/" + $0 } ?? categoryId }

    init(categoryId: String, subcategoryId: String? = nil) {
        self.categoryId = categoryId
        self.subcategoryId = subcategoryId
    }

    init?(id: String) {
        let parts = id.split(separator: "/", maxSplits: 1).map(String.init)
        guard let first = parts.first, !first.isEmpty else { return nil }
        self.init(categoryId: first, subcategoryId: parts.count > 1 ? parts[1] : nil)
    }

    var questionTarget: Int { subcategoryId == nil ? 20 : 10 }
}

enum ExamDifficulty: String, Sendable, CaseIterable {
    case normal, hard

    /// Normal: level 1–2 terms; hard adds level 3.
    var maxLevel: Int { self == .hard ? 3 : 2 }
}

/// One exam question: a 4-option quiz, or a true/false statement «term — this gist».
enum ExamQuestion: Hashable, Sendable {
    case choice(QuizQuestion)
    case trueFalse(termId: String, title: String, mono: Bool, statement: String, isTrue: Bool, shownTermId: String)

    var termId: String {
        switch self {
        case .choice(let question): question.termId
        case .trueFalse(let termId, _, _, _, _, _): termId
        }
    }

    var optionCount: Int {
        switch self {
        case .choice(let question): question.options.count
        case .trueFalse: 2
        }
    }

    /// Option 0 is «Верно», 1 is «Неверно» for true/false.
    var correctIndex: Int {
        switch self {
        case .choice(let question): question.correctIndex
        case .trueFalse(_, _, _, _, let isTrue, _): isTrue ? 0 : 1
        }
    }
}

enum ExamBuilder {
    static let passMark = 0.8
    static let excellentMark = 0.95
    /// A scope needs this many eligible terms (debug preview data lowers it to try the screens).
    static var minimumTerms: Int { PreviewData.isOn ? 2 : 5 }
    static let subcategoryMinimum = 15

    static func eligibleTerms(_ scope: ExamScope, difficulty: ExamDifficulty, content: ContentStore) -> [Term] {
        let terms = scope.subcategoryId.map { content.terms(in: scope.categoryId, $0) } ?? content.terms(in: scope.categoryId)
        return terms.filter { !$0.retired && $0.level <= difficulty.maxLevel }
    }

    static func isAvailable(_ scope: ExamScope, difficulty: ExamDifficulty = .normal, content: ContentStore) -> Bool {
        eligibleTerms(scope, difficulty: difficulty, content: content).count >= minimumTerms
    }

    /// Category scope first, then subcategories with enough terms.
    static func scopes(for category: Category, content: ContentStore) -> [ExamScope] {
        let subs = category.subcategories.sorted { $0.order < $1.order }
            .filter { content.terms(in: category.id, $0.id).count >= subcategoryMinimum }
            .map { ExamScope(categoryId: category.id, subcategoryId: $0.id) }
        return [ExamScope(categoryId: category.id)] + subs
    }

    /// Up to 20 (10) questions, one per term, kinds mixed: term → gist, gist → term, true/false,
    /// expansion (abbreviations only). A term that can't make a quiz gets a true/false question.
    static func build(
        _ scope: ExamScope, difficulty: ExamDifficulty, content: ContentStore, lang: Lang, seed: UInt64
    ) -> [ExamQuestion] {
        var rng = SeededRandom(seed: seed)
        let pool = eligibleTerms(scope, difficulty: difficulty, content: content).shuffled(using: &rng)
        let picked = pool.prefix(scope.questionTarget)
        let rotation: [QuizQuestion.Kind?] = [.termToGist, .gistToTerm, nil, .expansion]
        return picked.enumerated().compactMap { index, term in
            var kind = rotation[index % rotation.count]
            if kind == .expansion, term.expansion == nil { kind = .termToGist }
            if let kind, let question = QuizBuilder.question(for: term, kind: kind, content: content, lang: lang, rng: &rng) {
                return .choice(question)
            }
            return trueFalse(for: term, content: content, lang: lang, rng: &rng)
        }
    }

    /// Half the time the term's own gist; otherwise the gist of a close neighbour.
    static func trueFalse(for term: Term, content: ContentStore, lang: Lang, rng: inout SeededRandom) -> ExamQuestion? {
        let label: (String) -> String = { content.terms[$0]?.primaryName ?? $0 }
        let wantsTrue = Bool.random(using: &rng)
        let neighbour = wantsTrue ? nil : QuizBuilder.distractorPool(for: term, content: content, rng: &rng).first
        let shown = neighbour ?? term
        return .trueFalse(
            termId: term.id, title: term.title, mono: term.mono,
            statement: MarkdownLite.plainText(shown.text(lang).gist, label: label), isTrue: shown.id == term.id,
            shownTermId: shown.id)
    }

    static func score(_ questions: [ExamQuestion], answers: [Int?]) -> Int {
        zip(questions, answers).filter { $0.0.correctIndex == $0.1 }.count
    }
}
