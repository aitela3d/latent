import SwiftUI

/// Draws one diagram of any type for a given step.
struct DiagramCanvas: View {
    let diagram: Diagram
    var index = -1
    var animated = true

    var body: some View {
        let focus = DiagramFocus(ids: Set(DiagramSteps.highlight(diagram, index: index)))
        switch diagram.type {
        case .flow: FlowDiagram(diagram: diagram, focus: focus, animated: animated)
        case .stack: StackDiagram(diagram: diagram, focus: focus)
        case .compare: CompareDiagram(diagram: diagram, focus: focus, animated: animated)
        case .sequence: SequenceDiagram(diagram: diagram, index: max(index, 0))
        case .matrix: MatrixDiagram(diagram: diagram, focus: focus)
        }
    }
}

/// Step rules: `sequence` steps are its frames (no overview); the other types start at an
/// overview (index −1, caption shown) and then walk `steps`.
enum DiagramSteps {
    static func count(_ diagram: Diagram) -> Int {
        diagram.type == .sequence ? (diagram.frames?.count ?? 0) : (diagram.steps?.count ?? 0)
    }

    static func first(_ diagram: Diagram) -> Int { diagram.type == .sequence ? 0 : -1 }

    /// The step `delta` away from `current`, or nil past either end.
    static func moved(_ diagram: Diagram, from current: Int, by delta: Int) -> Int? {
        let target = current + delta
        guard target >= first(diagram), target < count(diagram) else { return nil }
        return target
    }

    static func highlight(_ diagram: Diagram, index: Int) -> [String] {
        guard diagram.type != .sequence, let steps = diagram.steps, steps.indices.contains(index) else {
            return []
        }
        return steps[index].highlight
    }

    static func text(_ diagram: Diagram, index: Int, lang: Lang) -> String {
        if diagram.type == .sequence, let frames = diagram.frames, frames.indices.contains(index) {
            return frames[index].text(lang)
        }
        if let steps = diagram.steps, steps.indices.contains(index) { return steps[index].text(lang) }
        return diagram.caption(lang)
    }
}

/// Canvas + step text + ← → controls. The step index lives with the owner (detail page, article),
/// so an embedded diagram and its full-screen view share one position. Reaching the last step marks
/// the diagram done. There is no auto-play: each step is read at the reader's own pace.
struct DiagramPlayer: View {
    let diagram: Diagram
    @Binding var index: Int
    /// Keyboard hint at the right of the controls (shown where the keys are live).
    var hint: String?
    /// Off where the page already shows the caption: the overview then says how to step instead.
    var captionInOverview = true

    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang

    private var last: Int { DiagramSteps.count(diagram) - 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            DiagramCanvas(diagram: diagram, index: index)
                .motion(Motion.spring, value: index)
            Text(stepText)
                .font(.system(size: 15))
                .foregroundStyle(Palette.text1)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
                .id(index)
                .transition(.opacity)
                .accessibilityAddTraits(.updatesFrequently)
            if last >= 0 { controls }
        }
        .motion(Motion.fade, value: index)
        .onChange(of: index) { _, value in
            if value == last { progress.completeDiagram(diagram.id) }
        }
    }

    private var controls: some View {
        HStack(spacing: Space.xs) {
            Button {
                step(-1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.l(.secondary, size: .small))
            .disabled(DiagramSteps.moved(diagram, from: index, by: -1) == nil)
            .accessibilityLabel(Strings.Diagram.previous(lang))
            Button {
                step(1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.l(.primary, size: .small))
            .disabled(DiagramSteps.moved(diagram, from: index, by: 1) == nil)
            .accessibilityLabel(Strings.Diagram.next(lang))
            Text(stepLabel)
                .font(Typo.caption)
                .foregroundStyle(Palette.text3)
                .padding(.leading, Space.xs)
            Spacer(minLength: Space.s)
            if let hint {
                Text(hint)
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text3)
                    .lineLimit(1)
                    .transition(.opacity)
            }
        }
    }

    private var stepText: String {
        if index < 0, !captionInOverview { return Strings.Diagram.startHint(lang) }
        return DiagramSteps.text(diagram, index: index, lang: lang)
    }

    private var stepLabel: String {
        if index < 0 { return Strings.Diagram.overview(lang) }
        return Strings.Diagram.step(
            lang, NumberFormat.integer(index + 1, lang), NumberFormat.integer(last + 1, lang))
    }

    private func step(_ delta: Int) {
        if let target = DiagramSteps.moved(diagram, from: index, by: delta) { index = target }
    }
}

/// Full view of one diagram (route `.diagram`, section «Схемы»): ← / A and → / D step through it.
struct DiagramDetailView: View {
    let diagramId: String

