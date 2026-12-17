import SwiftUI

/// Settings → ИИ (SPEC §5.13): toggle, model picked from the OpenRouter list (shown whether AI is on
/// or off), and when on: key (Keychain only), «Проверить», monthly spend.
struct AISettingsSection: View {
    @Environment(AIService.self) private var ai
    @Environment(\.lang) private var lang
    @State private var keyInput = ""
    @State private var status: String?
    @State private var statusOK = false
    @State private var checking = false
    @State private var pickerOpen = false

    var body: some View {
        @Bindable var ai = ai
        SettingsSection(title: Strings.AI.section(lang)) {
            SettingsRow(title: Strings.AI.toggle(lang), hint: Strings.AI.toggleHint(lang)) {
                Toggle("", isOn: $ai.enabled)
                    .toggleStyle(.lSwitch)
                    .labelsHidden()
            }
            SettingsRow(title: Strings.AI.model(lang), hint: Strings.AI.modelHint(lang)) {
                HStack(spacing: Space.xs) {
                    ModelPickerField(isOpen: $pickerOpen)
                    if ai.enabled {
                        Button(checking ? Strings.AI.checking(lang) : Strings.AI.check(lang), action: check)
                            .buttonStyle(.l(.secondary, size: .small))
                            .disabled(checking || !ai.hasKey || ai.modelId.isEmpty)
                    }
                }
            }
            if pickerOpen {
                ModelPickerList(isOpen: $pickerOpen)
                    .transition(.opacity)
            }
            if ai.enabled {
                SettingsRow(title: Strings.AI.key(lang), hint: Strings.AI.keyHint(lang)) {
                    if ai.hasKey {
                        HStack(spacing: Space.s) {
                            Label(Strings.AI.keySaved(lang), systemImage: "checkmark.seal.fill")
                                .font(Typo.captionEmphasis)
                                .foregroundStyle(Palette.good)
                            Button(Strings.AI.deleteKey(lang)) {
                                ai.deleteKey()
                                status = nil
                            }
                            .buttonStyle(.l(.ghost, size: .small))
                        }
                    } else {
                        HStack(spacing: Space.xs) {
                            LTextField(placeholder: Strings.AI.keyPlaceholder(lang), text: $keyInput, secure: true)
                                .frame(width: 220)
                                .onSubmit(saveKey)
                            Button(Strings.AI.saveKey(lang), action: saveKey)
                                .buttonStyle(.l(.primary, size: .small))
                                .disabled(keyInput.trimmed.isEmpty)
                        }
                    }
                }
                if let status {
                    Label(status, systemImage: statusOK ? "checkmark.circle.fill" : "exclamationmark.triangle")
                        .font(Typo.caption)
                        .foregroundStyle(statusOK ? Palette.good : Palette.again)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, Space.xs)
                }
                SettingsRow(title: Strings.AI.spent(lang), hint: Strings.AI.spentHint(lang)) {
                    Text(AIService.money(ai.spentThisMonth))
                        .font(Typo.mono(13, weight: .semibold))
                        .foregroundStyle(Palette.text1)
                }
            }
        }
    }

    private func saveKey() {
        guard !keyInput.trimmed.isEmpty else { return }
        if ai.saveKey(keyInput) {
            status = nil
        } else {
            status = Strings.AI.keyFailed(lang)
            statusOK = false
        }
        keyInput = ""
    }

    private func check() {
        checking = true
        status = nil
        Task {
            do {
                let cost = try await ai.check()
                status = Strings.AI.checkOK(lang, AIService.money(cost ?? 0))
                statusOK = true
            } catch {
                status = AIService.message(for: error, lang: lang)
                statusOK = false
            }
            checking = false
        }
    }
}
