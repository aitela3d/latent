import SwiftUI

/// Section «Библиотека» (SPEC §5.10): Избранное, Трудные, Заметки, Недавние, Мои термины.
struct LibraryView: View {
    enum Tab: Hashable { case favorites, hard, notes, recent, mine }

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @State private var tab = Tab.favorites

    var body: some View {
        let _ = progress.revision
        let cards = progress.allCards()
        let terms = appState.content.terms
        PageScroll(maxWidth: 860) {
            Text(Strings.Nav.library(lang))
                .font(Typo.largeTitle)
                .foregroundStyle(Palette.text1)
            LSegmented(
                options: [
                    LSegmentOption(value: Tab.favorites, title: Strings.Library.favorites(lang)),
                    LSegmentOption(value: Tab.hard, title: Strings.Library.hard(lang)),
                    LSegmentOption(value: Tab.notes, title: Strings.Library.notes(lang)),
                    LSegmentOption(value: Tab.recent, title: Strings.Library.recent(lang)),
                    LSegmentOption(value: Tab.mine, title: Strings.Library.myTerms(lang)),
                ], selection: $tab, accented: true)
            switch tab {
            case .favorites:
                list(cards.filter(\.isFavorite).compactMap { terms[$0.termId] }.sorted(by: Self.byTitle),
                     empty: Strings.Library.emptyFavorites(lang), symbol: "star")
            case .hard:
                let hard = cards.filter(\.isLeech).compactMap { terms[$0.termId] }.sorted(by: Self.byTitle)
                if !hard.isEmpty {
                    Label(Strings.Library.leechHint(lang), systemImage: "lightbulb")
                        .font(Typo.body)
                        .foregroundStyle(Palette.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                list(hard, empty: Strings.Library.emptyHard(lang), symbol: "checkmark.seal")
            case .notes:
                NotesList(cards: cards.filter { !$0.note.isEmpty && terms[$0.termId] != nil })
            case .recent:
                let recent = appState.recentTermIds.compactMap { terms[$0] }
                if !recent.isEmpty {
                    HStack {
                        Spacer()
                        Button(Strings.Library.clearRecent(lang)) { appState.recentTermIds = [] }
                            .buttonStyle(.l(.ghost, size: .small))
                    }
                }
                list(recent, empty: Strings.Library.emptyRecent(lang), symbol: "clock")
            case .mine:
                HStack {
                    Spacer()
                    Button {
                        router.push(.editTerm(nil))
                    } label: {
                        Label(Strings.Library.newTerm(lang), systemImage: "plus")
                    }
                    .buttonStyle(.l(.primary, size: .small))
                }
                list(terms.values.filter { CustomTerms.isCustom($0.id) }.sorted(by: Self.byTitle),
                     empty: Strings.Library.emptyMine(lang), symbol: "person.crop.square")
            }
        }
        .remembers("tab", $tab)
    }

    private static func byTitle(_ lhs: Term, _ rhs: Term) -> Bool {
        lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
    }

    @ViewBuilder
    private func list(_ terms: [Term], empty: String, symbol: String) -> some View {
        if terms.isEmpty {
            LEmptyState(symbol: symbol, title: empty, message: "")
                .frame(minHeight: 280)
        } else {
            VStack(spacing: 0) {
                ForEach(terms) { TermRow(term: $0) }
            }
            .lCard(padding: Space.xs)
        }
    }
}

/// Each note under its term; click opens the term page where it can be edited.
private struct NotesList: View {
    let cards: [StudyCard]

    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang

    var body: some View {
        let items = cards.compactMap { card in appState.content.terms[card.termId].map { ($0, card.note) } }
            .sorted { $0.0.title.localizedStandardCompare($1.0.title) == .orderedAscending }
        if items.isEmpty {
            LEmptyState(symbol: "note.text", title: Strings.Library.emptyNotes(lang), message: "")
                .frame(minHeight: 280)
        } else {
            VStack(spacing: Space.s) {
                ForEach(items, id: \.0.id) { term, note in
                    VStack(alignment: .leading, spacing: 0) {
                        TermRow(term: term)
                        Text(note)
                            .font(Typo.body)
                            .foregroundStyle(Palette.text2)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, Space.s)
                            .padding(.bottom, Space.s)
                    }
                    .lCard(padding: Space.xs)
                }
            }
        }
    }
}
