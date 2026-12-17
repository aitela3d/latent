import SwiftUI

/// What changed in the content since the owner last looked (SPEC §5.2).
enum WhatsNew {
    /// Changelog entries newer than `lastSeen`, newest first. Empty on first launch (nothing to compare).
    static func entries(meta: ContentMeta, lastSeen: String) -> [ChangelogEntry] {
        guard !lastSeen.isEmpty, ContentVersion.isNewer(meta.contentVersion, than: lastSeen) else { return [] }
        return meta.changelog.filter { ContentVersion.isNewer($0.version, than: lastSeen) }
            .sorted { ContentVersion.isNewer($0.version, than: $1.version) }
    }

    /// A changelog id as a route and title: term, article or diagram.
    @MainActor
    static func item(_ id: String, content: ContentStore, lang: Lang) -> (route: Route, title: String)? {
        if let term = content.terms[id] { return (.term(id), term.title) }
        if let article = content.articles[id] { return (.article(id), article.text(lang).title) }
        if let diagram = content.diagrams[id] { return (.diagram(id), diagram.title(lang)) }
        return nil
    }
}

/// Our own solid sheet over a scrim, like onboarding.
struct WhatsNewView: View {
    let entries: [ChangelogEntry]

    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            Palette.scrim.ignoresSafeArea()
                .onTapGesture(perform: close)
            VStack(alignment: .leading, spacing: Space.l) {
                Label(Strings.WhatsNew.title(lang), systemImage: "sparkles")
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.l) {
                        ForEach(entries, id: \.version) { entry in
                            EntryBlock(entry: entry, close: close)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 460)
                .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Spacer()
                    Button(Strings.WhatsNew.done(lang), action: close)
                        .buttonStyle(.l(.primary))
                        .keyboardShortcut(.defaultAction)
                }
            }
            .padding(Space.xl)
            .frame(width: 560)
            .background(Palette.raised, in: Radii.shape(Radii.l))
            .overlay(Radii.shape(Radii.l).strokeBorder(Palette.strokeStrong, lineWidth: Layout.strokeWidth))
            .shadow(color: Palette.shadow, radius: 30, y: 12)
        }
        .focusable()
        .focusEffectDisabled()
        .focused($focused)
        .onAppear { focused = true }
        .onKeyPress(.escape) {
            close()
            return .handled
        }
    }

    private func close() {
        appState.lastSeenContentVersion = appState.content.meta.contentVersion
    }
}

private struct EntryBlock: View {
    let entry: ChangelogEntry
    let close: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(Strings.WhatsNew.version(lang, entry.version, entry.date))
                .font(Typo.captionEmphasis)
                .foregroundStyle(Palette.text3)
            if let notes = entry.notes {
                Text(notes(lang))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text1)
                    .fixedSize(horizontal: false, vertical: true)
            }
            group(Strings.WhatsNew.added(lang), ids: entry.added)
            group(Strings.WhatsNew.updated(lang), ids: entry.updated)
        }
    }

    @ViewBuilder
    private func group(_ title: String, ids: [String]) -> some View {
        let items = ids.compactMap { WhatsNew.item($0, content: appState.content, lang: lang) }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(title)
                    .font(Typo.bodyEmphasis)
                    .foregroundStyle(Palette.text2)
                FlowLayout(spacing: Space.xs) {
                    ForEach(items, id: \.title) { item in
                        Button(item.title) {
                            close()
                            router.open(item.route)
                        }
                        .buttonStyle(.l(.secondary, size: .small))
                    }
                }
            }
        }
    }
}
