import F1TV
import Foundation
import Testing

@testable import LiveTiming

@Suite struct FlagRingTests {
    private static let s = RecapFixture.start

    private static func state(
        _ ring: RingColour = .green, label: String? = nil, lap: Int? = 12, position: Int? = 3,
        ahead: String? = nil, paused: Bool = false, word: String? = nil
    ) -> FlagRingState {
        FlagRingState(
            ring: ring, ringLabel: label, flagWord: word ?? ring.rawValue.uppercased(), number: "44", tla: "HAM",
            isYou: true, position: position, lap: lap, totalLaps: 71, session: "Race", ahead: ahead, behind: nil,
            paused: paused)
    }

    private static func trackLines(_ codes: [(String, Int)]) -> [StreamLine] {
        codes.map { line($0.0 + #"{"Status":""# + String($0.1) + #""}"#) }
    }

    private static let threeCars = [
        timingLine(
            "00:00:01.000",
            [
                ("1", #""Position":"1""#),
                ("44", #""Position":"2","IntervalToPositionAhead":{"Value":"+1.234"}"#),
                ("16", #""Position":"3","IntervalToPositionAhead":{"Value":"+0.800"}"#),
            ])
    ]

    // MARK: The ring

    @Test func ringFollowsBoardFlag() {
        let track = Self.trackLines([
            ("00:01:00.000", 1), ("00:02:00.000", 2), ("00:03:00.000", 4), ("00:04:00.000", 6),
            ("00:05:00.000", 5), ("00:06:00.000", 1), ("00:08:00.000", 5),
        ])
        let session = RecapFixture.session(
            timing: Self.threeCars, track: track,
            status: RecapFixture.statuses([("00:07:00.000", "Finished")]), numbers: ["1", "44", "16"])
        func ring(_ minute: Int64) -> FlagRingState? {
            FlagRing.state(at: Self.s + minute * 60_000 + 2_000, session: session, favourite: nil, paused: false)
        }
        let expected: [(Int64, RingColour, String?, String)] = [
            (0, .green, nil, "GREEN"), (1, .green, nil, "GREEN"), (2, .yellow, nil, "YELLOW"),
            (3, .yellow, "SC", "SAFETY CAR"),
            (4, .yellow, "VSC", "VSC"), (5, .red, nil, "RED FLAG"), (6, .green, nil, "GREEN"),
            (7, .chequered, nil, "CHEQUERED"),
            (8, .red, nil, "RED FLAG"),
        ]
        for (minute, colour, label, word) in expected {
            #expect(ring(minute)?.ring == colour)
            #expect(ring(minute)?.ringLabel == label)
            #expect(ring(minute)?.flagWord == word)
        }
        // The words are the board's.
        #expect(ring(3)?.flagWord == BoardFlag.safetyCar.word)
    }

    @Test func yourDriverElseLeader() throws {
        let session = RecapFixture.session(timing: Self.threeCars, numbers: ["1", "44", "16"])
        let t = Self.s + 5_000
        let you = try #require(FlagRing.state(at: t, session: session, favourite: "44", paused: false))
        #expect(you.number == "44")
        #expect(you.tla == "T44")
        #expect(you.isYou)
        #expect(you.position == 2)
        for favourite in [nil, "99"] {
            let leader = try #require(FlagRing.state(at: t, session: session, favourite: favourite, paused: false))
            #expect(leader.number == "1")
            #expect(leader.tla == "T1")
            #expect(!leader.isYou)
            #expect(leader.position == 1)
        }
        // Nobody in P1: the first car in running order stands for the leader.
        let noLeader = RecapFixture.session(
            timing: [timingLine("00:00:01.000", [("5", #""Position":"3""#), ("6", #""Position":"2""#)])],
            numbers: ["5", "6"])
        #expect(FlagRing.state(at: t, session: noLeader, favourite: nil, paused: false)?.number == "6")
        // The session's name and the pause flag come through.
        #expect(you.session == "Race")
        #expect(FlagRing.state(at: t, session: session, favourite: nil, paused: true)?.paused == true)
    }

    @Test func aheadBehindFromIntervals() throws {
        let session = RecapFixture.session(timing: Self.threeCars, numbers: ["1", "44", "16"])
        let t = Self.s + 5_000
        let middle = try #require(FlagRing.state(at: t, session: session, favourite: "44", paused: false))
        // Your interval, and the code of the car ahead; the interval of the car behind, and its code.
        #expect(middle.ahead == "+1.234 to T1")
        #expect(middle.behind == "+0.800 to T16")
        // The leader has none ahead (by position, whatever its interval string), the last none behind.
        let leader = try #require(FlagRing.state(at: t, session: session, favourite: "1", paused: false))
        #expect(leader.ahead == nil)
        #expect(leader.behind == "+1.234 to T44")
        let last = try #require(FlagRing.state(at: t, session: session, favourite: "16", paused: false))
        #expect(last.ahead == "+0.800 to T44")
        #expect(last.behind == nil)
        // A leader whose interval holds text still has nothing ahead.
        let odd = RecapFixture.session(
            timing: [
                timingLine(
                    "00:00:01.000",
                    [
                        ("1", #""Position":"1","IntervalToPositionAhead":{"Value":"LAP 5"}"#),
                        ("2", #""Position":"2""#),
                    ])
            ], numbers: ["1", "2"])
        #expect(FlagRing.state(at: t, session: odd, favourite: "1", paused: false)?.ahead == nil)
        // An empty interval is no gap.
        #expect(FlagRing.state(at: t, session: odd, favourite: "2", paused: false)?.ahead == nil)
        #expect(FlagRing.state(at: t, session: odd, favourite: "1", paused: false)?.behind == nil)
    }

    @Test func nilWithoutTower() {
        let none = RecapFixture.session()
        #expect(FlagRing.state(at: Self.s + 5_000, session: none, favourite: "44", paused: false) == nil)
        // Before the first timing line there is none either.
        let session = RecapFixture.session(timing: Self.threeCars, numbers: ["1"])
        #expect(FlagRing.state(at: Self.s, session: session, favourite: nil, paused: false) == nil)
        #expect(FlagRing.state(at: Self.s + 1_000, session: session, favourite: nil, paused: false) != nil)
    }

    @Test func lapOnlyInRaces() throws {
        let lap = [line(#"00:00:01.000{"CurrentLap":23,"TotalLaps":71}"#)]
        let race = RecapFixture.session(timing: Self.threeCars, lapCount: lap, numbers: ["1"])
        let r = try #require(FlagRing.state(at: Self.s + 5_000, session: race, favourite: nil, paused: false))
        #expect(r.lap == 23)
        #expect(r.totalLaps == 71)
        let quali = RecapFixture.session(type: "Qualifying", timing: Self.threeCars, lapCount: lap, numbers: ["1"])
        let q = try #require(FlagRing.state(at: Self.s + 5_000, session: quali, favourite: nil, paused: false))
        #expect(q.lap == nil)
        #expect(q.totalLaps == nil)
        #expect(q.session == "Qualifying")
    }

    @Test func ringOnTheRealRace() throws {
        let session = try RadioRaceTests.longRace()
        let flag = try #require(SessionFlag.time(session))
        let mid = try #require(
            FlagRing.state(at: Fixture.raceLightsOut + 3_600_000, session: session, favourite: "12", paused: false))
        #expect(mid.number == "12")
        #expect(mid.isYou)
        #expect(mid.totalLaps == 71)
        #expect((1...71).contains(try #require(mid.lap)))
        #expect(mid.ring == .green || mid.ring == .yellow)
        let end = try #require(FlagRing.state(at: flag, session: session, favourite: nil, paused: false))
        #expect(end.ring == .chequered)
        #expect(end.position == 1)
        #expect(end.flagWord == "CHEQUERED")
        // Nothing later than picture time is read: the ring on a session cut at t is the full session's.
        let before = flag - 120_000
        for t in [Fixture.raceLightsOut + 600_000, before, flag, flag + 300_000] {
            let cut = try RecapFixture.longRace(cutAt: t)
            for favourite in [nil, "12"] {
                #expect(
                    FlagRing.state(at: t, session: cut, favourite: favourite, paused: false)
                        == FlagRing.state(at: t, session: session, favourite: favourite, paused: false))
            }
        }
    }

    @Test func endsTenMinutesAfterFlag() throws {
        let session = RecapFixture.session(
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:30:00.000", "Finished")]))
        let flag = try #require(SessionFlag.time(session))
        #expect(!FlagRing.shouldEnd(at: Self.s, session: session))
        #expect(!FlagRing.shouldEnd(at: flag, session: session))
        #expect(!FlagRing.shouldEnd(at: flag + 599_999, session: session))
        #expect(FlagRing.shouldEnd(at: flag + 600_000, session: session))
        #expect(FlagRing.shouldEnd(at: flag + 6_000_000, session: session))
        #expect(KitchenBoard.sleepAfterFlagMs == 600_000)
        // A session that never finished never ends.
        let running = RecapFixture.session(status: RecapFixture.statuses([("00:00:10.000", "Started")]))
        #expect(!FlagRing.shouldEnd(at: Self.s + 90_000_000, session: running))
    }

    @Test func stateRoundTripsCodable() throws {
        let original = FlagRingState(
            ring: .yellow, ringLabel: "SC", flagWord: "SAFETY CAR", number: "44", tla: "HAM", isYou: true,
            position: 4, lap: 23, totalLaps: 71, session: "Race", ahead: "+1.234 to VER", behind: "+0.8 to NOR",
            paused: true)
        let decoded = try JSONDecoder().decode(FlagRingState.self, from: JSONEncoder().encode(original))
        #expect(decoded == original)
        #expect(Set([original, decoded]).count == 1)
        let bare = FlagRingState(ring: .chequered)
        #expect(try JSONDecoder().decode(FlagRingState.self, from: JSONEncoder().encode(bare)) == bare)
        for colour in [RingColour.green, .yellow, .red, .chequered] {
            #expect(RingColour(rawValue: colour.rawValue) == colour)
        }
    }

    @Test func keyHoldsOnlyWhatPushes() {
        let a = Self.state()
        #expect(a.key == ["green", "", "44", "12", "3", "moving"])
        var b = a
        b.ahead = "+9 to X"
        b.behind = "+1 to Y"
        b.tla = "VER"
        b.flagWord = "x"
        #expect(b.key == a.key)
        var otherCar = a
        otherCar.number = "1"
        for changed in [
            otherCar, Self.state(.red), Self.state(label: "SC"), Self.state(lap: 13), Self.state(position: 4),
            Self.state(paused: true),
        ] {
            #expect(changed.key != a.key)
        }
    }

    // MARK: The throttle

    @Test func throttleTwoSeconds() {
        var throttle = IslandThrottle()
        let a = Self.state(lap: 10)
        let b = Self.state(lap: 11)
        let c = Self.state(lap: 12)
        #expect(IslandThrottle.minInterval == 2)
        #expect(throttle.offer(a, now: 100) == a)
        // A change after 2 s goes out at once; a second one 0.5 s later waits for 2 s after the first.
        #expect(throttle.offer(b, now: 110) == b)
        #expect(throttle.offer(c, now: 110.5) == nil)
        #expect(throttle.offer(c, now: 111) == nil)
        #expect(throttle.offer(c, now: 111.9) == nil)
        #expect(throttle.offer(c, now: 112) == c)
        #expect(throttle.offer(c, now: 112.5) == nil)
        // A change that is gone again by then is no push.
        #expect(throttle.offer(Self.state(lap: 13), now: 112.6) == nil)
        #expect(throttle.offer(c, now: 114.5) == nil)
        // The latest reading goes out, not the first one held.
        #expect(throttle.offer(Self.state(lap: 14), now: 120) == Self.state(lap: 14))
        #expect(throttle.offer(Self.state(lap: 15), now: 120.5) == nil)
        #expect(throttle.offer(Self.state(lap: 16), now: 122) == Self.state(lap: 16))
    }

    @Test func throttleChangeOnly() {
        var throttle = IslandThrottle()
        let a = Self.state()
        #expect(throttle.offer(a, now: 0) == a)
        // A new gap, car, code or word alone is no push, however long after.
        var b = a
        b.ahead = "+1.5 to VER"
        b.behind = "+0.3 to NOR"
        #expect(throttle.offer(b, now: 5) == nil)
        b.tla = "RUS"
        b.flagWord = "X"
        #expect(throttle.offer(b, now: 20) == nil)
        // A new car in the ring (a new leader) is a change.
        b.number = "63"
        #expect(throttle.offer(b, now: 21) == b)
    }

    @Test func keepAliveEvery30Seconds() {
        var throttle = IslandThrottle()
        let a = Self.state()
        #expect(IslandThrottle.keepAliveSeconds == 30)
        #expect(throttle.offer(a, now: 0) == a)
        #expect(throttle.offer(a, now: 29.9) == nil)
        // The refresh carries the latest reading, whatever its gaps.
        var fresher = a
        fresher.ahead = "+2.0 to VER"
        #expect(throttle.offer(fresher, now: 30) == fresher)
        #expect(throttle.offer(a, now: 59.9) == nil)
        #expect(throttle.offer(a, now: 60) == a)
    }

    @Test func noKeepAliveWhilePaused() {
        var throttle = IslandThrottle()
        let moving = Self.state()
        let paused = Self.state(paused: true)
        #expect(throttle.offer(moving, now: 0) == moving)
        // Pausing is a change: one push, soon after.
        #expect(throttle.offer(paused, now: 5) == paused)
        for now in [35.0, 36, 100, 10_000] { #expect(throttle.offer(paused, now: now) == nil) }
        // Moving again is a change too.
        #expect(throttle.offer(moving, now: 10_001) == moving)
    }

    @Test func keyChangeStillThrottledTo2Seconds() {
        var throttle = IslandThrottle()
        let a = Self.state(lap: 1)
        let b = Self.state(lap: 2)
        #expect(throttle.offer(a, now: 0) == a)
        #expect(throttle.offer(a, now: 30) == a) // the refresh
        #expect(throttle.offer(b, now: 31) == nil) // 1 s after it
        #expect(throttle.offer(b, now: 31.99) == nil)
        #expect(throttle.offer(b, now: 32) == b)
    }

    @Test func throttleSurvivesAClockGoingBackwards() {
        var throttle = IslandThrottle()
        #expect(throttle.offer(Self.state(lap: 1), now: 1_000) != nil)
        #expect(throttle.offer(Self.state(lap: 2), now: 5) != nil)
        #expect(throttle.offer(Self.state(lap: 3), now: 5.5) == nil)
    }

    // MARK: Alerts

    @Test func alertIntoRedAndSC() {
        let green = Self.state()
        let red = Self.state(.red, lap: 12)
        let sc = Self.state(.yellow, label: "SC", lap: 12)
        let vsc = Self.state(.yellow, label: "VSC", lap: 12)
        func text(_ p: FlagRingState?, _ c: FlagRingState) -> String? {
            IslandAlert.text(previous: p, current: c, previousT: 1_000, t: 2_000)
        }
        #expect(text(green, red) == "Red flag · Lap 12")
        #expect(text(green, sc) == "Safety car · Lap 12")
        #expect(text(green, vsc) == nil)
        #expect(text(green, Self.state(.yellow)) == nil)
        #expect(text(green, Self.state(.chequered)) == nil)
        // Into red from anything else, into a safety car from a VSC or a plain yellow.
        #expect(text(sc, red) == "Red flag · Lap 12")
        #expect(text(vsc, sc) == "Safety car · Lap 12")
        #expect(text(Self.state(.yellow), sc) == "Safety car · Lap 12")
        // Already there: no alert. Out of it: none.
        #expect(text(red, red) == nil)
        #expect(text(sc, sc) == nil)
        #expect(text(red, green) == nil)
        #expect(text(sc, green) == nil)
        #expect(text(nil, red) == nil)
        #expect(IslandAlert.text(previous: green, current: red, previousT: nil, t: 2_000) == nil)
        // The lap is the current state's.
        #expect(
            IslandAlert.text(previous: Self.state(lap: 11), current: Self.state(.red, lap: 12), previousT: 0, t: 1)
                == "Red flag · Lap 12")
    }

    @Test func noAlertOnSeekForward() {
        let green = Self.state()
        let red = Self.state(.red)
        func text(_ moved: Int64) -> String? {
            IslandAlert.text(previous: green, current: red, previousT: 5_000, t: 5_000 + moved)
        }
        #expect(text(11_000) == nil)
        #expect(text(10_001) == nil)
        #expect(text(10_000) == "Red flag · Lap 12")
        #expect(text(1_000) == "Red flag · Lap 12")
        #expect(text(0) == "Red flag · Lap 12")
    }

    @Test func noAlertStepBack() {
        let green = Self.state()
        let sc = Self.state(.yellow, label: "SC")
        #expect(IslandAlert.text(previous: green, current: sc, previousT: 5_000, t: 4_999) == nil)
        #expect(IslandAlert.text(previous: green, current: sc, previousT: 5_000, t: 4_000) == nil)
        #expect(IslandAlert.text(previous: green, current: sc, previousT: 5_000, t: 5_000) == "Safety car · Lap 12")
    }

    @Test func alertWithoutLap() {
        let green = Self.state(lap: nil)
        #expect(
            IslandAlert.text(previous: green, current: Self.state(.red, lap: nil), previousT: 0, t: 500) == "Red flag")
        #expect(
            IslandAlert.text(previous: green, current: Self.state(.yellow, label: "SC", lap: nil), previousT: 0, t: 500)
                == "Safety car")
    }

    // MARK: The ticker: alerts under the throttle

    private static func running() -> IslandTicker {
        var ticker = IslandTicker()
        ticker.leftoversEnded()
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
        return ticker
    }

    @Test func alertSurvivesThrottle() {
        var ticker = Self.running()
        let t0: UTCms = 5_000_000
        let green = Self.state(position: 3)
        let greenP2 = Self.state(position: 2)
        let red = Self.state(.red, position: 2)
        let first = ticker.tick(state: green, t: t0, now: 100, alertsOn: true)
        #expect(first == IslandPush(state: green, alert: nil))
        // A position change at 100.9 is held back by the throttle; the red flag at 101.2 too. The
        // step into red is seen on this tick; by the next the previous reading is already red.
        #expect(ticker.tick(state: greenP2, t: t0 + 1_000, now: 100.9, alertsOn: true) == nil)
        #expect(ticker.tick(state: red, t: t0 + 2_000, now: 101.2, alertsOn: true) == nil)
        #expect(ticker.tick(state: red, t: t0 + 2_900, now: 101.9, alertsOn: true) == nil)
        // Two seconds after the first push the held change goes out, with its alert.
        #expect(
            ticker.tick(state: red, t: t0 + 3_000, now: 102.0, alertsOn: true)
                == IslandPush(state: red, alert: "Red flag · Lap 12"))
        #expect(ticker.tick(state: red, t: t0 + 4_000, now: 103, alertsOn: true) == nil)
    }

    @Test func alertNotRepeatedByKeepAlive() {
        var ticker = Self.running()
        let t0: UTCms = 5_000_000
        let green = Self.state()
        let sc = Self.state(.yellow, label: "SC", word: "SAFETY CAR")
        _ = ticker.tick(state: green, t: t0, now: 100, alertsOn: true)
        #expect(
            ticker.tick(state: sc, t: t0 + 5_000, now: 105, alertsOn: true)
                == IslandPush(state: sc, alert: "Safety car · Lap 12"))
        var pushes: [IslandPush] = []
        for i in 1...40 {
            if let p = ticker.tick(state: sc, t: t0 + 5_000 + Int64(i) * 1_000, now: 105 + Double(i), alertsOn: true) {
                pushes.append(p)
            }
        }
        // One refresh, 30 s after that push, and it carries no alert.
        #expect(pushes == [IslandPush(state: sc, alert: nil)])
    }

    @Test func firstReadingInsideRedGivesNoAlert() {
        var ticker = Self.running()
        let red = Self.state(.red)
        #expect(ticker.tick(state: red, t: 1_000, now: 0, alertsOn: true) == IslandPush(state: red, alert: nil))
    }

    @Test func tickerAlertNotOnSeekOrStepBack() {
        let t0: UTCms = 5_000_000
        let green = Self.state()
        let red = Self.state(.red)
        // Forward by a minute: a seek.
        var forward = Self.running()
        _ = forward.tick(state: green, t: t0, now: 0, alertsOn: true)
        #expect(forward.tick(state: red, t: t0 + 60_000, now: 3, alertsOn: true) == IslandPush(state: red, alert: nil))
        // Forward by 11 s.
        var eleven = Self.running()
        _ = eleven.tick(state: green, t: t0, now: 0, alertsOn: true)
        #expect(eleven.tick(state: red, t: t0 + 11_000, now: 3, alertsOn: true) == IslandPush(state: red, alert: nil))
        // Back by a second.
        var back = Self.running()
        _ = back.tick(state: green, t: t0, now: 0, alertsOn: true)
        #expect(back.tick(state: red, t: t0 - 1_000, now: 3, alertsOn: true) == IslandPush(state: red, alert: nil))
    }

    @Test func heldAlertDroppedOnSeek() {
        var ticker = Self.running()
        let t0: UTCms = 5_000_000
        let green = Self.state()
        let red = Self.state(.red)
        _ = ticker.tick(state: green, t: t0, now: 100, alertsOn: true)
        // The step into red is held by the throttle; then the viewer seeks (still red): no alert.
        #expect(ticker.tick(state: red, t: t0 + 1_000, now: 101, alertsOn: true) == nil)
        #expect(
            ticker.tick(state: red, t: t0 + 600_000, now: 102, alertsOn: true) == IslandPush(state: red, alert: nil))
    }

    @Test func heldAlertDroppedWhenTheFlagIsGoneBeforeThePush() {
        var ticker = Self.running()
        let t0: UTCms = 5_000_000
        let green = Self.state()
        let red = Self.state(.red)
        let yellow = Self.state(.yellow)
        _ = ticker.tick(state: green, t: t0, now: 100, alertsOn: true)
        #expect(ticker.tick(state: red, t: t0 + 500, now: 100.5, alertsOn: true) == nil)
        // The red flag is gone (a step back by a second): what goes out is the yellow, with no red alert.
        #expect(ticker.tick(state: yellow, t: t0 + 1_000, now: 101, alertsOn: true) == nil)
        #expect(
            ticker.tick(state: yellow, t: t0 + 2_000, now: 102, alertsOn: true) == IslandPush(state: yellow, alert: nil)
        )
    }

    @Test func lateAlertIsNotDeliveredByTheKeepAlive() {
        var ticker = Self.running()
        let t0: UTCms = 5_000_000
        let green = Self.state()
        let red = Self.state(.red)
        let yellow = Self.state(.yellow)
        _ = ticker.tick(state: green, t: t0, now: 100, alertsOn: true)
        #expect(
            ticker.tick(state: red, t: t0 + 2_500, now: 102.5, alertsOn: true)
                == IslandPush(state: red, alert: "Red flag · Lap 12"))
        // A one-tick blip to yellow and back to red: red is what was pushed, so nothing is
        // waiting to go out, and the new "step into red" must not ride on the refresh 30 s later.
        #expect(ticker.tick(state: yellow, t: t0 + 3_000, now: 103, alertsOn: true) == nil)
        var pushes: [IslandPush] = []
        for i in 0..<75 {
            let now = 103.5 + Double(i) * 0.5
            if let p = ticker.tick(state: red, t: t0 + 3_500 + Int64(i) * 500, now: now, alertsOn: true) {
                pushes.append(p)
            }
        }
        #expect(pushes == [IslandPush(state: red, alert: nil)])
    }

    @Test func lateTickStillDeliversTheAlert() {
        var ticker = Self.running()
        let t0: UTCms = 5_000_000
        let green = Self.state()
        let red = Self.state(.red)
        _ = ticker.tick(state: green, t: t0, now: 100, alertsOn: true)
        #expect(ticker.tick(state: red, t: t0 + 1_000, now: 101, alertsOn: true) == nil)
        // The next tick is 4.5 s late (the app was busy): the held alert still goes out.
        #expect(
            ticker.tick(state: red, t: t0 + 5_500, now: 105.5, alertsOn: true)
                == IslandPush(state: red, alert: "Red flag · Lap 12"))
    }

    @Test func blipBackIntoTheFlagGivesNoSecondAlert() {
        var ticker = Self.running()
        let t0: UTCms = 5_000_000
        let green = Self.state()
        let red = Self.state(.red)
        let redP4 = Self.state(.red, position: 4)
        _ = ticker.tick(state: green, t: t0, now: 100, alertsOn: true)
        #expect(
            ticker.tick(state: red, t: t0 + 2_500, now: 102.5, alertsOn: true)
                == IslandPush(state: red, alert: "Red flag · Lap 12"))
        #expect(ticker.tick(state: green, t: t0 + 3_000, now: 103, alertsOn: true) == nil)
        #expect(ticker.tick(state: red, t: t0 + 3_500, now: 103.5, alertsOn: true) == nil)
        #expect(ticker.tick(state: redP4, t: t0 + 4_000, now: 104, alertsOn: true) == nil)
        #expect(
            ticker.tick(state: redP4, t: t0 + 4_500, now: 104.5, alertsOn: true) == IslandPush(state: redP4, alert: nil)
        )
    }

    @Test func alertsOffGivesNoAlert() {
        var ticker = Self.running()
        let t0: UTCms = 5_000_000
        let green = Self.state()
        let red = Self.state(.red)
        _ = ticker.tick(state: green, t: t0, now: 0, alertsOn: false)
        #expect(ticker.tick(state: red, t: t0 + 1_000, now: 5, alertsOn: false) == IslandPush(state: red, alert: nil))
        // Switched on before the step: the alert comes.
        var late = Self.running()
        _ = late.tick(state: green, t: t0, now: 0, alertsOn: false)
        #expect(
            late.tick(state: red, t: t0 + 1_000, now: 5, alertsOn: true)
                == IslandPush(state: red, alert: "Red flag · Lap 12"))
    }

    @Test func tickerKeepsNothingWithoutAState() {
        var ticker = Self.running()
        let t0: UTCms = 5_000_000
        let green = Self.state()
        let red = Self.state(.red)
        _ = ticker.tick(state: green, t: t0, now: 0, alertsOn: true)
        #expect(ticker.tick(state: nil, t: t0 + 1_000, now: 5, alertsOn: true) == nil)
        // The tower came back already red: no previous reading, no alert.
        #expect(ticker.tick(state: red, t: t0 + 2_000, now: 6, alertsOn: true) == IslandPush(state: red, alert: nil))
    }

    // MARK: The ticker: when the activity runs

    @Test func noRequestBeforeLeftoversEnded() {
        var ticker = IslandTicker()
        #expect(ticker.update(active: true, wanted: true, session: "s") == nil)
        #expect(ticker.phase == .idle)
        ticker.leftoversEnded()
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
        #expect(ticker.phase == .running)
    }

    @Test func requestsOnlyInTheForegroundWhenWanted() {
        var ticker = IslandTicker()
        ticker.leftoversEnded()
        #expect(ticker.update(active: false, wanted: true, session: "s") == nil)
        #expect(ticker.update(active: true, wanted: false, session: "s") == nil)
        #expect(ticker.phase == .idle)
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
        // One request: more of the same ask nothing, and leaving keeps it running.
        #expect(ticker.update(active: true, wanted: true, session: "s") == nil)
        #expect(ticker.update(active: false, wanted: true, session: "s") == nil)
        #expect(ticker.phase == .running)
        let green = Self.state()
        #expect(ticker.tick(state: green, t: 0, now: 0, alertsOn: true) == IslandPush(state: green, alert: nil))
        #expect(ticker.update(active: true, wanted: true, session: "s") == nil)
        #expect(ticker.phase == .running)
    }

    @Test func idleTickerPushesNothing() {
        var ticker = IslandTicker()
        ticker.leftoversEnded()
        #expect(ticker.tick(state: Self.state(), t: 0, now: 0, alertsOn: true) == nil)
    }

    @Test func requestFailureStaysIdle() {
        var ticker = Self.running()
        ticker.requestFailed()
        #expect(ticker.phase == .idle)
        #expect(ticker.tick(state: Self.state(), t: 0, now: 0, alertsOn: true) == nil)
        // No retry loop: however often it is asked in the same stay in the foreground.
        for _ in 0..<20 { #expect(ticker.update(active: true, wanted: true, session: "s") == nil) }
        #expect(ticker.phase == .idle)
        // Being told of a failure when nothing was requested changes nothing.
        var other = IslandTicker()
        other.requestFailed()
        #expect(other.phase == .idle)
    }

    @Test func noRetryWithoutNewForeground() {
        var ticker = Self.running()
        ticker.requestFailed()
        #expect(ticker.update(active: true, wanted: true, session: "s") == nil)
        // Wanted changes (a new session) while still in the foreground: still no retry.
        #expect(ticker.update(active: true, wanted: false, session: "s") == nil)
        #expect(ticker.update(active: true, wanted: true, session: "s") == nil)
        // Away and back: one new request, which may fail again, and then waits again.
        #expect(ticker.update(active: false, wanted: true, session: "s") == nil)
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
        ticker.requestFailed()
        #expect(ticker.update(active: true, wanted: true, session: "s") == nil)
    }

    @Test func settingOffEnds() {
        var ticker = Self.running()
        let green = Self.state()
        _ = ticker.tick(state: green, t: 0, now: 0, alertsOn: true)
        // Turned off in Settings (or the player closed): end at once, and nothing goes out.
        #expect(ticker.update(active: true, wanted: false, session: "s") == .end)
        #expect(ticker.phase == .idle)
        #expect(ticker.tick(state: green, t: 1_000, now: 5, alertsOn: true) == nil)
        #expect(ticker.update(active: true, wanted: false, session: "s") == nil)
        // Turned on again: a new activity, whose first reading goes out at once.
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
        #expect(ticker.tick(state: green, t: 2_000, now: 6, alertsOn: true) == IslandPush(state: green, alert: nil))
        // Also from the background: the app can be asked to end while away.
        #expect(ticker.update(active: false, wanted: false, session: "s") == .end)
    }

    @Test func sessionOverEndsOnce() {
        var ticker = Self.running()
        #expect(ticker.sessionOver(false) == nil)
        #expect(ticker.sessionOver(true) == .end)
        #expect(ticker.phase == .ended)
        #expect(ticker.sessionOver(true) == nil)
        #expect(ticker.tick(state: Self.state(), t: 0, now: 0, alertsOn: true) == nil)
        // Still watching the finished session: no new activity.
        #expect(ticker.update(active: true, wanted: true, session: "s") == nil)
        #expect(ticker.update(active: false, wanted: true, session: "s") == nil)
        #expect(ticker.update(active: true, wanted: true, session: "s") == nil)
        #expect(ticker.phase == .ended)
        // Stopped watching, then watching something else: a new one.
        #expect(ticker.update(active: true, wanted: false, session: "s") == nil)
        #expect(ticker.phase == .idle)
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
        // Nothing to end when nothing is running.
        var idle = IslandTicker()
        #expect(idle.sessionOver(true) == nil)
        #expect(idle.phase == .idle)
    }

    @Test func seekBackBeforeTheEndRearms() {
        var ticker = Self.running()
        #expect(ticker.sessionOver(true) == .end)
        // The viewer drags back before the end: the end is no longer over, so the next foreground
        // step asks again, and the new activity pushes at once, with alerts.
        #expect(ticker.sessionOver(false) == nil)
        #expect(ticker.phase == .idle)
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
        let green = Self.state()
        #expect(ticker.tick(state: green, t: 0, now: 50, alertsOn: true) == IslandPush(state: green, alert: nil))
        let red = Self.state(.red)
        #expect(
            ticker.tick(state: red, t: 1_000, now: 52, alertsOn: true)
                == IslandPush(state: red, alert: "Red flag · Lap 12"))
        // Over again, and again back.
        #expect(ticker.sessionOver(true) == .end)
        #expect(ticker.sessionOver(false) == nil)
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
    }

    @Test func aNewSessionForgetsTheEnd() {
        var ticker = Self.running()
        #expect(ticker.update(active: true, wanted: true, session: "a") == .end) // "" to "a": a change
        #expect(ticker.update(active: true, wanted: true, session: "a") == .request)
        #expect(ticker.sessionOver(true) == .end)
        #expect(ticker.update(active: true, wanted: true, session: "a") == nil)
        // The next session's `wanted` never went false in between: it still starts.
        #expect(ticker.update(active: true, wanted: true, session: "b") == .request)
        #expect(ticker.phase == .running)
        // A running one is ended on the change.
        #expect(ticker.update(active: true, wanted: true, session: "c") == .end)
        #expect(ticker.update(active: true, wanted: true, session: "c") == .request)
    }

    // MARK: The ticker: seeks

    @Test func seekPushesSameKeyAtOnce() {
        var ticker = Self.running()
        let t0: UTCms = 2_400_000
        let later = Self.state(ahead: "+0.300 to VER")
        let earlier = Self.state(ahead: "+2.100 to VER")
        #expect(later.key == earlier.key)
        #expect(ticker.tick(state: later, t: t0, now: 100, alertsOn: true) == IslandPush(state: later, alert: nil))
        // Without a seek the same key is no push.
        #expect(ticker.tick(state: earlier, t: t0 + 1_000, now: 101, alertsOn: true) == nil)
        // A seek (forward here, as the player's count says): the gap at the new time goes out on the very next tick.
        #expect(ticker.seeked(landsOnState: true) == nil)
        #expect(ticker.phase == .running)
        #expect(
            ticker.tick(state: earlier, t: t0 + 60_000, now: 101.2, alertsOn: true)
                == IslandPush(state: earlier, alert: nil))
        // Then the usual rules again: the same key is no push.
        #expect(ticker.tick(state: earlier, t: t0 + 61_000, now: 102.2, alertsOn: true) == nil)
    }

