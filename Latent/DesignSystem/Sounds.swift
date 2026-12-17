import Foundation

/// UI sound events (SPEC §8). Each `SoundPreset` voices every cue its own way; `SoundPlayer` plays them.
enum SoundCue: String, CaseIterable, Sendable {
    case flip, correct, wrong, sessionDone, achievement

    /// Default master volume (~35 %).
    static let defaultVolume = 0.35
    static let sampleRate = 44_100.0
}

/// Three sets of soft, low, rounded sounds for everyday use: no bright metallic partials, slow
/// attacks, short exponential tails. Rendered from code, so there are no audio files.
enum SoundPreset: String, CaseIterable, Identifiable, Sendable {
    /// Preset 1: felt and soft wood — muted taps and warm mallet notes.
    case wood
    /// Preset 2: water drops — tiny rounded bubbles that rise in pitch.
    case drops
    /// Preset 3: air — breathy puffs and slow, quiet pads.
    case air

    var id: String { rawValue }
    static let `default` = SoundPreset.wood

    var number: Int {
        switch self {
        case .wood: 1
        case .drops: 2
        case .air: 3
        }
    }
}

/// One layer of a cue: a tone (with optional overtones and pitch glide) or filtered noise,
/// shaped by a smooth attack and an exponential decay.
struct SoundVoice: Sendable {
    enum Source: Sendable {
        /// Fundamental in Hz and overtones as (frequency ratio, relative gain).
        case tone(Double, overtones: [Overtone] = [])
        /// White noise through a low-pass and a high-pass (Hz): breath, felt, water.
        case noise(lowpass: Double, highpass: Double)
    }

    struct Overtone: Sendable {
        let ratio: Double
        let gain: Double
    }

    var source: Source
    /// Seconds from the start of the cue.
    var start: Double = 0
    /// Rise time in seconds (raised cosine: no click).
    var attack: Double
    /// Exponential decay time constant in seconds.
    var decay: Double
    /// Rendered length in seconds; the last bit always fades to zero.
    var length: Double
    var gain: Double
    /// Pitch at the end of the voice relative to the start (1 = steady). Tones only.
    var glide: Double = 1
}

extension SoundPreset {
    /// The layers of a cue in this preset.
    func voices(_ cue: SoundCue) -> [SoundVoice] {
        switch self {
        case .wood: Self.wood(cue)
        case .drops: Self.drops(cue)
        case .air: Self.air(cue)
        }
    }

    /// Peak level of a cue after normalising, so the three presets sound equally loud.
    static func peak(_ cue: SoundCue) -> Double {
        switch cue {
        case .flip: 0.32
        case .correct, .wrong: 0.5
        case .sessionDone, .achievement: 0.55
        }
    }

    // MARK: Preset 1 — felt and wood

    private static let mallet = [SoundVoice.Overtone(ratio: 3.0, gain: 0.05)]

    private static func woodNote(_ frequency: Double, at start: Double, decay: Double = 0.18, gain: Double = 0.45)
        -> SoundVoice
    {
        SoundVoice(
            source: .tone(frequency, overtones: mallet), start: start, attack: 0.004, decay: decay,
            length: decay * 3.2, gain: gain)
    }

    private static func wood(_ cue: SoundCue) -> [SoundVoice] {
        switch cue {
        case .flip:
            [
                SoundVoice(source: .noise(lowpass: 1_100, highpass: 180), attack: 0.003, decay: 0.022, length: 0.1, gain: 0.5),
                SoundVoice(source: .tone(240), attack: 0.003, decay: 0.03, length: 0.1, gain: 0.2),
            ]
        case .correct:
            [woodNote(523.25, at: 0), woodNote(783.99, at: 0.085, gain: 0.38)]  // C5, G5
        case .wrong:
            [
                SoundVoice(
                    source: .tone(196, overtones: [.init(ratio: 2, gain: 0.08)]), attack: 0.006, decay: 0.15,
                    length: 0.45, gain: 0.5, glide: 0.92),
                SoundVoice(source: .noise(lowpass: 450, highpass: 60), attack: 0.004, decay: 0.04, length: 0.15, gain: 0.25),
            ]
        case .sessionDone:
            [
                woodNote(523.25, at: 0), woodNote(659.25, at: 0.11, gain: 0.4),
                woodNote(783.99, at: 0.22, decay: 0.3, gain: 0.4),
            ]
        case .achievement:
            [261.63, 329.63, 392.0, 523.25].map {  // C4 E4 G4 C5: a warm bloom
                SoundVoice(source: .tone($0), attack: 0.05, decay: 0.35, length: 1.1, gain: 0.2)
            } + [woodNote(659.25, at: 0.14, decay: 0.25, gain: 0.25)]
        }
    }

    // MARK: Preset 2 — water drops

    private static func drop(_ frequency: Double, at start: Double, decay: Double = 0.045, gain: Double = 0.45)
        -> SoundVoice
    {
        SoundVoice(
            source: .tone(frequency), start: start, attack: 0.002, decay: decay, length: decay * 3.5, gain: gain,
            glide: 1.55)
    }

