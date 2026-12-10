import Foundation
import Library
import Testing

@testable import LiveTiming

@Suite struct WatchFeedTests {
    static let s: UTCms = 1_000_000
    static let drivers: [String: DriverInfo] = [
        "12": DriverInfo(
            number: "12", tla: "ANT", firstName: "A", lastName: "Antonelli", teamName: "M", teamColour: "00D2BE"),
        "1": DriverInfo(
            number: "1", tla: "NOR", firstName: "L", lastName: "Norris", teamName: "M", teamColour: "FF8000"),
    ]

    /// A race: both cars on lap 5 of 57; a safety car from 30 s to 60 s (clear after); car 12 sets
    /// the fastest lap at 40 s and again (the same lap, flag sent again) at 45 s.
    static func race(raceControl: [StreamLine] = []) -> LoadedSession {
        var session = RaceFixture.synthetic(
            timing: [
                line(
                    #"00:00:01.000{"Lines":{"12":{"Position":"2","NumberOfLaps":4},"1":{"Position":"1","NumberOfLaps":4}}}"#
                ),
                line(#"00:00:40.000{"Lines":{"12":{"LastLapTime":{"Value":"1:31.000","OverallFastest":true}}}}"#),
                line(#"00:00:45.000{"Lines":{"12":{"LastLapTime":{"Value":"1:31.000","OverallFastest":true}}}}"#),
            ],
            trackStatus: [
                line(#"00:00:30.000{"Status":"4"}"#),
                line(#"00:01:00.000{"Status":"1"}"#),
                line(#"00:01:30.000{"Status":"2"}"#),
                line(#"00:01:40.000{"Status":"1"}"#),
            ],
            lapCount: [line(#"00:00:01.000{"CurrentLap":5,"TotalLaps":57}"#)],
            drivers: drivers, start: s)
        if !raceControl.isEmpty {
            session.flags = TrackFlags.build(
                trackStatus: [
                    line(#"00:00:30.000{"Status":"4"}"#), line(#"00:01:00.000{"Status":"1"}"#),
                    line(#"00:01:30.000{"Status":"2"}"#), line(#"00:01:40.000{"Status":"1"}"#),
                ],
                raceControl: raceControl, streamStart: s, gmtOffsetSeconds: 0)
        }
        return session
    }

    static func input(
        _ session: LoadedSession?, _ at: Int64, generation: Int = 0, playing: Bool = true, favourite: String? = "12",
        events: [CompanionEvent] = []
    ) -> WatchFeedInput {
        WatchFeedInput(
            session: session, t: s + at, generation: generation, playing: playing, favourite: favourite, events: events)
    }

    static func flags(_ messages: [WatchMessage]) -> [WatchFlag] {
        messages.compactMap {
            if case .flag(let f, _, _) = $0.body { return f }
            return nil
        }
    }

    static func statuses(_ messages: [WatchMessage]) -> [WatchStatus] {
        messages.compactMap {
            if case .status(let st) = $0.body { return st }
            return nil
        }
    }

    /// Plays from `from` to `to` in 250 ms looks, the events handed in at the look that first
    /// reaches each one's time, and gathers what goes out.
    static func play(
        _ feed: inout WatchFeed, _ session: LoadedSession, from: Int64, to: Int64, events: [CompanionEvent] = [],
        favourite: String? = "12"
    ) -> [WatchMessage] {
        var out: [WatchMessage] = []
        var t = from
        var waiting = events
        while t < to {
            t = min(t + 250, to)
            let due = waiting.filter { $0.t <= s + t }
            waiting.removeAll { $0.t <= s + t }
            out += feed.step(input(session, t, favourite: favourite, events: due))
        }
        return out
    }

    // MARK: Status and epochs

    @Test func theFirstLookSendsTheStatusInANewEpoch() {
        var feed = WatchFeed(run: "r")
        let out = feed.step(Self.input(Self.race(), 10_000))
        #expect(out.count == 1)
        #expect(out[0].epoch == WatchEpoch(run: "r", count: 1))
        #expect(
            Self.statuses(out) == [WatchStatus(event: "Test", session: "Race", lap: 5, totalLaps: 57, playing: true)])
        // The same again is nothing.
        #expect(feed.step(Self.input(Self.race(), 10_250)).isEmpty)
    }

    @Test func pausedSendsTheStatusAndNoFlags() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 29_000))
        let sc = CompanionEvent(t: Self.s + 30_000, lap: 5, kind: .safetyCar)
        let out = feed.step(Self.input(session, 30_250, playing: false, events: [sc]))
        #expect(Self.flags(out).isEmpty)
        #expect(Self.statuses(out).map(\.playing) == [false])
    }

    @Test func nothingPlayingOnceThenANewEpochForTheNextSession() {
        var feed = WatchFeed(run: "r")
        _ = feed.step(Self.input(Self.race(), 10_000))
        let none = feed.step(WatchFeedInput(session: nil, t: nil, generation: nil, playing: false, favourite: nil))
        #expect(Self.statuses(none) == [.none])
        #expect(
            feed.step(WatchFeedInput(session: nil, t: nil, generation: nil, playing: false, favourite: nil)).isEmpty)
        let again = feed.step(Self.input(Self.race(), 10_000))
        #expect(again.first?.epoch.count == 2)
    }

    @Test func noPictureTimeWaitsButASeekClearsTheWatchAtOnce() {
        var feed = WatchFeed(run: "r")
        let first = feed.step(Self.input(Self.race(), 10_000))
        // No picture time, same seek count: nothing.
        #expect(
            feed.step(WatchFeedInput(session: Self.race(), t: nil, generation: 0, playing: true, favourite: "12"))
                .isEmpty)
        // The count moved: the last status again, in a new epoch, which clears the watch.
        let out = feed.step(
            WatchFeedInput(session: Self.race(), t: nil, generation: 1, playing: true, favourite: "12"))
        #expect(out.map(\.epoch.count) == [2])
        #expect(Self.statuses(out) == Self.statuses(first))
        #expect(
            feed.step(WatchFeedInput(session: Self.race(), t: nil, generation: 1, playing: true, favourite: "12"))
                .isEmpty)
        // The landing starts the epoch afresh, with the status at the new picture time.
        #expect(feed.step(Self.input(Self.race(), 5_000, generation: 1)).map(\.epoch.count) == [3])
    }

    @Test func nothingCountsAsSentWhileTheWatchAppIsOffScreen() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 20_000))
        let sc = CompanionEvent(t: Self.s + 30_000, lap: 5, kind: .safetyCar)
        var out: [WatchMessage] = []
        var t: Int64 = 20_000
        while t < 45_000 {
            t += 250
            let due = sc.t <= Self.s + t && sc.t > Self.s + t - 250 ? [sc] : []
            out += feed.step(
                WatchFeedInput(
                    session: session, t: Self.s + t, generation: 0, playing: true, favourite: nil, events: due,
                    reachable: false))
        }
        #expect(Self.flags(out).isEmpty)
        // The app comes on screen during the safety car: no green when the track clears, for a
        // flag it never showed.
        #expect(Self.flags(Self.play(&feed, session, from: 45_000, to: 65_000, favourite: nil)).isEmpty)
    }

