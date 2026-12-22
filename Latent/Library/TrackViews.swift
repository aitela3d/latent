import SwiftUI

/// Counts for one track: how much is started, learned and left.
struct TrackProgress {
    let total: Int
    let started: Int
    let learned: Int
    var left: Int { total - started }

    @MainActor
    init(_ track: LearningTrack, content: ContentStore, progress: ProgressStore) {
        let ids = track.termIds.filter { content.terms[$0] != nil }
        let cards = progress.introducedCards()
        total = ids.count
        started = ids.filter { cards[$0] != nil }.count
        learned = ids.filter { cards[$0]?.state == .review }.count
    }

    /// Study days until every term is started, at the owner's pace.
    func days(perDay: Int) -> Int { (left + max(perDay, 1) - 1) / max(perDay, 1) }
}

/// The track on «Сегодня» (while it is on) and on its category page.
struct TrackCard: View {
    let track: LearningTrack

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let _ = progress.revision
        let active = appState.trackId == track.id
        VStack(alignment: .leading, spacing: Space.s) {
            Label(
                active ? Strings.Track.active(lang) : Strings.Track.caption(lang),
                systemImage: active ? "arrow.up.circle.fill" : track.sfSymbol
            )
            .font(Typo.captionEmphasis)
            .foregroundStyle(accent.text)
            Text(track.name(lang))
                .font(Typo.headline)
                .foregroundStyle(Palette.text1)
                .fixedSize(horizontal: false, vertical: true)
            TrackProgressBar(track: track)
            HStack(spacing: Space.xs) {
                if !active { TrackToggle(track: track, size: .small) }
                Button(Strings.Track.open(lang)) { router.push(.track(track.id)) }
                    .buttonStyle(.l(.secondary, size: .small))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lCard()
    }
}

/// The whole list, section by section, in the order it will be learned.
struct TrackDetailView: View {
    let trackId: String

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(StudyCoordinator.self) private var study
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang

    var body: some View {
        if let track = appState.content.track(trackId) {
            PageScroll(maxWidth: 900) {
                header(track)
                ForEach(track.sections, id: \.name) { section in
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(section.name(lang).uppercased())
                            .font(Typo.captionEmphasis)
                            .kerning(0.6)
                            .foregroundStyle(Palette.text3)
                            .padding(.leading, Space.xxs)
                        VStack(spacing: 0) {
                            let terms = section.termIds.compactMap { appState.content.terms[$0] }
                            ForEach(Array(terms.enumerated()), id: \.element.id) { index, term in
                                if index > 0 { LDivider().padding(.horizontal, Space.s) }
                                TermRow(term: term)
                            }
                        }
                        .lCard(padding: Space.xxs)
                    }
                }
            }
        } else {
            LEmptyState(
                symbol: "questionmark.folder", title: Strings.Common.notFound(lang),
                message: Strings.Common.notFoundHint(lang))
        }
    }

    private func header(_ track: LearningTrack) -> some View {
        let counts = TrackProgress(track, content: appState.content, progress: progress)
        return VStack(alignment: .leading, spacing: Space.m) {
            HStack(alignment: .top, spacing: Space.m) {
                CategoryIcon(symbol: track.sfSymbol, size: 56)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(track.name(lang))
                        .font(Typo.largeTitle)
                        .foregroundStyle(Palette.text1)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(track.description(lang))
                        .font(Typo.body)
                        .foregroundStyle(Palette.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            TrackProgressBar(track: track)
            Text(
                counts.left == 0
                    ? Strings.Track.allStarted(lang)
                    : Strings.Track.estimate(
                        lang, Strings.Count.terms(counts.left, lang), NumberFormat.integer(appState.newPerDay, lang),
                        Strings.Count.days(counts.days(perDay: appState.newPerDay), lang))
            )
            .font(Typo.body)
            .foregroundStyle(Palette.text2)
            HStack(spacing: Space.s) {
                TrackToggle(track: track)
                Button {
                    study.start(app: appState, progress: progress, terms: track.termIds)
                    router.go(.study)
                } label: {
                    Label(Strings.Track.onlyThis(lang), systemImage: "play.fill")
                }
                .buttonStyle(.l(.secondary))
            }
        }
    }
}

private struct TrackProgressBar: View {
    let track: LearningTrack

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        let _ = progress.revision
        let counts = TrackProgress(track, content: appState.content, progress: progress)
        VStack(alignment: .leading, spacing: Space.xxs) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.surface2)
                    Capsule()
                        .fill(accent.fill.opacity(0.4))
                        .frame(width: proxy.size.width * share(counts.started, of: counts.total))
                    Capsule()
                        .fill(accent.fill)
                        .frame(width: proxy.size.width * share(counts.learned, of: counts.total))
                }
            }
            .frame(height: 6)
            .accessibilityHidden(true)
            Text(
                Strings.Track.progress(
                    lang, NumberFormat.integer(counts.started, lang), NumberFormat.integer(counts.total, lang),
                    NumberFormat.integer(counts.learned, lang))
            )
            .font(Typo.caption)
            .foregroundStyle(Palette.text2)
        }
    }

    private func share(_ value: Int, of total: Int) -> Double {
        total > 0 ? Double(value) / Double(total) : 0
    }
}

/// Puts the track first in the queue of new terms, or takes it off.
private struct TrackToggle: View {
    let track: LearningTrack
    var size: LButtonStyle.Size = .regular

    @Environment(AppState.self) private var appState
    @Environment(Toaster.self) private var toaster
    @Environment(\.lang) private var lang

    var body: some View {
        let active = appState.trackId == track.id
        Button {
            appState.trackId = active ? nil : track.id
            toaster.show(active ? Strings.Track.off(lang) : Strings.Track.on(lang))
        } label: {
            Label(
                active ? Strings.Track.stop(lang) : Strings.Track.first(lang),
                systemImage: active ? "arrow.uturn.backward" : "arrow.up.circle.fill")
        }
        .buttonStyle(.l(active ? .ghost : .primary, size: size))
    }
}
