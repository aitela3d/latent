import AVFoundation
import Observation

/// Plays `SoundCue`s through one AVAudioEngine. Buffers are rendered once; the engine starts on the first
/// cue and stops after a short idle so it doesn't keep the audio hardware busy.
@MainActor @Observable
final class SoundPlayer {
    /// 0 = silent. Kept in sync with Settings → Звуки by `RootView`.
    var volume: Double = 0
    /// Which of the three sound sets voices the cues. Kept in sync by `RootView`.
    var preset: SoundPreset = .default

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let node = AVAudioPlayerNode()
    @ObservationIgnored private var buffers: [String: AVAudioPCMBuffer] = [:]
    @ObservationIgnored private var idleStop: Task<Void, Never>?
    @ObservationIgnored private var attached = false
    @ObservationIgnored private let format = AVAudioFormat(standardFormatWithSampleRate: SoundCue.sampleRate, channels: 1)

    func play(_ cue: SoundCue) {
        guard volume > 0, let format, let buffer = buffer(for: cue, format: format) else { return }
        if !attached {
            engine.attach(node)
            do { try engine.connectNode(node, to: engine.mainMixerNode, format: format) } catch { return }
            attached = true
        }
        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        node.volume = Float(volume)
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying {
            do { try node.playAudio() } catch { return }
        }
        idleStop?.cancel()
        idleStop = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, let self else { return }
            self.node.stop()
            self.engine.stop()
        }
    }

    private func buffer(for cue: SoundCue, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let key = "\(preset.rawValue).\(cue.rawValue)"
        if let cached = buffers[key] { return cached }
        let samples = preset.samples(cue)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
            let channel = buffer.floatChannelData?[0]
        else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            if let base = source.baseAddress { channel.update(from: base, count: samples.count) }
        }
        buffers[key] = buffer
        return buffer
    }
}
