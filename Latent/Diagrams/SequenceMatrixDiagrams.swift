import SwiftUI

/// sequence: one frame at a time; the player steps through the frames.
struct SequenceDiagram: View {
    let diagram: Diagram
    let index: Int

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(\.motionEnabled) private var motionEnabled

    var body: some View {
        let frames = diagram.frames ?? []
        if frames.indices.contains(index) {
            let frame = frames[index]
            VStack(alignment: .leading, spacing: Space.m) {
                HStack(spacing: Space.xs) {
                    ForEach(frames.indices, id: \.self) { position in
                        Capsule()
                            .fill(position <= index ? accent.fill : Palette.surface2)
                            .frame(height: 4)
                    }
                }
                Text(frame.label(lang))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Palette.text1)
                if let progress = frame.progress {
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.surface2)
                            Capsule()
                                .fill(accent.fill)
                                .frame(width: max(proxy.size.width * min(max(progress, 0), 1), 6))
                        }
                    }
                    .frame(height: 10)
                }
                if let items = frame.items, !items.isEmpty {
                    FlowLayout(spacing: Space.xs) {
                        ForEach(items) { item in
                            SequenceItemChip(item: item)
                        }
                    }
                }
            }
            .id(frame.id)
            .transition(motionEnabled ? .opacity.combined(with: .offset(x: 12)) : .identity)
            .motion(Motion.spring, value: index)
        }
    }
}

private struct SequenceItemChip: View {
    let item: DiagramFrameItem

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let on = item.highlight == true
        Text(item.label(lang))
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(on ? accent.onFill : Palette.text1)
            .padding(.horizontal, Space.s)
            .padding(.vertical, 6)
            .background(on ? accent.fill : Palette.surface2, in: Radii.shape(Radii.s))
            .overlay(Radii.shape(Radii.s).strokeBorder(on ? accent.fill : Palette.stroke, lineWidth: Layout.strokeWidth))
            .modifier(TermTap(termId: item.termId))
    }
}

/// matrix: rows × columns with marks or short labels; a step lights rows and/or columns.
struct MatrixDiagram: View {
    let diagram: Diagram
    let focus: DiagramFocus

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let rows = diagram.rows ?? []
        let columns = diagram.columns ?? []
        let cells = Dictionary(
            (diagram.cells ?? []).map { ($0.row + "|" + $0.column, $0) }, uniquingKeysWith: { first, _ in first })
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            GridRow {
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                ForEach(columns) { column in
                    header(column)
                        .opacity(columnLit(column.id) ? 1 : DiagramMetrics.dimmed)
                }
            }
            ForEach(rows) { row in
                GridRow {
                    header(row)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .opacity(rowLit(row.id) ? 1 : DiagramMetrics.dimmed)
                    ForEach(columns) { column in
                        MatrixCellView(
                            cell: cells[row.id + "|" + column.id],
                            lit: cellLit(row: row.id, column: column.id),
                            ringed: focus.isRinged(row.id) || focus.isRinged(column.id))
                    }
                }
            }
        }
        .motion(Motion.spring, value: focus)
    }

    private func header(_ axis: DiagramAxis) -> some View {
        Text(axis.label(lang))
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Palette.text1)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .padding(.horizontal, Space.xxs)
            .padding(.vertical, Space.xxs)
            .modifier(TermTap(termId: axis.termId))
    }

    private var rowIds: Set<String> { Set((diagram.rows ?? []).map(\.id)) }
    private var columnIds: Set<String> { Set((diagram.columns ?? []).map(\.id)) }
    private var litRows: Set<String> { focus.ids.intersection(rowIds) }
    private var litColumns: Set<String> { focus.ids.intersection(columnIds) }

    private func rowLit(_ id: String) -> Bool { focus.ids.isEmpty || litRows.isEmpty || litRows.contains(id) }
    private func columnLit(_ id: String) -> Bool { focus.ids.isEmpty || litColumns.isEmpty || litColumns.contains(id) }
    private func cellLit(row: String, column: String) -> Bool { rowLit(row) && columnLit(column) }
}

private struct MatrixCellView: View {
    let cell: DiagramCell?
    let lit: Bool
    let ringed: Bool

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        VStack(spacing: 2) {
            switch cell?.mark {
            case .yes:
                Image(systemName: "checkmark.circle.fill").foregroundStyle(accent.fill)
            case .partial:
                Image(systemName: "circle.lefthalf.filled").foregroundStyle(accent.fill.opacity(0.7))
            case .no:
                Image(systemName: "minus").foregroundStyle(Palette.text3)
            case nil:
                EmptyView()
            }
            if let label = cell?.label {
                Text(label(lang))
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.text2)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
        }
        .font(.system(size: 15, weight: .semibold))
        .frame(maxWidth: .infinity, minHeight: 38)
        .padding(.horizontal, Space.xxs)
        .background(lit && ringed ? accent.tint : Palette.surface2.opacity(0.7), in: Radii.shape(Radii.s))
        .opacity(lit ? 1 : DiagramMetrics.dimmed)
        .modifier(TermTap(termId: cell?.termId))
        .accessibilityLabel(accessibility)
    }

    private var accessibility: String {
        let label = cell?.label?(lang) ?? ""
        switch cell?.mark {
        case .yes: return "✓ " + label
        case .partial: return "◐ " + label
        case .no: return "— " + label
        case nil: return label
        }
    }
}
