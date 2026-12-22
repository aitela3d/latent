import AppKit
import SwiftUI

/// Settings → Синхронизация (SPEC §4.1): paste a key, see the state, sync now, turn off.
struct SyncSettingsSection: View {
    @Environment(SyncService.self) private var sync
    @Environment(\.lang) private var lang
    @State private var input = ""
    @State private var checking = false
    @State private var problem: String?
    @State private var note: String?

    /// Name, rights and a year of validity are filled in; the owner picks the repository.
    static let newKey = URL(
        string: "https://github.com/settings/personal-access-tokens/new?name=Latent&description=Latent+sync&expires_in=366&contents=write")

    var body: some View {
        SettingsSection(title: Strings.Sync.section(lang)) {
            if sync.isOn { stateRow }
            if !sync.isOn || sync.error == .token {
                SettingsRow(title: Strings.Sync.about(lang), hint: Strings.Sync.aboutHint(lang)) {
                    Button(Strings.Sync.create(lang)) {
                        if let url = Self.newKey { NSWorkspace.shared.open(url) }
                    }
                    .buttonStyle(.l(.secondary, size: .small))
                }
                SettingsRow(title: Strings.Sync.key(lang), hint: Strings.Sync.keyHint(lang)) {
                    HStack(spacing: Space.xs) {
                        LTextField(placeholder: Strings.Sync.key(lang), text: $input, secure: true)
                            .frame(width: 220)
                            .onSubmit(connect)
                        Button(checking ? Strings.Sync.checking(lang) : Strings.Sync.connect(lang), action: connect)
                            .buttonStyle(.l(.primary, size: .small))
                            .disabled(checking || input.trimmed.isEmpty)
                    }
                }
            }
            if let problem { line(problem, symbol: "exclamationmark.triangle", color: Palette.again) }
            if let note { line(note, symbol: "checkmark.circle.fill", color: Palette.good) }
            SettingsRow(title: Strings.Sync.phone(lang), hint: Strings.Sync.phoneHint(lang)) { EmptyView() }
        }
    }

    private var stateRow: some View {
        VStack(alignment: .leading, spacing: 0) {
            // «5 минут назад» must not stand still while the page is open.
            TimelineView(.periodic(from: .now, by: 30)) { timeline in
                SettingsRow(title: Strings.Sync.state(lang), hint: stateText(now: timeline.date)) {
                    HStack(spacing: Space.xs) {
                        Button(Strings.Sync.go(lang)) {
                            note = nil
                            Task { await sync.sync(force: true) }
                        }
                        .buttonStyle(.l(.secondary, size: .small))
                        .disabled(sync.phase == .busy || sync.error == .token)
                        Button(Strings.Sync.off(lang)) {
                            sync.disconnect()
                            note = Strings.Sync.offDone(lang)
                        }
                        .buttonStyle(.l(.ghost, size: .small))
                    }
                }
            }
            if let error = sync.error {
                line(
                    Strings.Sync.error(error)(lang), symbol: "exclamationmark.triangle",
                    color: error.passes ? Palette.text2 : Palette.again)
            }
        }
    }

    private func stateText(now: Date) -> String {
        if sync.phase == .busy { return Strings.Sync.busy(lang) }
        guard let last = sync.lastSync else { return Strings.Sync.never(lang) }
        return Strings.Sync.last(lang, Strings.Sync.ago(now.timeIntervalSince(last), lang))
    }

    private func line(_ text: String, symbol: String, color: Color) -> some View {
        Label(text, systemImage: symbol)
            .font(Typo.caption)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, Space.xs)
    }

    private func connect() {
        guard !checking, !input.trimmed.isEmpty else { return }
        checking = true
        problem = nil
        note = nil
        Task {
            let error = await sync.connect(input)
            checking = false
            if let error {
                problem = (error.passes ? Strings.Sync.errorPassing : Strings.Sync.error(error))(lang)
            } else {
                input = ""
                note = Strings.Sync.connected(lang)
                await sync.sync(force: true)
            }
        }
    }
}
