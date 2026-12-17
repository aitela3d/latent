import SwiftUI

/// Spacing scale (SPEC §8): 4 / 8 / 12 / 16 / 24 / 32 / 48.
enum Space {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    static let m: CGFloat = 16
    static let l: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
}

/// Corner radii (SPEC §8), always used with continuous corners.
enum Radii {
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24

    static func shape(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }
}

/// Fixed layout sizes.
enum Layout {
    static let minWindowWidth: CGFloat = 1100
    static let minWindowHeight: CGFloat = 720
    static let readingWidth: CGFloat = 680
    static let strokeWidth: CGFloat = 1
}
