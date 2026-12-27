import XCTest
@testable import OtterlyClean

final class SoundSynthTests: XCTestCase {
    private let rate = SoundSynth.sampleRate

    private func zeroCrossings(_ samples: [Float]) -> Int {
        var count = 0
        var previous: Float = 0
        for sample in samples where sample != previous {
            if (sample > 0) != (previous > 0) {
                count += 1
            }
            previous = sample
        }
        return count
    }

    func testEveryCueIsAudibleCleanAndShort() {
        for cue in SoundCue.allCases {
            let samples = SoundSynth.samples(for: cue)
            XCTAssertGreaterThan(samples.count, Int(rate * 0.03), "\(cue) is too short")
            XCTAssertLessThan(samples.count, Int(rate * 2.0), "\(cue) is too long")
            XCTAssertTrue(samples.allSatisfy { $0.isFinite }, "\(cue) contains non-finite samples")
            let peak = samples.map { abs($0) }.max() ?? 0
            XCTAssertLessThanOrEqual(peak, 1.0, "\(cue) clips")
            XCTAssertGreaterThan(peak, 0.05, "\(cue) is nearly silent")
            XCTAssertEqual(abs(samples.first ?? 1), 0, accuracy: 1e-4, "\(cue) starts with a click")
            XCTAssertEqual(abs(samples.last ?? 1), 0, accuracy: 1e-3, "\(cue) ends with a click")
        }
    }

    func testCorrectCuePitchRisesWithCombo() {
        let low = Array(SoundSynth.samples(for: .correct, combo: 1).prefix(Int(rate * 0.05)))
        let high = Array(SoundSynth.samples(for: .correct, combo: 9).prefix(Int(rate * 0.05)))
        XCTAssertGreaterThan(zeroCrossings(high), zeroCrossings(low))
    }

    func testCorrectCueComboIsClamped() {
        XCTAssertEqual(SoundSynth.samples(for: .correct, combo: 0), SoundSynth.samples(for: .correct, combo: 1))
        XCTAssertEqual(SoundSynth.samples(for: .correct, combo: 99), SoundSynth.samples(for: .correct, combo: 9))
    }

    func testSynthesisIsDeterministic() {
        for cue in SoundCue.allCases {
            XCTAssertEqual(SoundSynth.samples(for: cue), SoundSynth.samples(for: cue), "\(cue) is not deterministic")
        }
    }

    func testMuteDisablesHaptics() {
        let engine = SoundEngine.shared
        let original = engine.isMuted
        defer { engine.isMuted = original }
        engine.isMuted = true
        XCTAssertFalse(Haptics.isEnabled)
        engine.isMuted = false
        XCTAssertTrue(Haptics.isEnabled)
    }
}
