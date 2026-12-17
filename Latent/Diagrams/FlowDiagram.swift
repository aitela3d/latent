import SwiftUI

/// flow: boxes on an integer grid, arrows between them, pulses running along animated edges.
struct FlowDiagram: View {
    let diagram: Diagram
    let focus: DiagramFocus
    var animated = true

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled

    private var nodes: [DiagramNode] { diagram.nodes ?? [] }
    private var edges: [DiagramEdge] { diagram.edges ?? [] }
    private var columns: Int { (nodes.map(\.x).max() ?? 0) + 1 }
    private var rows: Int { (nodes.map(\.y).max() ?? 0) + 1 }

    var body: some View {
        GeometryReader { proxy in
            let grid = FlowGrid(width: proxy.size.width, columns: columns)
            let byId = Dictionary(nodes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            let segments = edges.compactMap { edge -> FlowSegment? in
                guard let from = byId[edge.from], let to = byId[edge.to] else { return nil }
                let twoWay = edges.contains { $0.from == edge.to && $0.to == edge.from }
                return FlowSegment(edge: edge, from: from, to: to, grid: grid, twoWay: twoWay)
            }
            ZStack(alignment: .topLeading) {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: !(animated && motionEnabled))) { timeline in
                    Canvas { context, _ in
                        let time = timeline.date.timeIntervalSinceReferenceDate
                        for segment in segments { draw(segment, in: &context, time: time) }
                    }
                }
                ForEach(segments.filter { $0.edge.label != nil }, id: \.id) { segment in
                    if let label = segment.edge.label {
                        let text = label(lang)
                        Text(text)
                            .font(Typo.mono(10, weight: .semibold))
                            .foregroundStyle(Palette.text2)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Palette.background, in: Capsule())
                            .fixedSize()
                            .position(segment.labelPoint(forWidth: FlowSegment.labelWidth(text)))
                            .opacity(edgeLit(segment) ? 1 : DiagramMetrics.dimmed)
                    }
                }
                ForEach(nodes) { node in
                    FlowNodeBox(node: node, focus: focus)
                        .frame(width: grid.nodeWidth, height: FlowMetrics.nodeHeight)
                        .position(grid.center(node))
                }
            }
        }
        .frame(height: CGFloat(rows) * FlowMetrics.cellHeight)
        .motion(Motion.spring, value: focus)
        .accessibilityElement(children: .contain)
    }

    private func edgeLit(_ segment: FlowSegment) -> Bool {
        focus.ids.isEmpty || (focus.ids.contains(segment.edge.from) && focus.ids.contains(segment.edge.to))
    }

    private func draw(_ segment: FlowSegment, in context: inout GraphicsContext, time: TimeInterval) {
        let lit = edgeLit(segment)
        let active = !focus.ids.isEmpty && lit
        let color = active ? accent.fill : (lit ? Palette.text3 : Palette.stroke)
        var line = Path()
        line.move(to: segment.start)
        line.addLine(to: segment.end)
        context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: active ? 2 : 1.5, lineCap: .round))
        context.fill(segment.arrowHead, with: .color(color))

        guard segment.edge.animated == true, lit, animated, motionEnabled else { return }
        let length = segment.length
        guard length > 1 else { return }
        let speed = 70.0
        for index in 0..<2 {
            let phase = (time * speed / length + Double(index) / 2).truncatingRemainder(dividingBy: 1)
            let point = segment.point(at: phase)
            let fade = min(phase / 0.15, (1 - phase) / 0.15, 1)
            let dot = Path(ellipseIn: CGRect(x: point.x - 3.5, y: point.y - 3.5, width: 7, height: 7))
            context.fill(dot, with: .color(accent.fill.opacity(fade)))
        }
    }
}

