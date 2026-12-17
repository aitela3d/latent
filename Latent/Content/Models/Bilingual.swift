import Foundation

/// A content string in both languages (`{"ru": "…", "en": "…"}`). EN may be missing:
/// then the RU text is shown with a small "RU" badge (SPEC §3).
struct Bilingual: Codable, Sendable, Hashable {
    let ru: String
    let en: String?

    init(ru: String, en: String?) {
        self.ru = ru
        self.en = en
    }

    func callAsFunction(_ lang: Lang) -> String {
        lang == .en ? (en ?? ru) : ru
    }

    /// True when `lang` is EN and only the RU text exists.
    func isFallback(_ lang: Lang) -> Bool { lang == .en && en == nil }
}

/// A problem found while loading content. Shown in the UI, never a crash.
struct ContentIssue: Sendable, Hashable, Identifiable {
    /// Path relative to the content folder.
    let file: String
    let message: String

    var id: String { file + "|" + message }
}

/// Decodes one element of an array without failing the whole array.
struct Failable<Value: Decodable & Sendable>: Decodable, Sendable {
    let result: Result<Value, DecodeFailure>

    init(from decoder: Decoder) throws {
        do {
            result = .success(try Value(from: decoder))
        } catch {
            result = .failure(DecodeFailure(message: describe(error)))
        }
    }
}

struct DecodeFailure: Error, Sendable, Hashable {
    let message: String
}

/// A short, readable description of a decoding error: which key, where, what went wrong.
func describe(_ error: Error) -> String {
    guard let decoding = error as? DecodingError else { return error.localizedDescription }
    func path(_ context: DecodingError.Context) -> String {
        context.codingPath.map { $0.intValue.map { "[\($0)]" } ?? $0.stringValue }.joined(separator: ".")
    }
    switch decoding {
    case .keyNotFound(let key, let context):
        return "missing key '\(key.stringValue)' at \(path(context))"
    case .typeMismatch(_, let context), .valueNotFound(_, let context):
        return "wrong value at \(path(context)): \(context.debugDescription)"
    case .dataCorrupted(let context):
        return "invalid data at \(path(context)): \(context.debugDescription)"
    @unknown default:
        return decoding.localizedDescription
    }
}
