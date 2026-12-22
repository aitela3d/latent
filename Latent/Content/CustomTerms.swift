import Foundation

/// The owner's own terms (SPEC §5.10) merged into the bundled content, so they take part in SRS,
/// search and exams. They live in the chosen category under the extra subcategory «Мои термины»;
/// "my" is also a category of its own, shown only when something is in it.
enum CustomTerms {
    static let categoryId = "my"
    static let subcategoryId = "my"
    static let idPrefix = "my-"

    static func isCustom(_ termId: String) -> Bool { termId.hasPrefix(idPrefix) }

    static let subcategory = Subcategory(
        id: subcategoryId, order: 10_000,
        name: Bilingual(ru: Strings.Library.myTerms.ru, en: Strings.Library.myTerms.en), description: nil)

    static let category = Category(
        id: categoryId, order: 10_000, sfSymbol: "person.crop.square",
        name: Bilingual(ru: Strings.Library.myTerms.ru, en: Strings.Library.myTerms.en),
        description: Bilingual(ru: Strings.Library.myTermsHint.ru, en: Strings.Library.myTermsHint.en),
        subcategories: [subcategory])

    /// Bundled content plus custom terms. Custom ids never collide: bundled ids can't start with "my-".
    static func merge(_ base: ContentStore, custom: [Term]) -> ContentStore {
        guard !custom.isEmpty else { return base }
        let used = Set(custom.map(\.categoryId))
        var categories = base.categories.map { category in
            guard used.contains(category.id) else { return category }
            return Category(
                id: category.id, order: category.order, sfSymbol: category.sfSymbol, name: category.name,
                description: category.description, subcategories: category.subcategories + [subcategory])
        }
        if used.contains(categoryId) { categories.append(category) }
        let known = Set(categories.map(\.id))
        var terms = base.terms
        for term in custom where known.contains(term.categoryId) { terms[term.id] = term }
        return ContentStore(
            meta: base.meta, categories: categories, terms: terms, articles: base.articles,
            diagrams: base.diagrams, tracks: base.tracks, issues: base.issues)
    }

    /// A new stable id from the primary name: "my-" + latin slug, or a short random tail.
    static func makeId(for names: [String], existing: Set<String>) -> String {
        let slug = (names.first ?? "").lowercased()
            .map { $0.isASCII && ($0.isLetter || $0.isNumber) ? String($0) : "-" }.joined()
            .split(separator: "-").joined(separator: "-")
        let base = idPrefix + (slug.isEmpty ? String(UUID().uuidString.prefix(8)).lowercased() : String(slug.prefix(40)))
        var id = base
        var index = 2
        while existing.contains(id) {
            id = base + "-\(index)"
            index += 1
        }
        return id
    }
}

/// The editor's working copy; plain strings so the form can bind to it.
struct CustomTermDraft: Sendable, Equatable {
    var names = ""
    var expansion = ""
    var translation = ""
    var categoryId = CustomTerms.categoryId
    var level = 1
    var gistRU = ""
    var deeperRU = ""
    var coreRU = ""
    var exampleRU = ""
    var gistEN = ""
    var deeperEN = ""
    var coreEN = ""
    var exampleEN = ""

    var nameList: [String] {
        names.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    var isValid: Bool { !nameList.isEmpty && !gistRU.trimmed.isEmpty }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Nil for blank text.
    var nonBlank: String? { trimmed.isEmpty ? nil : trimmed }
}

extension Term {
    /// A content term built from the owner's record.
    init(custom record: CustomTerm) {
        let en: TermText? = record.gistEN?.nonBlank.map { gist in
            TermText(
                gist: gist, deeper: record.deeperEN?.trimmed ?? "", core: record.coreEN?.nonBlank,
                example: record.exampleEN?.trimmed ?? "", analogy: nil, etymology: nil, confusedNotes: [:])
        }
        self.init(
            id: record.termId, categoryId: record.categoryId, subcategoryId: CustomTerms.subcategoryId,
            order: Int(record.createdAt.timeIntervalSince1970), level: min(max(record.level, 1), 3),
            names: record.names, mono: false, expansion: record.expansion?.nonBlank,
            translation: record.translation?.nonBlank, code: nil, confusedWith: [], related: [], diagramIds: [],
            volatility: .evergreen, asOf: nil, sources: [], retired: false,
            ru: TermText(
                gist: record.gistRU, deeper: record.deeperRU, core: record.coreRU?.nonBlank, example: record.exampleRU,
                analogy: nil, etymology: nil, confusedNotes: [:]),
            en: en)
    }
}
