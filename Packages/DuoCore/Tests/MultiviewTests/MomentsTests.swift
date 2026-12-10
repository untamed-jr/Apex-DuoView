import F1TV
import Foundation
import Library
import LiveTiming
import Testing

@testable import Multiview

@Suite struct MomentsTests {
    static let start: UTCms = 1_000_000

    /// A race whose LapCount reads lap 1 at the start, lap 2 a minute on and lap 3 two minutes on.
    static func race(type: String = "Race") -> LoadedSession {
        let laps = [(0, 1), (60_000, 2), (120_000, 3)].map { offset, lap in
            StreamLine(
                offsetMs: Int64(offset),
                json: .object(["CurrentLap": .number(Double(lap)), "TotalLaps": .number(57)]))
        }
        let info = TimingSessionInfo(
            key: 1, name: type, type: type, path: "x/", start: start, gmtOffsetSeconds: 0, circuitKey: nil,
            meetingName: "Test", year: 2026)
        return LoadedSession(
            info: info, drivers: [:], streamStart: start, positions: PositionSeries(cars: [:]),
            timing: TimingTimeline.build(lines: [], streamStart: start),
            stints: StintTimeline.build(lines: [], streamStart: start),
            header: HeaderTimeline.build(lapCount: laps, clock: [], weather: [], streamStart: start),
            flags: TrackFlags.build(trackStatus: [], raceControl: [], streamStart: start, gmtOffsetSeconds: 0),
            missing: [])
    }

    @Test func aMomentReadsTheLapAndTimeAtThePictureOnly() {
        let m = MomentRules.moment(id: "a", contentId: 7, t: Self.start + 90_000, seconds: 400, session: Self.race())
        #expect(m.lap == 2)
        #expect(m.intoMs == 90_000)
        #expect(MomentText.label(m) == "Lap 2 · 1:30")
    }

    @Test func outsideARaceThereIsNoLap() {
        let m = MomentRules.moment(
            id: "a", contentId: 7, t: Self.start + 3_723_000, seconds: 0, session: Self.race(type: "Qualifying"))
        #expect(m.lap == nil)
        #expect(MomentText.label(m) == "1:02:03 in")
    }

    @Test func beforeTheStartSaysSo() {
        let m = MomentRules.moment(id: "a", contentId: 7, t: Self.start - 5_000, seconds: 0, session: Self.race())
        #expect(MomentText.label(m) == "Before the start")
    }

    @Test func withoutTimingTheFeedsPositionPlacesIt() {
        let m = MomentRules.moment(id: "a", contentId: 7, t: nil, seconds: 754.9, session: nil)
        #expect(m.lap == nil && m.intoMs == nil)
        #expect(MomentText.label(m) == "12:34 into the video")
        #expect(MomentRules.canMark(hasPictureTime: false, isLive: false))
        #expect(!MomentRules.canMark(hasPictureTime: false, isLive: true))
        #expect(MomentRules.canMark(hasPictureTime: true, isLive: true))
    }

    @Test func notesAreOneShortLine() {
        #expect(MomentRules.cleanNote("  Great\nmove  ") == "Great move")
        #expect(MomentRules.cleanNote(String(repeating: "x", count: 60)).count == MomentRules.noteLimit)
        let m = MomentRules.moment(id: "a", contentId: 7, t: nil, seconds: 1, session: nil, note: "Pass")
        #expect(MomentText.title(m, reached: true) == "Pass")
        #expect(MomentText.spoken(m, reached: true) == "Pass, 0:01 into the video")
        #expect(MomentText.showsNote(m, reached: true))
    }

    @Test func aMomentPastThePictureShowsItsLabelOnly() {
        let m = MomentRules.moment(
            id: "a", contentId: 7, t: Self.start + 90_000, seconds: 400, session: Self.race(), note: "VER out")
        #expect(MomentText.title(m, reached: false) == "Lap 2 · 1:30")
        #expect(MomentText.spoken(m, reached: false) == "Lap 2 · 1:30")
        #expect(!MomentText.showsNote(m, reached: false))
        #expect(MomentText.title(m, reached: true) == "VER out")
    }

    @Test func reachedFollowsThePictureBothWays() {
        let m = Moment(id: "a", contentId: 7, t: Self.start + 90_000, seconds: 400, lap: 2, intoMs: 90_000)
        // Before it, at it, past it, then a backward seek un-reaches it.
        #expect(!MomentRules.reached(m, pictureT: Self.start + 10_000, position: 999))
        #expect(MomentRules.reached(m, pictureT: Self.start + 90_000, position: nil))
        #expect(MomentRules.reached(m, pictureT: Self.start + 95_000, position: nil))
        #expect(!MomentRules.reached(m, pictureT: Self.start + 30_000, position: nil))
        // No picture time (a page with nothing playing): where the viewer left off, by seconds.
        #expect(MomentRules.reached(m, pictureT: nil, position: 400))
        #expect(!MomentRules.reached(m, pictureT: nil, position: 399))
        // Nothing watched: nothing reached.
        #expect(!MomentRules.reached(m, pictureT: nil, position: nil))
    }

