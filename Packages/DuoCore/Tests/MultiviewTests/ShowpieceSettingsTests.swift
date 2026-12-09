import Foundation
import Library
import LiveTiming
import Testing

@testable import Multiview

@Suite struct ShowpieceSettingsTests {
    static func make() -> (ShowpieceSettings, MemoryStore) {
        let mem = MemoryStore()
        return (ShowpieceSettings(store: mem), mem)
    }

    @Test func defaults() {
        let (s, _) = Self.make()
        #expect(s.mirrorGapOnHinge)
        #expect(s.mirrorMode == .racing)
        #expect(s.mirrorPair == nil)
        #expect(s.mirrorLaps == nil)
        #expect(!s.mirrorHintShown)
        #expect(s.classicPick(circuitId: "monza") == nil)
        #expect(s.lightsOutMark(contentId: 1) == nil)
        #expect(s.predictions)
    }

    @Test func roundTrip() {
        let (s, mem) = Self.make()
        s.mirrorGapOnHinge = false
        s.mirrorMode = .lapAgainstLap
        s.mirrorPair = ["1", "16"]
        s.mirrorLaps = [LapPick(car: "1", lap: 5), LapPick(car: "16", lap: 9)]
        s.mirrorHintShown = true
        s.setClassicPick("race-2004-monza", circuitId: "monza")
        s.setLightsOutMark(812.5, contentId: 1000010431)
        s.predictions = false

        let t = ShowpieceSettings(store: mem)
        #expect(!t.mirrorGapOnHinge)
        #expect(t.mirrorMode == .lapAgainstLap)
        #expect(t.mirrorPair == ["1", "16"])
        #expect(t.mirrorLaps == [LapPick(car: "1", lap: 5), LapPick(car: "16", lap: 9)])
        #expect(t.mirrorHintShown)
        #expect(t.classicPick(circuitId: "monza") == "race-2004-monza")
        #expect(t.classicPick(circuitId: "spa") == nil)
        #expect(t.lightsOutMark(contentId: 1000010431) == 812.5)
        #expect(!t.predictions)

        t.setClassicPick(nil, circuitId: "monza")
        #expect(t.classicPick(circuitId: "monza") == nil)
        t.mirrorPair = nil
        t.mirrorLaps = nil
        #expect(t.mirrorPair == nil)
        #expect(t.mirrorLaps == nil)
    }

    @Test func keysStartWithPrefix() {
        let (s, mem) = Self.make()
        s.mirrorGapOnHinge = false
        s.mirrorPair = ["1", "16"]
        s.setClassicPick("r", circuitId: "monza")
        s.setLightsOutMark(1, contentId: 7)
        s.predictions = false
        // `MemoryStore` has no key list: check the ones written by name.
        for key in [
            ShowpieceSettings.mirrorGapOnHingeKey, ShowpieceSettings.mirrorPairKey,
            ShowpieceSettings.classicPickKey("monza"), ShowpieceSettings.lightsOutKey(7),
            ShowpieceSettings.predictionsKey,
        ] {
            #expect(key.hasPrefix("showpieces."))
            #expect(mem.data(forKey: key) != nil)
        }
    }

    @Test func pairNeedsTwo() {
        let (s, _) = Self.make()
        s.mirrorPair = ["1", "16"]
        s.mirrorPair = ["1"]
        #expect(s.mirrorPair == nil)
        s.mirrorPair = ["1", "16"]
        s.mirrorPair = ["1", "16", "44"]
        #expect(s.mirrorPair == nil)
        s.mirrorPair = ["1", "1"]
        #expect(s.mirrorPair == nil)
        s.mirrorLaps = [LapPick(car: "1", lap: 5), LapPick(car: "16", lap: 9)]
        s.mirrorLaps = [LapPick(car: "1", lap: 5)]
        #expect(s.mirrorLaps == nil)
        s.mirrorLaps = [LapPick(car: "1", lap: 1), LapPick(car: "1", lap: 2), LapPick(car: "1", lap: 3)]
        #expect(s.mirrorLaps == nil)
    }

    @Test func corruptFallsBack() {
        let (s, mem) = Self.make()
        let junk = Data("not json".utf8)
        for key in [
            ShowpieceSettings.mirrorGapOnHingeKey, ShowpieceSettings.mirrorModeKey,
            ShowpieceSettings.mirrorPairKey, ShowpieceSettings.mirrorLapsKey,
            ShowpieceSettings.mirrorHintShownKey, ShowpieceSettings.predictionsKey,
            ShowpieceSettings.classicPickKey("monza"), ShowpieceSettings.lightsOutKey(5),
        ] { mem.set(junk, forKey: key) }
        #expect(s.mirrorGapOnHinge)
        #expect(s.mirrorMode == .racing)
        #expect(s.mirrorPair == nil)
        #expect(s.mirrorLaps == nil)
        #expect(!s.mirrorHintShown)
        #expect(s.predictions)
        #expect(s.classicPick(circuitId: "monza") == nil)
        #expect(s.lightsOutMark(contentId: 5) == nil)

        // Valid JSON of a value that is not allowed.
        mem.set(Data(#"["1"]"#.utf8), forKey: ShowpieceSettings.mirrorPairKey)
        mem.set(Data(#"[{"car":"1","lap":2}]"#.utf8), forKey: ShowpieceSettings.mirrorLapsKey)
        mem.set(Data("-3".utf8), forKey: ShowpieceSettings.lightsOutKey(5))
        mem.set(Data(#""x""#.utf8), forKey: ShowpieceSettings.mirrorModeKey)
        #expect(s.mirrorPair == nil)
        #expect(s.mirrorLaps == nil)
        #expect(s.lightsOutMark(contentId: 5) == nil)
        #expect(s.mirrorMode == .racing)
    }

    @Test func marksPerVideo() {
        let (s, _) = Self.make()
        s.setLightsOutMark(100, contentId: 1)
        s.setLightsOutMark(0, contentId: 2)
        #expect(s.lightsOutMark(contentId: 1) == 100)
        #expect(s.lightsOutMark(contentId: 2) == 0)
        #expect(s.lightsOutMark(contentId: 3) == nil)
        s.setLightsOutMark(-1, contentId: 1)
        #expect(s.lightsOutMark(contentId: 1) == nil)
        #expect(s.lightsOutMark(contentId: 2) == 0)
        s.setLightsOutMark(.nan, contentId: 2)
        #expect(s.lightsOutMark(contentId: 2) == nil)
        s.setLightsOutMark(55, contentId: 2)
        s.setLightsOutMark(nil, contentId: 2)
        #expect(s.lightsOutMark(contentId: 2) == nil)
    }

    @Test func forgetMarksClearsAll() {
        let (s, mem) = Self.make()
        s.setLightsOutMark(100, contentId: 1)
        s.setLightsOutMark(200, contentId: 2)
        s.setClassicPick("r", circuitId: "monza")
        s.forgetLightsOutMarks()
        #expect(s.lightsOutMark(contentId: 1) == nil)
        #expect(s.lightsOutMark(contentId: 2) == nil)
        #expect(mem.data(forKey: ShowpieceSettings.marksIndexKey) == nil)
        // Marks made by another instance are forgotten too; other choices stay.
        let t = ShowpieceSettings(store: mem)
        t.setLightsOutMark(5, contentId: 9)
        s.forgetLightsOutMarks()
        #expect(t.lightsOutMark(contentId: 9) == nil)
        #expect(s.classicPick(circuitId: "monza") == "r")
    }
}
