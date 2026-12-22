import Foundation

/// Reads the bundled `Content` folder (CONTENT.md §2) into a `ContentStore`.
/// Never throws: every problem becomes a `ContentIssue` and the rest still loads.
/// `scripts/validate_content.py` is the strict check; this loader only has to be safe.
enum ContentLoader {
    static func bundledContentURL(in bundle: Bundle = .main) -> URL? {
        bundle.url(forResource: "Content", withExtension: nil)
    }

    static func load(from root: URL) -> ContentStore {
        var issues: [ContentIssue] = []
        let decoder = JSONDecoder()

        func relative(_ url: URL) -> String {
            let base = root.standardizedFileURL.path
            let path = url.standardizedFileURL.path
            return path.hasPrefix(base) ? String(path.dropFirst(base.count + 1)) : url.lastPathComponent
        }

        func decode<T: Decodable>(_ type: T.Type, _ url: URL) -> T? {
            do {
                return try decoder.decode(T.self, from: Data(contentsOf: url))
            } catch {
                issues.append(ContentIssue(file: relative(url), message: describe(error)))
                return nil
            }
        }

        let meta = decode(ContentMeta.self, root.appending(path: "meta.json")) ?? .empty
        let categories = decode(CategoriesFile.self, root.appending(path: "categories.json"))?.categories ?? []

        // Terms
        var terms: [String: Term] = [:]
        for ruURL in files(under: root.appending(path: "terms"), suffix: ".ru.json") {
            guard let records = decode([Failable<TermRecordRU>].self, ruURL) else { continue }
            let enURL = ruURL.deletingLastPathComponent()
                .appending(path: ruURL.lastPathComponent.replacingOccurrences(of: ".ru.json", with: ".en.json"))
            let english: [String: TermRecordEN] =
                FileManager.default.fileExists(atPath: enURL.path)
                ? (decode([String: Failable<TermRecordEN>].self, enURL) ?? [:]).compactMapValues { entry in
                    switch entry.result {
                    case .success(let value): return value
                    case .failure(let failure):
                        issues.append(ContentIssue(file: relative(enURL), message: failure.message))
                        return nil
                    }
                }
                : [:]
            for (index, record) in records.enumerated() {
                switch record.result {
                case .success(let ru):
                    if terms[ru.id] != nil {
                        issues.append(ContentIssue(file: relative(ruURL), message: "duplicate term id '\(ru.id)'"))
                        continue
                    }
                    terms[ru.id] = Term(ru: ru, en: english[ru.id])
                case .failure(let failure):
                    issues.append(ContentIssue(file: relative(ruURL), message: "[\(index)] \(failure.message)"))
                }
            }
        }

        // Articles
        var articles: [String: Article] = [:]
        for ruURL in files(under: root.appending(path: "articles"), suffix: ".ru.md") {
            guard let ru = readArticle(ruURL, issue: { issues.append(ContentIssue(file: relative(ruURL), message: $0)) })
            else { continue }
            let enURL = ruURL.deletingLastPathComponent()
                .appending(path: ruURL.lastPathComponent.replacingOccurrences(of: ".ru.md", with: ".en.md"))
            let en =
                FileManager.default.fileExists(atPath: enURL.path)
                ? readArticle(enURL, issue: { issues.append(ContentIssue(file: relative(enURL), message: $0)) })
                : nil
            articles[ru.id] = Article(
                id: ru.id, categoryId: ru.category, level: ru.level, diagramIds: ru.diagrams,
                ru: ru.text, en: en?.text)
        }

        // Diagrams
        var diagrams: [String: Diagram] = [:]
        for url in files(under: root.appending(path: "diagrams"), suffix: ".json") {
            guard let diagram = decode(Diagram.self, url) else { continue }
            diagrams[diagram.id] = diagram
        }

        // Tracks (optional file)
        let tracksURL = root.appending(path: "tracks.json")
        let tracks =
            FileManager.default.fileExists(atPath: tracksURL.path) ? decode(TracksFile.self, tracksURL)?.tracks ?? [] : []

        return ContentStore(
            meta: meta, categories: categories, terms: terms, articles: articles, diagrams: diagrams, tracks: tracks,
            issues: issues.sorted { ($0.file, $0.message) < ($1.file, $1.message) })
    }

    // MARK: - Helpers

    private struct ArticleFile {
        let id: String
        let category: String
        let level: Int
        let diagrams: [String]
        let text: ArticleText
    }

    private static func readArticle(_ url: URL, issue: (String) -> Void) -> ArticleFile? {
        let raw: String
        do {
            raw = try String(contentsOf: url, encoding: .utf8)
        } catch {
            issue("can't read: \(error.localizedDescription)")
            return nil
        }
        let front: FrontMatter
        do {
            front = try FrontMatter.parse(raw)
        } catch {
            issue("front matter: \(error)")
            return nil
        }
        guard let id = front.fields["id"], let category = front.fields["category"],
            let title = front.fields["title"], let summary = front.fields["summary"]
        else {
            issue("front matter needs id, category, title and summary")
            return nil
        }
        let level = front.fields["level"].flatMap(Int.init) ?? 1
        let minutes = front.fields["minutes"].flatMap(Int.init) ?? 5
        return ArticleFile(
            id: id, category: category, level: level, diagrams: front.lists["diagrams"] ?? [],
            text: ArticleText(title: title, summary: summary, minutes: minutes, body: front.body))
    }

    /// Regular files under `folder` (recursively) whose names end with `suffix`, sorted by path.
    private static func files(under folder: URL, suffix: String) -> [URL] {
        guard
            let enumerator = FileManager.default.enumerator(
                at: folder, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles])
        else { return [] }
        var result: [URL] = []
        for case let url as URL in enumerator where url.lastPathComponent.hasSuffix(suffix) {
            result.append(url)
        }
        return result.sorted { $0.path < $1.path }
    }
}
