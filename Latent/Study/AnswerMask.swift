import Foundation

/// Hides a term's own names in its gist: «LoRA — небольшой файл…» → «••• — небольшой файл…».
/// Without it a question «суть → термин» (quiz, exam, match) would often contain its own answer.
enum AnswerMask {
    static let mark = "•••"

    /// The gist as plain text with the term's names and expansion hidden.
    static func gist(of term: Term, content: ContentStore, lang: Lang) -> String {
        let text = MarkdownLite.plainText(term.text(lang).gist) { content.terms[$0]?.primaryName ?? $0 }
        return hide(term.names + [term.expansion].compactMap { $0 }, in: text)
    }

    /// Longest names first, so «LoRA weights» is hidden whole and not as «••• weights».
    static func hide(_ names: [String], in text: String) -> String {
        names.sorted { $0.count > $1.count }.reduce(text) { result, name in
            guard let regex = regex(for: name) else { return result }
            return regex.stringByReplacingMatches(
                in: result, range: NSRange(result.startIndex..., in: result), withTemplate: mark)
        }
    }

    /// Whole words only. Names of up to three characters must match case («Go» is not «go»).
    private static func regex(for name: String) -> NSRegularExpression? {
        let words = name.split(whereSeparator: \.isWhitespace).map(String.init)
        guard name.count >= 2, !words.isEmpty else { return nil }
        let body = words.map(pattern).joined(separator: "\\s+")
        return try? NSRegularExpression(
            pattern: "(?<![\\p{L}\\p{N}])" + body + "(?![\\p{L}\\p{N}])", options: name.count > 3 ? .caseInsensitive : [])
    }

    /// Russian words also match with other endings: «Эпоха» hides «эпохи» and «эпохой».
    private static func pattern(_ word: String) -> String {
        guard word.count >= 4, let last = word.lowercased().last, isCyrillic(last) else {
            return NSRegularExpression.escapedPattern(for: word)
        }
        let stem = "аеёиоуыэюяьй".contains(last) ? String(word.dropLast()) : word
        return NSRegularExpression.escapedPattern(for: stem) + "[а-яё]{0,3}"
    }

    private static func isCyrillic(_ character: Character) -> Bool {
        ("а"..."я").contains(character) || character == "ё"
    }
}
