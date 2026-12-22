import SwiftUI

/// The reader (SPEC §5.6): ~680 pt column, font size S/M/L, progress bar, term popovers,
/// RU/EN peek, and at the end the article's terms, «Добавить все в изучение» and the next article.
struct ArticleReaderView: View {
    let articleId: String

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(Toaster.self) private var toaster
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    @State private var peek = false
    @State private var diagrams = ArticleDiagrams()
    @State private var fraction = 0.0
    @State private var reportedBucket = -1
    @State private var openedAt = Date.now

    var body: some View {
        if let article = appState.content.articles[articleId] {
            let contentLang = peek ? lang.other : lang
            let text = article.text(contentLang)
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ArticleHeader(article: article, text: text, peek: $peek)
                    MarkdownView(text.body, size: appState.readerFontSize.points)
                    ArticleEnd(article: article, markdown: text.body)
                }
                .frame(maxWidth: Layout.readingWidth, alignment: .leading)
                .padding(.horizontal, Space.xl)
                .padding(.top, Space.l)
                .padding(.bottom, Space.xxl)
                .frame(maxWidth: .infinity)
            }
            .scrollEdgeEffectHidden(true, for: .all)
            .remembersScroll()
            .onScrollGeometryChange(for: Double.self) { geometry in
                guard geometry.contentSize.height > 0 else { return 0 }
                let bottom = geometry.contentOffset.y + geometry.containerSize.height
                return min(max(bottom / geometry.contentSize.height, 0), 1)
            } action: { _, value in
                fraction = value
                report(value)
            }
            .overlay(alignment: .top) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(accent.fill)
                        .frame(width: proxy.size.width * fraction, height: 3)
                }
                .frame(height: 3)
                .accessibilityHidden(true)
            }
            .modifier(ArticleDiagramsHost(diagrams: diagrams, markdown: text.body))
            .termPopoverHost()
            .onAppear {
                openedAt = .now
                progress.openArticle(articleId)
            }
            .task(id: articleId) {
                // The 30-second rule can be met while the reader just sits at the end.
                try? await Task.sleep(for: .seconds(ProgressStore.minReadSeconds + 1))
                report(fraction, force: true)
            }
        } else {
            LEmptyState(
                symbol: "doc.questionmark", title: Strings.Common.notFound(lang),
                message: Strings.Common.notFoundHint(lang))
        }
    }

    private func report(_ value: Double, force: Bool = false) {
        let bucket = Int(value * 20)
        guard force || bucket != reportedBucket else { return }
        reportedBucket = bucket
        if progress.updateArticle(articleId, fraction: value, secondsOpen: Date.now.timeIntervalSince(openedAt)) {
            toaster.show(Strings.Reader.read(lang))
        }
    }
}

private struct ArticleHeader: View {
    let article: Article
    let text: ArticleText
    @Binding var peek: Bool

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang

    var body: some View {
        let _ = progress.revision
        VStack(alignment: .leading, spacing: Space.m) {
            ArticleCover(categoryId: article.categoryId, height: 150)
            HStack(alignment: .center, spacing: Space.xs) {
                if let category = appState.content.category(article.categoryId) {
                    LChip(text: category.name(lang), symbol: category.sfSymbol, tinted: true)
                }
                LChip(text: Strings.Reader.minutes(lang, NumberFormat.integer(text.minutes, lang)), symbol: "clock")
                if progress.articleProgress(article.id)?.completedAt != nil {
                    LChip(text: Strings.Reader.read(lang), symbol: "checkmark")
                }
                Spacer()
                Button {
                    peek.toggle()
                } label: {
                    HStack(spacing: Space.xxs) {
                        Image(systemName: "character.bubble")
                        Text(verbatim: lang.other.rawValue.uppercased())
                    }
                }
                .buttonStyle(.l(peek ? .primary : .secondary, size: .small))
                .help(Strings.Reader.peek(lang))
                .accessibilityLabel(Strings.Reader.peek(lang))
            }
            Text(text.title)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Palette.text1)
                .fixedSize(horizontal: false, vertical: true)
            Text(text.summary)
                .font(.system(size: 17))
                .foregroundStyle(Palette.text2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Generated cover: accent gradient + the category symbol (no images needed).
struct ArticleCover: View {
    let categoryId: String
    var height: CGFloat = 150

    @Environment(AppState.self) private var appState
    @Environment(\.accent) private var accent

    var body: some View {
        let symbol = appState.content.category(categoryId)?.sfSymbol ?? "doc.text"
        ZStack {
            LinearGradient(
                colors: [accent.fill, accent.fill.opacity(0.55), accent.tint],
                startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: symbol)
                .font(.system(size: height * 0.42, weight: .light))
                .foregroundStyle(accent.onFill.opacity(0.85))
                .offset(x: height * 0.9, y: height * 0.08)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .clipShape(Radii.shape(height > 80 ? Radii.l : Radii.s))
        .accessibilityHidden(true)
    }
}

private struct ArticleEnd: View {
    let article: Article
    let markdown: String

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(Toaster.self) private var toaster
    @Environment(\.lang) private var lang

    var body: some View {
        let content = appState.content
        var seen = Set<String>()
        let terms = MarkdownLite.termLinks(in: markdown).filter { seen.insert($0).inserted }.compactMap { content.terms[$0] }
        let introduced = Set(progress.introducedCards().keys)
        let toAdd = terms.map(\.id).filter { !introduced.contains($0) && !appState.priorityTermIds.contains($0) }
        VStack(alignment: .leading, spacing: Space.xl) {
            if !terms.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text(Strings.Reader.termsInArticle(lang).uppercased())
                        .font(Typo.captionEmphasis)
                        .kerning(0.6)
                        .foregroundStyle(Palette.text3)
                    FlowLayout(spacing: Space.xs) {
                        ForEach(terms) { TermChip(term: $0) }
                    }
                    Button(toAdd.isEmpty ? Strings.Reader.allQueued(lang) : Strings.Reader.addAll(lang)) {
                        appState.addToStudy(toAdd, introduced: introduced)
                        toaster.show(Strings.Reader.addedMany(lang, NumberFormat.integer(toAdd.count, lang)))
                    }
                    .buttonStyle(.l(.secondary))
                    .disabled(toAdd.isEmpty)
                }
            }
            if let next = nextArticle {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text(Strings.Reader.next(lang).uppercased())
                        .font(Typo.captionEmphasis)
                        .kerning(0.6)
                        .foregroundStyle(Palette.text3)
                    ListCard(
                        route: .article(next.id), symbol: "doc.text", title: next.text(lang).title,
                        subtitle: next.text(lang).summary,
                        trailing: Strings.Count.minutes(next.text(lang).minutes, lang))
                }
            }
        }
        .padding(.top, Space.l)
    }

    /// Next in the same category, else the first article of the following categories.
    private var nextArticle: Article? {
        let content = appState.content
        let ordered = content.categories.flatMap { content.articles(in: $0.id) }
        guard let index = ordered.firstIndex(where: { $0.id == article.id }), index + 1 < ordered.count else {
            return nil
        }
        return ordered[index + 1]
    }
}
