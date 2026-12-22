import Foundation

/// All bundled content, decoded once at launch. Immutable and safe to share across threads.
struct ContentStore: Sendable {
    let meta: ContentMeta
    /// Sorted by `order`; subcategories sorted too.
    let categories: [Category]
    let terms: [String: Term]
    let articles: [String: Article]
    let diagrams: [String: Diagram]
    let tracks: [LearningTrack]
    /// Non-retired terms per subcategory key `category/subcategory`, in curriculum order.
    let termsBySubcategory: [String: [Term]]
    /// Articles that link to each term, by term id.
    let articleIdsByTerm: [String: [String]]
    let searchIndex: SearchIndex
    /// Problems found while loading. Empty when the content is valid.
    let issues: [ContentIssue]

    static let empty = ContentStore(
        meta: .empty, categories: [], terms: [:], articles: [:], diagrams: [:], issues: [])

    init(
        meta: ContentMeta, categories: [Category], terms: [String: Term], articles: [String: Article],
        diagrams: [String: Diagram], tracks: [LearningTrack] = [], issues: [ContentIssue]
    ) {
        self.meta = meta
        self.categories = categories
            .sorted { $0.order < $1.order }
            .map {
                Category(
                    id: $0.id, order: $0.order, sfSymbol: $0.sfSymbol, name: $0.name,
                    description: $0.description,
                    subcategories: $0.subcategories.sorted { $0.order < $1.order })
            }
        self.terms = terms
        self.articles = articles
        self.diagrams = diagrams
        self.tracks = tracks
        self.issues = issues
        var grouped: [String: [Term]] = [:]
        for term in terms.values where !term.retired {
            grouped[Self.key(term.categoryId, term.subcategoryId), default: []].append(term)
        }
        termsBySubcategory = grouped.mapValues { group in
            group.sorted { ($0.order, $0.level, $0.id) < ($1.order, $1.level, $1.id) }
        }
        var mentions: [String: Set<String>] = [:]
        for article in articles.values {
            let links = MarkdownLite.termLinks(in: article.ru.body) + MarkdownLite.termLinks(in: article.en?.body ?? "")
            for termId in links { mentions[termId, default: []].insert(article.id) }
        }
        articleIdsByTerm = mentions.mapValues { $0.sorted() }
        searchIndex = SearchIndex(terms: terms, articles: articles, diagrams: diagrams)
    }

    static func key(_ category: String, _ subcategory: String) -> String { category + "/" + subcategory }

    func category(_ id: String) -> Category? { categories.first { $0.id == id } }

    func terms(in category: String, _ subcategory: String) -> [Term] {
        termsBySubcategory[Self.key(category, subcategory)] ?? []
    }

    /// All active terms of a category, subcategory by subcategory in curriculum order.
    func terms(in categoryId: String) -> [Term] {
        guard let category = category(categoryId) else { return [] }
        return category.subcategories.flatMap { terms(in: categoryId, $0.id) }
    }

    func track(_ id: String?) -> LearningTrack? { tracks.first { $0.id == id } }

    var activeTermCount: Int { terms.values.lazy.filter { !$0.retired }.count }

    func articles(in categoryId: String) -> [Article] {
        articles.values.filter { $0.categoryId == categoryId }.sorted { ($0.level, $0.id) < ($1.level, $1.id) }
    }

    func diagrams(in categoryId: String) -> [Diagram] {
        diagrams.values.filter { $0.category == categoryId }.sorted { $0.id < $1.id }
    }
}
