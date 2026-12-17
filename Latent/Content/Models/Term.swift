import Foundation

/// A term card (CONTENT.md §3): language-neutral fields plus the text in each language.
struct Term: Sendable, Hashable, Identifiable {
    enum Volatility: String, Codable, Sendable { case evergreen, volatile }

    let id: String
    let categoryId: String
    let subcategoryId: String
    /// Curriculum position inside the subcategory.
    let order: Int
    /// 1 основа, 2 полезно, 3 продвинутое.
    let level: Int
    /// Primary name first, then variants.
    let names: [String]
    let mono: Bool
    let expansion: String?
    /// Russian translation, shown in the RU interface only.
    let translation: String?
    let code: String?
    /// Ids of terms this one is often confused with; the one-line notes are in `TermText`.
    let confusedWith: [String]
    let related: [String]
    let diagramIds: [String]
    let volatility: Volatility
    /// "YYYY-MM" for volatile terms.
    let asOf: String?
    let sources: [String]
    let retired: Bool
    let ru: TermText
    let en: TermText?

    var title: String { names.joined(separator: " / ") }
    var primaryName: String { names.first ?? id }

    /// The text in `lang`; falls back to RU (with `isFallback`) when EN is missing.
    func text(_ lang: Lang) -> TermText { lang == .en ? (en ?? ru) : ru }
    func isFallback(_ lang: Lang) -> Bool { lang == .en && en == nil }
}

struct TermText: Sendable, Hashable {
    /// Суть: 1–2 sentences.
    let gist: String
    /// Глубже: 60–160 words.
    let deeper: String
    /// К ядру: 120–320 words; may be absent for simple terms.
    let core: String?
    let example: String
    let analogy: String?
    let etymology: String?
    /// One-line difference for each id in `Term.confusedWith`.
    let confusedNotes: [String: String]
}

// MARK: - File records

/// One entry of `terms/<category>/<subcategory>.ru.json`.
struct TermRecordRU: Decodable, Sendable {
    struct Confusion: Decodable, Sendable {
        let id: String
        let note: String
    }

    let id: String
    let category: String
    let subcategory: String
    let order: Int
    let level: Int
    let names: [String]
    let mono: Bool?
    let expansion: String?
    let translation: String?
    let gist: String
    let deeper: String
    let core: String?
    let example: String
    let code: String?
    let analogy: String?
    let etymology: String?
    let confusedWith: [Confusion]?
    let related: [String]?
    let diagramIds: [String]?
    let volatility: Term.Volatility?
    let asOf: String?
    let sources: [String]?
    let retired: Bool?
}

/// One value of `terms/<category>/<subcategory>.en.json` (an object keyed by term id).
struct TermRecordEN: Decodable, Sendable {
    let gist: String
    let deeper: String
    let core: String?
    let example: String
    let analogy: String?
    let etymology: String?
    let confusedWithNotes: [String: String]?
}

extension Term {
    init(ru record: TermRecordRU, en: TermRecordEN?) {
        id = record.id
        categoryId = record.category
        subcategoryId = record.subcategory
        order = record.order
        level = record.level
        names = record.names
        mono = record.mono ?? false
        expansion = record.expansion
        translation = record.translation
        code = record.code
        confusedWith = (record.confusedWith ?? []).map(\.id)
        related = record.related ?? []
        diagramIds = record.diagramIds ?? []
        volatility = record.volatility ?? .evergreen
        asOf = record.asOf
        sources = record.sources ?? []
        retired = record.retired ?? false
        ru = TermText(
            gist: record.gist, deeper: record.deeper, core: record.core, example: record.example,
            analogy: record.analogy, etymology: record.etymology,
            confusedNotes: Dictionary(
                (record.confusedWith ?? []).map { ($0.id, $0.note) }, uniquingKeysWith: { first, _ in first }))
        self.en = en.map {
            TermText(
                gist: $0.gist, deeper: $0.deeper, core: $0.core, example: $0.example,
                analogy: $0.analogy, etymology: $0.etymology, confusedNotes: $0.confusedWithNotes ?? [:])
        }
    }
}
