import Foundation

/// The Markdown subset used in terms and articles (CONTENT.md §3, SPEC §5.6).
/// Blocks: `##`/`###` headings, paragraphs, `- ` and `1. ` lists, ``` code fences, `> ` quotes,
/// `:::note|tip|warn|analogy|summary … :::` callouts, `| a | b |` tables, `{{diagram:id}}`,
/// and a paragraph that is a single `code span` (a formula).
/// Inline: `**bold**`, `*italic*`, `` `code` ``, `[[term-id]]`, `[[term-id|label]]`.
indirect enum MDBlock: Hashable, Sendable {
    case heading(level: Int, text: String)
    case paragraph(String)
    case bullets([String])
    case numbered([String])
    case code(String)
    case quote(String)
    case callout(kind: CalloutKind, blocks: [MDBlock])
    case table(header: [String], rows: [[String]])
    case diagram(String)
    case formula(String)
}

enum CalloutKind: String, Sendable, CaseIterable {
    case note, tip, warn, analogy, summary
}

enum MarkdownLite {
    static let termScheme = "latent-term"

    // MARK: Blocks

    static func parse(_ text: String) -> [MDBlock] {
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var index = 0
        return parseBlocks(lines, &index, until: nil)
    }

    private static func parseBlocks(_ lines: [String], _ index: inout Int, until terminator: String?) -> [MDBlock] {
        var blocks: [MDBlock] = []
        var paragraph: [String] = []

        func flushParagraph() {
            guard !paragraph.isEmpty else { return }
            let text = paragraph.joined(separator: "\n")
            paragraph = []
            if let formula = singleCodeSpan(text) {
                blocks.append(.formula(formula))
            } else {
                blocks.append(.paragraph(text))
            }
        }

        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if let terminator, trimmed == terminator {
                index += 1
                flushParagraph()
                return blocks
            }
            if trimmed.isEmpty {
                flushParagraph()
                index += 1
                continue
            }
            if trimmed.hasPrefix("```") {
                flushParagraph()
                index += 1
                var code: [String] = []
                while index < lines.count, !lines[index].trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                    code.append(lines[index])
                    index += 1
                }
                index += 1  // closing fence
                blocks.append(.code(code.joined(separator: "\n")))
                continue
            }
            if trimmed.hasPrefix(":::"), let kind = CalloutKind(rawValue: String(trimmed.dropFirst(3))) {
                flushParagraph()
                index += 1
                blocks.append(.callout(kind: kind, blocks: parseBlocks(lines, &index, until: ":::")))
                continue
            }
            if let level = headingLevel(trimmed) {
                flushParagraph()
                blocks.append(.heading(level: level, text: String(trimmed.dropFirst(level + 1))))
                index += 1
                continue
            }
            if let id = diagramEmbed(trimmed) {
                flushParagraph()
                blocks.append(.diagram(id))
                index += 1
                continue
            }
            if trimmed.hasPrefix("|") {
                flushParagraph()
                var rows: [[String]] = []
                while index < lines.count, lines[index].trimmingCharacters(in: .whitespaces).hasPrefix("|") {
                    let row = tableCells(lines[index])
                    if !row.allSatisfy(isSeparatorCell) { rows.append(row) }
                    index += 1
                }
                if let header = rows.first {
                    blocks.append(.table(header: header, rows: Array(rows.dropFirst())))
                }
                continue
            }
            if trimmed.hasPrefix("> ") {
                flushParagraph()
                var quote: [String] = []
                while index < lines.count, lines[index].trimmingCharacters(in: .whitespaces).hasPrefix(">") {
                    quote.append(lines[index].trimmingCharacters(in: .whitespaces).dropFirst().trimmingCharacters(in: .whitespaces))
                    index += 1
                }
                blocks.append(.quote(quote.joined(separator: "\n")))
                continue
            }
            if bulletItem(trimmed) != nil {
                flushParagraph()
                var items: [String] = []
                while index < lines.count, let item = bulletItem(lines[index].trimmingCharacters(in: .whitespaces)) {
                    items.append(item)
                    index += 1
                }
                blocks.append(.bullets(items))
                continue
            }
            if numberedItem(trimmed) != nil {
                flushParagraph()
                var items: [String] = []
                while index < lines.count, let item = numberedItem(lines[index].trimmingCharacters(in: .whitespaces)) {
                    items.append(item)
                    index += 1
                }
                blocks.append(.numbered(items))
                continue
            }
            paragraph.append(trimmed)
            index += 1
        }
        flushParagraph()
        return blocks
    }

    private static func headingLevel(_ line: String) -> Int? {
        if line.hasPrefix("### ") { return 3 }
        if line.hasPrefix("## ") { return 2 }
        if line.hasPrefix("# ") { return 1 }
        return nil
    }

    private static func diagramEmbed(_ line: String) -> String? {
        guard line.hasPrefix("{{diagram:"), line.hasSuffix("}}") else { return nil }
        let id = line.dropFirst("{{diagram:".count).dropLast(2).trimmingCharacters(in: .whitespaces)
        return id.isEmpty ? nil : id
    }

    private static func bulletItem(_ line: String) -> String? {
        line.hasPrefix("- ") ? String(line.dropFirst(2)) : nil
    }

    private static func numberedItem(_ line: String) -> String? {
        guard let dot = line.firstIndex(of: "."), line[..<dot].allSatisfy(\.isNumber), !line[..<dot].isEmpty
        else { return nil }
        let rest = line[line.index(after: dot)...]
        return rest.hasPrefix(" ") ? String(rest.dropFirst()) : nil
    }

    private static func tableCells(_ line: String) -> [String] {
        var trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("|") { trimmed.removeFirst() }
        if trimmed.hasSuffix("|") { trimmed.removeLast() }
        return trimmed.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
    }

    private static func isSeparatorCell(_ cell: String) -> Bool {
        !cell.isEmpty && cell.allSatisfy { $0 == "-" || $0 == ":" }
    }

    /// "`x = y`" → "x = y" when the whole paragraph is one code span.
    private static func singleCodeSpan(_ text: String) -> String? {
        guard text.count > 2, text.hasPrefix("`"), text.hasSuffix("`"), !text.contains("\n") else { return nil }
        let inner = text.dropFirst().dropLast()
        return inner.contains("`") ? nil : String(inner)
    }

    // MARK: Inline

    /// Inline Markdown to an AttributedString. Term links become `latent-term://<id>` links;
    /// `label` gives the display text for `[[id]]` without a label.
    static func inline(_ text: String, label: (String) -> String) -> AttributedString {
        let source = replacingTermLinks(in: text) { id, custom in
            let shown = (custom ?? label(id)).replacingOccurrences(of: "]", with: "")
            return "[\(shown)](\(termScheme)://\(id))"
        }
        let options = AttributedString.MarkdownParsingOptions(
            allowsExtendedAttributes: false, interpretedSyntax: .inlineOnlyPreservingWhitespace,
            failurePolicy: .returnPartiallyParsedIfPossible)
        return (try? AttributedString(markdown: source, options: options)) ?? AttributedString(text)
    }

    /// Text with `[[links]]` replaced by their labels and `*`/`` ` `` marks dropped (for search).
    static func plainText(_ text: String, label: (String) -> String) -> String {
        replacingTermLinks(in: text) { id, custom in custom ?? label(id) }
            .filter { $0 != "*" && $0 != "`" }
    }

    /// Ids of all `[[term]]` links, in order of appearance.
    static func termLinks(in text: String) -> [String] {
        var ids: [String] = []
        _ = replacingTermLinks(in: text) { id, _ in
            ids.append(id)
            return ""
        }
        return ids
    }

    private static func replacingTermLinks(in text: String, _ transform: (String, String?) -> String) -> String {
        var result = ""
        var rest = text[...]
        while let open = rest.range(of: "[[") {
            result += rest[..<open.lowerBound]
            let after = rest[open.upperBound...]
            guard let close = after.range(of: "]]") else {
                result += rest[open.lowerBound...]
                return result
            }
            let body = after[..<close.lowerBound]
            let parts = body.split(separator: "|", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if let id = parts.first, !id.isEmpty {
                result += transform(id, parts.count > 1 ? parts[1] : nil)
            }
            rest = after[close.upperBound...]
        }
        result += rest
        return result
    }
}