    @Environment(AppState.self) private var appState

    var body: some View {
        if let diagram = appState.content.diagrams[diagramId] {
            DiagramDetailContent(diagram: diagram)
                .id(diagram.id)
        } else {
            DiagramNotFound()
        }
    }
}

private struct DiagramDetailContent: View {
    let diagram: Diagram

    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(\.lang) private var lang
    @State private var index: Int

    init(diagram: Diagram) {
        self.diagram = diagram
        _index = State(initialValue: DiagramSteps.first(diagram))
    }

    var body: some View {
        let _ = progress.revision
        PageScroll(maxWidth: 900) {
            VStack(alignment: .leading, spacing: Space.xs) {
                HStack(spacing: Space.xs) {
                    if let category = appState.content.category(diagram.category) {
                        LChip(text: category.name(lang), symbol: category.sfSymbol, tinted: true)
                    }
                    if progress.diagramDone(diagram.id) {
                        LChip(text: Strings.Diagram.done(lang), symbol: "checkmark")
                    }
                }
                Text(diagram.title(lang))
                    .font(Typo.largeTitle)
                    .foregroundStyle(Palette.text1)
                    .fixedSize(horizontal: false, vertical: true)
                Text(diagram.caption(lang))
                    .font(Typo.body)
                    .foregroundStyle(Palette.text2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            DiagramPlayer(diagram: diagram, index: $index, hint: Strings.Diagram.keysHint(lang), captionInOverview: false)
                .lCard(padding: Space.l)
        }
        .termPopoverHost()
        .diagramKeys { [diagram, $index] key, _ in
            switch key {
            case .previous, .next:
                if let target = DiagramSteps.moved(diagram, from: $index.wrappedValue, by: key == .next ? 1 : -1) {
                    $index.wrappedValue = target
                }
                return true
            case .toggleFullscreen, .close:
                return false
            }
        }
    }
}

private struct DiagramNotFound: View {
    @Environment(\.lang) private var lang

    var body: some View {
        LEmptyState(
            symbol: "questionmark.square.dashed", title: Strings.Common.notFound(lang),
            message: Strings.Common.notFoundHint(lang))
    }
}

/// A live mini render: laid out at a fixed width, then scaled down to fit.
struct DiagramThumbnail: View {
    let diagram: Diagram

    @State private var natural = CGSize(width: DiagramMetrics.thumbnailWidth, height: 300)

    var body: some View {
        GeometryReader { proxy in
            let scale = min(
                proxy.size.width / max(natural.width, 1), proxy.size.height / max(natural.height, 1), 1)
            DiagramCanvas(diagram: diagram, index: DiagramSteps.first(diagram), animated: false)
                .frame(width: DiagramMetrics.thumbnailWidth)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGSize.self) {
                    $0.size
                } action: {
                    natural = $0
                }
                .scaleEffect(scale)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// `{{diagram:id}}` inside an article. While it is in view it answers ← / A and → / D; Space opens it
/// full screen over the article (see `ArticleDiagrams`), so the article never scrolls away.
struct DiagramEmbed: View {
    let id: String

    @Environment(AppState.self) private var appState
    @Environment(ArticleDiagrams.self) private var diagrams: ArticleDiagrams?
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var localIndex: Int?

    var body: some View {
        if let diagram = appState.content.diagrams[id] {
            let active = diagrams?.isActiveInline(id) ?? false
            VStack(alignment: .leading, spacing: Space.m) {
                HStack(spacing: Space.xs) {
                    Image(systemName: "point.3.filled.connected.trianglepath.dotted")
                        .foregroundStyle(accent.fill)
                    Text(diagram.title(lang))
                        .font(Typo.headline)
                        .foregroundStyle(Palette.text1)
                    Spacer()
                }
                DiagramPlayer(
                    diagram: diagram, index: index(for: diagram),
                    hint: diagrams == nil ? nil : Strings.Diagram.embedHint(lang))
            }
            .lCard()
            .overlay {
                Radii.shape(Radii.l)
                    .strokeBorder(accent.fill.opacity(active ? 0.75 : 0), lineWidth: 1.5)
                    .allowsHitTesting(false)
            }
            .motion(Motion.fade, value: active)
            .onScrollVisibilityChange(threshold: 0.35) { visible in
                diagrams?.setVisible(id, visible)
            }
            .onDisappear { diagrams?.setVisible(id, false) }
        }
    }

    private func index(for diagram: Diagram) -> Binding<Int> {
        if let diagrams { return diagrams.binding(for: diagram) }
        return Binding(
            get: { localIndex ?? DiagramSteps.first(diagram) },
            set: { localIndex = $0 })
    }
}
