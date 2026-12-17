import SwiftUI

/// Shows queued motivation events one at a time at the top of the window:
/// a subtle scale + glow for achievements (SPEC §5.12). Sounds come with the sound engine (A5).
struct MotivationOverlay: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(SoundPlayer.self) private var sounds
    @Environment(\.motionEnabled) private var motionEnabled
    @State private var shown: MotivationEvent?
    @State private var glow = false

    var body: some View {
        VStack {
            if let shown {
                MotivationToast(event: shown, glow: glow)
                    .padding(.top, Space.l)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onTapGesture { dismiss() }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .motion(Motion.celebrate, value: shown)
        .task(id: progress.events.first) {
            guard shown == nil, let next = progress.events.first else { return }
            shown = next
            sounds.play(.achievement)
            glow = false
            if motionEnabled {
                try? await Task.sleep(for: .milliseconds(120))
                withAnimation(.easeOut(duration: 0.6)) { glow = true }
            }
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            dismiss()
        }
    }

    private func dismiss() {
        shown = nil
        if !progress.events.isEmpty { progress.events.removeFirst() }
    }
}

private struct MotivationToast: View {
    let event: MotivationEvent
    let glow: Bool

    @Environment(\.lang) private var lang
    @Environment(\.accent) private var accent

    var body: some View {
        HStack(spacing: Space.s) {
            icon
            VStack(alignment: .leading, spacing: 2) {
                Text(kicker)
                    .font(Typo.captionEmphasis)
                    .foregroundStyle(accent.text)
                Text(title)
                    .font(Typo.headline)
                    .foregroundStyle(Palette.text1)
            }
        }
        .padding(.leading, Space.s)
        .padding(.trailing, Space.l)
        .padding(.vertical, Space.s)
        .background(Palette.raised, in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.strokeStrong, lineWidth: Layout.strokeWidth))
        .shadow(color: accent.fill.opacity(glow ? 0.45 : 0), radius: glow ? 22 : 0)
        .shadow(color: .black.opacity(0.22), radius: 18, y: 8)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var icon: some View {
        switch event {
        case .achievement(let id):
            LBadge(symbol: Achievement.byId[id]?.symbol ?? "star.fill", size: 40)
                .scaleEffect(glow ? 1 : 0.85)
        case .levelUp:
            circleIcon("arrow.up.circle.fill")
        case .goalMet:
            circleIcon("flame.fill")
        }
    }

    private func circleIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 22, weight: .semibold))
            .foregroundStyle(accent.fill)
            .frame(width: 40, height: 40)
            .background(accent.tint, in: Circle())
            .scaleEffect(glow ? 1 : 0.85)
    }

    private var kicker: String {
        switch event {
        case .achievement: Strings.Motivation.unlocked(lang)
        case .levelUp: Strings.Motivation.levelUp(lang)
        case .goalMet: Strings.Motivation.goalMet(lang)
        }
    }

    private var title: String {
        switch event {
        case .achievement(let id): Achievement.byId[id]?.title(lang) ?? id
        case .levelUp(let level): Strings.Motivation.level(lang, NumberFormat.integer(level, lang))
        case .goalMet(let streak): Strings.Motivation.streak(lang) + ": " + Strings.Count.days(streak, lang)
        }
    }
}
