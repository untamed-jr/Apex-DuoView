import Testing
import Foundation
@testable import Multiview

@Suite struct BoardAutoStartTests {
    /// 10 Hz samples; `tenth` is the time in tenths of a second, so no float error builds up.
    static func sample(_ tenth: Int, x: Double = 0, y: Double = -1, z: Double = 0) -> MotionSample {
        MotionSample(at: Double(tenth) / 10, x: x, y: y, z: z)
    }

    /// Feeds still samples from `from` to `through` (tenths), returning (tenth, event) for each event.
    static func feed(_ d: inout StandingDetector, from: Int, through: Int, posture: Posture = .book,
                     angle: Double? = 100, x: Double = 0, y: Double = -1, z: Double = 0) -> [(Int, StandingEvent)] {
        var events: [(Int, StandingEvent)] = []
        for t in from...through {
            if let e = d.step(posture: posture, hingeAngle: angle, sample: sample(t, x: x, y: y, z: z)) {
                events.append((t, e))
            }
        }
        return events
    }

    @Test func stillFifteenSecondsStandsUp() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 149).isEmpty)   // 14.9 s after the first
        let events = Self.feed(&d, from: 150, through: 150)      // 15.0 s
        #expect(events.count == 1)
        #expect(events.first?.0 == 150)
        #expect(events.first?.1 == .stoodUp)
    }

    @Test func shakingNeverStands() {
        var d = StandingDetector()
        var events = 0
        for t in 0...600 {
            let y = t % 2 == 0 ? -0.97 : -1.03   // range 0.06
            if d.step(posture: .book, hingeAngle: 100, sample: Self.sample(t, y: y)) != nil { events += 1 }
        }
        #expect(events == 0)
    }

    @Test func rangeOfExactlyStillRangeIsStill() {
        // -0.97 - (-1.0) is a hair over 0.03 in floating point: the slack keeps it still.
        #expect(-0.97 - (-1.0) > StandingDetector.stillRange)
        var d = StandingDetector()
        var events: [(Int, StandingEvent)] = []
        for t in 0...150 {
            let y = t % 2 == 0 ? -1.0 : -0.97
            if let e = d.step(posture: .book, hingeAngle: 100, sample: Self.sample(t, y: y)) { events.append((t, e)) }
        }
        #expect(events.count == 1)
        #expect(events.first?.0 == 150)
        #expect(events.first?.1 == .stoodUp)
        // A thousandth more is not still.
        var e = StandingDetector()
        var stood = 0
        for t in 0...600 {
            let y = t % 2 == 0 ? -1.0 : -0.969
            if e.step(posture: .book, hingeAngle: 100, sample: Self.sample(t, y: y)) != nil { stood += 1 }
        }
        #expect(stood == 0)
    }

    @Test func flatOnTableNotStanding() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 600, y: 0, z: -1).isEmpty)
    }

    @Test func laptopPostureNotStanding() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 600, posture: .laptop).isEmpty)
        #expect(Self.feed(&d, from: 601, through: 1200, posture: .flat).isEmpty)
    }

    @Test func angleOutOfRange() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 400, angle: 55).isEmpty)
        #expect(Self.feed(&d, from: 401, through: 800, angle: 155).isEmpty)
        // The edges are in range.
        var e = StandingDetector()
        #expect(Self.feed(&e, from: 0, through: 150, angle: 60).map(\.1) == [.stoodUp])
        var f = StandingDetector()
        #expect(Self.feed(&f, from: 0, through: 150, angle: 150).map(\.1) == [.stoodUp])
    }

    @Test func angleDriftOver3Degrees() {
        var d = StandingDetector()
        var events = 0
        // A slow drift of 0.1 degree a sample: any 15 s span moves 15 degrees.
        for t in 0...600 {
            let angle = 80 + Double(t) * 0.1
            if d.step(posture: .book, hingeAngle: min(angle, 150), sample: Self.sample(t)) != nil { events += 1 }
        }
        #expect(events == 0)
        // Within 3 degrees all the way is still.
        var e = StandingDetector()
        var stood = 0
        for t in 0...150 {
            let angle = 100 + (t % 2 == 0 ? 0.0 : 3.0)
            if e.step(posture: .book, hingeAngle: angle, sample: Self.sample(t)) == .stoodUp { stood += 1 }
        }
        #expect(stood == 1)
    }

    @Test func missingAngleBreaksTheWindow() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 100).isEmpty)
        #expect(Self.feed(&d, from: 101, through: 101, angle: nil).isEmpty)
        // The window restarted at 102: 15 s from there, not from 0.
        #expect(Self.feed(&d, from: 102, through: 251).isEmpty)
        #expect(Self.feed(&d, from: 252, through: 252).map(\.1) == [.stoodUp])
    }

    @Test func oncePerStanding() {
        var d = StandingDetector()
        let events = Self.feed(&d, from: 0, through: 600)
        #expect(events.map(\.1) == [.stoodUp])
    }

    @Test func pickedUpAfterStanding() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 150).map(\.1) == [.stoodUp])
        // y moves 0.20 from the reading at the stand.
        #expect(d.step(posture: .book, hingeAngle: 100, sample: Self.sample(151, y: -0.80)) == .pickedUp)
        // Back to upright (0, -1, 0): not standing yet, then 15 s still gives a second stoodUp.
        #expect(Self.feed(&d, from: 152, through: 301).isEmpty)
        #expect(Self.feed(&d, from: 302, through: 302).map(\.1) == [.stoodUp])
    }

    @Test func smallMovementAfterStandingIsNotPickedUp() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 150).map(\.1) == [.stoodUp])
        #expect(d.step(posture: .book, hingeAngle: 100, sample: Self.sample(151, y: -0.86)) == nil)
        // The hinge angle no longer matters once standing.
        #expect(d.step(posture: .book, hingeAngle: nil, sample: Self.sample(152)) == nil)
    }

    @Test func postureChangeIsPickedUp() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 150).map(\.1) == [.stoodUp])
        #expect(d.step(posture: .flat, hingeAngle: 100, sample: Self.sample(151)) == .pickedUp)
        // Started again: nothing more until another 15 s.
        #expect(d.step(posture: .flat, hingeAngle: 100, sample: Self.sample(152)) == nil)
    }

    @Test func notPickedUpBeforeStanding() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 100).isEmpty)
        #expect(d.step(posture: .book, hingeAngle: 100, sample: Self.sample(101, y: -0.5)) == nil)
        #expect(d.step(posture: .flat, hingeAngle: 100, sample: Self.sample(102)) == nil)
    }

    @Test func timeBackwardsResets() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 100, through: 240).isEmpty)   // 14.0 s of stillness
        // A sample from earlier: the window restarts there.
        #expect(Self.feed(&d, from: 50, through: 199).isEmpty)
        #expect(Self.feed(&d, from: 200, through: 200).map(\.1) == [.stoodUp])
        // Going back once standing forgets the stand: no pickedUp for what follows.
        #expect(d.step(posture: .flat, hingeAngle: 100, sample: Self.sample(10)) == nil)
    }

    @Test func resetForgetsTheStand() {
        var d = StandingDetector()
        #expect(Self.feed(&d, from: 0, through: 150).map(\.1) == [.stoodUp])
        d.reset()
        #expect(d.step(posture: .flat, hingeAngle: 100, sample: Self.sample(151)) == nil)
    }

    @Test func boardAutoTexts() {
        #expect(BoardAutoText.pretendStanding == "Pretend the phone is standing")
        #expect(StandingDetector.stillSeconds == 15.0)
        #expect(StandingDetector.pickedUpDelta == 0.15)
    }
}
