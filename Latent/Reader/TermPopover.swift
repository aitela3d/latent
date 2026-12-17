import SwiftUI

/// Opens the term popover at a point in the host's coordinate space (diagram nodes use it).
struct TermPopoverAction: Sendable {
    let open: @MainActor @Sendable (_ termId: String, _ point: CGPoint?) -> Void

    @MainActor func callAsFunction(_ termId: String, at point: CGPoint? = nil) { open(termId, point) }
}

extension EnvironmentValues {
    @Entry var termPopover: TermPopoverAction?
}

extension View {
    /// Term links inside open our own solid popover (names, expansion, Суть, Открыть / Учить)
    /// next to the pointer instead of navigating (SPEC §5.6, §5.7).
    func termPopoverHost() -> some View { modifier(TermPopoverHost()) }
}

private struct TermPopoverHost: ViewModifier {
    @State private var termId: String?
    @State private var anchor: CGPoint = .zero
    @State private var pointer: CGPoint = .zero
    @State private var size: CGSize = .zero
    @State private var cardHeight: CGFloat = 200
    @FocusState private var focused: Bool

    private static let space = "termPopoverHost"
    private static let cardWidth: CGFloat = 340

    func body(content: Content) -> some View {
        content
            .onContinuousHover(coordinateSpace: .named(Self.space)) { phase in
                if case .active(let location) = phase { pointer = location }
            }
            // The click point is the best anchor; the link action can fire before the tap ends,
            // so presenting waits one main-actor turn for the tap location to land.
            .simultaneousGesture(
                SpatialTapGesture(coordinateSpace: .named(Self.space)).onEnded { pointer = $0.location }
            )
            .environment(
                \.openURL,
                OpenURLAction { url in
                    guard url.scheme == MarkdownLite.termScheme, let id = url.host() else { return .systemAction }
                    Task { @MainActor in present(id, at: nil) }
                    return .handled
                }
            )
            .environment(
                \.termPopover,
                TermPopoverAction { id, point in Task { @MainActor in present(id, at: point) } })
            .overlay {
                if let termId {
                    ZStack(alignment: .topLeading) {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { self.termId = nil }
                        TermPopoverCard(termId: termId) { self.termId = nil }
                            .frame(width: Self.cardWidth)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { cardHeight = $0 }
                            .offset(x: origin.x, y: origin.y)
                            .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
                    }
                    .focusable()
                    .focusEffectDisabled()
                    .focused($focused)
                    .onAppear { focused = true }
                    .onKeyPress(.escape) {
                        self.termId = nil
                        return .handled
                    }
                }
            }
            .onScrollPhaseChange { _, phase in
                if phase != .idle { termId = nil }
            }
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .coordinateSpace(.named(Self.space))
            .motion(Motion.fade, value: termId)
    }

    private func present(_ id: String, at point: CGPoint?) {
        anchor = point ?? pointer
        termId = id
    }

    /// Below-right of the anchor, kept inside the host.
    private var origin: CGPoint {
        let x = min(max(anchor.x - 24, Space.m), max(size.width - Self.cardWidth - Space.m, Space.m))
        let below = anchor.y + 16
        let y = below + cardHeight + Space.m > size.height ? max(anchor.y - cardHeight - 16, Space.m) : below
        return CGPoint(x: x, y: y)
    }
}

struct TermPopoverCard: View {
    let termId: String
    let close: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(Router.self) private var router
    @Environment(Toaster.self) private var toaster
    @Environment(\.lang) private var lang

    var body: some View {
        if let term = appState.content.terms[termId] {
            VStack(alignment: .leading, spacing: Space.s) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(term.title)
                        .font(term.mono ? Typo.mono(17, weight: .bold) : .system(size: 17, weight: .bold))
                        .foregroundStyle(Palette.text1)
                    if let expansion = term.expansion {
                        Text(expansion)
                            .font(Typo.caption)
                            .foregroundStyle(Palette.text2)
                    }
                }
                InlineText(text: term.text(lang).gist, size: 14, color: Palette.text1)
                HStack(spacing: Space.xs) {
                    Button(Strings.Study.open(lang)) {
                        close()
                        router.push(.term(term.id))
                    }
                    .buttonStyle(.l(.primary, size: .small))
                    let status = TermStatus(progress.card(term.id))
                    let queued = appState.priorityTermIds.contains(term.id)
                    if status == .new {
                        Button(queued ? Strings.Reader.queued(lang) : Strings.Reader.study(lang)) {
                            appState.addToStudy([term.id], introduced: Set(progress.introducedCards().keys))
                            toaster.show(Strings.Reader.addedOne(lang))
                        }
                        .buttonStyle(.l(.secondary, size: .small))
                        .disabled(queued)
                    } else {
                        TermStatusChip(status: status)
                    }
                }
            }
            .padding(Space.m)
            .background(Palette.raised, in: Radii.shape(Radii.l))
            .overlay(Radii.shape(Radii.l).strokeBorder(Palette.strokeStrong, lineWidth: Layout.strokeWidth))
            .shadow(color: .black.opacity(0.22), radius: 24, y: 10)
        }
    }
}