    @Test func seekPushesChangedKeyAtOnce() {
        var ticker = Self.running()
        let t0: UTCms = 2_400_000
        let p3 = Self.state(position: 3)
        let p5 = Self.state(position: 5)
        _ = ticker.tick(state: p3, t: t0, now: 100, alertsOn: true)
        // Half a second after a push a change would wait for the 2 s rule; after a seek it doesn't.
        #expect(ticker.tick(state: p5, t: t0 + 400, now: 100.4, alertsOn: true) == nil)
        ticker.seeked(landsOnState: true)
        #expect(
            ticker.tick(state: p5, t: t0 + 120_000, now: 100.5, alertsOn: true) == IslandPush(state: p5, alert: nil))
    }

    @Test func seekCarriesNoAlert() {
        var ticker = Self.running()
        let t0: UTCms = 2_400_000
        let green = Self.state()
        let red = Self.state(.red)
        _ = ticker.tick(state: green, t: t0, now: 100, alertsOn: true)
        // A step into red is held by the throttle; then a seek lands 5 s later, still red: no alert.
        #expect(ticker.tick(state: red, t: t0 + 1_000, now: 101, alertsOn: true) == nil)
        ticker.seeked(landsOnState: true)
        #expect(
            ticker.tick(state: red, t: t0 + 5_000, now: 101.2, alertsOn: true) == IslandPush(state: red, alert: nil))
        // Nor is the first step after a seek compared with the reading before it.
        var other = Self.running()
        _ = other.tick(state: green, t: t0, now: 100, alertsOn: true)
        other.seeked(landsOnState: true)
        #expect(other.tick(state: red, t: t0 + 3_000, now: 104, alertsOn: true) == IslandPush(state: red, alert: nil))
    }

    @Test func backwardTickIsASeek() {
        var ticker = Self.running()
        let t0: UTCms = 2_400_000
        let later = Self.state(ahead: "+0.300 to VER")
        let earlier = Self.state(ahead: "+2.100 to VER")
        let p5 = Self.state(position: 5)
        _ = ticker.tick(state: later, t: t0, now: 100, alertsOn: true)
        // Back 300 s with no `seeked`: the same key goes out at once.
        #expect(
            ticker.tick(state: earlier, t: t0 - 300_000, now: 101, alertsOn: true)
                == IslandPush(state: earlier, alert: nil))
        // And a changed key half a second after that push, also back: at once.
        #expect(
            ticker.tick(state: p5, t: t0 - 400_000, now: 101.5, alertsOn: true) == IslandPush(state: p5, alert: nil))
        // Forward again by a second: the 2 s rule holds.
        #expect(ticker.tick(state: Self.state(position: 4), t: t0 - 399_000, now: 102, alertsOn: true) == nil)
    }

    @Test func seekToNoStateEnds() {
        var ticker = Self.running()
        _ = ticker.tick(state: Self.state(), t: 2_400_000, now: 100, alertsOn: true)
        #expect(ticker.seeked(landsOnState: false) == .end)
        #expect(ticker.phase == .idle)
        #expect(!ticker.requestsBlocked)
        #expect(ticker.tick(state: Self.state(), t: 1_000, now: 101, alertsOn: true) == nil)
        // Asked for again by the next foreground update, once a state exists.
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
        // Idle or ended, a seek ends nothing.
        var idle = IslandTicker()
        #expect(idle.seeked(landsOnState: false) == nil)
        #expect(idle.phase == .idle)
        var ended = Self.running()
        _ = ended.sessionOver(true)
        #expect(ended.seeked(landsOnState: false) == nil)
        #expect(ended.phase == .ended)
    }

    @Test func activityGoneStaysIdle() {
        var ticker = Self.running()
        ticker.activityGone()
        #expect(ticker.phase == .idle)
        #expect(ticker.requestsBlocked)
        #expect(ticker.tick(state: Self.state(), t: 0, now: 0, alertsOn: true) == nil)
        // No new request in this stay in the foreground.
        for _ in 0..<10 { #expect(ticker.update(active: true, wanted: true, session: "s") == nil) }
        // Away and back: asked for again.
        #expect(ticker.update(active: false, wanted: true, session: "s") == nil)
        #expect(!ticker.requestsBlocked)
        #expect(ticker.update(active: true, wanted: true, session: "s") == .request)
        // Gone when nothing ran changes nothing.
        var idle = IslandTicker()
        idle.activityGone()
        #expect(idle.phase == .idle)
        #expect(!idle.requestsBlocked)
    }

    @Test func islandTitle() {
        #expect(IslandText.title == "Dynamic Island")
    }

    // MARK: Words

    @Test func islandTexts() {
        #expect(IslandText.lap(23, total: 71) == "Lap 23/71")
        #expect(IslandText.lap(23, total: nil) == "Lap 23")
        #expect(IslandText.position(4) == "P4")
        #expect(IslandText.paused == "Paused")
        #expect(IslandText.settingShow == "Show on the Lock Screen and Dynamic Island")
        #expect(IslandText.settingAlerts == "Alerts for red flags and safety cars")
        #expect(IslandText.footer == "Race data only: flag, lap and positions. It shows on the Lock Screen.")
        // Compact trailing: your driver's place, else the lap, else the leader's place.
        #expect(IslandText.compactTrailing(Self.state(lap: 23, position: 4)) == "P4")
        var leader = Self.state(lap: 23, position: 1)
        leader.isYou = false
        #expect(IslandText.compactTrailing(leader) == "L23/71")
        leader.totalLaps = nil
        #expect(IslandText.compactTrailing(leader) == "L23")
        leader.lap = nil
        #expect(IslandText.compactTrailing(leader) == "P1")
        leader.position = nil
        #expect(IslandText.compactTrailing(leader) == "")
        // Yours without a position falls back to the lap.
        var noPlace = Self.state(lap: 9, position: nil)
        #expect(IslandText.compactTrailing(noPlace) == "L9/71")
        noPlace.lap = nil
        #expect(IslandText.compactTrailing(noPlace) == "")
    }
}
