import SwiftUI

/// Interface and content language. Independent of the system locale; switching is instant.
enum Lang: String, CaseIterable, Identifiable, Sendable, Codable {
    case ru, en

    var id: String { rawValue }

    static let `default` = Lang.ru

    var locale: Locale { Locale(identifier: self == .ru ? "ru_RU" : "en_US") }

    var other: Lang { self == .ru ? .en : .ru }

    /// Name of the language written in that language.
    var nativeName: String { self == .ru ? "Русский" : "English" }
}

/// A UI string in both languages. Keys are the static members of `Strings`,
/// so a missing translation is a compile error, not a runtime surprise.
struct LText: Sendable, Hashable {
    let ru: String
    let en: String

    func callAsFunction(_ lang: Lang) -> String { lang == .ru ? ru : en }

    /// Fills `%@` placeholders in order.
    func callAsFunction(_ lang: Lang, _ args: String...) -> String {
        var result = self(lang)
        for arg in args {
            guard let range = result.range(of: "%@") else { break }
            result.replaceSubrange(range, with: arg)
        }
        return result
    }
}

private struct LangKey: EnvironmentKey {
    static let defaultValue = Lang.default
}

extension EnvironmentValues {
    var lang: Lang {
        get { self[LangKey.self] }
        set { self[LangKey.self] = newValue }
    }
}
