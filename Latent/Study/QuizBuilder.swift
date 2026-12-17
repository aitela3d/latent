import Foundation

/// Deterministic generator (SplitMix64) so sessions and tests are reproducible.
struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// A multiple-choice question: Quiz (term ⇄ gist) or Expansion (abbreviation → expansion).
struct QuizQuestion: Hashable, Sendable {
    enum Kind: Hashable, Sendable { case termToGist, gistToTerm, expansion }

    let termId: String
    let kind: Kind
    let prompt: String
    let promptIsMono: Bool
    let options: [String]
    let correctIndex: Int
    /// Term ids behind each option, for «Открыть» links after a wrong answer.
    let optionTermIds: [String]
}

/// SPEC §5.3 mode mix: new/learning → Classic; review → ~60 % Classic, 30 % Quiz, 10 % Expansion
/// (Expansion only for abbreviations). «Только классика» turns quizzes off.
enum ModePicker {
    static func mode(
        for state: SRSState, term: Term, classicOnly: Bool, rng: inout SeededRandom
    ) -> StudyMode {
        guard state == .review, !classicOnly else { return .classic }
        let roll = Double.random(in: 0..<1, using: &rng)
        if roll < 0.6 { return .classic }
        if roll < 0.9 || term.expansion == nil { return .quiz }
        return .expansion
    }
}

enum QuizBuilder {
    static let optionCount = 4
    /// Correct and faster than this → Good, slower → Hard (SPEC §5.3).
    static let fastAnswer: TimeInterval = 15

    static func grade(correct: Bool, seconds: TimeInterval) -> Grade {
        guard correct else { return .again }
        return seconds < fastAnswer ? .good : .hard
    }

    /// Nil when there aren't enough distinct distractors; the session then falls back to Classic.
    static func question(
        for term: Term, kind: QuizQuestion.Kind, content: ContentStore, lang: Lang, rng: inout SeededRandom
    ) -> QuizQuestion? {
        let label: (String) -> String = { content.terms[$0]?.primaryName ?? $0 }
        func gist(_ term: Term) -> String { MarkdownLite.plainText(term.text(lang).gist, label: label) }

        let answer: (Term) -> String? =
            switch kind {
            case .termToGist: { gist($0) }
            case .gistToTerm: { $0.title }
            case .expansion: { $0.expansion }
            }
        guard let correct = answer(term) else { return nil }

        var chosen: [Term] = []
        var seen: Set<String> = [normalize(correct)]
        for candidate in distractorPool(for: term, content: content, rng: &rng) {
            guard let text = answer(candidate), seen.insert(normalize(text)).inserted else { continue }
            chosen.append(candidate)
            if chosen.count == optionCount - 1 { break }
        }
        guard chosen.count == optionCount - 1 else { return nil }

        var options = chosen.map { ($0.id, answer($0) ?? "") } + [(term.id, correct)]
        options.shuffle(using: &rng)
        let correctIndex = options.firstIndex { $0.0 == term.id } ?? 0
        let prompt =
            switch kind {
            case .termToGist: term.title
            case .gistToTerm: gist(term)
            case .expansion: term.primaryName
            }
        return QuizQuestion(
            termId: term.id, kind: kind, prompt: prompt, promptIsMono: kind != .gistToTerm && term.mono,
            options: options.map(\.1), correctIndex: correctIndex, optionTermIds: options.map(\.0))
    }

    /// confusedWith first, then same subcategory and level, same subcategory, same category, anything.
    /// Each tier is shuffled so repeated questions vary.
    static func distractorPool(for term: Term, content: ContentStore, rng: inout SeededRandom) -> [Term] {
        let others = content.terms.values.filter { $0.id != term.id && !$0.retired }.sorted { $0.id < $1.id }
        let confused = term.confusedWith.compactMap { content.terms[$0] }.filter { !$0.retired }
        let tiers: [(Term) -> Bool] = [
            { $0.subcategoryId == term.subcategoryId && $0.categoryId == term.categoryId && $0.level == term.level },
            { $0.subcategoryId == term.subcategoryId && $0.categoryId == term.categoryId },
            { $0.categoryId == term.categoryId },
            { _ in true },
        ]
        var pool = confused.shuffled(using: &rng)
        var used = Set(pool.map(\.id))
        for tier in tiers {
            let group = others.filter { !used.contains($0.id) && tier($0) }.shuffled(using: &rng)
            pool += group
            used.formUnion(group.map(\.id))
        }
        return pool
    }

    private static func normalize(_ text: String) -> String {
        SearchIndex.normalize(text).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