    @Test func aMomentWithoutTimingIsReachedByTheFeedsPosition() {
        let m = Moment(id: "a", contentId: 7, t: nil, seconds: 120, lap: nil, intoMs: nil)
        #expect(!MomentRules.reached(m, pictureT: Self.start, position: 60))
        #expect(MomentRules.reached(m, pictureT: Self.start, position: 120))
        #expect(!MomentRules.reached(m, pictureT: Self.start, position: nil))
    }

    @Test func aMomentMarkedLiveIsReachedByPictureTimeOnly() throws {
        // Its seconds are a place in the live window: no replay position or bookmark reaches it.
        let m = MomentRules.moment(
            id: "a", contentId: 7, t: Self.start + 90_000, seconds: 3_600, session: Self.race(),
            note: "VER out", isLive: true)
        #expect(m.markedLive == true)
        for position in [0, 3_600, 4_000, 1_000_000] as [Double] {
            #expect(!MomentRules.reached(m, pictureT: nil, position: position))
        }
        #expect(!MomentRules.reached(m, pictureT: Self.start + 30_000, position: 4_000))
        #expect(MomentRules.reached(m, pictureT: Self.start + 90_000, position: nil))
        // A replay's moment keeps no flag; one kept before the flag existed reads as not live.
        let replay = MomentRules.moment(id: "b", contentId: 7, t: nil, seconds: 120, session: nil)
        #expect(replay.markedLive == nil)
        let old = Data(#"[{"id":"c","contentId":7,"seconds":120,"note":""}]"#.utf8)
        let kept = try JSONDecoder().decode([Moment].self, from: old)
        #expect(kept.first?.markedLive == nil)
        #expect(MomentRules.reached(kept[0], pictureT: nil, position: 120))
    }

    @Test func whereTheViewerLeftOffIsTheReplaysBookmark() {
        func mark(live: Bool) -> WatchBookmark {
            WatchBookmark(
                contentId: 7, title: "", picturePath: nil, channelId: nil, positionMs: 1_500_000,
                durationMs: 7_200_000, live: live, savedAt: Date(timeIntervalSince1970: 0))
        }
        #expect(MomentRules.leftOff(mark(live: false)) == 1_500)
        #expect(MomentRules.leftOff(mark(live: true)) == nil)
        #expect(MomentRules.leftOff(nil) == nil)
    }

    @Test func theStoreKeepsRenamesAndDeletesPerSession() {
        let backing = MemoryStore()
        let store = MomentStore(store: backing)
        let late = Moment(id: "late", contentId: 7, t: Self.start + 9_000, seconds: 9, lap: nil, intoMs: 9_000)
        let early = Moment(id: "early", contentId: 7, t: Self.start + 1_000, seconds: 1, lap: nil, intoMs: 1_000)
        let other = Moment(id: "other", contentId: 8, t: nil, seconds: 5, lap: nil, intoMs: nil)
        #expect(store.add(late))
        #expect(store.add(early))
        #expect(store.add(other))
        // Read back by a new instance: kept between launches, in the order they happen.
        let again = MomentStore(store: backing)
        #expect(again.moments(contentId: 7).map(\.id) == ["early", "late"])
        again.rename(id: "late", contentId: 7, note: " Overtake ")
        #expect(again.moments(contentId: 7).last?.note == "Overtake")
        again.delete(id: "early", contentId: 7)
        #expect(again.moments(contentId: 7).map(\.id) == ["late"])
        again.delete(id: "late", contentId: 7)
        #expect(again.moments(contentId: 7).isEmpty)
        #expect(backing.data(forKey: "moments.7") == nil)
        #expect(again.moments(contentId: 8).count == 1)
    }

    @Test func aSessionHoldsAtMostAHundred() {
        let store = MomentStore(store: MemoryStore())
        for i in 0..<MomentRules.perSession {
            #expect(store.add(Moment(id: "\(i)", contentId: 1, t: nil, seconds: Double(i), lap: nil, intoMs: nil)))
        }
        #expect(!store.add(Moment(id: "x", contentId: 1, t: nil, seconds: 1, lap: nil, intoMs: nil)))
    }

    @Test func anUnreadableListIsEmpty() {
        let backing = MemoryStore()
        backing.set(Data("nope".utf8), forKey: "moments.3")
        #expect(MomentStore(store: backing).moments(contentId: 3).isEmpty)
    }

    @Test func clockReadsHoursOnlyWhenThereAreAny() {
        #expect(MomentText.clock(0) == "0:00")
        #expect(MomentText.clock(65_000) == "1:05")
        #expect(MomentText.clock(3_605_000) == "1:00:05")
        #expect(MomentText.clock(-4) == "0:00")
    }
}
