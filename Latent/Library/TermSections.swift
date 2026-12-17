import SwiftUI

/// Sections under the depth block: Пример, Аналогия, Откуда название, Не путать с, Связанные,
/// В статьях, Схемы, Источники.
struct TermSections: View {
    let term: Term
    let contentLang: Lang

    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang

    var body: some View {
        let text = term.text(contentLang)
        let content = appState.content
        let confused = term.confusedWith.compactMap { content.terms[$0] }
        let related = term.related.compactMap { content.terms[$0] }
        let articles = (content.articleIdsByTerm[term.id] ?? []).compactMap { content.articles[$0] }
        let diagrams = term.diagramIds.compactMap { content.diagrams[$0] }

        VStack(alignment: .leading, spacing: Space.xl) {
            if !text.example.isEmpty || term.code != nil {
                TermSection(title: Strings.Term.example(lang), symbol: "text.viewfinder") {
                    VStack(alignment: .leading, spacing: Space.s) {
                        if !text.example.isEmpty {
                            MarkdownView(text.example, size: 15)
                        }
                        if let code = term.code {
                            MarkdownView(blocks: [.code(code)], size: 14)
                        }
                    }
                    .lCard(padding: Space.m)
                }
            }
            if let analogy = text.analogy {
                TermSection(title: Strings.Term.analogy(lang), symbol: "quote.bubble") {
                    InlineText(text: analogy, size: 15, color: Palette.text2)
                }
            }
            if let etymology = text.etymology {
                TermSection(title: Strings.Term.etymology(lang), symbol: "character.book.closed") {
                    InlineText(text: etymology, size: 15, color: Palette.text2)
                }
            }
            if !confused.isEmpty {
                TermSection(title: Strings.Term.confusedWith(lang), symbol: "arrow.left.arrow.right") {
                    VStack(alignment: .leading, spacing: Space.s) {
                        ForEach(confused) { other in
                            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                                TermChip(term: other)
                                InlineText(text: text.confusedNotes[other.id] ?? "", size: 14, color: Palette.text2)
                            }
                        }
                    }
                }
            }
            if !related.isEmpty {
                TermSection(title: Strings.Term.related(lang), symbol: "link") {
                    FlowLayout(spacing: Space.xs) {
                        ForEach(related) { TermChip(term: $0) }
                    }
                }
            }
            if !articles.isEmpty {
                TermSection(title: Strings.Term.inArticles(lang), symbol: "doc.text") {
                    VStack(spacing: Space.s) {
                        ForEach(articles) { article in
                            ListCard(
                                route: .article(article.id), symbol: "doc.text", title: article.text(lang).title,
                                subtitle: article.text(lang).summary,
                                trailing: Strings.Count.minutes(article.text(lang).minutes, lang))
                        }
                    }
                }
            }
            if !diagrams.isEmpty {
                TermSection(title: Strings.Term.diagrams(lang), symbol: "point.3.filled.connected.trianglepath.dotted") {
                    VStack(spacing: Space.s) {
                        ForEach(diagrams) { diagram in
                            ListCard(
                                route: .diagram(diagram.id), symbol: "point.3.filled.connected.trianglepath.dotted",
                                title: diagram.title(lang), subtitle: diagram.caption(lang), trailing: nil)
                        }
                    }
                }
            }
            if !term.sources.isEmpty {
                TermSection(title: Strings.Term.sources(lang), symbol: "books.vertical") {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        ForEach(term.sources, id: \.self) { source in
                            SourceLink(source: source)
                        }
                    }
                }
            }
        }
    }
}

private struct TermSection<Content: View>: View {
    let title: String
    let symbol: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label(title.uppercased(), systemImage: symbol)
                .font(Typo.captionEmphasis)
                .kerning(0.6)
                .foregroundStyle(Palette.text3)
            content()
        }
    }
}

/// A related term as a tappable chip.
struct TermChip: View {
    let term: Term
    @Environment(Router.self) private var router
    @Environment(\.accent) private var accent
    @State private var hovering = false

    var body: some View {
        Button {
            router.push(.term(term.id))
        } label: {
            Text(term.primaryName)
                .font(term.mono ? Typo.mono(13, weight: .semibold) : Typo.bodyEmphasis)
                .foregroundStyle(accent.text)
                .padding(.horizontal, Space.s)
                .frame(height: 28)
                .background(accent.tint, in: Capsule())
                .overlay(Capsule().strokeBorder(hovering ? accent.fill.opacity(0.5) : .clear, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .motion(Motion.fade, value: hovering)
        .fixedSize()
    }
}

private struct SourceLink: View {
    let source: String
    @Environment(\.accent) private var accent

    var body: some View {
        if let url = URL(string: source) {
            Link(destination: url) {
                HStack(spacing: Space.xxs) {
                    Image(systemName: "arrow.up.right.square")
                    Text(verbatim: (url.host() ?? "") + url.path())
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .font(Typo.caption)
                .foregroundStyle(accent.text)
            }
            .help(source)
        }
    }
}

/// Wrapping row layout for chips and badges.
struct FlowLayout: SwiftUI.Layout {
    var spacing: CGFloat = Space.xs

    func sizeThatFits(proposal: ProposedViewSize, subviews: LayoutSubviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: LayoutSubviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(
                    at: CGPoint(x: x, y: y + (row.height - size.height) / 2), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(width: CGFloat, subviews: LayoutSubviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width, !current.indices.isEmpty {
                rows.append(current)
                current = Row()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}
