import AppKit
import SwiftUI

/// Keyboard control for diagrams. Keys are matched by their physical position (virtual key code),
/// not by the character they type, so A and D also work in the Russian layout (where they type Ф and В).
enum DiagramKey: Sendable, Equatable {
    case previous, next, toggleFullscreen, close

    /// ANSI virtual key codes (Carbon `kVK_*`): ← 123, → 124, A 0, D 2, Space 49, Esc 53.
    static func from(keyCode: UInt16) -> DiagramKey? {
        switch keyCode {
        case 123, 0: .previous
        case 124, 2: .next
        case 49: .toggleFullscreen
        case 53: .close
        default: nil
        }
    }

    /// Plain key presses only: no ⌘/⌃/⌥ shortcuts, not while typing in a text field or search,
    /// not inside a sheet.
    @MainActor
    static func accepts(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard flags.isDisjoint(with: [.command, .control, .option]) else { return false }
        // `event.window` is nil only for keys posted to the app while it is in the background.
        let window = event.window ?? NSApp.keyWindow ?? NSApp.windows.first { $0.isVisible && $0.canBecomeMain }
        guard let window, window.attachedSheet == nil, window.sheetParent == nil else { return false }
        // Text fields edit through the window's field editor (an NSText); never steal their keys.
        return !(window.firstResponder is NSText)
    }
}

/// Handler: the key and whether it is an auto-repeat. Returns true when the key was used
/// (the event is then swallowed, so one press never reaches a second handler).
typealias DiagramKeyHandler = @MainActor (DiagramKey, _ isRepeat: Bool) -> Bool

/// Listens to key presses while the view is on screen. A local event monitor is used because the
/// diagrams have no keyboard focus: they react to keys while they are simply visible.
private struct DiagramKeyMonitor: ViewModifier {
    let handle: DiagramKeyHandler
    @Environment(Router.self) private var router
    @State private var monitor: Any?

    func body(content: Content) -> some View {
        content
            .onAppear(perform: install)
            .onDisappear(perform: remove)
    }

    private func install() {
        guard monitor == nil else { return }
        let handle = handle
        let router = router
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let used = MainActor.assumeIsolated { () -> Bool in
                // The search panel lies over the page: its keys are its own.
                guard !router.isSearchPresented, let key = DiagramKey.from(keyCode: event.keyCode),
                    DiagramKey.accepts(event)
                else { return false }
                return handle(key, event.isARepeat)
            }
            return used ? nil : event
        }
    }

    private func remove() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}

extension View {
    /// ← / A and → / D (any layout), Space and Esc, while this view is on screen.
    func diagramKeys(_ handle: @escaping DiagramKeyHandler) -> some View {
        modifier(DiagramKeyMonitor(handle: handle))
    }
}