    private static func drops(_ cue: SoundCue) -> [SoundVoice] {
        switch cue {
        case .flip:
            [drop(480, at: 0, decay: 0.028, gain: 0.5)]
        case .correct:
            [drop(560, at: 0), drop(760, at: 0.08, gain: 0.4)]
        case .wrong:
            [
                SoundVoice(source: .tone(330), attack: 0.003, decay: 0.07, length: 0.26, gain: 0.5, glide: 0.68)
            ]
        case .sessionDone:
            [drop(520, at: 0), drop(650, at: 0.09, gain: 0.42), drop(820, at: 0.18, decay: 0.07, gain: 0.4)]
                + [SoundVoice(source: .noise(lowpass: 1_400, highpass: 300), attack: 0.03, decay: 0.12, length: 0.4, gain: 0.05)]
        case .achievement:
            zip([520.0, 620, 740, 880, 1_040], 0...).map { frequency, step in
                drop(frequency, at: Double(step) * 0.065, decay: 0.06, gain: 0.42 - Double(step) * 0.04)
            } + [SoundVoice(source: .tone(520), attack: 0.08, decay: 0.3, length: 0.9, gain: 0.12)]
        }
    }

    // MARK: Preset 3 — air

    private static func breath(at start: Double = 0, decay: Double, gain: Double) -> SoundVoice {
        SoundVoice(
            source: .noise(lowpass: 1_500, highpass: 320), start: start, attack: 0.015, decay: decay,
            length: decay * 3.5, gain: gain)
    }

    private static func pad(_ frequency: Double, at start: Double = 0, attack: Double, decay: Double, gain: Double)
        -> SoundVoice
    {
        SoundVoice(
            source: .tone(frequency, overtones: [.init(ratio: 2, gain: 0.04)]), start: start, attack: attack,
            decay: decay, length: min(attack + decay * 3, 1.1), gain: gain)
    }

    private static func air(_ cue: SoundCue) -> [SoundVoice] {
        switch cue {
        case .flip:
            [breath(decay: 0.035, gain: 0.55)]
        case .correct:
            [pad(440, attack: 0.025, decay: 0.16, gain: 0.3), pad(659.25, at: 0.05, attack: 0.025, decay: 0.16, gain: 0.25)]
                + [breath(decay: 0.04, gain: 0.12)]
        case .wrong:
            [
                SoundVoice(source: .tone(174.61), attack: 0.02, decay: 0.14, length: 0.42, gain: 0.45, glide: 0.95),
                breath(decay: 0.04, gain: 0.08),
            ]
        case .sessionDone:
            [220.0, 277.18, 329.63, 440].map { pad($0, attack: 0.1, decay: 0.28, gain: 0.17) }  // A major, slow swell
                + [breath(decay: 0.08, gain: 0.08)]
        case .achievement:
            zip([523.25, 659.25, 783.99], 0...).map { frequency, step in
                pad(frequency, at: Double(step) * 0.1, attack: 0.05, decay: 0.25, gain: 0.2)
            } + [breath(at: 0.05, decay: 0.12, gain: 0.06)]
        }
    }
}

extension SoundPreset {
    /// Mono samples of a cue at its normalised peak (the player applies the master volume).
    nonisolated func samples(_ cue: SoundCue) -> [Float] {
        let rate = SoundCue.sampleRate
        let voices = voices(cue)
        let length = voices.map { $0.start + $0.length }.max() ?? 0
        var output = [Double](repeating: 0, count: Int(length * rate) + 1)
        var noise = NoiseSource(seed: UInt64(cue.rawValue.count * 7_919 + number))
        for voice in voices {
            let first = Int(voice.start * rate)
            let count = Int(voice.length * rate)
            let rendered = Self.render(voice, count: count, noise: &noise)
            for index in 0..<count where first + index < output.count {
                output[first + index] += rendered[index]
            }
        }
        let peak = output.map(abs).max() ?? 0
        let scale = peak > 0 ? Self.peak(cue) / peak : 0
        return output.map { Float($0 * scale) }
    }

    private static func render(_ voice: SoundVoice, count: Int, noise: inout NoiseSource) -> [Double] {
        let rate = SoundCue.sampleRate
        let fadeOut = min(0.02, voice.length / 4)
        var out = [Double](repeating: 0, count: count)
        var phase = 0.0
        var low1 = 0.0, low2 = 0.0, highState = 0.0, previous = 0.0
        for index in 0..<count {
            let t = Double(index) / rate
            var sample: Double
            switch voice.source {
            case .tone(let frequency, let overtones):
                let progress = voice.length > 0 ? t / voice.length : 0
                phase += frequency * pow(voice.glide, progress) / rate
                sample = sin(2 * .pi * phase)
                for overtone in overtones { sample += overtone.gain * sin(2 * .pi * phase * overtone.ratio) }
            case .noise(let lowpass, let highpass):
                // Two one-pole low-passes for a soft top, then a one-pole high-pass for the low end.
                let a = exp(-2 * .pi * lowpass / rate)
                low1 = (1 - a) * noise.next() + a * low1
                low2 = (1 - a) * low1 + a * low2
                let b = exp(-2 * .pi * highpass / rate)
                highState = b * (highState + low2 - previous)
                previous = low2
                sample = highState * 3
            }
            let attack = t < voice.attack ? 0.5 - 0.5 * cos(.pi * t / max(voice.attack, 1e-4)) : 1
            let decay = exp(-max(t - voice.attack, 0) / max(voice.decay, 1e-4))
            let tail = t > voice.length - fadeOut ? max((voice.length - t) / fadeOut, 0) : 1
            out[index] = sample * attack * decay * tail * voice.gain
        }
        return out
    }
}

/// Deterministic white noise, so every render of a cue is identical.
private struct NoiseSource {
    private var state: UInt64

    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }

    mutating func next() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(state >> 11) / Double(1 << 53) * 2 - 1
    }
}
