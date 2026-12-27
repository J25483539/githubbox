import AVFoundation

/// Plays SoundSynth buffers through a small pool of AVAudioPlayerNodes so rapid cues can overlap.
final class SoundEngine {
    static let shared = SoundEngine()

    var isMuted = false {
        didSet {
            Haptics.isEnabled = !isMuted
            if isMuted {
                stopAll()
            }
        }
    }

    private let engine = AVAudioEngine()
    private let playerCount = 4
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [SoundCue: AVAudioPCMBuffer] = [:]
    private var nextPlayer = 0
    private var isConfigured = false

    private init() {}

    func play(_ cue: SoundCue, combo: Int = 0) {
        guard !isMuted else { return }
        configureIfNeeded()
        guard isConfigured, let buffer = buffers[cue] else { return }
        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                return
            }
        }
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % playerCount
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }

    private func configureIfNeeded() {
        guard !isConfigured else { return }
        guard let format = AVAudioFormat(standardFormatWithSampleRate: SoundSynth.sampleRate, channels: 1) else { return }
        // .ambient respects the hardware silent switch and mixes with the user's own audio
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for _ in 0..<playerCount {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            players.append(player)
        }
        engine.prepare()
        for cue in SoundCue.allCases {
            let samples = SoundSynth.samples(for: cue)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
                  let channel = buffer.floatChannelData?[0] else { continue }
            buffer.frameLength = AVAudioFrameCount(samples.count)
            samples.withUnsafeBufferPointer { source in
                if let base = source.baseAddress {
                    channel.update(from: base, count: samples.count)
                }
            }
            buffers[cue] = buffer
        }
        isConfigured = true
    }

    private func stopAll() {
        for player in players {
            player.stop()
        }
    }
}
