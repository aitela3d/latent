import SwiftUI

/// Role colours: the accent plus neutrals, crisp in both themes (SPEC §5.7).
struct DiagramRoleStyle {
    let fill: Color
    let stroke: Color
    let text: Color
    let secondary: Color
    var dashed = false

    static func of(_ role: DiagramRole?, accent: Accent) -> DiagramRoleStyle {
        switch role ?? .process {
        case .input:
            DiagramRoleStyle(fill: Palette.surface2, stroke: Palette.strokeStrong, text: Palette.text1, secondary: Palette.text2)
        case .process:
            DiagramRoleStyle(fill: Palette.surface, stroke: Palette.strokeStrong, text: Palette.text1, secondary: Palette.text2)
        case .model:
            DiagramRoleStyle(
                fill: accent.fill, stroke: accent.fill, text: accent.onFill, secondary: accent.onFill.opacity(0.8))
        case .output:
            DiagramRoleStyle(fill: accent.tint, stroke: accent.fill, text: Palette.text1, secondary: Palette.text2)
        case .note:
            DiagramRoleStyle(fill: .clear, stroke: Palette.strokeStrong, text: Palette.text2, secondary: Palette.text3, dashed: true)
        }
    }
}

enum DiagramMetrics {
    static let dimmed = 0.3
    static let ring: CGFloat = 2
    /// Thumbnails lay a diagram out at this width, then scale it down.
    static let thumbnailWidth: CGFloat = 620
}

/// Who is lit in the current step: everything when nothing is highlighted.
struct DiagramFocus: Equatable {
    var ids: Set<String> = []

    func isLit(_ id: String) -> Bool { ids.isEmpty || ids.contains(id) }
    func isRinged(_ id: String) -> Bool { ids.contains(id) }
}

extension View {
    /// A box in a diagram: role colours, accent ring when highlighted, dimmed when another part is.
    func diagramBox(_ style: DiagramRoleStyle, lit: Bool, ringed: Bool, radius: CGFloat = Radii.m) -> some View {
        modifier(DiagramBoxModifier(style: style, lit: lit, ringed: ringed, radius: radius))
    }
}

private struct DiagramBoxModifier: ViewModifier {
    let style: DiagramRoleStyle
    let lit: Bool
    let ringed: Bool
    let radius: CGFloat

    @Environment(\.accent) private var accent

    func body(content: Content) -> some View {
        content
            .background(style.fill, in: Radii.shape(radius))
            .overlay {
                Radii.shape(radius)
                    .strokeBorder(
                        ringed ? accent.fill : style.stroke,
                        style: StrokeStyle(
                            lineWidth: ringed ? DiagramMetrics.ring : Layout.strokeWidth, dash: style.dashed ? [4, 3] : []))
            }
            .shadow(color: ringed ? accent.fill.opacity(0.35) : .clear, radius: ringed ? 10 : 0)
            .opacity(lit ? 1 : DiagramMetrics.dimmed)
    }
}

/// Makes a part with a `termId` open the term popover.
struct TermTap: ViewModifier {
    let termId: String?
    @Environment(\.termPopover) private var termPopover

    func body(content: Content) -> some View {
        if let termId, let termPopover {
            content
                .contentShape(Rectangle())
                .onTapGesture { termPopover(termId) }
                .pointerStyle(.link)
                .accessibilityAddTraits(.isButton)
        } else {
            content
        }
    }
}
