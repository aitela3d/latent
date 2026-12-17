import SwiftUI

/// Settings → ИИ → Модель: a field that opens the OpenRouter catalog as an inline list with search.
/// Picking a row saves its id. Manual entry remains only as a fallback when the list can't load.
struct ModelPickerField: View {
    @Binding var isOpen: Bool

    @Environment(AIService.self) private var ai
    @Environment(\.lang) private var lang
    @Environment(\.motionEnabled) private var motionEnabled
    @Environment(\.accent) private var accent

    var body: some View {
        Button {
            withMotion(motionEnabled) { isOpen.toggle() }
        } label: {
            HStack(spacing: Space.xs) {
                Text(title)
                    .font(Typo.body)
                    .foregroundStyle(ai.modelId.isEmpty ? Palette.text3 : Palette.text1)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: Space.xs)
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.text2)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
            }
            .padding(.horizontal, Space.s)
            .frame(width: 260, height: 30)
            .background(Palette.surface2, in: Radii.shape(Radii.s))
            .overlay {
                Radii.shape(Radii.s).strokeBorder(isOpen ? accent.fill : Palette.stroke, lineWidth: Layout.strokeWidth)
            }
            .contentShape(Radii.shape(Radii.s))
        }
        .buttonStyle(.plain)
        .help(ai.modelId.isEmpty ? Strings.AI.pickModel(lang) : ai.modelId)
        .accessibilityLabel(Strings.AI.model(lang))
        .accessibilityValue(ai.modelId)
    }

    private var title: String {
        guard !ai.modelId.isEmpty else { return Strings.AI.pickModel(lang) }
        return ai.catalogModel(ai.modelId)?.name ?? ai.modelId
    }
}

/// The open list under the field.
struct ModelPickerList: View {
    @Binding var isOpen: Bool

    @Environment(AIService.self) private var ai
    @Environment(\.lang) private var lang
    @Environment(\.motionEnabled) private var motionEnabled
    @State private var query = ""
    @State private var manualId = ""

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            LTextField(placeholder: Strings.AI.searchModels(lang), text: $query, symbol: "magnifyingglass")
            switch ai.catalogState {
            case .idle, .loading:
                HStack(spacing: Space.xs) {
                    ProgressView().controlSize(.small)
                    Text(Strings.AI.loadingModels(lang)).font(Typo.caption).foregroundStyle(Palette.text2)
                }
                .frame(maxWidth: .infinity, minHeight: 80)
            case .failed(let message):
                failed(message)
            case .loaded:
                list
            }
        }
        .padding(Space.s)
        .background(Palette.background, in: Radii.shape(Radii.m))
        .padding(.bottom, Space.s)
        .task { await ai.loadCatalog(lang: lang) }
    }

    private var list: some View {
        let models = query.trimmed.isEmpty ? ai.catalog : ai.catalog.filter { $0.matches(query.trimmed) }
        return Group {
            if models.isEmpty {
                Text(Strings.AI.noModels(lang))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text2)
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(models) { model in
                            ModelRow(model: model, selected: model.id == ai.modelId) { pick(model.id) }
                        }
                    }
                }
                .scrollEdgeEffectHidden(true, for: .all)
                .frame(height: 300)
                Text(Strings.AI.modelCount(lang, NumberFormat.integer(models.count, lang)))
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text3)
            }
        }
    }

    private func failed(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label(message, systemImage: "exclamationmark.triangle")
                .font(Typo.caption)
                .foregroundStyle(Palette.again)
                .fixedSize(horizontal: false, vertical: true)
            Button(Strings.AI.retry(lang)) { Task { await ai.loadCatalog(force: true, lang: lang) } }
                .buttonStyle(.l(.secondary, size: .small))
            Text(Strings.AI.manualModel(lang))
                .font(Typo.caption)
                .foregroundStyle(Palette.text2)
            HStack(spacing: Space.xs) {
                LTextField(placeholder: AIService.suggestedModel, text: $manualId)
                    .onSubmit { pick(manualId.trimmed) }
                Button(Strings.AI.useModel(lang)) { pick(manualId.trimmed) }
                    .buttonStyle(.l(.primary, size: .small))
                    .disabled(manualId.trimmed.isEmpty)
            }
        }
    }

    private func pick(_ id: String) {
        guard !id.isEmpty else { return }
        ai.model = id
        withMotion(motionEnabled) { isOpen = false }
    }
}

private struct ModelRow: View {
    let model: OpenRouterModel
    let selected: Bool
    let action: () -> Void

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: Space.s) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.name)
                        .font(Typo.bodyEmphasis)
                        .foregroundStyle(Palette.text1)
                        .lineLimit(1)
                    Text(model.id)
                        .font(Typo.mono(11))
                        .foregroundStyle(Palette.text3)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer(minLength: Space.s)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(price)
                        .font(Typo.caption)
                        .foregroundStyle(Palette.text2)
                    if let context = model.contextLength {
                        Text(Strings.AI.context(lang, Self.tokens(context)))
                            .font(Typo.caption)
                            .foregroundStyle(Palette.text3)
                    }
                }
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(accent.text)
                    .opacity(selected ? 1 : 0)
            }
            .padding(.horizontal, Space.s)
            .padding(.vertical, 6)
            .background(
                selected ? accent.tint : (hovering ? Palette.surface2 : .clear), in: Radii.shape(Radii.s))
            .contentShape(Radii.shape(Radii.s))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var price: String {
        if model.isFree { return Strings.AI.free(lang) }
        guard let input = model.inputPerMillion, let output = model.outputPerMillion else { return "—" }
        return Strings.AI.pricePerMillion(lang, Self.dollars(input), Self.dollars(output))
    }

    static func dollars(_ value: Double) -> String {
        let text = value >= 10 ? String(format: "%.0f", value) : String(format: "%.2f", value)
        let trimmed = text.contains(".") ? text.replacingOccurrences(of: #"\.?0+$"#, with: "", options: .regularExpression) : text
        return "$" + trimmed
    }

    static func tokens(_ count: Int) -> String {
        count >= 1_000_000
            ? String(format: "%gM", (Double(count) / 100_000).rounded() / 10)
            : "\(Int((Double(count) / 1_000).rounded()))K"
    }
}
