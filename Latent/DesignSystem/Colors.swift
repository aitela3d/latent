import AppKit
import SwiftUI

/// Colour tokens (SPEC §8). The only place in the app with raw colour values.
/// Every token adapts to the current appearance (dark / light) on its own.
enum Palette {
    // MARK: Neutrals
    static let background = adaptive(dark: 0x0E0E10, light: 0xF4F4F6)
    static let surface = adaptive(dark: 0x16161A, light: 0xFFFFFF)
    static let surface2 = adaptive(dark: 0x1E1E23, light: 0xEEEEF1)
    /// Sidebar: one step away from the background, no material.
    static let sidebar = adaptive(dark: 0x131316, light: 0xEAEAEE)
    /// Raised element on a surface-2 track: segmented knob, slider thumb.
    static let raised = adaptive(dark: 0x34343C, light: 0xFFFFFF)
    /// Hover fill for rows and ghost buttons.
    static let hover = adaptive(dark: 0xFFFFFF, darkAlpha: 0.05, light: 0x000000, lightAlpha: 0.045)
    /// Dimmed backdrop behind overlays (search, sheets).
    static let scrim = adaptive(dark: 0x000000, darkAlpha: 0.5, light: 0x000000, lightAlpha: 0.22)
    static let stroke = adaptive(dark: 0xFFFFFF, darkAlpha: 0.07, light: 0x000000, lightAlpha: 0.08)
    /// Brighter stroke for hover and focus.
    static let strokeStrong = adaptive(dark: 0xFFFFFF, darkAlpha: 0.14, light: 0x000000, lightAlpha: 0.16)
    static let text1 = adaptive(dark: 0xF2F2F4, light: 0x111114)
    static let text2 = adaptive(dark: 0xA3A3AD, light: 0x5D5D66)
    static let text3 = adaptive(dark: 0x6C6C75, light: 0x9A9AA3)

    // MARK: Semantic (answer grades and states)
    static let again = adaptive(dark: 0xD9665B, light: 0xC2483C)
    static let hard = adaptive(dark: 0xD9A441, light: 0xA8761A)
    static let good = adaptive(dark: 0x5FB37A, light: 0x2F8A4E)
    static let easy = adaptive(dark: 0x5B9BD9, light: 0x2D6FB3)

    /// Card shadow: light theme only (y 2, blur 12, 6 %).
    static let shadow = adaptive(dark: 0x000000, darkAlpha: 0, light: 0x000000, lightAlpha: 0.06)

    // MARK: Helpers

    static func adaptive(
        dark: UInt32, darkAlpha: CGFloat = 1,
        light: UInt32, lightAlpha: CGFloat = 1
    ) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                isDark(appearance) ? nsColor(dark, darkAlpha) : nsColor(light, lightAlpha)
            })
    }

    static func isDark(_ appearance: NSAppearance) -> Bool {
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    static func nsColor(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}
