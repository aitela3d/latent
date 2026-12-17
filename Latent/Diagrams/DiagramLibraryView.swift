import SwiftUI

/// Section «Схемы» (SPEC §5.7): live mini renders in a grid, filtered by category.
struct DiagramLibraryView: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang
    /// Kept per window so the chosen filter survives opening a diagram and coming back.
    @SceneStorage("diagrams.categoryId") private var categoryId: String?

    var body: some View {
        let _ = progress.revision
        let content = appState.content
        let categories = content.categories.filter { !content.diagrams(in: $0.id).isEmpty }
        let shown = categories
            .filter { categoryId == nil || $0.id == categoryId }
            .flatMap { content.diagrams(in: $0.id) }
        PageScroll(maxWidth: 1000) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(Strings.Nav.diagrams(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                Text(Strings.Diagram.subtitle(lang))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text2)
            }
            if categories.isEmpty {
                LEmptyState(
                    symbol: "point.3.filled.connected.trianglepath.dotted", title: Strings.Diagram.empty(lang),
                    message: Strings.Reader.noArticlesHint(lang))
            } else {
                FlowLayout(spacing: Space.xs) {
                    FilterChip(title: Strings.Diagram.all(lang), symbol: nil, selected: categoryId == nil) {
                        categoryId = nil
                    }
                    ForEach(categories) { category in
                        FilterChip(title: category.name(lang), symbol: category.sfSymbol, selected: categoryId == category.id) {
                            categoryId = category.id
                        }
                    }
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 280), spacing: Space.m)], spacing: Space.m) {
                    ForEach(shown) { diagram in
                        DiagramTile(diagram: diagram, done: progress.diagramDone(diagram.id))
                    }
                }
            }
        }
    }
}

private struct DiagramTile: View {
    let diagram: Diagram
    let done: Bool

    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang

    var body: some View {
        Button {
            router.push(.diagram(diagram.id))
        } label: {
            VStack(alignment: .leading, spacing: Space.s) {
                DiagramThumbnail(diagram: diagram)
                    .padding(Space.s)
                    .frame(height: 160)
                    .background(Palette.background, in: Radii.shape(Radii.s))
                HStack(alignment: .top, spacing: Space.xs) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(diagram.title(lang))
                            .font(Typo.headline)
                            .foregroundStyle(Palette.text1)
                            .lineLimit(2, reservesSpace: true)
                        Text(appState.content.category(diagram.category)?.name(lang) ?? diagram.category)
                            .font(Typo.caption)
                            .foregroundStyle(Palette.text3)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    if done {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Palette.good)
                            .accessibilityLabel(Strings.Diagram.done(lang))
                    }
                }
            }
        }
        .buttonStyle(LCardButtonStyle(padding: Space.s))
    }
}

/// A selectable pill for filters.
struct FilterChip: View {
    let title: String
    let symbol: String?
    let selected: Bool
    let action: () -> Void

    @Environment(\.accent) private var accent

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.xxs) {
                if let symbol { Image(systemName: symbol).font(.system(size: 11, weight: .semibold)) }
                Text(title).font(Typo.captionEmphasis)
            }
            .foregroundStyle(selected ? accent.onFill : Palette.text2)
            .padding(.horizontal, Space.s)
            .frame(height: 28)
            .background(selected ? accent.fill : Palette.surface2, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
