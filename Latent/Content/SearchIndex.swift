import Foundation

/// In-memory search over terms, articles and diagrams in both languages (SPEC §5.9).
/// Case-, diacritic- and ё-insensitive; exact / prefix / substring matches plus one typo
/// for query words of 5+ characters (names only, to keep it fast).
struct SearchIndex: Sendable {
    enum Kind: Int, Sendable, CaseIterable { case term, article, diagram }

    struct Hit: Sendable, Hashable, Identifiable {
        let kind: Kind
        let id: String
        let score: Double
    }

    struct Results: Sendable {
        var terms: [Hit] = []
        var articles: [Hit] = []
        var diagrams: [Hit] = []
        var isEmpty: Bool { terms.isEmpty && articles.isEmpty && diagrams.isEmpty }
        /// Flat order used for keyboard navigation.
        var all: [Hit] { terms + articles + diagrams }
    }

    /// Pre-split bytes and scalars: matching compares plain arrays, not Unicode-aware Strings
    /// (both sides go through the same `normalize`, so byte equality is exact).
    private struct Field: Sendable {
        let bytes: [UInt8]
        let words: [[UInt8]]
        /// Only for fuzzy fields: the words as scalars for the one-edit check.
        let scalars: [[Unicode.Scalar]]
        let weight: Double
        let fuzzy: Bool
    }

    private struct Token {
        let bytes: [UInt8]
        let scalars: [Unicode.Scalar]
    }

    private struct Entry: Sendable {
        let kind: Kind
        let id: String
        let fields: [Field]
        let names: [String]
    }

    private let entries: [Entry]

    static let empty = SearchIndex(entries: [])

    private init(entries: [Entry]) {
        self.entries = entries
    }

    init(terms: [String: Term], articles: [String: Article], diagrams: [String: Diagram]) {
        var entries: [Entry] = []
        for term in terms.values where !term.retired {
            var fields = term.names.map { Self.field($0, weight: 10, fuzzy: true) }
            if let expansion = term.expansion { fields.append(Self.field(expansion, weight: 7, fuzzy: true)) }
            if let translation = term.translation { fields.append(Self.field(translation, weight: 7, fuzzy: true)) }
            let label: (String) -> String = { terms[$0]?.primaryName ?? $0 }
            fields.append(Self.field(MarkdownLite.plainText(term.ru.gist, label: label), weight: 2, fuzzy: false))
            if let en = term.en {
                fields.append(Self.field(MarkdownLite.plainText(en.gist, label: label), weight: 2, fuzzy: false))
            }
            entries.append(Entry(kind: .term, id: term.id, fields: fields, names: term.names.map(Self.normalize)))
        }
        for article in articles.values {
            var fields = [
                Self.field(article.ru.title, weight: 6, fuzzy: true),
                Self.field(article.ru.summary, weight: 2, fuzzy: false),
            ]
            if let en = article.en {
                fields.append(Self.field(en.title, weight: 6, fuzzy: true))
                fields.append(Self.field(en.summary, weight: 2, fuzzy: false))
            }
            entries.append(Entry(kind: .article, id: article.id, fields: fields, names: []))
        }
        for diagram in diagrams.values {
            var fields = [
                Self.field(diagram.title.ru, weight: 6, fuzzy: true),
                Self.field(diagram.caption.ru, weight: 2, fuzzy: false),
            ]
            if let en = diagram.title.en { fields.append(Self.field(en, weight: 6, fuzzy: true)) }
            if let en = diagram.caption.en { fields.append(Self.field(en, weight: 2, fuzzy: false)) }
            entries.append(Entry(kind: .diagram, id: diagram.id, fields: fields, names: []))
        }
        self.entries = entries.sorted { ($0.kind.rawValue, $0.id) < ($1.kind.rawValue, $1.id) }
    }

