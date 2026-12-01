import Testing
import Foundation
@testable import Multiview

@Suite struct HingeDialTests {
    /// A reading, then settling until the mixer is done; every stop returned on the way.
    static func move(_ dial: inout HingeDial, to angle: Double) -> [DialStop] {
        var out: [DialStop] = []
        if let s = dial.update(angle: angle) { out.append(s) }
        var guardCount = 0
        while !dial.isSettled, guardCount < 200 {
            if let s = dial.settle() { out.append(s) }
            guardCount += 1
        }
        return out
    }

    @Test func firstReadingGivesStop() {
        var a = HingeDial(); #expect(a.update(angle: 160) == .picture); #expect(a.stop == .picture)
        var b = HingeDial(); #expect(b.update(angle: 70) == .data)
        var c = HingeDial(); #expect(c.update(angle: 115) == .both)
        let d = HingeDial(); #expect(d.stop == nil); #expect(d.isSettled)
    }

    @Test func exactlyOneThirdAndTwoThirdsAreTheEnds() {
        // 100 degrees is exactly 1/3 of the way (the share is a Float, 0.33333334): Data.
        var a = HingeDial(); #expect(a.update(angle: 100) == .data)
        // 130 degrees is exactly 2/3: Picture.
        var b = HingeDial(); #expect(b.update(angle: 130) == .picture)
        #expect(HingeDial.stop(share: Double(Float(1.0 / 3.0)), current: nil) == .data)
        #expect(HingeDial.stop(share: Double(Float(2.0 / 3.0)), current: nil) == .picture)
    }

    @Test func slowSweepStepsThrough() {
        var dial = HingeDial()
        var stops: [DialStop] = []
        stops += Self.move(&dial, to: 160)
        for a in stride(from: 159.0, through: 70.0, by: -1.0) { stops += Self.move(&dial, to: a) }
        #expect(stops == [.picture, .both, .data])
        var back: [DialStop] = []
        for a in stride(from: 71.0, through: 160.0, by: 1.0) { back += Self.move(&dial, to: a) }
        #expect(back == [.both, .picture])
        #expect(dial.stop == .picture)
    }

    @Test func jitterAtBoundaryHolds() {
        var dial = HingeDial()
        #expect(Self.move(&dial, to: 127) == [.both])
        for _ in 0..<20 {
            #expect(Self.move(&dial, to: 133).isEmpty)
            #expect(Self.move(&dial, to: 127).isEmpty)
        }
        #expect(dial.stop == .both)
    }

    @Test func hysteresisNeedsPointZeroFive() {
        #expect(HingeDial.stop(share: 0.64, current: .picture) == .picture)
        #expect(HingeDial.stop(share: 0.61, current: .picture) == .both)
        #expect(HingeDial.stop(share: 0.70, current: .both) == .both)
        #expect(HingeDial.stop(share: 0.72, current: .both) == .picture)
        // The mirror pair at 1/3.
        #expect(HingeDial.stop(share: 0.36, current: .data) == .data)
        #expect(HingeDial.stop(share: 0.39, current: .data) == .both)
        #expect(HingeDial.stop(share: 0.30, current: .both) == .both)
        #expect(HingeDial.stop(share: 0.28, current: .both) == .data)
        // Straight across.
        #expect(HingeDial.stop(share: 0.10, current: .picture) == .data)
        #expect(HingeDial.stop(share: 0.90, current: .data) == .picture)
        // No current: the plain thresholds.
        #expect(HingeDial.stop(share: 0.5, current: nil) == .both)
        #expect(HingeDial.stop(share: 0.7, current: nil) == .picture)
        #expect(HingeDial.stop(share: 0.3, current: nil) == .data)
    }

    @Test func layoutsPerPosture() {
        func id(_ s: DialStop, _ p: Posture, _ n: Int) -> String? {
            HingeDialLayouts.optionID(stop: s, posture: p, feedCount: n, hasTiming: true)
        }
        #expect(id(.picture, .book, 1) == "book.across")
        #expect(id(.picture, .book, 2) == "book.perScreen")
        #expect(id(.picture, .book, 4) == "book.perScreen")
        #expect(id(.both, .book, 1) == "book.dataScreen")
        #expect(id(.data, .book, 3) == "book.logbook")
        #expect(id(.picture, .laptop, 1) == "laptop.mainUp")
        #expect(id(.picture, .laptop, 2) == "laptop.oneUpOneDown")
        #expect(id(.picture, .laptop, 3) == "laptop.twoStacked")
        #expect(id(.picture, .laptop, 4) == "laptop.pyramid")
        #expect(id(.both, .laptop, 2) == "laptop.scrubDeck")
        #expect(id(.data, .laptop, 2) == "laptop.raceEngineer")
        for stop in DialStop.allCases {
            for posture in [Posture.flat, .closed, .unknown] {
                #expect(id(stop, posture, 2) == nil)
            }
        }
    }

    /// Every id the dial can set is one the layout engine knows, in the union of the options with
    /// and without timing (laptop with one feed: Picture is `laptop.mainUp`, only in the plain list).
    @Test func idsAreRealOptions() {
        for posture in [Posture.book, .laptop] {
            let screen = posture == .laptop ? CGSize(width: 669, height: 951) : CGSize(width: 951, height: 669)
            let fold = posture == .laptop
                ? CGRect(x: 0, y: 456, width: 669, height: 40) : CGRect(x: 456, y: 0, width: 40, height: 669)
            for n in 1...4 {
                let union = Set(LayoutEngine.usableOptionIDs(screen: screen, foldFrame: fold, posture: posture,
                                                             feedCount: n, hasTiming: true))
                    .union(LayoutEngine.usableOptionIDs(screen: screen, foldFrame: fold, posture: posture,
                                                        feedCount: n, hasTiming: false))
                for stop in DialStop.allCases {
                    let id = HingeDialLayouts.optionID(stop: stop, posture: posture, feedCount: n, hasTiming: true)
                    #expect(id != nil)
                    #expect(id.map { union.contains($0) } == true, "\(posture) n=\(n) \(stop) \(id ?? "nil")")
                }
            }
        }
    }

    @Test func noTimingNoLayout() {
        for stop in DialStop.allCases {
            for posture in Posture.allCases {
                #expect(HingeDialLayouts.optionID(stop: stop, posture: posture, feedCount: 2, hasTiming: false) == nil)
            }
        }
    }

    @Test func dialIdleAboveFourFeeds() {
        for stop in DialStop.allCases {
            for posture in [Posture.book, .laptop] {
                #expect(HingeDialLayouts.optionID(stop: stop, posture: posture, feedCount: 5, hasTiming: true) == nil)
            }
        }
    }

    @Test func dialTexts() {
        #expect(HingeDialText.name(.picture) == "Picture")
        #expect(HingeDialText.name(.both) == "Picture and data")
        #expect(HingeDialText.name(.data) == "Data")
        #expect(HingeDialText.paused == "Dial paused")
        #expect(HingeDialText.mixerOn == "Turn off the hinge mixer to use the hinge dial")
        #expect(HingeDial.chipSeconds == 2.0)
        #expect(HingeDial.hysteresis == 0.05)
    }
}
