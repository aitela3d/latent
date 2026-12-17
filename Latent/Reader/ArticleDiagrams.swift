import SwiftUI

/// The diagrams embedded in the open article: which one is in view (and so answers the keys), the
/// step of each, and the one open full screen. Full screen is an overlay on top of the reader, not a
/// pushed screen, so the article keeps its scroll position underneath.
@MainActor @Observable
final class ArticleDiagrams {
    /// Ids in reading order; the topmost visible one is the active one.
    private(set) var order: [String] = []
    private var visible: Set<String> = []
    private var indices: [String: Int] = [:]
    private(set) var fullscreenId: String?

    func setOrder(_ ids: [String]) {
        guard ids != order else { return }
        order = ids
    }

    func setVisible(_ id: String, _ isVisible: Bool) {
        if isVisible { visible.insert(id) } else { visible.remove(id) }
    }

    /// The diagram the keys act on: the full-screen one, else the first one in view.
    var activeId: String? { fullscreenId ?? order.first(where: visible.contains) }

    /// The inline card that answers the keys right now (gets the accent ring).
    func isActiveInline(_ id: String) -> Bool { fullscreenId == nil && activeId == id }

    func index(of diagram: Diagram) -> Int { indices[diagram.id] ?? DiagramSteps.first(diagram) }

    func binding(for diagram: Diagram) -> Binding<Int> {
        Binding(
            get: { self.index(of: diagram) },
            set: { self.indices[diagram.id] = $0 })
    }

    func step(_ diagram: Diagram, by delta: Int) {
        if let target = DiagramSteps.moved(diagram, from: index(of: diagram), by: delta) {
            indices[diagram.id] = target
        }
    }

    func openFullscreen(_ id: String) { fullscreenId = id }
    func closeFullscreen() { fullscreenId = nil }

    /// Diagram ids in the order they appear in an article body.
    static func ids(in markdown: String) -> [String] {
        MarkdownLite.parse(markdown).compactMap {
            if case .diagram(let id) = $0 { return id }
            return nil
        }
    }

    /// Keys while the article is open. Returns true when the key was used.
    func handle(_ key: DiagramKey, isRepeat: Bool, content: ContentStore, motion: Bool) -> Bool {
        guard let id = activeId, let diagram = content.diagrams[id] else { return false }
        switch key {
        case .previous, .next:
            // Used even at the first/last step, so the key never does something else here.
            step(diagram, by: key == .next ? 1 : -1)
            return true
        case .toggleFullscreen:
            guard !isRepeat else { return true }
            withMotion(motion, Motion.fade) {
                if fullscreenId == nil { openFullscreen(id) } else { closeFullscreen() }
            }
            return true
        case .close:
            guard fullscreenId != nil else { return false }
            withMotion(motion, Motion.fade) { closeFullscreen() }
            return true
        }
    }
}

/// Wires the article's diagrams: environment for the embeds, the full-screen overlay, the keys, and
/// «Назад» closing the full-screen diagram instead of leaving the article.
struct ArticleDiagramsHost: ViewModifier {
    let diagrams: ArticleDiagrams
    let markdown: String

    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router
    @Environment(\.motionEnabled) private var motionEnabled

    func body(content: Content) -> some View {
        content
            .environment(diagrams)
            .overlay { fullscreen }
            .diagramKeys { [diagrams, store = appState.content, motion = motionEnabled] key, isRepeat in
                diagrams.handle(key, isRepeat: isRepeat, content: store, motion: motion)
            }
            .onChange(of: markdown, initial: true) { _, body in
                diagrams.setOrder(ArticleDiagrams.ids(in: body))
            }
            .onChange(of: diagrams.fullscreenId) { _, id in
                router.backInterceptor = id == nil ? nil : closeOnBack
            }
            .onDisappear { router.backInterceptor = nil }
    }

    @ViewBuilder private var fullscreen: some View {
        if let id = diagrams.fullscreenId, let diagram = appState.content.diagrams[id] {
            DiagramFullscreen(diagram: diagram, index: diagrams.binding(for: diagram), close: close)
                .transition(.opacity)
        }
    }

    private func close() {
        withMotion(motionEnabled, Motion.fade) { diagrams.closeFullscreen() }
    }

    private var closeOnBack: @MainActor () -> Bool {
        { [diagrams, motion = motionEnabled] in
            withMotion(motion, Motion.fade) { diagrams.closeFullscreen() }
            return true
        }
    }
}

/// A diagram over the whole reader area, with its own «Свернуть» button (Space and Esc also close it).
struct DiagramFullscreen: View {
    let diagram: Diagram
    @Binding var index: Int
    let close: () -> Void

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Space.s) {
                Image(systemName: "point.3.filled.connected.trianglepath.dotted")
                    .foregroundStyle(accent.fill)
                Text(diagram.title(lang))
                    .font(Typo.title)
                    .foregroundStyle(Palette.text1)
                    .lineLimit(2)
                Spacer()
                Button(action: close) {
                    Label(Strings.Diagram.collapse(lang), systemImage: "arrow.down.right.and.arrow.up.left")
                }
                .buttonStyle(.l(.secondary, size: .small))
                .help(Strings.Diagram.collapseHint(lang))
            }
            .padding(.horizontal, Space.xl)
            .padding(.vertical, Space.m)
            ScrollView {
                DiagramPlayer(diagram: diagram, index: $index, hint: Strings.Diagram.fullscreenHint(lang))
                    .lCard(padding: Space.l)
                    .frame(maxWidth: 1100)
                    .padding(.horizontal, Space.xl)
                    .padding(.bottom, Space.xl)
                    .frame(maxWidth: .infinity)
            }
            .scrollEdgeEffectHidden(true, for: .all)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.background)
        .contentShape(Rectangle())
    }
}
