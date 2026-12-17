import SwiftUI

/// Type scale (SPEC §8). SF Pro for text, SF Pro Rounded for numbers, SF Mono for code-like names.
enum Typo {
    static let largeTitle = Font.system(size: 32, weight: .bold)
    static let title = Font.system(size: 22, weight: .semibold)
    static let headline = Font.system(size: 16, weight: .semibold)
    static let body = Font.system(size: 14)
    static let bodyEmphasis = Font.system(size: 14, weight: .medium)
    static let caption = Font.system(size: 12)
    static let captionEmphasis = Font.system(size: 12, weight: .semibold)

    /// Article text; pair with `readingLineSpacing`.
    static func reading(_ size: ReadingSize = .medium) -> Font { .system(size: size.points) }
    static func readingLineSpacing(_ size: ReadingSize = .medium) -> CGFloat { size.points * 0.55 }

    /// Stats, XP, counters.
    static func number(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    /// Code-like names, flags, file extensions, code blocks.
    static func mono(_ size: CGFloat = 14, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    /// Term header: names in large type, monospaced when the term is code-like.
    static func termTitle(mono: Bool) -> Font {
        mono ? .system(size: 30, weight: .semibold, design: .monospaced) : largeTitle
    }
}

/// Reader font sizes S / M / L.
enum ReadingSize: String, CaseIterable, Sendable {
    case small, medium, large

    var points: CGFloat {
        switch self {
        case .small: 15
        case .medium: 17
        case .large: 19
        }
    }
}
