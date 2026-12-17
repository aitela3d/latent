import SwiftUI

/// Renders Markdown-lite blocks. Term links are accent-underlined and open through `openURL`.
struct MarkdownView: View {
    let blocks: [MDBlock]
    var size: CGFloat = 15

    init(_ text: String, size: CGFloat = 15) {
        blocks = MarkdownLite.parse(text)
        self.size = size
    }

    init(blocks: [MDBlock], size: CGFloat = 15) {
        self.blocks = blocks
        self.size = size
    }

    var body: some View {
        VStack(alignment: .leading, spacing: size * 0.8) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                MDBlockView(block: block, size: size)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MDBlockView: View {
    let block: MDBlock
    let size: CGFloat

    @Environment(\.lang) private var lang

    var body: some View {
        switch block {
        case .heading(let level, let text):
            InlineText(text: text, size: level <= 2 ? size + 5 : size + 2, weight: .semibold)
                .padding(.top, size * 0.6)
        case .paragraph(let text):
            InlineText(text: text, size: size)
        case .bullets(let items):
            ListBlock(items: items, size: size) { _ in "•" }
        case .numbered(let items):
            ListBlock(items: items, size: size) { "\($0 + 1)." }
        case .code(let code):
            ScrollView(.horizontal, showsIndicators: false) {
                Text(verbatim: code)
                    .font(Typo.mono(size - 2))
                    .foregroundStyle(Palette.text1)
                    .textSelection(.enabled)
                    .padding(Space.s)
            }
            .scrollEdgeEffectHidden(true, for: .all)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface2, in: Radii.shape(Radii.s))
        case .formula(let formula):
            Text(verbatim: formula)
                .font(Typo.mono(size, weight: .medium))
                .foregroundStyle(Palette.text1)
                .textSelection(.enabled)
                .padding(.horizontal, Space.m)
                .padding(.vertical, Space.s)
                .frame(maxWidth: .infinity)
                .background(Palette.surface2, in: Radii.shape(Radii.s))
        case .quote(let text):
            HStack(alignment: .top, spacing: Space.s) {
                Capsule().fill(Palette.strokeStrong).frame(width: 3)
                InlineText(text: text, size: size, color: Palette.text2)
            }
            .fixedSize(horizontal: false, vertical: true)
        case .callout(let kind, let blocks):
            CalloutView(kind: kind, blocks: blocks, size: size)
        case .table(let header, let rows):
            TableBlock(header: header, rows: rows, size: size)
        case .diagram(let id):
            DiagramEmbed(id: id)
        }
    }
}

/// One paragraph of inline Markdown.
struct InlineText: View {
    let text: String
    var size: CGFloat = 15
    var weight: Font.Weight = .regular
    var color: Color = Palette.text1

    @Environment(AppState.self) private var appState
    @Environment(\.accent) private var accent

    var body: some View {
        Text(styled)
            .font(.system(size: size, weight: weight))
            .foregroundStyle(color)
            .lineSpacing(size * 0.35)
            .fixedSize(horizontal: false, vertical: true)
            .tint(accent.text)
    }

    private var styled: AttributedString {
        let terms = appState.content.terms
        var result = MarkdownLite.inline(text) { terms[$0]?.primaryName ?? $0 }
        var links: [Range<AttributedString.Index>] = []
        var codes: [Range<AttributedString.Index>] = []
        for run in result.runs {
            if run.link?.scheme == MarkdownLite.termScheme { links.append(run.range) }
            if run.inlinePresentationIntent?.contains(.code) == true { codes.append(run.range) }
        }
        for range in links {
            result[range].foregroundColor = accent.text
            result[range].underlineStyle = .single
        }
        for range in codes {
            result[range].font = Typo.mono(size * 0.92, weight: weight)
            result[range].backgroundColor = Palette.surface2
        }
        return result
    }
}

private struct ListBlock: View {
    let items: [String]
    let size: CGFloat
    let marker: (Int) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: size * 0.45) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                    Text(verbatim: marker(index))
                        .font(.system(size: size, weight: .semibold))
                        .foregroundStyle(Palette.text3)
                        .frame(minWidth: size, alignment: .trailing)
                    InlineText(text: item, size: size)
                }
            }
        }
    }
}

private struct CalloutView: View {
    let kind: CalloutKind
    let blocks: [MDBlock]
    let size: CGFloat

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Label(title(lang), systemImage: symbol)
                .font(Typo.captionEmphasis)
                .foregroundStyle(tint)
            MarkdownView(blocks: blocks, size: size)
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: Radii.shape(Radii.m))
    }

    private var title: LText {
        switch kind {
        case .note: Strings.Callout.note
        case .tip: Strings.Callout.tip
        case .warn: Strings.Callout.warn
        case .analogy: Strings.Callout.analogy
        case .summary: Strings.Callout.summary
        }
    }

    private var symbol: String {
        switch kind {
        case .note: "info.circle"
        case .tip: "lightbulb"
        case .warn: "exclamationmark.triangle"
        case .analogy: "quote.bubble"
        case .summary: "checklist"
        }
    }

    private var tint: Color {
        switch kind {
        case .warn: Palette.hard
        case .tip: Palette.good
        case .summary, .analogy: accent.text
        case .note: Palette.text2
        }
    }

    private var background: Color {
        switch kind {
        case .summary, .analogy: accent.tint
        default: Palette.surface2
        }
    }
}

private struct TableBlock: View {
    let header: [String]
    let rows: [[String]]
    let size: CGFloat

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: Space.m, verticalSpacing: Space.xs) {
            GridRow {
                ForEach(Array(header.enumerated()), id: \.offset) { _, cell in
                    InlineText(text: cell, size: size - 1, weight: .semibold, color: Palette.text2)
                }
            }
            Rectangle().fill(Palette.stroke).frame(height: Layout.strokeWidth).gridCellUnsizedAxes(.horizontal)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                        InlineText(text: cell, size: size - 1)
                    }
                }
            }
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface2.opacity(0.6), in: Radii.shape(Radii.m))
    }
}
