import SwiftUI

/// ⌘K palette (SPEC §5.9): solid panel over a scrim, grouped results, keyboard navigation.
struct SearchOverlay: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    @State private var query = ""
    @State private var results = SearchIndex.Results()
    @State private var selection = 0
    @FocusState private var fieldFocused: Bool

    var body: some View {
        ZStack(alignment: .top) {
            Palette.scrim
                .ignoresSafeArea()
                .onTapGesture { close() }
                .accessibilityHidden(true)
            panel
                .padding(.top, 84)
        }
        .onAppear { fieldFocused = true }
    }

    private var panel: some View {
        VStack(spacing: 0) {
            field
            LDivider()
            ScrollViewReader { proxy in
                ScrollView {
                    content
                        .padding(Space.xs)
                }
                .scrollEdgeEffectHidden(true, for: .all)
                .frame(maxHeight: 420)
                .fixedSize(horizontal: false, vertical: true)
                .onChange(of: selection) { _, index in
                    proxy.scrollTo(index, anchor: nil)
                }
            }
            LDivider()
            Text(Strings.Search.keys(lang))
                .font(Typo.caption)
                .foregroundStyle(Palette.text3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.m)
                .padding(.vertical, Space.xs)
        }
        .frame(width: 640)
        .background(Palette.surface, in: Radii.shape(Radii.l))
        .overlay(Radii.shape(Radii.l).strokeBorder(Palette.strokeStrong, lineWidth: Layout.strokeWidth))
        .shadow(color: .black.opacity(0.25), radius: 30, y: 12)
    }

    private var field: some View {
        HStack(spacing: Space.s) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Palette.text3)
            TextField(Strings.Search.placeholder(lang), text: $query)
                .textFieldStyle(.plain)
                .font(.system(size: 18))
                .foregroundStyle(Palette.text1)
                .focused($fieldFocused)
                .onSubmit { openSelected() }
                .onKeyPress(.downArrow) {
                    move(1)
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    move(-1)
                    return .handled
                }
                .onExitCommand { close() }
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.lIcon)
                .accessibilityLabel(Strings.Common.clear(lang))
            }
        }
        .padding(.horizontal, Space.m)
        .frame(height: 56)
        .onChange(of: query) { _, text in
            results = appState.content.searchIndex.search(text)
            selection = 0
        }
    }

    @ViewBuilder
    private var content: some View {
        if query.trimmingCharacters(in: .whitespaces).isEmpty {
            Text(Strings.Search.hint(lang))
                .font(Typo.body)
                .foregroundStyle(Palette.text2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s)
        } else if results.isEmpty {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(Strings.Search.noResults(lang))
                    .font(Typo.bodyEmphasis)
                    .foregroundStyle(Palette.text1)
                Text(Strings.Search.noResultsHint(lang))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s)
        } else {
            let all = results.all
            VStack(alignment: .leading, spacing: Space.xxs) {
                group(Strings.Categories.tabTerms(lang), hits: results.terms, offset: 0)
                group(Strings.Categories.tabArticles(lang), hits: results.articles, offset: results.terms.count)
                group(
                    Strings.Categories.tabDiagrams(lang), hits: results.diagrams,
                    offset: results.terms.count + results.articles.count)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Strings.Common.search(lang) + ": " + NumberFormat.integer(all.count, lang))
        }
    }

    @ViewBuilder
    private func group(_ title: String, hits: [SearchIndex.Hit], offset: Int) -> some View {
        if !hits.isEmpty {
            Text(title.uppercased())
                .font(Typo.captionEmphasis)
                .kerning(0.6)
                .foregroundStyle(Palette.text3)
                .padding(.horizontal, Space.s)
                .padding(.top, Space.xs)
            ForEach(Array(hits.enumerated()), id: \.element.id) { index, hit in
                SearchRow(hit: hit, selected: selection == offset + index) {
                    selection = offset + index
                    openSelected()
                }
                .id(offset + index)
                .onHover { if $0 { selection = offset + index } }
            }
        }
    }

    private func move(_ delta: Int) {
        let count = results.all.count
        guard count > 0 else { return }
        selection = (selection + delta + count) % count
    }

    private func openSelected() {
        let all = results.all
        guard all.indices.contains(selection) else { return }
        let hit = all[selection]
        close()
        switch hit.kind {
        case .term: router.open(.term(hit.id))
        case .article: router.open(.article(hit.id))
        case .diagram: router.open(.diagram(hit.id))
        }
    }

    private func close() {
        router.isSearchPresented = false
    }
}

private struct SearchRow: View {
    let hit: SearchIndex.Hit
    let selected: Bool
    let action: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(selected ? accent.text : Palette.text3)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(mono ? Typo.mono(14, weight: .semibold) : Typo.bodyEmphasis)
                        .foregroundStyle(Palette.text1)
                        .lineLimit(1)
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(Typo.caption)
                            .foregroundStyle(Palette.text2)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: Space.s)
                if let category {
                    Text(category)
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text3)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, Space.s)
            .padding(.vertical, 6)
            .background(selected ? accent.tint : .clear, in: Radii.shape(Radii.s))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var symbol: String {
        switch hit.kind {
        case .term: "text.book.closed"
        case .article: "doc.text"
        case .diagram: "point.3.filled.connected.trianglepath.dotted"
        }
    }

    private var mono: Bool {
        hit.kind == .term && appState.content.terms[hit.id]?.mono == true
    }

    private var title: String {
        let content = appState.content
        switch hit.kind {
        case .term: return content.terms[hit.id]?.title ?? hit.id
        case .article: return content.articles[hit.id]?.text(lang).title ?? hit.id
        case .diagram: return content.diagrams[hit.id]?.title(lang) ?? hit.id
        }
    }

    private var subtitle: String {
        let content = appState.content
        switch hit.kind {
        case .term:
            guard let term = content.terms[hit.id] else { return "" }
            return term.expansion ?? (lang == .ru ? term.translation : nil) ?? ""
        case .article: return content.articles[hit.id]?.text(lang).summary ?? ""
        case .diagram: return content.diagrams[hit.id]?.caption(lang) ?? ""
        }
    }

    private var category: String? {
        let content = appState.content
        let categoryId: String? =
            switch hit.kind {
            case .term: content.terms[hit.id]?.categoryId
            case .article: content.articles[hit.id]?.categoryId
            case .diagram: content.diagrams[hit.id]?.category
            }
        return categoryId.flatMap { content.category($0)?.name(lang) }
    }
}
