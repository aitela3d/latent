import SwiftUI

/// Настройки (SPEC §5.14). Focus categories, AI, backups and reset join in later phases.
struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(SoundPlayer.self) private var sounds
    @Environment(\.lang) private var lang

    var body: some View {
        @Bindable var state = appState
        PageScroll {
            Text(Strings.Nav.settings(lang))
                .font(Typo.largeTitle)
                .foregroundStyle(Palette.text1)

            SettingsSection(title: Strings.Settings.sectionAppearance(lang)) {
                SettingsRow(title: Strings.Settings.language(lang), hint: Strings.Settings.languageHint(lang)) {
                    LSegmented(
                        options: Lang.allCases.map { LSegmentOption(value: $0, title: $0.nativeName) },
                        selection: $state.lang)
                }
                SettingsRow(title: Strings.Settings.theme(lang)) {
                    LSegmented(
                        options: AppTheme.allCases.map { LSegmentOption(value: $0, title: $0.name(lang)) },
                        selection: $state.theme)
                }
                SettingsRow(title: Strings.Settings.accent(lang), hint: Strings.Settings.accentHint(lang)) {
                    AccentPicker(selection: $state.accent)
                }
                SettingsRow(title: Strings.Settings.animations(lang), hint: Strings.Settings.animationsHint(lang)) {
                    Toggle(Strings.Settings.animations(lang), isOn: $state.animationsOn)
                        .labelsHidden()
                        .toggleStyle(.lSwitch)
                }
                SettingsRow(title: Strings.Settings.sounds(lang), hint: Strings.Settings.soundsHint(lang)) {
                    HStack(spacing: Space.m) {
                        if state.soundsOn {
                            LSlider(
                                value: $state.soundVolume, range: 0...1,
                                accessibilityLabel: Strings.Settings.volume(lang)
                            )
                            .frame(width: 140)
                            .transition(.opacity)
                        }
                        Toggle(Strings.Settings.sounds(lang), isOn: $state.soundsOn)
                            .labelsHidden()
                            .toggleStyle(.lSwitch)
                    }
                }
                if state.soundsOn {
                    SettingsRow(title: Strings.Settings.soundPreset(lang), hint: Strings.Settings.soundPresetHint(lang)) {
                        LSegmented(
                            options: SoundPreset.allCases.map {
                                LSegmentOption(value: $0, title: Strings.Settings.presetName($0.number, lang))
                            },
                            selection: $state.soundPreset)
                    }
                    .transition(.opacity)
                }
            }

            SettingsSection(title: Strings.Settings.sectionStudy(lang)) {
                VStack(alignment: .leading, spacing: Space.s) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Strings.Onboarding.focusTitle(lang))
                            .font(Typo.bodyEmphasis)
                            .foregroundStyle(Palette.text1)
                        Text(Strings.Onboarding.focusHint(lang))
                            .font(Typo.caption)
                            .foregroundStyle(Palette.text2)
                    }
                    FocusPicker(selection: $state.focusCategoryIds)
                }
                .padding(.vertical, Space.s)
                NewPerDayRow()
                SettingsRow(title: Strings.Settings.maxReviews(lang), hint: Strings.Settings.maxReviewsHint(lang)) {
                    LStepper(
                        value: $state.maxReviewsPerDay, range: 20...2000, step: 20,
                        format: { NumberFormat.integer($0, lang) },
                        accessibilityLabel: Strings.Settings.maxReviews(lang))
                }
                SettingsRow(title: Strings.Settings.retention(lang), hint: Strings.Settings.retentionHint(lang)) {
                    HStack(spacing: Space.s) {
                        LSlider(
                            value: $state.desiredRetention, range: 0.85...0.95, step: 0.01,
                            accessibilityLabel: Strings.Settings.retention(lang)
                        )
                        .frame(width: 140)
                        Text(NumberFormat.percent(state.desiredRetention, lang))
                            .font(Typo.number(14))
                            .foregroundStyle(Palette.text1)
                            .monospacedDigit()
                            .frame(width: 44, alignment: .trailing)
                    }
                }
                SettingsRow(title: Strings.Settings.sessionSize(lang)) {
                    LSegmented(
                        options: SessionSize.allCases.map {
                            LSegmentOption(
                                value: $0,
                                title: $0.limit.map { NumberFormat.integer($0, lang) }
                                    ?? Strings.Settings.sessionAllDue(lang))
                        },
                        selection: $state.sessionSize)
                }
                SettingsRow(title: Strings.Settings.classicOnly(lang), hint: Strings.Settings.classicOnlyHint(lang)) {
                    Toggle(Strings.Settings.classicOnly(lang), isOn: $state.classicOnly)
                        .labelsHidden()
                        .toggleStyle(.lSwitch)
                }
            }

            SettingsSection(title: Strings.Settings.sectionReading(lang)) {
                SettingsRow(title: Strings.Settings.readerFont(lang)) {
                    LSegmented(
                        options: [
                            LSegmentOption(value: ReadingSize.small, title: Strings.Settings.fontSmall(lang)),
                            LSegmentOption(value: ReadingSize.medium, title: Strings.Settings.fontMedium(lang)),
                            LSegmentOption(value: ReadingSize.large, title: Strings.Settings.fontLarge(lang)),
                        ],
                        selection: $state.readerFontSize)
                }
            }

            SettingsSection(title: Strings.Settings.sectionProfile(lang)) {
                SettingsRow(title: Strings.Settings.userName(lang)) {
                    LTextField(placeholder: Strings.Settings.optional(lang), text: $state.userName)
                        .frame(width: 220)
                }
            }

            AISettingsSection()

            SyncSettingsSection()

            DataSettingsSection()
        }
        .motion(Motion.spring, value: state.soundsOn)
        .onChange(of: state.soundPreset) { _, preset in
            // A sample of the chosen set.
            sounds.preset = preset
            sounds.play(.correct)
        }
    }
}

