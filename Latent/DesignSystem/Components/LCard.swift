import SwiftUI

/// Surface + 1 pt stroke; a soft shadow in the light theme only (SPEC §8).
struct LCardModifier: ViewModifier {
    var padding: CGFloat = Space.m
    var radius: CGFloat = Radii.l
    var hovering = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Palette.surface, in: Radii.shape(radius))
            .overlay(
                Radii.shape(radius)
                    .strokeBorder(hovering ? Palette.strokeStrong : Palette.stroke, lineWidth: Layout.strokeWidth)
            )
            .shadow(color: Palette.shadow, radius: 12, x: 0, y: 2)
    }
}

extension View {
    func lCard(padding: CGFloat = Space.m, radius: CGFloat = Radii.l) -> some View {
        modifier(LCardModifier(padding: padding, radius: radius))
    }
}

/// A clickable card: lifts 1.5 pt and brightens its stroke on hover.
struct LCardButtonStyle: ButtonStyle {
    var padding: CGFloat = Space.m
    var radius: CGFloat = Radii.l

    func makeBody(configuration: Configuration) -> some View {
        LCardButtonBody(configuration: configuration, padding: padding, radius: radius)
    }
}

extension ButtonStyle where Self == LCardButtonStyle {
    static var lCard: LCardButtonStyle { LCardButtonStyle() }
}

private struct LCardButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let padding: CGFloat
    let radius: CGFloat
    @State private var hovering = false

    var body: some View {
        configuration.label
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(LCardModifier(padding: padding, radius: radius, hovering: hovering))
            .contentShape(Radii.shape(radius))
            .offset(y: hovering && !configuration.isPressed ? -Motion.hoverLift : 0)
            .scaleEffect(configuration.isPressed ? 0.99 : 1)
            .onHover { hovering = $0 }
            .motion(Motion.spring, value: hovering)
            .motion(Motion.fade, value: configuration.isPressed)
    }
}

/// Small pill: category labels, level, states. `tinted` uses the accent tint.
struct LChip: View {
    let text: String
    var symbol: String?
    var tinted = false
    var mono = false

    @Environment(\.accent) private var accent

    var body: some View {
        HStack(spacing: Space.xxs) {
            if let symbol {
                Image(systemName: symbol).font(.system(size: 10, weight: .semibold))
            }
            Text(text)
                .font(mono ? Typo.mono(11, weight: .medium) : Typo.captionEmphasis)
                .lineLimit(1)
        }
        .foregroundStyle(tinted ? accent.text : Palette.text2)
        .padding(.horizontal, Space.xs)
        .frame(height: 22)
        .background(tinted ? accent.tint : Palette.surface2, in: Capsule())
    }
}