private struct FlowNodeBox: View {
    let node: DiagramNode
    let focus: DiagramFocus

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let style = DiagramRoleStyle.of(node.role, accent: accent)
        VStack(spacing: 2) {
            Text(node.label(lang))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(style.text)
            if let sublabel = node.sublabel {
                Text(sublabel(lang))
                    .font(.system(size: 11))
                    .foregroundStyle(style.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, Space.xs)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topTrailing) {
            if node.termId != nil {
                Image(systemName: "info.circle")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(style.secondary)
                    .padding(5)
            }
        }
        .diagramBox(style, lit: focus.isLit(node.id), ringed: focus.isRinged(node.id))
        .scaleEffect(focus.isRinged(node.id) ? 1.04 : 1)
        .modifier(TermTap(termId: node.termId))
    }
}

enum FlowMetrics {
    static let cellHeight: CGFloat = 118
    static let nodeHeight: CGFloat = 64
    static let maxNodeWidth: CGFloat = 210
}

/// Grid geometry: equal columns across the width, fixed row height.
struct FlowGrid {
    let cellWidth: CGFloat
    let nodeWidth: CGFloat

    init(width: CGFloat, columns: Int) {
        cellWidth = width / CGFloat(max(columns, 1))
        nodeWidth = max(min(cellWidth - 36, FlowMetrics.maxNodeWidth), 60)
    }

    func center(_ node: DiagramNode) -> CGPoint {
        CGPoint(x: (CGFloat(node.x) + 0.5) * cellWidth, y: (CGFloat(node.y) + 0.5) * FlowMetrics.cellHeight)
    }
}

/// One edge clipped to the borders of its two boxes; two-way pairs are pushed apart.
struct FlowSegment {
    let edge: DiagramEdge
    let start: CGPoint
    let end: CGPoint

    var id: String { edge.from + ">" + edge.to }

    init(edge: DiagramEdge, from: DiagramNode, to: DiagramNode, grid: FlowGrid, twoWay: Bool) {
        self.edge = edge
        var a = grid.center(from)
        var b = grid.center(to)
        let dx = b.x - a.x
        let dy = b.y - a.y
        let distance = max(hypot(dx, dy), 0.001)
        if twoWay {
            let shift: CGFloat = 7
            a = CGPoint(x: a.x - dy / distance * shift, y: a.y + dx / distance * shift)
            b = CGPoint(x: b.x - dy / distance * shift, y: b.y + dx / distance * shift)
        }
        let halfWidth = grid.nodeWidth / 2 + 4
        let halfHeight = FlowMetrics.nodeHeight / 2 + 4
        let toBorder = min(
            abs(dx) > 0.001 ? halfWidth / abs(dx) : .infinity, abs(dy) > 0.001 ? halfHeight / abs(dy) : .infinity)
        let t = min(toBorder, 0.45)
        start = CGPoint(x: a.x + dx * t, y: a.y + dy * t)
        end = CGPoint(x: b.x - dx * t, y: b.y - dy * t)
    }

    var length: Double { hypot(end.x - start.x, end.y - start.y) }

    func point(at fraction: Double) -> CGPoint {
        CGPoint(x: start.x + (end.x - start.x) * fraction, y: start.y + (end.y - start.y) * fraction)
    }

    /// Estimated capsule width of an edge label: the label font is monospaced (~0.6 em per glyph at 10 pt).
    static func labelWidth(_ text: String) -> CGFloat { CGFloat(text.count) * 6.1 + 10 }

    /// Midpoint of the edge, or, for a horizontal edge too short to hold the label,
    /// a point in the empty band above the two boxes so the label is never hidden under them.
    func labelPoint(forWidth width: CGFloat) -> CGPoint {
        let mid = point(at: 0.5)
        let horizontal = abs(end.y - start.y) < 1
        guard horizontal, length < width + 6 else { return mid }
        return CGPoint(x: mid.x, y: mid.y - FlowMetrics.nodeHeight / 2 - 13)
    }

    var arrowHead: Path {
        let angle = atan2(end.y - start.y, end.x - start.x)
        let size: CGFloat = 8
        var path = Path()
        path.move(to: end)
        path.addLine(to: CGPoint(x: end.x - size * cos(angle - 0.45), y: end.y - size * sin(angle - 0.45)))
        path.addLine(to: CGPoint(x: end.x - size * cos(angle + 0.45), y: end.y - size * sin(angle + 0.45)))
        path.closeSubpath()
        return path
    }
}
