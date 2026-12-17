import SwiftUI

/// The seven accent colours (SPEC §8). Burgundy is the default.
enum Accent: String, CaseIterable, Identifiable, Sendable {
    case burgundy, turquoise, navy, paleYellow, powderPink, sage, emerald

    var id: String { rawValue }

    static let `default` = Accent.burgundy

    /// Raw values: dark theme / light theme. The light turquoise is darkened from the
    /// spec's #0E8A86 so white text on it passes WCAG AA.
    var hex: (dark: UInt32, light: UInt32) {
        switch self {
        case .burgundy: (0xC04A5E, 0x8C1D33)
        case .turquoise: (0x3FC1B9, 0x0A7B77)
        case .navy: (0x2F54CC, 0x14286E)
        case .paleYellow: (0xE8D28A, 0xA8862A)
        case .powderPink: (0xE8B3BF, 0xB86C80)
        case .sage: (0x9DBA9F, 0x5A7D61)
        case .emerald: (0x16805A, 0x0B5C40)
        }
    }

    var name: LText {
        switch self {
        case .burgundy: LText(ru: "Бордо", en: "Burgundy")
        case .turquoise: LText(ru: "Бирюза", en: "Turquoise")
        case .navy: LText(ru: "Тёмно-синий", en: "Navy")
        case .paleYellow: LText(ru: "Бледно-жёлтый", en: "Pale yellow")
        case .powderPink: LText(ru: "Пудровый розовый", en: "Powder pink")
        case .sage: LText(ru: "Шалфейный", en: "Sage")
        case .emerald: LText(ru: "Изумрудный", en: "Emerald")
        }
    }

    /// Solid accent: buttons, active icons, progress.
    var fill: Color { Palette.adaptive(dark: hex.dark, light: hex.light) }

    /// ~14 % accent: chips, selection, heatmap base.
    var tint: Color { Palette.adaptive(dark: hex.dark, darkAlpha: 0.14, light: hex.light, lightAlpha: 0.14) }

    /// Text and icons placed on `fill`: whichever of the two text neutrals contrasts more.
    var onFill: Color {
        let dark = ColorMath.bestText(on: hex.dark)
        let light = ColorMath.bestText(on: hex.light)
        return Palette.adaptive(dark: dark, light: light)
    }

    /// Accent used as text (links, labels) on background/surface, nudged to WCAG AA if needed.
    var text: Color {
        let dark = ColorMath.readable(hex.dark, on: [ColorMath.darkBackground, ColorMath.darkSurface2])
        let light = ColorMath.readable(hex.light, on: [ColorMath.lightBackground, ColorMath.lightSurface2])
        return Palette.adaptive(dark: dark, light: light)
    }
}

private struct AccentKey: EnvironmentKey {
    static let defaultValue = Accent.default
}

extension EnvironmentValues {
    /// The owner's accent colour, set once at the root.
    var accent: Accent {
        get { self[AccentKey.self] }
        set { self[AccentKey.self] = newValue }
    }
}

/// WCAG contrast helpers working on raw sRGB hex values.
enum ColorMath {
    static let darkBackground: UInt32 = 0x0E0E10
    static let darkSurface2: UInt32 = 0x1E1E23
    static let lightBackground: UInt32 = 0xF4F4F6
    static let lightSurface2: UInt32 = 0xEEEEF1
    /// Text on accent fills: pure white or the dark text neutral.
    static let lightText: UInt32 = 0xFFFFFF
    static let darkText: UInt32 = 0x111114

    static func luminance(_ hex: UInt32) -> Double {
        func channel(_ value: UInt32) -> Double {
            let c = Double(value & 0xFF) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(hex >> 16) + 0.7152 * channel(hex >> 8) + 0.0722 * channel(hex)
    }

    static func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        let la = luminance(a)
        let lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    static func bestText(on fill: UInt32) -> UInt32 {
        contrast(lightText, fill) >= contrast(darkText, fill) ? lightText : darkText
    }

    /// Mixes `hex` toward black or white (whichever raises contrast) until it reaches
    /// `target` against every background.
    static func readable(_ hex: UInt32, on backgrounds: [UInt32], target: Double = 4.5) -> UInt32 {
        guard let first = backgrounds.first else { return hex }
        let towardWhite = luminance(first) < 0.5
        var current = hex
        var step = 0
        while backgrounds.contains(where: { contrast(current, $0) < target }) && step < 20 {
            step += 1
            current = mix(hex, towardWhite ? 0xFFFFFF : 0x000000, Double(step) * 0.05)
        }
        return current
    }

    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        func component(_ shift: UInt32) -> UInt32 {
            let ca = Double((a >> shift) & 0xFF)
            let cb = Double((b >> shift) & 0xFF)
            return UInt32((ca + (cb - ca) * t).rounded()) << shift
        }
        return component(16) | component(8) | component(0)
    }
}
