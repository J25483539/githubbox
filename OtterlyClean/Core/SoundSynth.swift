import Foundation

enum SoundCue: String, CaseIterable {
    case tap
    case correct
    case wrongBin
    case binFull
    case zoneCleared
    case shipArrived
    case ecoHarm
    case netSkill
    case win
    case lose
}

/// Pure PCM synthesis: every cue is a short mono Float32 buffer at 44.1 kHz, deterministic and unit-testable.
enum SoundSynth {
    static let sampleRate: Double = 44_100

    private enum Wave {
        case sine, triangle, softSquare
    }

    static func samples(for cue: SoundCue, combo: Int = 0) -> [Float] {
        switch cue {
        case .tap:
            return notes([(880, 0.05)], wave: .sine, gain: 0.4)
        case .correct:
            let step = min(max(combo, 1), 9)
            let base = 520.0 + Double(step - 1) * 32.0
            return notes([(base, 0.065), (base * 1.5, 0.09)], wave: .triangle, gain: 0.55)
        case .wrongBin:
            return notes([(196, 0.09), (147, 0.14)], wave: .softSquare, gain: 0.32)
        case .binFull:
            return notes([(233, 0.08), (175, 0.12)], wave: .triangle, gain: 0.5)
        case .zoneCleared:
            return notes([(523.25, 0.07), (659.25, 0.07), (783.99, 0.07), (1046.5, 0.16)], wave: .triangle, gain: 0.55)
        case .shipArrived:
            return notes([(392, 0.14), (523.25, 0.2)], wave: .softSquare, gain: 0.3)
        case .ecoHarm:
            return notes([(440, 0.1), (311.13, 0.16)], wave: .softSquare, gain: 0.3)
        case .netSkill:
            return whoosh(duration: 0.28, gain: 0.5)
        case .win:
            return notes(
                [(523.25, 0.09), (659.25, 0.09), (783.99, 0.09), (1046.5, 0.09), (1318.51, 0.24)],
                wave: .triangle,
                gain: 0.55
            )
        case .lose:
            return notes([(392, 0.16), (329.63, 0.16), (261.63, 0.3)], wave: .triangle, gain: 0.5)
        }
    }

    private static func notes(_ sequence: [(frequency: Double, duration: Double)], wave: Wave, gain: Double) -> [Float] {
        var output: [Float] = []
        for note in sequence {
            output.append(contentsOf: tone(frequency: note.frequency, duration: note.duration, wave: wave, gain: gain))
        }
        return output
    }

    private static func tone(frequency: Double, duration: Double, wave: Wave, gain: Double) -> [Float] {
        let count = max(1, Int(duration * sampleRate))
        let attack = max(1, Int(0.005 * sampleRate))
        let release = max(1, Int(0.04 * sampleRate))
        var output = [Float](repeating: 0, count: count)
        for index in 0..<count {
            let t = Double(index) / sampleRate
            var envelope = 1.0
            if index < attack {
                envelope *= Double(index) / Double(attack)
            }
            let remaining = count - index
            if remaining < release {
                envelope *= Double(remaining) / Double(release)
            }
            let value = oscillator(wave, cycles: frequency * t) * envelope * gain
            output[index] = Float(max(-1.0, min(1.0, value)))
        }
        return output
    }

    private static func oscillator(_ wave: Wave, cycles: Double) -> Double {
        let phase = cycles - cycles.rounded(.down)
        switch wave {
        case .sine:
            return sin(2 * Double.pi * phase)
        case .triangle:
            return 4 * abs(phase - 0.5) - 1
        case .softSquare:
            return tanh(3 * sin(2 * Double.pi * phase)) / tanh(3.0)
        }
    }

    private static func whoosh(duration: Double, gain: Double) -> [Float] {
        let count = max(1, Int(duration * sampleRate))
        var output = [Float](repeating: 0, count: count)
        var smooth = 0.0
        var seed: UInt64 = 0x9E37_79B9_7F4A_7C15
        for index in 0..<count {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let unit = Double(seed >> 11) / Double(UInt64(1) << 53)
            let white = unit * 2 - 1
            let progress = Double(index) / Double(count)
            smooth += (0.04 + 0.28 * progress) * (white - smooth)
            let envelope = sin(Double.pi * progress)
            output[index] = Float(max(-1.0, min(1.0, smooth * envelope * gain * 2.4)))
        }
        return output
    }
}