    func search(_ query: String, limit: Int = 8) -> Results {
        let normalized = Self.normalize(query)
        let tokens = Self.words(normalized).map { Token(bytes: Array($0.utf8), scalars: Array($0.unicodeScalars)) }
        guard !tokens.isEmpty else { return Results() }
        let queryBytes = Array(normalized.utf8)
        var hits: [Hit] = []
        for entry in entries {
            var total = 0.0
            var matchedAll = true
            for token in tokens {
                let best = entry.fields.reduce(0.0) { max($0, Self.score(token, in: $1) * $1.weight) }
                if best == 0 {
                    matchedAll = false
                    break
                }
                total += best
            }
            guard matchedAll else { continue }
            if entry.names.contains(normalized) { total += 50 }
            // The whole query opening a name, expansion or title beats the same words further in
            // ("Low-Rank" → "Low-Rank Adaptation" before "Weight-Decomposed Low-Rank Adaptation").
            if entry.fields.contains(where: { $0.fuzzy && $0.bytes.starts(with: queryBytes) }) { total += 3 }
            hits.append(Hit(kind: entry.kind, id: entry.id, score: total))
        }
        hits.sort { ($0.score, $1.id) > ($1.score, $0.id) }
        var results = Results()
        for hit in hits {
            switch hit.kind {
            case .term where results.terms.count < limit: results.terms.append(hit)
            case .article where results.articles.count < limit / 2: results.articles.append(hit)
            case .diagram where results.diagrams.count < limit / 2: results.diagrams.append(hit)
            default: break
            }
        }
        return results
    }

    // MARK: Matching

    private static func score(_ token: Token, in field: Field) -> Double {
        var best = 0.0
        for word in field.words {
            if word == token.bytes { return 1 }
            if word.starts(with: token.bytes) { best = 0.8 }
        }
        if best > 0 { return best }
        if token.scalars.count >= 2, contains(field.bytes, token.bytes) { return 0.5 }
        let length = token.scalars.count
        if field.fuzzy, length >= 5,
            field.scalars.contains(where: { abs($0.count - length) <= 1 && withinOneEdit($0, token.scalars) })
        {
            return 0.3
        }
        return 0
    }

    private static func contains(_ haystack: [UInt8], _ needle: [UInt8]) -> Bool {
        guard !needle.isEmpty, needle.count <= haystack.count else { return false }
        return haystack.withUnsafeBytes { h in
            needle.withUnsafeBytes { n in memmem(h.baseAddress, h.count, n.baseAddress, n.count) != nil }
        }
    }

    /// Damerau–Levenshtein distance ≤ 1 (one insertion, deletion, substitution or swap).
    static func withinOneEdit(_ a: String, _ b: String) -> Bool {
        withinOneEdit(Array(a.unicodeScalars), Array(b.unicodeScalars))
    }

    private static func withinOneEdit(_ x: [Unicode.Scalar], _ y: [Unicode.Scalar]) -> Bool {
        if x == y { return true }
        if abs(x.count - y.count) > 1 { return false }
        var i = 0
        while i < min(x.count, y.count), x[i] == y[i] { i += 1 }
        if x.count == y.count {
            if x[(i + 1)...] == y[(i + 1)...] { return true }
            return i + 1 < x.count && x[i] == y[i + 1] && x[i + 1] == y[i] && x[(i + 2)...] == y[(i + 2)...]
        }
        let (long, short) = x.count > y.count ? (x, y) : (y, x)
        return long[(i + 1)...] == short[i...]
    }

    // MARK: Normalisation

    static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .precomposedStringWithCanonicalMapping
    }

    static func words(_ normalized: String) -> [String] {
        normalized.split { !($0.isLetter || $0.isNumber) }.map(String.init)
    }

    private static func field(_ text: String, weight: Double, fuzzy: Bool) -> Field {
        let normalized = normalize(text)
        let split = words(normalized)
        return Field(
            bytes: Array(normalized.utf8), words: split.map { Array($0.utf8) },
            scalars: fuzzy ? split.map { Array($0.unicodeScalars) } : [], weight: weight, fuzzy: fuzzy)
    }
}
