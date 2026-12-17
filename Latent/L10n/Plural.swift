import Foundation

/// A counted noun in both languages: `Strings.Count.terms(5, .ru)` → «5 терминов».
/// Each form contains `%d` where the number goes, so the number can also be dropped or moved.
struct LPlural: Sendable, Hashable {
    /// Russian: 1 термин, 2 термина, 5 терминов.
    let ruOne: String
    let ruFew: String
    let ruMany: String
    /// English: 1 term, 2 terms.
    let enOne: String
    let enOther: String

    func callAsFunction(_ count: Int, _ lang: Lang) -> String {
        let template =
            switch lang {
            case .ru:
                switch PluralRules.russian(count) {
                case .one: ruOne
                case .few: ruFew
                case .many: ruMany
                }
            case .en:
                count == 1 ? enOne : enOther
            }
        return template.replacingOccurrences(of: "%d", with: NumberFormat.integer(count, lang))
    }
}

enum PluralRules {
    enum RussianForm: Equatable { case one, few, many }

    /// CLDR rules for Russian integers.
    static func russian(_ count: Int) -> RussianForm {
        let n = abs(count)
        let mod10 = n % 10
        let mod100 = n % 100
        if mod10 == 1 && mod100 != 11 { return .one }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) { return .few }
        return .many
    }
}

/// Numbers and dates formatted with the selected interface language, not the system locale.
enum NumberFormat {
    static func integer(_ value: Int, _ lang: Lang) -> String {
        value.formatted(.number.locale(lang.locale))
    }

    /// Up to one decimal: «8,5» / "8.5".
    static func decimal(_ value: Double, _ lang: Lang) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).locale(lang.locale))
    }

    static func percent(_ fraction: Double, _ lang: Lang) -> String {
        fraction.formatted(.percent.precision(.fractionLength(0)).locale(lang.locale))
    }

    /// «декабрь 2026» / "December 2026" from an `asOf` value like "2026-12".
    static func monthYear(_ asOf: String, _ lang: Lang) -> String {
        let parts = asOf.split(separator: "-").compactMap { Int($0) }
        guard parts.count >= 2,
            let date = Calendar(identifier: .gregorian).date(from: DateComponents(year: parts[0], month: parts[1]))
        else { return asOf }
        // Russian needs the standalone month name: «декабрь 2026», not «декабря 2026».
        if lang == .ru, let month = standaloneRussianMonth(parts[1]) {
            return "\(month) \(parts[0])"
        }
        return date.formatted(Date.FormatStyle(locale: lang.locale).month(.wide).year())
    }

    private static func standaloneRussianMonth(_ month: Int) -> String? {
        let names = [
            "январь", "февраль", "март", "апрель", "май", "июнь",
            "июль", "август", "сентябрь", "октябрь", "ноябрь", "декабрь",
        ]
        return names.indices.contains(month - 1) ? names[month - 1] : nil
    }
}
