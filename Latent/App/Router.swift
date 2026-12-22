import SwiftUI

/// Sidebar sections (SPEC §5.1). ⌘1…⌘9 follow this order; Settings is ⌘,.
enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case today, study, categories, articles, diagrams, exams, library, stats, achievements, settings

    var id: String { rawValue }

    /// Sections in the main list (Settings sits at the bottom of the sidebar).
    static let main: [AppSection] = allCases.filter { $0 != .settings }

    var title: LText {
        switch self {
        case .today: Strings.Nav.today
        case .study: Strings.Nav.study
        case .categories: Strings.Nav.categories
        case .articles: Strings.Nav.articles
        case .diagrams: Strings.Nav.diagrams
        case .exams: Strings.Nav.exams
        case .library: Strings.Nav.library
        case .stats: Strings.Nav.stats
        case .achievements: Strings.Nav.achievements
        case .settings: Strings.Nav.settings
        }
    }

    var symbol: String {
        switch self {
        case .today: "sun.max"
        case .study: "rectangle.stack"
        case .categories: "square.grid.2x2"
        case .articles: "doc.text"
        case .diagrams: "point.3.filled.connected.trianglepath.dotted"
        case .exams: "checkmark.seal"
        case .library: "books.vertical"
        case .stats: "chart.bar"
        case .achievements: "trophy"
        case .settings: "gearshape"
        }
    }

    /// "1"…"9" for the main sections.
    var shortcutKey: KeyEquivalent? {
        guard let index = Self.main.firstIndex(of: self), index < 9 else { return nil }
        return KeyEquivalent(Character(String(index + 1)))
    }
}

/// A screen pushed on top of a section's root.
enum Route: Hashable, Sendable {
    case category(String)
    case track(String)
    case term(String)
    case article(String)
    case diagram(String)
    /// The own-term editor; nil creates a new term.
    case editTerm(String?)
}

/// Where the window is: the selected section plus a stack of pushed screens.
@MainActor
@Observable
final class Router {
    private(set) var section: AppSection = .today
    private(set) var stack: [Route] = []
    var isSearchPresented = false
    /// Asked first by `back()`; returns true when it handled «Назад» itself (a full-screen diagram
    /// in the reader closes instead of leaving the article).
    @ObservationIgnored var backInterceptor: (@MainActor () -> Bool)?
    var isSidebarCollapsed: Bool {
        didSet { defaults.set(isSidebarCollapsed, forKey: Self.sidebarKey) }
    }

    /// What a screen wants to find again after «Назад» (scroll offset, chosen tab), by screen key.
    @ObservationIgnored private var memory: [String: [String: AnyHashable]] = [:]

    @ObservationIgnored private let defaults: UserDefaults
    private static let sidebarKey = "sidebarCollapsed"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isSidebarCollapsed = defaults.bool(forKey: Self.sidebarKey)
    }

    var current: Route? { stack.last }
    var canGoBack: Bool { !stack.isEmpty }
    /// Identity of the visible screen: section, depth and route.
    var screenKey: String {
        "\(section.rawValue)|\(stack.count)|\(current.map { "\($0)" } ?? "root")"
    }

    /// Selects a section and returns to its root.
    func go(_ section: AppSection) {
        self.section = section
        stack = []
        memory = [:]
    }

    func push(_ route: Route) {
        guard stack.last != route else { return }
        stack.append(route)
        memory[screenKey] = nil
    }

    /// Opens a route from anywhere (search, popovers): switches to the section it belongs to.
    func open(_ route: Route) {
        let target: AppSection =
            switch route {
            case .category, .track, .term: section == .library || section == .study ? section : .categories
            case .article: .articles
            case .diagram: .diagrams
            case .editTerm: .library
            }
        if target != section {
            go(target)
        }
        push(route)
    }

    func back() {
        if let backInterceptor, backInterceptor() { return }
        _ = stack.popLast()
    }

    func remember(_ name: String, _ value: AnyHashable, on screen: String) {
        memory[screen, default: [:]][name] = value
    }

    func recall<Value: Hashable>(_ name: String, on screen: String) -> Value? {
        memory[screen]?[name] as? Value
    }

    func toggleSidebar() {
        isSidebarCollapsed.toggle()
    }
}
