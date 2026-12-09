import F1TV
import Foundation
import Library
import Testing

@testable import LiveTiming

/// Helpers for the prediction tests, under their own names (the other test files keep theirs).
enum PredictionFixture {
    static let start: UTCms = 1_000_000
    /// Lights out at 00:01:00, the chequered flag at 00:10:00 (offsets from `start`).
    static let lightsOut: UTCms = start + 60_000
    static let flag: UTCms = start + 600_000

    /// "HH:MM:SS.mmm" for a stream offset.
    static func stamp(_ seconds: Int, _ ms: Int = 0) -> String {
        String(format: "%02d:%02d:%02d.%03d", seconds / 3600, seconds / 60 % 60, seconds % 60, ms)
    }

    /// A TimingData line for these cars: `(number, the fields' JSON)`.
    static func timing(_ seconds: Int, _ cars: [(String, String)]) -> StreamLine {
        let body = cars.map { #""\#($0.0)":{\#($0.1)}"# }.joined(separator: ",")
        return line(stamp(seconds) + #"{"Lines":{"# + body + "}}")
    }

    /// Five cars in order 1, 44, 16, 63, 81 from the start of the stream.
    static let grid = timing(
        0,
        [
            ("1", #""Position":"1","InPit":false"#), ("44", #""Position":"2","InPit":false"#),
            ("16", #""Position":"3","InPit":false"#), ("63", #""Position":"4","InPit":false"#),
            ("81", #""Position":"5","InPit":false"#),
        ])

    static let statusLines = lines(
        #"00:00:00.500{"Status":"Inactive"}"#, #"00:01:00.000{"Status":"Started"}"#,
        #"00:10:00.000{"Status":"Finished"}"#)

    static func session(
        type: String = "Race", timing: [StreamLine] = [grid], trackStatus: [StreamLine] = [],
        status: [StreamLine] = statusLines
    ) -> LoadedSession {
        LoadedSession(
            info: TimingSessionInfo(
                key: 1, name: type, type: type, path: "2026/test/\(type)/", start: start,
                gmtOffsetSeconds: 0, circuitKey: 14, meetingName: "Test", year: 2026),
            drivers: [:],
            streamStart: start,
            positions: PositionSeries(cars: [:]),
            timing: TimingTimeline.build(lines: timing, streamStart: start),
            stints: StintTimeline.build(lines: [], streamStart: start),
            header: HeaderTimeline.build(lapCount: [], clock: [], weather: [], streamStart: start),
            flags: TrackFlags.build(trackStatus: trackStatus, raceControl: [], streamStart: start, gmtOffsetSeconds: 0),
            sessionStatus: SessionStatusTimeline.build(lines: status, streamStart: start),
            missing: []
        )
    }

    static func card() -> PredictionCard {
        PredictionCard(sessionKey: "2026/test/Race/", season: 2026, title: "Test · Race", isReplay: false)
    }

    /// The whole 2026 São Paulo race: laps, positions, pits and retirements only.
    static func long() throws -> LoadedSession {
        let folder = "sp26-race-long"
        let start = Fixture.raceStart
        func stream(_ name: String) throws -> [StreamLine] { try Fixture.lines("\(folder)/\(name).jsonStream") }
        let info = try #require(TimingSessionInfo.parse(try Fixture.json("\(folder)/SessionInfo.json")))
        return LoadedSession(
            info: info,
            drivers: Drivers.parse(try Fixture.json("\(folder)/DriverList.json")),
            streamStart: start,
            positions: PositionSeries(cars: [:]),
            timing: TimingTimeline.build(lines: try stream("TimingData"), streamStart: start),
            stints: StintTimeline.build(lines: [], streamStart: start),
            header: HeaderTimeline.build(lapCount: try stream("LapCount"), clock: [], weather: [], streamStart: start),
            flags: TrackFlags.build(
                trackStatus: try stream("TrackStatus"), raceControl: try stream("RaceControlMessages"),
                streamStart: start, gmtOffsetSeconds: info.gmtOffsetSeconds),
            sessionStatus: SessionStatusTimeline.build(lines: try stream("SessionStatus"), streamStart: start),
            missing: []
        )
    }
}

@Suite struct PredictionsTests {
    typealias F = PredictionFixture

    /// A locked card with one pre-start call.
    func locked(_ kind: CallKind, _ pick: CallPick, driver: String? = nil, in session: LoadedSession) -> PredictionCard
    {
        var card = F.card()
        let start = Predictions.lightsOut(session) ?? F.lightsOut
        #expect(Predictions.make(kind, pick: pick, driver: driver, card: &card, at: start - 10_000, session: session))
        Predictions.lock(&card, at: start, session: session)
        return card
    }

    func outcome(_ card: PredictionCard, at t: UTCms, _ session: LoadedSession, index: Int = 0) -> CallOutcome {
        Predictions.outcome(card.calls[index], at: t, session: session)
    }

    // MARK: The 2026 São Paulo race

    @Test func winnerRightAtTheFlag() throws {
        let race = try F.long()
        let flag = try #require(Predictions.flag(race, upTo: .max))
        #expect(Predictions.flag(race, upTo: flag - 1) == nil)
        let leaders = race.timing.at(flag).filter { $0.value.position == 1 }.map(\.key)
        #expect(leaders.count == 1)
        let winner = try #require(leaders.first)
        let other = try #require(race.timing.at(flag).keys.sorted().first { $0 != winner })

        let right = locked(.winner, .car(winner), in: race)
        #expect(outcome(right, at: flag - 1, race) == .locked)
        #expect(outcome(right, at: flag, race) == .right(points: 5))
        let wrong = locked(.winner, .car(other), in: race)
        #expect(outcome(wrong, at: flag - 1, race) == .locked)
        #expect(outcome(wrong, at: flag, race) == .wrong)
    }

    @Test func safetyCarCallMatchesSpans() throws {
        let race = try F.long()
        let flag = try #require(Predictions.flag(race, upTo: .max))
        let start = try #require(Predictions.lightsOut(race))
        // The expected answer comes from the raw TrackStatus lines (code 4, a safety car), not from
        // `flags.spans`: any such line between lights out and the flag.
        let raw = try Fixture.lines("sp26-race-long/TrackStatus.jsonStream")
        let seen = raw.contains { l in
            let at = Fixture.raceStart + l.offsetMs
            return l.json["Status"].string == "4" && at >= start && at < flag
        }
        #expect(seen == race.flags.spans.contains { $0.kind == .safetyCar && $0.start >= start && $0.start < flag })

        let yes = locked(.safetyCar, .yesNo(true), in: race)
        let no = locked(.safetyCar, .yesNo(false), in: race)
        #expect(outcome(yes, at: flag - 1, race) == (seen ? .right(points: 2) : .locked))
        #expect(outcome(yes, at: flag, race) == (seen ? .right(points: 2) : .wrong))
        #expect(outcome(no, at: flag - 1, race) == .locked)
        #expect(outcome(no, at: flag, race) == (seen ? .wrong : .right(points: 2)))
    }

    @Test func nextToPitRightAndWrong() throws {
        let race = try F.long()
        let start = try #require(Predictions.lightsOut(race))
        let entries = RaceEvents.list(until: nil, session: race).compactMap { e -> (t: UTCms, car: String)? in
            if case .pit(let car) = e.kind { return (e.t, car) }
            return nil
        }
        #expect(entries.count >= 2)
        let first = try #require(entries.first)
        let second = entries[1]
        let other = try #require(race.timing.at(first.t).keys.sorted().first { $0 != first.car })

        var card = F.card()
        #expect(Predictions.make(.nextToPit, pick: .car(first.car), driver: nil, card: &card, at: start, session: race))
        #expect(outcome(card, at: first.t - 1, race) == .locked)
        #expect(outcome(card, at: first.t, race) == .right(points: 2))
        // Still right later: the answer is the first entry after the call, not the latest.
        #expect(outcome(card, at: second.t, race) == .right(points: 2))

        var wrong = F.card()
        #expect(Predictions.make(.nextToPit, pick: .car(other), driver: nil, card: &wrong, at: start, session: race))
        #expect(outcome(wrong, at: first.t - 1, race) == .locked)
        #expect(outcome(wrong, at: first.t, race) == .wrong)

        // A call made after the first entry waits for the next one.
        var later = F.card()
        #expect(
            Predictions.make(.nextToPit, pick: .car(first.car), driver: nil, card: &later, at: first.t, session: race))
        #expect(outcome(later, at: first.t, race) == .locked)
        let next = try #require(entries.first { $0.t > first.t })
        #expect(outcome(later, at: next.t, race) == (next.car == first.car ? .right(points: 2) : .wrong))
    }

    @Test func flagUnknownBeforeItHappens() throws {
        let race = try F.long()
        let flag = try #require(Predictions.flag(race, upTo: .max))
        #expect(Predictions.flag(race, upTo: flag - 1) == nil)
        #expect(Predictions.flag(race, upTo: flag) == flag)
        // The whole race ends at 02:29:08.339 on the stream.
        #expect(flag == Fixture.raceStart + 8_948_339)
        let synthetic = F.session()
        #expect(Predictions.flag(synthetic, upTo: F.flag - 1) == nil)
        #expect(Predictions.flag(synthetic, upTo: F.flag) == F.flag)
    }

    // MARK: Locking

    @Test func locksAtLightsOut() {
        let session = F.session()
        var card = F.card()
        #expect(
            Predictions.make(
                .winner, pick: .car("44"), driver: nil, card: &card, at: F.lightsOut - 10_000, session: session))
        #expect(card.calls[0].lockedAt == nil)
        #expect(outcome(card, at: F.lightsOut - 1, session) == .open)
        Predictions.lock(&card, at: F.lightsOut - 1, session: session)
        #expect(card.calls[0].lockedAt == nil)
        Predictions.lock(&card, at: F.lightsOut + 5_000, session: session)
        #expect(card.calls[0].lockedAt == F.lightsOut)
        #expect(outcome(card, at: F.lightsOut + 5_000, session) == .locked)
    }

    @Test func noChangeAfterLock() {
        let session = F.session()
        var card = F.card()
        // Until it locks, making it again replaces it.
        #expect(
            Predictions.make(
                .winner, pick: .car("1"), driver: nil, card: &card, at: F.lightsOut - 20_000, session: session))
        #expect(
            Predictions.make(
                .winner, pick: .car("44"), driver: nil, card: &card, at: F.lightsOut - 10_000, session: session))
        #expect(
            card.calls.count == 1 && card.calls[0].pick == .car("44") && card.calls[0].madeAt == F.lightsOut - 10_000)
        Predictions.lock(&card, at: F.lightsOut + 1, session: session)
        let locked = card
        #expect(
            !Predictions.make(
                .winner, pick: .car("1"), driver: nil, card: &card, at: F.lightsOut - 5_000, session: session))
        #expect(
            !Predictions.make(
                .winner, pick: .car("1"), driver: nil, card: &card, at: F.lightsOut + 5_000, session: session))
        Predictions.lock(&card, at: F.lightsOut + 90_000, session: session)
        #expect(card == locked)
        // Another kind is still open before lights out.
        #expect(
            Predictions.make(
                .fastestLap, pick: .car("1"), driver: nil, card: &card, at: F.lightsOut - 5_000, session: session))
    }

    @Test func rewindBeforeLightsOutKeepsLocks() {
        let session = F.session()
        var card = locked(.winner, .car("1"), in: session)
        let after = card
        let rewound = F.lightsOut - 30_000
        #expect(outcome(card, at: rewound, session) == .locked)
        #expect(!Predictions.make(.winner, pick: .car("44"), driver: nil, card: &card, at: rewound, session: session))
        Predictions.lock(&card, at: rewound, session: session)
        #expect(card == after && card.calls[0].lockedAt == F.lightsOut)
        // A new kind made while rewound is open again until the picture passes lights out.
        #expect(
            Predictions.make(.safetyCar, pick: .yesNo(true), driver: nil, card: &card, at: rewound, session: session))
        #expect(card.calls[1].lockedAt == nil)
    }

    @Test func rewindHidesResultsKeepsLocks() {
        let session = F.session()
        var card = locked(.winner, .car("1"), in: session)
        #expect(outcome(card, at: F.flag, session) == .right(points: 5))
        Predictions.settle(&card, at: F.flag, session: session)
        #expect(card.settled == ["winner": 5])
        #expect(Predictions.score(card, at: F.flag, session: session) == 5)
        // Rewound: the result is hidden and the call is still locked; the settled points stay.
        #expect(outcome(card, at: F.flag - 1, session) == .locked)
        #expect(outcome(card, at: F.lightsOut - 60_000, session) == .locked)
        #expect(Predictions.score(card, at: F.flag - 1, session: session) == 0)
        Predictions.settle(&card, at: F.flag - 1, session: session)
        #expect(card.settled == ["winner": 5] && card.calls[0].lockedAt == F.lightsOut)
    }

    @Test func noLightsOutNoPreStartCalls() {
        // A feed that joined with no "Started" in it and nothing saying it was still waiting (no
        // "Inactive"): lights out is unknown and the session may be under way, so no call (F13).
        let session = F.session(status: lines(#"00:05:00.000{"Status":"Finished"}"#))
        #expect(Predictions.lightsOut(session) == nil)
        var card = F.card()
        for kind in CallKind.allCases {
            let pick: CallPick =
                kind == .podium
                ? .podium(["1", "44", "16"])
                : kind == .safetyCar || kind == .safetyCarInTen
                    ? .yesNo(true) : kind == .myDriverFinish ? .finish(3) : .car("1")
            #expect(
                !Predictions.make(kind, pick: pick, driver: "44", card: &card, at: F.start + 1_000, session: session))
        }
        #expect(card.calls.isEmpty)
    }

    // MARK: Before the start (live joins)

    /// Every kind's pick, for the "all kinds refused" checks.
    static func pick(_ kind: CallKind) -> CallPick {
        switch kind {
        case .podium: return .podium(["1", "44", "16"])
        case .safetyCar, .safetyCarInTen: return .yesNo(true)
        case .myDriverFinish: return .finish(3)
        case .winner, .fastestLap, .nextToPit: return .car("1")
        }
    }

    /// The synthetic race with these status changes in place of its own.
    static func withStatus(_ changes: [SessionStatusTimeline.Change]) -> LoadedSession {
        var session = F.session()
        session.sessionStatus = SessionStatusTimeline(changes: changes)
        return session
    }

    @Test func liveJoinBeforeStartTakesPreStartCalls() {
        // A live feed joined before the start: its snapshot is "Inactive" and no "Started" yet.
        let session = Self.withStatus([.init(at: F.start, status: "Inactive", isSnapshot: true)])
        #expect(Predictions.lightsOut(session) == nil)
        #expect(Predictions.beforeStart(session, at: F.start + 30_000))
        #expect(!Predictions.beforeStart(session, at: F.start - 1))
        var card = F.card()
        #expect(
            Predictions.make(
                .winner, pick: .car("44"), driver: nil, card: &card, at: F.start + 30_000, session: session))
        #expect(
            Predictions.make(
                .myDriverFinish, pick: .finish(2), driver: "44", card: &card, at: F.start + 31_000,
                session: session))
        #expect(card.calls.count == 2 && card.calls.allSatisfy { $0.lockedAt == nil })
        // In-race calls wait for a known lights out.
        #expect(
            !Predictions.make(
                .nextToPit, pick: .car("1"), driver: nil, card: &card, at: F.start + 32_000,
                session: session))
        // Nothing locks without a lights out.
        Predictions.lock(&card, at: F.start + 40_000, session: session)
        #expect(card.calls.allSatisfy { $0.lockedAt == nil })
        #expect(outcome(card, at: F.start + 40_000, session) == .open)
    }

    @Test func liveJoinLocksOnceStartedArrives() {
        // The same feed once "Started" has come in: lights out is known and the calls lock at it.
        let waiting = Self.withStatus([.init(at: F.start, status: "Inactive", isSnapshot: true)])
        var card = F.card()
        #expect(
            Predictions.make(
                .winner, pick: .car("44"), driver: nil, card: &card, at: F.start + 30_000, session: waiting))
        let started = Self.withStatus([
            .init(at: F.start, status: "Inactive", isSnapshot: true),
            .init(at: F.lightsOut, status: "Started"),
        ])
        #expect(Predictions.lightsOut(started) == F.lightsOut)
        #expect(Predictions.beforeStart(started, at: F.lightsOut - 1))
        #expect(!Predictions.beforeStart(started, at: F.lightsOut))
        Predictions.lock(&card, at: F.lightsOut - 1, session: started)
        #expect(card.calls[0].lockedAt == nil)
        Predictions.lock(&card, at: F.lightsOut + 1_000, session: started)
        #expect(card.calls[0].lockedAt == F.lightsOut)
        #expect(
            !Predictions.make(
                .winner, pick: .car("1"), driver: nil, card: &card, at: F.lightsOut + 2_000, session: started))
        #expect(
            Predictions.make(
                .nextToPit, pick: .car("1"), driver: nil, card: &card, at: F.lightsOut + 2_000, session: started))
    }

    @Test func joinUnderWayRefusesEveryKind() {
        // Joined with the session already under way (the snapshot isn't "Inactive"): no lights out,
        // and no call of any kind, before or after a later change.
        let session = Self.withStatus([
            .init(at: F.start, status: "Started", isSnapshot: true),
            .init(at: F.start + 120_000, status: "Inactive"),
        ])
        #expect(Predictions.lightsOut(session) == nil)
        for t in [F.start + 1_000, F.start + 200_000] {
            #expect(!Predictions.beforeStart(session, at: t))
            var card = F.card()
            for kind in CallKind.allCases {
                #expect(
                    !Predictions.make(kind, pick: Self.pick(kind), driver: "44", card: &card, at: t, session: session))
            }
            #expect(card.calls.isEmpty)
        }
    }

    @Test func abortedThenInactiveIsNotBeforeTheStart() {
        // "Started" → "Aborted" → "Inactive": lights out is known and passed; the later "Inactive"
        // never reopens the pre-start calls.
        let session = Self.withStatus([
            .init(at: F.start, status: "Inactive"), .init(at: F.lightsOut, status: "Started"),
            .init(at: F.lightsOut + 60_000, status: "Aborted"),
            .init(at: F.lightsOut + 120_000, status: "Inactive"),
        ])
        let t = F.lightsOut + 180_000
        #expect(!Predictions.beforeStart(session, at: t))
        var card = F.card()
        for kind in CallKind.allCases where kind.isPreStart {
            #expect(!Predictions.make(kind, pick: Self.pick(kind), driver: "44", card: &card, at: t, session: session))
        }
        #expect(card.calls.isEmpty)
    }

    @Test func redFlagInactiveJoinIsNotBeforeTheStart() {
        // A live feed joined during a red flag: its snapshot is "Inactive", and the restart's
        // "Started" reads as lights out. The cars have laps done: the race is under way.
        let laps = F.timing(
            0, [("1", #""Position":"1","NumberOfLaps":12"#), ("44", #""Position":"2","NumberOfLaps":12"#)])
        var waiting = F.session(timing: [laps])
        waiting.sessionStatus = SessionStatusTimeline(changes: [
            .init(at: F.start, status: "Inactive", isSnapshot: true)
        ])
        var restarted = waiting
        restarted.sessionStatus = SessionStatusTimeline(changes: [
            .init(at: F.start, status: "Inactive", isSnapshot: true),
            .init(at: F.lightsOut, status: "Started"),
        ])
        for session in [waiting, restarted] {
            let t = F.start + 30_000
            #expect(!Predictions.beforeStart(session, at: t))
            var card = F.card()
            for kind in CallKind.allCases where kind.isPreStart {
                #expect(
                    !Predictions.make(kind, pick: Self.pick(kind), driver: "44", card: &card, at: t, session: session))
            }
            #expect(card.calls.isEmpty)
        }
    }

    @Test func emptyStatusTimelineRefuses() {
        let session = Self.withStatus([])
        #expect(!Predictions.beforeStart(session, at: F.start + 1_000))
        var card = F.card()
        for kind in CallKind.allCases {
            #expect(
                !Predictions.make(
                    kind, pick: Self.pick(kind), driver: "44", card: &card, at: F.start + 1_000,
                    session: session))
        }
        #expect(card.calls.isEmpty)
    }

    @Test func onlyRacesAndSprints() {
        for type in ["Qualifying", "Practice", "Sprint Qualifying"] {
            let session = F.session(type: type)
            var card = F.card()
            for kind in CallKind.allCases {
                let pick: CallPick =
                    kind == .podium
                    ? .podium(["1", "44", "16"])
                    : kind == .safetyCar || kind == .safetyCarInTen
                        ? .yesNo(true) : kind == .myDriverFinish ? .finish(3) : .car("1")
                #expect(
                    !Predictions.make(
                        kind, pick: pick, driver: "44", card: &card, at: F.lightsOut + 1_000, session: session))
                #expect(
                    !Predictions.make(
                        kind, pick: pick, driver: "44", card: &card, at: F.lightsOut - 1_000, session: session))
            }
            #expect(card.calls.isEmpty)
        }
        var card = F.card()
        #expect(
            Predictions.make(
                .winner, pick: .car("1"), driver: nil, card: &card, at: F.lightsOut - 1_000,
                session: F.session(type: "Race")))
    }

    @Test func noDriverNoFinishCall() {
        let session = F.session()
        var card = F.card()
        #expect(
            !Predictions.make(
                .myDriverFinish, pick: .finish(3), driver: nil, card: &card, at: F.lightsOut - 1_000, session: session))
        #expect(
            !Predictions.make(
                .myDriverFinish, pick: .finish(3), driver: "", card: &card, at: F.lightsOut - 1_000, session: session))
        #expect(card.calls.isEmpty)
        #expect(
            Predictions.make(
                .myDriverFinish, pick: .finish(3), driver: "44", card: &card, at: F.lightsOut - 1_000, session: session)
        )
        #expect(card.calls[0].driver == "44")
        // A pick that doesn't fit the kind is refused.
        #expect(
            !Predictions.make(
                .winner, pick: .yesNo(true), driver: nil, card: &card, at: F.lightsOut - 1_000, session: session))
        #expect(
            !Predictions.make(
                .podium, pick: .podium(["1", "1", "16"]), driver: nil, card: &card, at: F.lightsOut - 1_000,
                session: session))
    }

    // MARK: Scoring

    @Test func podiumPartialPoints() {
        // The podium at the flag is 1, 44, 16 (the grid order never changes).
        let session = F.session()
        func result(_ pick: [String]) -> CallOutcome {
            outcome(locked(.podium, .podium(pick), in: session), at: F.flag, session)
        }
        #expect(result(["1", "44", "16"]) == .right(points: 9))
        // Two exact places and a car that isn't on the podium: 3 + 3.
        #expect(result(["1", "44", "63"]) == .partly(points: 6))
        // One exact place and two swapped: 3 + 1 + 1.
        #expect(result(["1", "16", "44"]) == .partly(points: 5))
        #expect(result(["44", "1", "16"]) == .partly(points: 5))
        // All three on the podium but none in place: 1 + 1 + 1.
        #expect(result(["44", "16", "1"]) == .partly(points: 3))
        #expect(result(["44", "63", "81"]) == .partly(points: 1))
        #expect(result(["63", "81", "5"]) == .wrong)
        // Before the flag it is only locked.
        #expect(outcome(locked(.podium, .podium(["1", "44", "16"]), in: session), at: F.flag - 1, session) == .locked)
    }

    /// Two cars giving the same place at the flag: a retired or stopped car is left out, then the
    /// lower racing number takes it, every time (the timing is a dictionary: no order of its own).
    @Test func sharedPlaceAtTheFlagIsDeterministic() {
        let atFlag = F.timing(
            590,
            [
                ("1", #""Position":"1","Retired":true"#), ("44", #""Position":"1""#),
                ("63", #""Position":"2""#), ("16", #""Position":"2""#), ("81", #""Position":"3""#),
            ])
        let session = F.session(timing: [F.grid, atFlag])
        for _ in 0..<20 {
            #expect(outcome(locked(.winner, .car("44"), in: session), at: F.flag, session) == .right(points: 5))
            #expect(outcome(locked(.winner, .car("1"), in: session), at: F.flag, session) == .wrong)
            #expect(
                outcome(locked(.podium, .podium(["44", "16", "81"]), in: session), at: F.flag, session)
                    == .right(points: 9))
            #expect(
                outcome(locked(.podium, .podium(["44", "63", "81"]), in: session), at: F.flag, session)
                    == .partly(points: 6))
        }
    }

    /// Settling from outcomes already worked out gives what settling at `t` gives.
    @Test func settleFromOutcomesMatchesSettleAtT() {
        let session = F.session()
        var card = F.card()
        #expect(
            Predictions.make(
                .podium, pick: .podium(["1", "44", "63"]), driver: nil, card: &card,
                at: F.lightsOut - 10_000, session: session))
        #expect(
            Predictions.make(
                .safetyCar, pick: .yesNo(false), driver: nil, card: &card,
                at: F.lightsOut - 5_000, session: session))
        Predictions.lock(&card, at: F.lightsOut, session: session)
        for t in [F.lightsOut + 1_000, F.flag] {
            var a = card
            var b = card
            Predictions.settle(&a, at: t, session: session)
            var outcomes: [String: CallOutcome] = [:]
            for call in b.calls { outcomes[call.id] = Predictions.outcome(call, at: t, session: session) }
            Predictions.settle(&b, outcomes: outcomes)
            #expect(a == b, "t \(t)")
        }
        var settled = card
        Predictions.settle(&settled, at: F.flag, session: session)
        #expect(settled.settled == ["podium": 6, "safetyCar": 2])
    }

    @Test func fastestLapAtTheFlag() {
        func lap(_ car: String, _ time: String) -> String {
            #""LastLapTime":{"Value":"\#(time)","OverallFastest":true}"#
        }
        let session = F.session(timing: [
            F.grid,
            F.timing(180, [("44", lap("44", "1:20.000"))]),
            F.timing(300, [("1", lap("1", "1:19.000"))]),
            // After the flag: 16's lap doesn't count.
            F.timing(630, [("16", lap("16", "1:18.000"))]),
        ])
        let one = locked(.fastestLap, .car("1"), in: session)
        #expect(outcome(one, at: F.flag - 1, session) == .locked)
        #expect(outcome(one, at: F.flag, session) == .right(points: 3))
        #expect(outcome(one, at: F.flag + 60_000, session) == .right(points: 3))
        #expect(outcome(locked(.fastestLap, .car("44"), in: session), at: F.flag, session) == .wrong)
        #expect(outcome(locked(.fastestLap, .car("16"), in: session), at: F.flag + 60_000, session) == .wrong)
    }

    @Test func myDriverExactWithinTwoAndOut() {
        // 44 is P2 at the flag; 81 retires at 00:08:00 and is classified "Out"; 63 is stopped.
        let session = F.session(timing: [
            F.grid,
            F.timing(480, [("81", #""Retired":true"#)]),
            F.timing(500, [("63", #""Stopped":true"#)]),
        ])
        func result(_ driver: String, _ pick: Int?) -> CallOutcome {
            outcome(locked(.myDriverFinish, .finish(pick), driver: driver, in: session), at: F.flag, session)
        }
        #expect(result("44", 2) == .right(points: 3))
        #expect(result("44", 4) == .partly(points: 1))
        #expect(result("44", 1) == .partly(points: 1))
        #expect(result("44", 5) == .wrong)
        #expect(result("44", nil) == .wrong)
        #expect(result("81", nil) == .right(points: 3))
        #expect(result("63", nil) == .right(points: 3))
        // Retired: its stale position (5) is not a finish.
        #expect(result("81", 5) == .wrong)
        #expect(result("81", 4) == .wrong)
        #expect(
            outcome(locked(.myDriverFinish, .finish(2), driver: "44", in: session), at: F.flag - 1, session) == .locked)
    }

    @Test func vscIsNotSafetyCar() {
        let session = F.session(
            trackStatus: lines(
                #"00:03:00.000{"Status":"6"}"#, #"00:04:00.000{"Status":"7"}"#,
                #"00:04:10.000{"Status":"1"}"#))
        let yes = locked(.safetyCar, .yesNo(true), in: session)
        let no = locked(.safetyCar, .yesNo(false), in: session)
        #expect(outcome(yes, at: F.start + 200_000, session) == .locked)
        #expect(outcome(yes, at: F.flag, session) == .wrong)
        #expect(outcome(no, at: F.flag, session) == .right(points: 2))
        // Nor does a VSC answer "Safety car in the next 10 laps?".
        var card = F.card()
        #expect(
            Predictions.make(
                .safetyCarInTen, pick: .yesNo(true), driver: nil, card: &card, at: F.lightsOut + 1_000, session: session
            ))
        #expect(outcome(card, at: F.start + 250_000, session) == .locked)
        #expect(outcome(card, at: F.flag, session) == .wrong)
    }

    @Test func safetyCarYesRightAtTheFirstSpan() {
        // One before lights out (00:00:30 to 00:00:50) doesn't count; the first after does (00:03:00).
        let session = F.session(
            trackStatus: lines(
                #"00:00:30.000{"Status":"4"}"#, #"00:00:50.000{"Status":"1"}"#,
                #"00:03:00.000{"Status":"4"}"#, #"00:04:00.000{"Status":"1"}"#))
        let sc = F.start + 180_000
        let yes = locked(.safetyCar, .yesNo(true), in: session)
        #expect(outcome(yes, at: sc - 1, session) == .locked)
        #expect(outcome(yes, at: sc, session) == .right(points: 2))
        #expect(outcome(yes, at: F.flag, session) == .right(points: 2))
        let no = locked(.safetyCar, .yesNo(false), in: session)
        #expect(outcome(no, at: sc, session) == .locked)
        #expect(outcome(no, at: F.flag - 1, session) == .locked)
        #expect(outcome(no, at: F.flag, session) == .wrong)
        // With only the one before lights out, "no" is right.
        let early = F.session(trackStatus: lines(#"00:00:30.000{"Status":"4"}"#, #"00:00:50.000{"Status":"1"}"#))
        #expect(outcome(locked(.safetyCar, .yesNo(false), in: early), at: F.flag, early) == .right(points: 2))
        #expect(outcome(locked(.safetyCar, .yesNo(true), in: early), at: F.flag, early) == .wrong)
    }

    // MARK: In-race calls

    /// 20 pit entries are too many; two stops: 16 at 00:03:00 (out 00:03:20), 63 at 00:06:00.
    static let stops: [StreamLine] = [
        F.grid,
        F.timing(180, [("16", #""InPit":true"#)]), F.timing(200, [("16", #""InPit":false,"PitOut":true"#)]),
        F.timing(360, [("63", #""InPit":true"#)]), F.timing(380, [("63", #""InPit":false,"PitOut":true"#)]),
    ]

    @Test func nextToPitVoidWithoutPit() {
        let session = F.session()
        var card = F.card()
        #expect(
            Predictions.make(
                .nextToPit, pick: .car("16"), driver: nil, card: &card, at: F.lightsOut + 10_000, session: session))
        #expect(outcome(card, at: F.flag - 1, session) == .locked)
        #expect(outcome(card, at: F.flag, session) == .void)
        Predictions.settle(&card, at: F.flag, session: session)
        #expect(card.settled[card.calls[0].id] == 0)
    }

    @Test func oneOpenNextToPitAtATime() {
        let session = F.session(timing: Self.stops)
        var card = F.card()
        // Not before lights out, and not after the flag.
        #expect(
            !Predictions.make(
                .nextToPit, pick: .car("16"), driver: nil, card: &card, at: F.lightsOut - 1, session: session))
        #expect(!Predictions.make(.nextToPit, pick: .car("16"), driver: nil, card: &card, at: F.flag, session: session))
        #expect(
            Predictions.make(
                .nextToPit, pick: .car("16"), driver: nil, card: &card, at: F.lightsOut + 5_000, session: session))
        #expect(card.calls[0].lockedAt == F.lightsOut + 5_000)
        // One is open: a second is refused, whatever the pick.
        #expect(
            !Predictions.make(
                .nextToPit, pick: .car("63"), driver: nil, card: &card, at: F.lightsOut + 6_000, session: session))
        // 16 pits at 00:03:00: the call is resolved, so a new one can be made.
        #expect(outcome(card, at: F.start + 180_000, session) == .right(points: 2))
        #expect(
            Predictions.make(
                .nextToPit, pick: .car("63"), driver: nil, card: &card, at: F.start + 190_000, session: session))
        #expect(card.calls.count == 2)
        // The other kind is independent.
        #expect(
            Predictions.make(
                .safetyCarInTen, pick: .yesNo(false), driver: nil, card: &card, at: F.start + 191_000, session: session)
        )
        // Rewound to before the first call, the first is open (hidden), so no new one either.
        #expect(
            !Predictions.make(
                .nextToPit, pick: .car("1"), driver: nil, card: &card, at: F.lightsOut + 2_000, session: session))
    }

    @Test func repeatedNextToPitKeepsBothSettled() {
        let session = F.session(timing: Self.stops)
        var card = F.card()
        #expect(
            Predictions.make(
                .nextToPit, pick: .car("16"), driver: nil, card: &card, at: F.lightsOut + 5_000, session: session))
        #expect(
            Predictions.make(
                .nextToPit, pick: .car("63"), driver: nil, card: &card, at: F.start + 190_000, session: session))
        #expect(card.calls[0].id != card.calls[1].id)
        #expect(card.calls[0].id == "nextToPit@\(F.lightsOut + 5_000)")
        Predictions.settle(&card, at: F.start + 359_999, session: session)
        #expect(card.settled == [card.calls[0].id: 2])
        Predictions.settle(&card, at: F.start + 360_000, session: session)
        #expect(card.settled == [card.calls[0].id: 2, card.calls[1].id: 2])
        #expect(Predictions.score(card, at: F.start + 360_000, session: session) == 4)
        #expect(Predictions.score(card, at: F.start + 270_000, session: session) == 2)
    }

    /// The leader (car 1) finishes lap k at lights out + 20 s * k, k = 1...20.
    static func laps(trackStatus: [StreamLine]) -> LoadedSession {
        F.session(
            timing: [F.grid] + (1...20).map { F.timing(60 + 20 * $0, [("1", #""NumberOfLaps":\#($0)"#)]) },
            trackStatus: trackStatus)
    }

    @Test func safetyCarInTenWindow() {
        let t0 = F.lightsOut
        func call(_ yes: Bool, _ session: LoadedSession, at t: UTCms = t0 + 5_000) -> PredictionCard {
            var card = F.card()
            #expect(
                Predictions.make(.safetyCarInTen, pick: .yesNo(yes), driver: nil, card: &card, at: t, session: session))
            return card
        }
        // No safety car: lap 1 is in progress at +5 s, so the window ends as the leader finishes lap 10 (+200 s).
        let none = Self.laps(trackStatus: [])
        let noSC = call(false, none)
        #expect(noSC.calls[0].startLap == 1)
        #expect(outcome(noSC, at: t0 + 199_999, none) == .locked)
        #expect(outcome(noSC, at: t0 + 200_000, none) == .right(points: 2))
        #expect(outcome(call(true, none), at: t0 + 200_000, none) == .wrong)

        // A safety car at +100 s: "yes" is right the moment it comes, "no" wrong.
        let during = Self.laps(trackStatus: lines(#"00:02:40.000{"Status":"4"}"#, #"00:03:20.000{"Status":"1"}"#))
        #expect(outcome(call(true, during), at: t0 + 99_999, during) == .locked)
        #expect(outcome(call(true, during), at: t0 + 100_000, during) == .right(points: 2))
        #expect(outcome(call(false, during), at: t0 + 100_000, during) == .wrong)

        // After the window (+250 s): the call resolved at lap 10, before it.
        let after = Self.laps(trackStatus: lines(#"00:05:10.000{"Status":"4"}"#, #"00:05:40.000{"Status":"1"}"#))
        #expect(outcome(call(false, after), at: t0 + 200_000, after) == .right(points: 2))
        #expect(outcome(call(true, after), at: t0 + 200_000, after) == .wrong)
        #expect(outcome(call(true, after), at: t0 + 260_000, after) == .wrong)

        // One already out when the call was made isn't "the next one".
        let before = Self.laps(trackStatus: lines(#"00:01:10.000{"Status":"4"}"#, #"00:01:50.000{"Status":"1"}"#))
        let late = call(true, before, at: t0 + 30_000)
        #expect(outcome(late, at: t0 + 100_000, before) == .locked)
        #expect(outcome(late, at: t0 + 230_000, before) == .wrong)

        // Made later in the race: the ten laps count from the lap in progress then (3 done: lap 4 to 13).
        let mid = call(true, none, at: t0 + 65_000)
        #expect(mid.calls[0].startLap == 4)
        #expect(outcome(mid, at: t0 + 259_999, none) == .locked)
        #expect(outcome(mid, at: t0 + 260_000, none) == .wrong)

        // The flag ends it too, when the race is shorter than ten laps: here the flag at +540 s.
        let short = F.session(timing: [F.grid, F.timing(80, [("1", #""NumberOfLaps":1"#)])])
        let end = call(false, short)
        #expect(outcome(end, at: F.flag - 1, short) == .locked)
        #expect(outcome(end, at: F.flag, short) == .right(points: 2))
    }

    // MARK: Season

    @Test func seasonTotals() {
        func card(_ key: String, _ season: Int?, _ settled: [String: Int], replay: Bool = false) -> PredictionCard {
            PredictionCard(sessionKey: key, season: season, title: key, isReplay: replay, settled: settled)
        }
        let cards = [
            card("a", 2025, ["winner": 5, "podium": 7]), card("b", 2026, ["winner": 5]),
            card("c", 2026, ["fastestLap": 3, "safetyCar": 0], replay: true), card("d", nil, ["winner": 5]),
        ]
        let totals = Predictions.seasonTotals(cards)
        #expect(totals.map(\.season) == [2026, 2025])
        #expect(totals.map(\.points) == [8, 12])
        #expect(totals[0].cards.map(\.sessionKey) == ["b", "c"])
        #expect(totals[1].cards.map(\.sessionKey) == ["a"])
        #expect(Predictions.seasonTotals([]).isEmpty)
    }

    // MARK: Values

    @Test func callIdsAndCoding() throws {
        #expect(Call(kind: .winner, pick: .car("1"), madeAt: 5).id == "winner")
        #expect(Call(kind: .myDriverFinish, pick: .finish(nil), madeAt: 5, driver: "44").id == "myDriverFinish")
        #expect(Call(kind: .nextToPit, pick: .car("1"), madeAt: 5).id == "nextToPit@5")
        #expect(Call(kind: .safetyCarInTen, pick: .yesNo(true), madeAt: 7).id == "safetyCarInTen@7")
        #expect(
            CallKind.allCases.filter(\.isPreStart).map(\.rawValue)
                == ["winner", "podium", "fastestLap", "safetyCar", "myDriverFinish"])
        let picks: [CallPick] = [.car("12"), .podium(["1", "2", "3"]), .yesNo(false), .finish(4), .finish(nil)]
        for pick in picks {
            let data = try JSONEncoder().encode(pick)
            #expect(try JSONDecoder().decode(CallPick.self, from: data) == pick)
        }
        #expect(Predictions.winnerPoints == 5 && Predictions.podiumExact == 3 && Predictions.podiumNear == 1)
        #expect(Predictions.fastestLapPoints == 3 && Predictions.safetyCarPoints == 2 && Predictions.finishExact == 3)
        #expect(
            Predictions.finishNear == 1 && Predictions.nextToPitPoints == 2 && Predictions.safetyCarInTenPoints == 2)
        #expect(Predictions.tenLaps == 10)
    }

    // MARK: Store

    @Test func storeRoundTripAndClear() {
        let memory = MemoryStore()
        let store = PredictionStore(store: memory)
        #expect(store.all().isEmpty && store.card(sessionKey: "a") == nil)
        var a = PredictionCard(
            sessionKey: "2026/a/Race/", season: 2026, title: "A", isReplay: false,
            calls: [
                Call(kind: .winner, pick: .car("1"), madeAt: 5, lockedAt: 9),
                Call(kind: .myDriverFinish, pick: .finish(nil), madeAt: 6, driver: "44"),
                Call(kind: .safetyCarInTen, pick: .yesNo(true), madeAt: 7, lockedAt: 7, startLap: 3),
            ],
            settled: ["winner": 5])
        let b = PredictionCard(sessionKey: "2025/b/Race/", season: 2025, title: "B", isReplay: true)
        store.save(a)
        store.save(b)
        #expect(store.card(sessionKey: a.sessionKey) == a)
        #expect(store.all() == [a, b])
        // Saving again updates in place, keeping the order.
        a.settled["safetyCarInTen@7"] = 2
        store.save(a)
        #expect(store.all() == [a, b])
        // A second store over the same values reads the same.
        #expect(PredictionStore(store: memory).all() == [a, b])
        store.clear()
        #expect(store.all().isEmpty && store.card(sessionKey: a.sessionKey) == nil)
        #expect(memory.data(forKey: PredictionStore.indexKey) == nil)
        #expect(memory.data(forKey: PredictionStore.cardKey(a.sessionKey)) == nil)
        // Usable again after clearing.
        store.save(b)
        #expect(store.all() == [b])
    }

    @Test func corruptStoreReadsEmpty() {
        let memory = MemoryStore()
        let store = PredictionStore(store: memory)
        let good = PredictionCard(sessionKey: "good", season: 2026, title: "G", isReplay: false)
        store.save(good)
        store.save(PredictionCard(sessionKey: "bad", season: 2026, title: "B", isReplay: false))
        // One card unreadable: it is left out, the other stays.
        memory.set(Data("not json".utf8), forKey: PredictionStore.cardKey("bad"))
        #expect(store.card(sessionKey: "bad") == nil)
        #expect(store.all() == [good])
        // The index unreadable: nothing is listed, and the cards can still be read by key.
        memory.set(Data("{".utf8), forKey: PredictionStore.indexKey)
        #expect(store.all().isEmpty)
        #expect(store.card(sessionKey: "good") == good)
        store.clear()
        #expect(memory.data(forKey: PredictionStore.indexKey) == nil)
        // A card saved over a bad index starts a new one.
        memory.set(Data("[1,2]".utf8), forKey: PredictionStore.indexKey)
        store.save(good)
        #expect(store.all() == [good])
    }

    @Test func replayFlagKept() {
        let store = PredictionStore(store: MemoryStore())
        let replay = PredictionCard(sessionKey: "r", season: 2026, title: "R", isReplay: true, settled: ["winner": 5])
        let live = PredictionCard(sessionKey: "l", season: 2026, title: "L", isReplay: false, settled: ["winner": 5])
        store.save(replay)
        store.save(live)
        #expect(store.card(sessionKey: "r")?.isReplay == true && store.card(sessionKey: "l")?.isReplay == false)
        let totals = Predictions.seasonTotals(store.all())
        #expect(totals.count == 1 && totals[0].points == 10)
        // A season total can be read with or without replays.
        #expect(totals[0].cards.filter { !$0.isReplay }.map(\.sessionKey) == ["l"])
    }

    @Test func predictionTexts() {
        #expect(PredictionText.title == "Predictions")
        #expect(PredictionText.yourCalls == "Your calls")
        #expect(PredictionText.winner == "Winner")
        #expect(PredictionText.podium == "Podium")
        #expect(PredictionText.fastestLap == "Fastest lap")
        #expect(PredictionText.safetyCar == "Safety car?")
        #expect(PredictionText.nextToPit == "Next to pit")
        #expect(PredictionText.safetyCarInTen == "Safety car in the next 10 laps?")
        #expect(PredictionText.locksAtLightsOut == "Locks at lights out")
        #expect(PredictionText.locked == "Locked")
        #expect(PredictionText.replay == "Replay")
        #expect(PredictionText.staysOnPhone == "Your calls stay on this iPhone.")
        #expect(PredictionText.clear == "Clear my calls")
        #expect(PredictionText.out == "Out")
        #expect(PredictionText.yes == "Yes")
        #expect(PredictionText.no == "No")
        #expect(PredictionText.points(0) == "0 points")
        #expect(PredictionText.points(1) == "1 point")
        #expect(PredictionText.points(12) == "12 points")
        #expect(PredictionText.finishes(tla: "NOR") == "NOR finishes")
    }
}
