import SwiftUI

/// Our own solid button (no system glass). Use `.buttonStyle(.l(.primary))`.
struct LButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, ghost, destructive }
    enum Size { case small, regular, large }

    var kind: Kind = .secondary
    var size: Size = .regular

    func makeBody(configuration: Configuration) -> some View {
        LButtonBody(configuration: configuration, kind: kind, size: size)
    }
}

extension ButtonStyle where Self == LButtonStyle {
    static func l(_ kind: LButtonStyle.Kind = .secondary, size: LButtonStyle.Size = .regular) -> LButtonStyle {
        LButtonStyle(kind: kind, size: size)
    }
}

private struct LButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let kind: LButtonStyle.Kind
    let size: LButtonStyle.Size

    @Environment(\.accent) private var accent
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        configuration.label
            .font(font)
            .foregroundStyle(foreground)
            .padding(.horizontal, horizontalPadding)
            .frame(minHeight: height)
            .background(background, in: Radii.shape(radius))
            .overlay {
                if kind == .secondary {
                    Radii.shape(radius)
                        .strokeBorder(hovering ? Palette.strokeStrong : Palette.stroke, lineWidth: Layout.strokeWidth)
                }
            }
            .contentShape(Radii.shape(radius))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.4)
            .onHover { hovering = $0 }
            .motion(Motion.fade, value: hovering)
            .motion(Motion.fade, value: configuration.isPressed)
    }

    private var font: Font {
        switch size {
        case .small: Typo.captionEmphasis
        case .regular: Typo.bodyEmphasis
        case .large: Typo.headline
        }
    }

    private var height: CGFloat {
        switch size {
        case .small: 26
        case .regular: 32
        case .large: 44
        }
    }

    private var horizontalPadding: CGFloat {
        switch size {
        case .small: Space.xs + 2
        case .regular: Space.m - 2
        case .large: Space.l
        }
    }

    private var radius: CGFloat { size == .large ? Radii.m : Radii.s }

    private var foreground: Color {
        switch kind {
        case .primary: accent.onFill
        case .secondary, .ghost: Palette.text1
        case .destructive: Palette.again
        }
    }

    private var background: Color {
        switch kind {
        case .primary: accent.fill
        case .secondary: hovering ? Palette.surface2 : Palette.surface
        case .ghost, .destructive: hovering ? Palette.hover : .clear
        }
    }
}

/// A square icon-only button: toolbar actions, back, close.
struct LIconButtonStyle: ButtonStyle {
    var size: CGFloat = 28

    func makeBody(configuration: Configuration) -> some View {
        LIconButtonBody(configuration: configuration, size: size)
    }
}

extension ButtonStyle where Self == LIconButtonStyle {
    static var lIcon: LIconButtonStyle { LIconButtonStyle() }
}

private struct LIconButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let size: CGFloat

    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(hovering ? Palette.text1 : Palette.text2)
            .frame(width: size, height: size)
            .background(hovering || configuration.isPressed ? Palette.hover : .clear, in: Radii.shape(Radii.s))
            .contentShape(Radii.shape(Radii.s))
            .opacity(isEnabled ? 1 : 0.35)
            .onHover { hovering = $0 }
            .motion(Motion.fade, value: hovering)
    }
}
