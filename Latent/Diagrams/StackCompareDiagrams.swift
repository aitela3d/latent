import SwiftUI

/// stack: layers from top to bottom; children sit side by side inside their layer, at any depth.
struct StackDiagram: View {
    let diagram: Diagram
    let focus: DiagramFocus

    var body: some View {
        VStack(spacing: Space.xs) {
            ForEach(diagram.layers ?? []) { layer in
                StackLayerBox(layer: layer, focus: focus, depth: 0, ancestorLit: false)
            }
        }
        .motion(Motion.spring, value: focus)
    }
}

private struct StackLayerBox: View {
    let layer: DiagramLayer
    let focus: DiagramFocus
    let depth: Int
    let ancestorLit: Bool

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let style = DiagramRoleStyle.of(layer.role, accent: accent)
        let ringed = focus.isRinged(layer.id)
        let lit = focus.ids.isEmpty || ringed || ancestorLit || containsFocus(layer)
        let children = layer.children ?? []
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                Text(layer.label(lang))
                    .font(.system(size: depth == 0 ? 14 : 13, weight: .semibold))
                    .foregroundStyle(style.text)
                if let sublabel = layer.sublabel {
                    Text(sublabel(lang))
                        .font(.system(size: 11))
                        .foregroundStyle(style.secondary)
                }
                Spacer(minLength: 0)
                if layer.termId != nil {
                    Image(systemName: "info.circle")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(style.secondary)
                }
            }
            .lineLimit(2)
            .modifier(TermTap(termId: layer.termId))
            if !children.isEmpty {
                HStack(alignment: .top, spacing: Space.xs) {
                    ForEach(children) { child in
                        StackLayerBox(layer: child, focus: focus, depth: depth + 1, ancestorLit: ancestorLit || ringed)
                    }
                }
            }
        }
        .padding(.horizontal, Space.s)
        .padding(.vertical, depth == 0 ? Space.s : Space.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        // A lit container keeps full strength; its unlit children dim themselves.
        .diagramBox(style, lit: lit, ringed: ringed, radius: depth == 0 ? Radii.m : Radii.s)
    }

    private func containsFocus(_ layer: DiagramLayer) -> Bool {
        (layer.children ?? []).contains { focus.ids.contains($0.id) || containsFocus($0) }
    }
}

/// compare: horizontal bars scaled to the largest value, with the value and unit at the end.
struct CompareDiagram: View {
    let diagram: Diagram
    let focus: DiagramFocus
    var animated = true

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled
    @State private var grown = false

    var body: some View {
        let items = diagram.items ?? []
        let maxValue = max(items.map(\.value).max() ?? 1, 0.0001)
        Grid(alignment: .leading, horizontalSpacing: Space.s, verticalSpacing: Space.s) {
            ForEach(items) { item in
                let lit = focus.isLit(item.id)
                GridRow {
                    Text(item.label(lang))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.text1)
                        .lineLimit(2)
                        .frame(minWidth: 90, maxWidth: 150, alignment: .leading)
                        .modifier(TermTap(termId: item.termId))
                    GeometryReader { proxy in
                        let fraction = grown ? item.value / maxValue : 0
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.surface2)
                            Capsule()
                                .fill(barColor(item.role))
                                .frame(width: max(proxy.size.width * fraction, 6))
                                .overlay {
                                    if focus.isRinged(item.id) {
                                        Capsule().strokeBorder(accent.fill, lineWidth: DiagramMetrics.ring)
                                    }
                                }
                        }
                    }
                    .frame(height: 22)
                    Text(valueText(item))
                        .font(Typo.mono(12, weight: .semibold))
                        .foregroundStyle(Palette.text1)
                        .fixedSize()
                }
                .opacity(lit ? 1 : DiagramMetrics.dimmed)
            }
        }
        .motion(Motion.spring, value: focus)
        .onAppear {
            guard !grown else { return }
            withMotion(motionEnabled && animated, .easeOut(duration: 0.7)) { grown = true }
        }
    }

    private func barColor(_ role: DiagramRole?) -> Color {
        switch role ?? .process {
        case .input: Palette.text3
        case .process: Palette.text2
        case .model: accent.fill
        case .output: accent.fill.opacity(0.6)
        case .note: Palette.strokeStrong
        }
    }

    private func valueText(_ item: DiagramItem) -> String {
        let number = item.valueLabel?(lang) ?? NumberFormat.decimal(item.value, lang)
        guard let unit = diagram.unit else { return number }
        return number + "\u{00A0}" + unit(lang)
    }
}
