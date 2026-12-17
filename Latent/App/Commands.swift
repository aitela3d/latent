import SwiftUI

/// Menu bar commands and keyboard shortcuts (SPEC §5.1). Titles follow the in-app language.
struct LatentCommands: Commands {
    let router: Router
    let appState: AppState

    private var lang: Lang { appState.lang }

    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button(Strings.Menu.settings(lang)) { router.go(.settings) }
                .keyboardShortcut(",", modifiers: .command)
        }
        CommandGroup(replacing: .newItem) {
            Button(Strings.Menu.newTerm(lang)) {
                router.go(.library)
                router.push(.editTerm(nil))
            }
            .keyboardShortcut("n", modifiers: .command)
        }
        CommandGroup(before: .sidebar) {
            Button(Strings.Menu.toggleSidebar(lang)) { router.toggleSidebar() }
                .keyboardShortcut("s", modifiers: [.command, .control])
            Divider()
        }
        CommandMenu(Strings.Menu.go(lang)) {
            ForEach(AppSection.main) { section in
                if let key = section.shortcutKey {
                    Button(section.title(lang)) { router.go(section) }
                        .keyboardShortcut(key, modifiers: .command)
                }
            }
            Divider()
            Button(Strings.Menu.back(lang)) { router.back() }
                .keyboardShortcut("[", modifiers: .command)
                .disabled(!router.canGoBack)
            Button(Strings.Menu.search(lang)) { router.isSearchPresented = true }
                .keyboardShortcut("k", modifiers: .command)
        }
    }
}
