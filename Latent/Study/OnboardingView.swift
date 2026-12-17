import SwiftUI

/// First run (SPEC §5.2): focus topics in priority order, new terms per day, accent and theme.
/// Our own solid sheet over a scrim.
struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang

    var body: some View {
        @Bindable var state = appState
        ZStack {
            Palette.scrim.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(Strings.Onboarding.title(lang))
                            .font(Typo.largeTitle)
                            .foregroundStyle(Palette.text1)
                        Text(Strings.Onboarding.subtitle(lang))
                            .font(Typo.body)
                            .foregroundStyle(Palette.text2)
                    }
                    HStack {
                        Spacer()
                        LSegmented(
                            options: Lang.allCases.map { LSegmentOption(value: $0, title: $0.nativeName) },
                            selection: $state.lang, size: .small)
                    }
                    VStack(alignment: .leading, spacing: Space.s) {
                        Text(Strings.Onboarding.focusTitle(lang))
                            .font(Typo.headline)
                            .foregroundStyle(Palette.text1)
                        Text(Strings.Onboarding.focusHint(lang))
                            .font(Typo.caption)
                            .foregroundStyle(Palette.text2)
                        FocusPicker(selection: $state.focusCategoryIds)
                    }
                    SettingsRow(title: Strings.Settings.newPerDay(lang)) {
                        LSegmented(
                            options: [5, 10, 15, 20, 25].map {
                                LSegmentOption(value: $0, title: NumberFormat.integer($0, lang))
                            },
                            selection: $state.newPerDay, size: .small)
                    }
                    SettingsRow(title: Strings.Settings.theme(lang)) {
                        LSegmented(
                            options: AppTheme.allCases.map { LSegmentOption(value: $0, title: $0.name(lang)) },
                            selection: $state.theme, size: .small)
                    }
                    SettingsRow(title: Strings.Settings.accent(lang)) {
                        AccentPicker(selection: $state.accent)
                    }
                    HStack {
                        Spacer()
                        Button(Strings.Onboarding.begin(lang)) { state.onboardingDone = true }
                            .buttonStyle(.l(.primary, size: .large))
                            .keyboardShortcut(.defaultAction)
                            .disabled(state.focusCategoryIds.isEmpty)
                    }
                }
                .padding(Space.xl)
                .frame(width: 640)
                .background(Palette.surface, in: Radii.shape(Radii.xl))
                .overlay(Radii.shape(Radii.xl).strokeBorder(Palette.strokeStrong, lineWidth: Layout.strokeWidth))
                .padding(.vertical, Space.xl)
                .frame(maxWidth: .infinity)
            }
            .scrollEdgeEffectHidden(true, for: .all)
        }
    }
}

/// Category chips; tap order = priority (a number shows it). Tap again to remove.
struct FocusPicker: View {
    @Binding var selection: [String]
    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        FlowLayout(spacing: Space.xs) {
            ForEach(appState.content.categories) { category in
                let position = selection.firstIndex(of: category.id)
                Button {
                    if let position { selection.remove(at: position) } else { selection.append(category.id) }
                } label: {
                    HStack(spacing: Space.xs) {
                        if let position {
                            Text(verbatim: "\(position + 1)")
                                .font(Typo.mono(11, weight: .bold))
                                .foregroundStyle(accent.onFill)
                                .frame(width: 18, height: 18)
                                .background(accent.fill, in: Circle())
                        } else {
                            Image(systemName: category.sfSymbol)
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.text3)
                        }
                        Text(category.name(lang))
                            .font(Typo.bodyEmphasis)
                            .foregroundStyle(position == nil ? Palette.text2 : accent.text)
                    }
                    .padding(.horizontal, Space.s)
                    .frame(height: 32)
                    .background(position == nil ? Palette.surface2 : accent.tint, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(position == nil ? [] : .isSelected)
            }
        }
    }
}
