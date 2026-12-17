import Observation
import SwiftUI

/// Short confirmations at the bottom of the window («Добавлено в изучение»).
@MainActor @Observable
final class Toaster {
    private(set) var message: String?
    @ObservationIgnored private var hideTask: Task<Void, Never>?

    func show(_ text: String) {
        message = text
        hideTask?.cancel()
        hideTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            self?.message = nil
        }
    }
}

struct LToastOverlay: View {
    @Environment(Toaster.self) private var toaster
    @Environment(\.accent) private var accent

    var body: some View {
        VStack {
            Spacer()
            if let message = toaster.message {
                Label(message, systemImage: "checkmark.circle.fill")
                    .font(Typo.bodyEmphasis)
                    .foregroundStyle(Palette.text1)
                    .labelStyle(ToastLabelStyle(tint: accent.fill))
                    .padding(.horizontal, Space.m)
                    .padding(.vertical, Space.s)
                    .background(Palette.raised, in: Capsule())
                    .overlay(Capsule().strokeBorder(Palette.strokeStrong, lineWidth: Layout.strokeWidth))
                    .shadow(color: .black.opacity(0.2), radius: 16, y: 6)
                    .padding(.bottom, Space.l)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .accessibilityAddTraits(.isStaticText)
            }
        }
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
        .motion(Motion.spring, value: toaster.message)
    }
}

private struct ToastLabelStyle: LabelStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.xs) {
            configuration.icon.foregroundStyle(tint)
            configuration.title
        }
    }
}
