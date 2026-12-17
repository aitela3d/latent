import Testing

@testable import Latent

struct L10nTests {
    @Test(arguments: [
        (1, PluralRules.RussianForm.one), (2, .few), (4, .few), (5, .many), (11, .many), (12, .many),
        (14, .many), (21, .one), (22, .few), (25, .many), (101, .one), (111, .many), (0, .many),
    ])
    func russianPluralForms(count: Int, expected: PluralRules.RussianForm) {
        #expect(PluralRules.russian(count) == expected)
    }

    @Test func pluralStrings() {
        #expect(Strings.Count.terms(1, .ru) == "1 термин")
        #expect(Strings.Count.terms(3, .ru) == "3 термина")
        #expect(Strings.Count.terms(5, .ru) == "5 терминов")
        #expect(Strings.Count.terms(1, .en) == "1 term")
        #expect(Strings.Count.terms(2, .en) == "2 terms")
    }

    @Test func placeholders() {
        #expect(Strings.Content.summary(.ru, "1.2") == "Версия материалов 1.2")
    }

    @Test func monthYear() {
        #expect(NumberFormat.monthYear("2026-12", .ru) == "декабрь 2026")
        #expect(NumberFormat.monthYear("2026-12", .en) == "December 2026")
        #expect(NumberFormat.monthYear("garbage", .en) == "garbage")
    }
}

struct DesignSystemTests {
    /// Text on accent fills and accent-coloured text must pass WCAG AA in both themes.
    @Test(arguments: Accent.allCases)
    func accentContrast(accent: Accent) {
        for hex in [accent.hex.dark, accent.hex.light] {
            #expect(ColorMath.contrast(ColorMath.bestText(on: hex), hex) >= 4.5, "\(accent) on fill")
        }
        let darkText = ColorMath.readable(accent.hex.dark, on: [ColorMath.darkBackground, ColorMath.darkSurface2])
        let lightText = ColorMath.readable(accent.hex.light, on: [ColorMath.lightBackground, ColorMath.lightSurface2])
        #expect(ColorMath.contrast(darkText, ColorMath.darkSurface2) >= 4.5)
        #expect(ColorMath.contrast(lightText, ColorMath.lightSurface2) >= 4.5)
    }
}
