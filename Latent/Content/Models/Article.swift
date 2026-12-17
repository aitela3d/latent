import Foundation

/// An article (CONTENT.md §7): `articles/<category>/<id>.ru.md` and `.en.md`, each with front matter.
struct Article: Sendable, Hashable, Identifiable {
    let id: String
    let categoryId: String
    let level: Int
    let diagramIds: [String]
    let ru: ArticleText
    let en: ArticleText?

    func text(_ lang: Lang) -> ArticleText { lang == .en ? (en ?? ru) : ru }
    func isFallback(_ lang: Lang) -> Bool { lang == .en && en == nil }
}

struct ArticleText: Sendable, Hashable {
    let title: String
    let summary: String
    let minutes: Int
    /// Markdown-lite body without the front matter.
    let body: String
}

/// Front matter between two `---` lines: `key: value` and `key: [a, b]`. Nothing more.
struct FrontMatter: Sendable, Hashable {
    let fields: [String: String]
    let lists: [String: [String]]
    let body: String

    enum ParseError: Error, Equatable {
        case missingFrontMatter
        case unterminated
        case badLine(String)
    }

    static func parse(_ text: String) throws(ParseError) -> FrontMatter {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        var lines = normalized.split(separator: "\n", omittingEmptySubsequences: false)[...]
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---" else { throw .missingFrontMatter }
        lines = lines.dropFirst()
        var fields: [String: String] = [:]
        var lists: [String: [String]] = [:]
        while let line = lines.first {
            lines = lines.dropFirst()
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed == "---" {
                let body = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                return FrontMatter(fields: fields, lists: lists, body: body)
            }
            if trimmed.isEmpty { continue }
            guard let colon = trimmed.firstIndex(of: ":") else { throw .badLine(String(trimmed)) }
            let key = trimmed[..<colon].trimmingCharacters(in: .whitespaces)
            let value = trimmed[trimmed.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("[") && value.hasSuffix("]") {
                lists[key] = value.dropFirst().dropLast()
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
            } else {
                fields[key] = unquoted(value)
            }
        }
        throw .unterminated
    }

    /// `"a \"b\""` → `a "b"`. YAML-style double quotes let a value hold a colon or quotes.
    private static func unquoted(_ value: String) -> String {
        guard value.count >= 2, value.hasPrefix("\""), value.hasSuffix("\"") else { return value }
        var result = ""
        var escaping = false
        for char in value.dropFirst().dropLast() {
            if escaping {
                result.append(char)
                escaping = false
            } else if char == "\\" {
                escaping = true
            } else {
                result.append(char)
            }
        }
        return result
    }
}
