import SwiftUI

/// Motion tokens (SPEC §8). Use through `motion(_:)` so Reduce Motion and the in-app toggle apply.
enum Motion {
    /// Default spring for UI state changes.
    static let spring = Animation.spring(response: 0.35, dampingFraction: 0.86)
    /// Achievements only: the one place with a little overshoot.
    static let celebrate = Animation.spring(response: 0.45, dampingFraction: 0.6)
    static let flip = Animation.easeInOut(duration: 0.45)
    static let fade = Animation.easeOut(duration: 0.2)
    static let counter = Animation.easeOut(duration: 0.6)

    /// Hover: lift in points.
    static let hoverLift: CGFloat = 1.5
    /// Screen change: slide distance in points.
    static let screenSlide: CGFloat = 8
}

private struct MotionEnabledKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    /// False when the owner turned animations off in Settings or macOS Reduce Motion is on.
    var motionEnabled: Bool {
        get { self[MotionEnabledKey.self] }
        set { self[MotionEnabledKey.self] = newValue }
    }
}

extension View {
    /// Applies `animation` to changes of `value` only when motion is enabled.
    func motion<V: Equatable>(_ animation: Animation = Motion.spring, value: V) -> some View {
        modifier(MotionModifier(animation: animation, value: value))
    }

    /// Combines the in-app toggle with Reduce Motion into `\.motionEnabled`.
    func resolvesMotion(appEnabled: Bool) -> some View {
        modifier(ResolveMotion(appEnabled: appEnabled))
    }
}

/// `withAnimation` that respects the motion setting.
@MainActor
func withMotion<Result>(_ enabled: Bool, _ animation: Animation = Motion.spring, _ body: () throws -> Result) rethrows
    -> Result
{
    try withAnimation(enabled ? animation : nil, body)
}

private struct MotionModifier<V: Equatable>: ViewModifier {
    let animation: Animation
    let value: V
    @Environment(\.motionEnabled) private var enabled

    func body(content: Content) -> some View {
        content.animation(enabled ? animation : nil, value: value)
    }
}

private struct ResolveMotion: ViewModifier {
    let appEnabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.environment(\.motionEnabled, appEnabled && !reduceMotion)
    }
}
