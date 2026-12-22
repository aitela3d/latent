import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Settings → Данные: backups folder, export / import, reset with a double confirmation.
struct DataSettingsSection: View {
    @Environment(AppState.self) private var appState
    @Environment(ProgressStore.self) private var progress
    @Environment(StudyCoordinator.self) private var study
    @Environment(ExamCoordinator.self) private var exams
    @Environment(SyncService.self) private var sync
    @Environment(\.lang) private var lang

    @State private var status: String?
    @State private var pendingImport: Data?
    @State private var resetStep = 0

    var body: some View {
        SettingsSection(title: Strings.Backup.section(lang)) {
            SettingsRow(title: Strings.Backup.backups(lang), hint: Strings.Backup.backupsHint(lang)) {
                HStack(spacing: Space.xs) {
                    Button(Strings.Backup.export(lang)) { exportFile() }
                        .buttonStyle(.l(.secondary, size: .small))
                    Button(Strings.Backup.importFile(lang)) { chooseImport() }
                        .buttonStyle(.l(.secondary, size: .small))
                    Button(Strings.Backup.openFolder(lang)) { openFolder() }
                        .buttonStyle(.l(.ghost, size: .small))
                }
            }
            SettingsRow(title: Strings.Backup.reset(lang), hint: Strings.Backup.resetHint(lang)) {
                Button(Strings.Backup.resetButton(lang)) { resetStep = 1 }
                    .buttonStyle(.l(.destructive, size: .small))
            }
            if let status {
                Text(status)
                    .font(Typo.caption)
                    .foregroundStyle(Palette.text2)
                    .padding(.vertical, Space.xs)
            }
        }
        .alert(
            Strings.Backup.importTitle(lang),
            isPresented: Binding(get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } })
        ) {
            Button(Strings.Backup.replace(lang), role: .destructive) { importPending() }
            Button(Strings.Backup.cancel(lang), role: .cancel) { pendingImport = nil }
        } message: {
            Text(Strings.Backup.importMessage(lang) + (sync.isOn ? "\n\n" + Strings.Sync.importNote(lang) : ""))
        }
        .alert(Strings.Backup.resetTitle(lang), isPresented: step(1)) {
            Button(Strings.Backup.resetButton(lang), role: .destructive) { resetStep = 2 }
            Button(Strings.Backup.cancel(lang), role: .cancel) { resetStep = 0 }
        } message: {
            Text(Strings.Backup.resetMessage(lang))
        }
        .alert(Strings.Backup.resetConfirmTitle(lang), isPresented: step(2)) {
            Button(Strings.Backup.reset(lang), role: .destructive) {
                closeSessions()
                // Otherwise the next exchange would bring everything back.
                if sync.isOn { sync.disconnect() }
                progress.resetProgress(settings: appState.settingsSnapshot)
                Task {
                    await appState.applyCustomTerms([])
                    progress.content = appState.content
                }
                resetStep = 0
                status = Strings.Backup.resetDone(lang)
            }
            Button(Strings.Backup.cancel(lang), role: .cancel) { resetStep = 0 }
        } message: {
            Text(Strings.Backup.resetConfirmMessage(lang) + (sync.isOn ? "\n\n" + Strings.Sync.resetNote(lang) : ""))
        }
    }

    private func step(_ value: Int) -> Binding<Bool> {
        Binding(get: { resetStep == value }, set: { if !$0 && resetStep == value { resetStep = 0 } })
    }

    private func exportFile() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Latent-\(progress.day.key(for: .now)).json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try progress.exportData(settings: appState.settingsSnapshot).write(to: url, options: .atomic)
            status = Strings.Backup.exported(lang)
        } catch {
            status = Strings.Backup.failed(lang, error.localizedDescription)
        }
    }

    private func chooseImport() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            pendingImport = try Data(contentsOf: url)
        } catch {
            status = Strings.Backup.failed(lang, error.localizedDescription)
        }
    }

    private func importPending() {
        guard let data = pendingImport else { return }
        pendingImport = nil
        do {
            let settings = try progress.importData(data, currentSettings: appState.settingsSnapshot)
            closeSessions()
            appState.apply(settings)
            Task {
                await appState.applyCustomTerms(progress.customTerms())
                progress.content = appState.content
                sync.progressReplaced()
            }
            status = Strings.Backup.imported(lang)
        } catch ProgressStore.BackupError.newerFormat {
            status = Strings.Backup.failed(lang, Strings.Backup.newerFormat(lang))
        } catch {
            status = Strings.Backup.failed(lang, Strings.Backup.unreadable(lang))
        }
    }

    /// A running session or exam was built from the progress that is being replaced.
    private func closeSessions() {
        study.close()
        exams.close()
    }

    private func openFolder() {
        try? FileManager.default.createDirectory(at: progress.locations.backups, withIntermediateDirectories: true)
        NSWorkspace.shared.open(progress.locations.backups)
    }
}
