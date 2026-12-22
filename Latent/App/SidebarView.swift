import SwiftUI

/// Custom collapsible sidebar on a solid fill (SPEC §5.1). The traffic lights sit above the first row.
struct SidebarView: View {
    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang

    static let expandedWidth: CGFloat = 220
    static let collapsedWidth: CGFloat = 76
    /// Room for the window's traffic lights.
    static let topInset: CGFloat = 52

    private var collapsed: Bool { router.isSidebarCollapsed }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Color.clear.frame(height: Self.topInset)
            ForEach(AppSection.main) { section in
                SidebarRow(section: section, collapsed: collapsed)
            }
            Spacer(minLength: Space.m)
            SidebarRow(section: .settings, collapsed: collapsed)
            collapseButton
        }
        .padding(.horizontal, Space.s)
        .padding(.bottom, Space.s)
        .frame(width: collapsed ? Self.collapsedWidth : Self.expandedWidth, alignment: .leading)
        .frame(maxHeight: .infinity)
        .background(Palette.sidebar)
        .motion(Motion.spring, value: collapsed)
    }

    private var collapseButton: some View {
        let title = collapsed ? Strings.Common.expandSidebar(lang) : Strings.Common.collapseSidebar(lang)
        return Button {
            router.toggleSidebar()
        } label: {
            Image(systemName: collapsed ? "sidebar.right" : "sidebar.left")
        }
        .buttonStyle(.lIcon)
        .help(title)
        .accessibilityLabel(title)
        .padding(.leading, 6)
        .padding(.top, Space.xxs)
    }
}

private struct SidebarRow: View {
    let section: AppSection
    let collapsed: Bool

    @Environment(Router.self) private var router
    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent
    @Environment(SyncService.self) private var sync
    @State private var hovering = false

    /// A stopped sync must not stay unnoticed until somebody opens the settings.
    private var needsAttention: Bool { section == .settings && sync.needsOwner }
    private var isActive: Bool { router.section == section }

    var body: some View {
        Button {
            router.go(section)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: section.symbol)
                    .font(.system(size: 14, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(isActive ? accent.fill : Palette.text2)
                    .frame(width: 20)
                    .overlay(alignment: .topTrailing) {
                        if needsAttention { Circle().fill(Palette.again).frame(width: 7, height: 7).offset(x: 3, y: -3) }
                    }
                if !collapsed {
                    Text(section.title(lang))
                        .font(isActive ? Typo.bodyEmphasis : Typo.body)
                        .foregroundStyle(isActive ? Palette.text1 : Palette.text2)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 32)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: Radii.shape(Radii.s))
            .contentShape(Radii.shape(Radii.s))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(needsAttention ? Strings.Sync.attention(lang) : collapsed ? section.title(lang) : "")
        .accessibilityLabel(needsAttention ? section.title(lang) + ". " + Strings.Sync.attention(lang) : section.title(lang))
        .accessibilityAddTraits(isActive ? .isSelected : [])
        .motion(Motion.fade, value: hovering)
    }

    private var background: Color {
        if isActive { return accent.tint }
        return hovering ? Palette.hover : .clear
    }
}