    // MARK: The haptics' events

    @Test func theHapticsEventsBecomeFlagsWithTheirLap() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 20_000))
        let events = [
            CompanionEvent(t: Self.s + 30_000, lap: 5, kind: .safetyCar),
            CompanionEvent(t: Self.s + 31_000, lap: 5, kind: .radio(car: "12", path: "x")),
            CompanionEvent(t: Self.s + 32_000, lap: 5, kind: .pit(car: "12")),
            CompanionEvent(t: Self.s + 33_000, lap: 5, kind: .pit(car: "1")),
            CompanionEvent(t: Self.s + 34_000, lap: 5, kind: .purpleSector(car: "12")),
        ]
        let out = Self.play(&feed, session, from: 20_000, to: 35_000, events: events)
        #expect(Self.flags(out) == [.safetyCar, .pit])
        let bodies = out.map(\.body).filter {
            if case .flag = $0 { return true }
            return false
        }
        #expect(bodies.last == .flag(.pit, lap: 5, driver: "ANT"))
        #expect(bodies.first == .flag(.safetyCar, lap: 5, driver: nil))
    }

    @Test func aYellowWithADoubleYellowSectorIsADoubleYellow() {
        let double = Self.race(raceControl: [
            line(
                #"00:01:30.000{"Messages":[{"Category":"Flag","Flag":"DOUBLE YELLOW","Scope":"Sector","Sector":5,"Message":"DOUBLE YELLOW IN TRACK SECTOR 5"}]}"#
            )
        ])
        let yellow = CompanionEvent(t: Self.s + 90_000, lap: 5, kind: .yellow)
        #expect(WatchFeed.flag(yellow, session: double, at: Self.s + 90_200, favourite: nil) == .doubleYellow)
        #expect(WatchFeed.flag(yellow, session: Self.race(), at: Self.s + 90_200, favourite: nil) == .yellow)
    }

    @Test func anEventAfterThePictureOrOldNewsIsDropped() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 20_000))
        _ = Self.play(&feed, session, from: 20_000, to: 29_750)
        let ahead = CompanionEvent(t: Self.s + 40_000, lap: 5, kind: .red)
        let old = CompanionEvent(t: Self.s + 24_000, lap: 5, kind: .red)
        let fine = CompanionEvent(t: Self.s + 29_900, lap: 5, kind: .red)
        #expect(Self.flags(feed.step(Self.input(session, 30_000, events: [ahead, old, fine]))) == [.red])
    }

    @Test func aSeekStartsANewEpochAndDropsWhatCameBefore() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 29_750))
        let sc = CompanionEvent(t: Self.s + 30_000, lap: 5, kind: .safetyCar)
        // The player's seek count moved: the status goes in a new epoch, the event does not.
        let out = feed.step(Self.input(session, 30_250, generation: 1, events: [sc]))
        #expect(Self.flags(out).isEmpty)
        #expect(out.map(\.epoch.count) == [2])
        #expect(Self.statuses(out).count == 1)
    }

    @Test func aStepBackIsASeekButAClockWobbleIsNot() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 20_000))
        #expect(feed.step(Self.input(session, 19_700)).isEmpty)
        #expect(feed.step(Self.input(session, 19_000)).map(\.epoch.count) == [2])
        #expect(feed.step(Self.input(session, 35_000)).map(\.epoch.count) == [3])
    }

    @Test func aWobbleBackBeforeTheFlagShownClearsIt() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 20_000))
        let sc = CompanionEvent(t: Self.s + 30_000, lap: 5, kind: .safetyCar)
        #expect(Self.flags(Self.play(&feed, session, from: 20_000, to: 30_000, events: [sc])) == [.safetyCar])
        // 200 ms back: before the flag's moment, so the watch must drop it.
        #expect(feed.step(Self.input(session, 29_800)).map(\.epoch.count) == [2])
    }

    @Test func anEventHandedInOnAWobbleWaitsForThePicture() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 20_000))
        _ = Self.play(&feed, session, from: 20_000, to: 30_000)
        // The haptics saw the safety car at 30.0 s; the clock then wobbled back 200 ms.
        let sc = CompanionEvent(t: Self.s + 30_000, lap: 5, kind: .safetyCar)
        #expect(Self.flags(feed.step(Self.input(session, 29_800, events: [sc]))).isEmpty)
        // Not yet at the next look either, still before it; then sent once the picture is there.
        #expect(Self.flags(feed.step(Self.input(session, 29_900))).isEmpty)
        #expect(Self.flags(feed.step(Self.input(session, 30_100))) == [.safetyCar])
        #expect(Self.flags(feed.step(Self.input(session, 30_350))).isEmpty)
    }

    @Test func eventsInsideTheQuietAfterASeekAreDropped() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 29_000))
        // From a stream read before the seek landed: earlier than the new epoch's quiet end.
        let sc = CompanionEvent(t: Self.s + 30_000, lap: 5, kind: .safetyCar)
        #expect(Self.flags(feed.step(Self.input(session, 30_250, events: [sc]))) == [])
    }

    // MARK: Green

    @Test func greenWhenTheTrackClearsAfterAFlagWasSent() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 20_000))
        let sc = CompanionEvent(t: Self.s + 30_000, lap: 5, kind: .safetyCar)
        let out = Self.play(&feed, session, from: 20_000, to: 65_000, events: [sc], favourite: nil)
        #expect(Self.flags(out) == [.safetyCar, .green])
        #expect(out.last?.body == .flag(.green, lap: 5, driver: nil))
    }

    @Test func noGreenWithoutAFlagSent() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 20_000))
        // The safety car's event never came (a seek across it, a switched-off haptic doesn't
        // matter: here it simply isn't handed in).
        let out = Self.play(&feed, session, from: 20_000, to: 65_000, favourite: nil)
        #expect(Self.flags(out).isEmpty)
    }

    // MARK: Fastest lap

    @Test func yourDriversFastestLapOnceAsThePictureReachesIt() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        _ = feed.step(Self.input(session, 35_000))
        let out = Self.play(&feed, session, from: 35_000, to: 50_000)
        #expect(Self.flags(out) == [.fastestLap])
        #expect(out.last?.body == .flag(.fastestLap, lap: 5, driver: "ANT"))
        // Not for another driver.
        var other = WatchFeed(run: "r")
        _ = other.step(Self.input(session, 35_000, favourite: "1"))
        #expect(Self.flags(Self.play(&other, session, from: 35_000, to: 50_000, favourite: "1")).isEmpty)
    }

    @Test func noFastestLapInsideTheQuietAfterASeekOrBeforeThePicture() {
        var feed = WatchFeed(run: "r")
        let session = Self.race()
        // Lands 1 s before the lap: inside the 2 s quiet.
        _ = feed.step(Self.input(session, 39_000))
        #expect(Self.flags(Self.play(&feed, session, from: 39_000, to: 44_000)).isEmpty)
        #expect(WatchFeed.fastestLaps(car: "12", from: Self.s + 35_000, to: Self.s + 39_999, session: session).isEmpty)
        #expect(
            WatchFeed.fastestLaps(car: "12", from: Self.s + 35_000, to: Self.s + 40_000, session: session)
                == [Self.s + 40_000])
    }
}