/// 5 / 10 / 15 / 20 / 25 / Своё (1…100).
private struct NewPerDayRow: View {
    @Environment(AppState.self) private var appState
    @Environment(\.lang) private var lang
    @State private var customSelected = false

    private static let presets = [5, 10, 15, 20, 25]
    private static let customTag = -1

    var body: some View {
        @Bindable var state = appState
        let selection = Binding<Int>(
            get: { customSelected || !Self.presets.contains(state.newPerDay) ? Self.customTag : state.newPerDay },
            set: { value in
                customSelected = value == Self.customTag
                if value != Self.customTag { state.newPerDay = value }
            })
        SettingsRow(title: Strings.Settings.newPerDay(lang), hint: Strings.Settings.newPerDayHint(lang)) {
            VStack(alignment: .trailing, spacing: Space.xs) {
                LSegmented(
                    options: Self.presets.map { LSegmentOption(value: $0, title: NumberFormat.integer($0, lang)) }
                        + [LSegmentOption(value: Self.customTag, title: Strings.Settings.custom(lang))],
                    selection: selection)
                if selection.wrappedValue == Self.customTag {
                    LStepper(
                        value: $state.newPerDay, range: 1...100,
                        accessibilityLabel: Strings.Settings.newPerDay(lang))
                    .transition(.opacity)
                }
            }
        }
        .motion(Motion.spring, value: selection.wrappedValue)
        .onAppear { customSelected = !Self.presets.contains(state.newPerDay) }
    }
}

/// The accent swatches; the selected one gets a ring (no text label, by design).
struct AccentPicker: View {
    @Binding var selection: Accent
    @Environment(\.lang) private var lang
    @Environment(\.motionEnabled) private var motionEnabled

    var body: some View {
        HStack(spacing: Space.xs) {
            ForEach(Accent.allCases) { accent in
                Button {
                    withMotion(motionEnabled) { selection = accent }
                } label: {
                    Circle()
                        .fill(accent.fill)
                        .frame(width: 22, height: 22)
                        .padding(3)
                        .overlay {
                            Circle()
                                .strokeBorder(selection == accent ? accent.fill : .clear, lineWidth: 2)
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(accent.name(lang))
                .accessibilityLabel(accent.name(lang))
                .accessibilityAddTraits(selection == accent ? .isSelected : [])
            }
        }
    }
}
