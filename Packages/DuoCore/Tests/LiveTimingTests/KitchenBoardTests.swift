import F1TV
import Foundation
import Testing

@testable import LiveTiming

/// Sessions for the board's tests. The São Paulo race-long slice has only TrackStatus codes 1 and
/// 2 (no safety car, VSC or red), so those come from lines written here; everything else is read
/// from the committed fixtures, with the expected values taken from their raw lines, not from
/// `TrackFlags`.
private enum KitchenFixture {
    static let start: UTCms = 1_000_000

    static func session(
        type: String = "Race", timing: [StreamLine] = [], track: [StreamLine] = [],
        raceControl: [StreamLine] = [], status: [StreamLine] = [], snapshots: Set<Int> = [],
        lapCount: [StreamLine] = [], clock: [StreamLine] = [],
        drivers: [String: DriverInfo] = [:], stints: [StreamLine] = []
    ) -> LoadedSession {
        LoadedSession(
            info: TimingSessionInfo(
                key: 1, name: type, type: type, path: "x/", start: start, gmtOffsetSeconds: 0,
                circuitKey: 14, meetingName: "Test", year: 2026),
            drivers: drivers,
            streamStart: start,
            positions: PositionSeries(cars: [:]),
            timing: TimingTimeline.build(lines: timing, streamStart: start),
            stints: StintTimeline.build(lines: stints, streamStart: start),
            header: HeaderTimeline.build(lapCount: lapCount, clock: clock, weather: [], streamStart: start),
            flags: TrackFlags.build(
                trackStatus: track, raceControl: raceControl, streamStart: start, gmtOffsetSeconds: 0),
            sessionStatus: SessionStatusTimeline.build(lines: status, streamStart: start, snapshotLines: snapshots),
            missing: []
        )
    }

    /// `sp26-quali-long` as `CompanionEventsTests` builds it: no TimingData.
    static func qualiLong() throws -> LoadedSession {
        let folder = "sp26-quali-long"
        let start = Fixture.qualiStart
        func stream(_ name: String) throws -> [StreamLine] { try Fixture.lines("\(folder)/\(name).jsonStream") }
        let info = try #require(TimingSessionInfo.parse(try Fixture.json("\(folder)/SessionInfo.json")))
        return LoadedSession(
            info: info, drivers: Drivers.parse(try Fixture.json("\(folder)/DriverList.json")), streamStart: start,
            positions: PositionSeries(cars: [:]), timing: TimingTimeline.build(lines: [], streamStart: start),
            stints: StintTimeline.build(lines: [], streamStart: start),
            header: HeaderTimeline.build(lapCount: [], clock: [], weather: [], streamStart: start),
            flags: TrackFlags.build(
                trackStatus: try stream("TrackStatus"), raceControl: try stream("RaceControlMessages"),
                streamStart: start, gmtOffsetSeconds: info.gmtOffsetSeconds),
            sessionStatus: SessionStatusTimeline.build(lines: try stream("SessionStatus"), streamStart: start),
            missing: [])
    }

    /// A fixture's race control messages as written: when, and which flag.
    static func rawMessages(_ path: String) throws -> [(utc: UTCms, flag: String)] {
        try Fixture.lines(path).flatMap { line in
            F1Values.ordered(line.json["Messages"]).compactMap { m -> (UTCms, String)? in
                guard let utc = F1Values.utc(m["Utc"].string) else { return nil }
                return (utc, m["Flag"].string)
            }
        }
    }

    /// Each RED flag until the next GREEN or CHEQUERED flag, read off the raw lines.
    static func redPeriods(_ messages: [(utc: UTCms, flag: String)]) -> [(start: UTCms, end: UTCms)] {
        var out: [(UTCms, UTCms)] = []
        var since: UTCms?
        for m in messages {
            if m.flag == "RED" {
                if since == nil { since = m.utc }
            } else if m.flag == "GREEN" || m.flag == "CHEQUERED", let s = since {
                out.append((s, m.utc))
                since = nil
            }
        }
        return out
    }

    /// Seven to ten cars' worth of timing: car `numbers[i]` is in P(i + 1), `GapToLeader` "+i.500".
    static func cars(_ numbers: [String]) -> (timing: [StreamLine], drivers: [String: DriverInfo]) {
        let body = numbers.enumerated().map { i, n in
            #""\#(n)":{"Position":"\#(i + 1)","GapToLeader":"\#(i == 0 ? "" : "+\(i).500")"}"#
        }.joined(separator: ",")
        var drivers: [String: DriverInfo] = [:]
        for n in numbers {
            drivers[n] = DriverInfo(
                number: n, tla: "D\(n)", firstName: "A", lastName: "N\(n)", teamName: "T", teamColour: "112233")
        }
        return ([line(#"00:00:01.000{"Lines":{"# + body + "}}")], drivers)
    }
}

@Suite struct KitchenBoardTests {
    static let s = KitchenFixture.start

    // MARK: Flag colours on the real fixtures

    @Test func raceYellowsTurnBoardYellow() throws {
        let session = try RadioRaceTests.longRace()
        let track = try Fixture.lines("sp26-race-long/TrackStatus.jsonStream")
        let stamp = { (l: StreamLine) in F1Values.add(Fixture.raceStart, l.offsetMs) }
        // The slice has no red flag, so none can cover a yellow.
        let raw = try KitchenFixture.rawMessages("sp26-race-long/RaceControlMessages.jsonStream")
        #expect(KitchenFixture.redPeriods(raw).isEmpty)
        #expect(!raw.contains { $0.flag == "RED" })

        let yellowIndices = track.indices.filter { [2, 4, 6, 7].contains(track[$0].json["Status"].int) }
        let yellows = try #require(yellowIndices.isEmpty ? nil : yellowIndices)
        #expect(yellows.count == 7)
        for i in yellows {
            let t = stamp(track[i]) + 1
            #expect(KitchenBoard.flag(at: t, session: session) == .yellow)
            #expect(KitchenBoard.flag(at: t, session: session).colour == .yellow)
            let clear = try #require(track[(i + 1)...].first { $0.json["Status"].int == 1 })
            let after = KitchenBoard.flag(at: stamp(clear) + 1, session: session)
            #expect(after.colour == .black)
            #expect([BoardFlag.green, .chequered].contains(after))
        }
    }

    @Test func qualiRedFlagsTurnBoardRed() throws {
        let session = try KitchenFixture.qualiLong()
        let raw = try KitchenFixture.rawMessages("sp26-quali-long/RaceControlMessages.jsonStream")
        let periods = KitchenFixture.redPeriods(raw)
        // The spec expects two: the Q1 red flag and the Q2 one.
        #expect(periods.count == 2)
        #expect(periods.map(\.start) == [F1Values.utc("2026-11-07T18:02:23")!, F1Values.utc("2026-11-07T20:03:18")!])
        #expect(periods.map(\.end) == [F1Values.utc("2026-11-07T19:26:00")!, F1Values.utc("2026-11-07T20:14:00")!])
        // The red flag is out until the green light, however TrackStatus moves meanwhile.
        let track = try Fixture.lines("sp26-quali-long/TrackStatus.jsonStream")
        var clearsInside = 0
        for p in periods {
            #expect(KitchenBoard.flag(at: p.start - 1, session: session) != .red)
            #expect(KitchenBoard.flag(at: p.start + 1, session: session) == .red)
            #expect(KitchenBoard.flag(at: p.start + 1, session: session).colour == .red)
            #expect(KitchenBoard.flag(at: p.end - 1, session: session) == .red)
            #expect(KitchenBoard.flag(at: p.end + 1, session: session) != .red)
            for l in track where l.json["Status"].int == 1 {
                let at = F1Values.add(Fixture.qualiStart, l.offsetMs)
                if at > p.start, at < p.end {
                    clearsInside += 1
                    #expect(KitchenBoard.flag(at: at + 1, session: session) == .red)
                }
            }
        }
        #expect(clearsInside >= 2)
    }

    @Test func boardFollowsPictureTimeBackward() throws {
        let session = try KitchenFixture.qualiLong()
        let red = F1Values.utc("2026-11-07T18:02:23")!
        let inside = KitchenBoard.state(at: red + 60_000, session: session, favourite: nil)
        #expect(inside.flag == .red)
        // Asked again for an earlier moment, the board is not red: it keeps nothing from before.
        let before = KitchenBoard.state(at: red - 60_000, session: session, favourite: nil)
        #expect(before.flag != .red)
        let insideAgain = KitchenBoard.state(at: red + 60_000, session: session, favourite: nil)
        #expect(insideAgain == inside)
    }

    // MARK: Flag colours on lines written here

    private func trackLines(_ codes: [(String, Int)]) -> [StreamLine] {
        codes.map { line($0.0 + #"{"Status":""# + String($0.1) + #""}"#) }
    }

    @Test func trackStatusCodesMapToBoardFlags() {
        let track = trackLines([
            ("00:01:00.000", 2), ("00:02:00.000", 1), ("00:03:00.000", 4), ("00:04:00.000", 1),
            ("00:05:00.000", 6), ("00:06:00.000", 7), ("00:07:00.000", 1), ("00:08:00.000", 5),
        ])
        let session = KitchenFixture.session(track: track)
        func flag(_ minute: Int64) -> BoardFlag {
            KitchenBoard.flag(at: Self.s + minute * 60_000 + 1, session: session)
        }
        #expect(flag(0) == .green)
        #expect(flag(1) == .yellow)
        #expect(flag(2) == .green)
        #expect(flag(3) == .safetyCar)
        #expect(flag(4) == .green)
        #expect(flag(5) == .vsc)
        #expect(flag(6) == .vsc) // 7: VSC ending
        #expect(flag(7) == .green)
        #expect(flag(8) == .red)
        #expect(flag(1).colour == .yellow)
        #expect(flag(3).colour == .yellow)
        #expect(flag(5).colour == .yellow)
        #expect(flag(8).colour == .red)
        #expect(flag(2).colour == .black)
    }

    @Test func safetyCarInThisLapIsSafetyCar() {
        let track = trackLines([("00:01:00.000", 4)])
        let rc = [line(#"00:02:00.000{"Messages":{"1":{"Category":"SafetyCar","Message":"SAFETY CAR IN THIS LAP"}}}"#)]
        let session = KitchenFixture.session(track: track, raceControl: rc)
        // The track's own state is the in-this-lap one by then; the board still says safety car.
        #expect(session.flags.at(Self.s + 150_000).status == .safetyCarInThisLap)
        #expect(KitchenBoard.flag(at: Self.s + 150_000, session: session) == .safetyCar)
        #expect(KitchenBoard.flag(at: Self.s + 90_000, session: session) == .safetyCar)
    }

    @Test func raceControlRedFlagIsRedWithoutTrackStatus() {
        let rc = [
            line(
                #"00:02:00.000{"Messages":{"1":{"Category":"Flag","Flag":"RED","Scope":"Track","Message":"RED FLAG"}}}"#
            ),
            line(
                #"00:09:00.000{"Messages":{"2":{"Category":"Flag","Flag":"GREEN","Scope":"Track","Message":"GREEN LIGHT"}}}"#
            ),
        ]
        let session = KitchenFixture.session(raceControl: rc)
        #expect(KitchenBoard.flag(at: Self.s + 119_999, session: session) == .green)
        #expect(KitchenBoard.flag(at: Self.s + 120_001, session: session) == .red)
        #expect(KitchenBoard.flag(at: Self.s + 540_001, session: session) == .green)
    }

    @Test func chequeredAfterFinished() {
        let status = [
            line(#"00:00:10.000{"Status":"Started"}"#), line(#"00:30:00.000{"Status":"Finished"}"#),
            line(#"00:35:00.000{"Status":"Finalised"}"#), line(#"00:40:00.000{"Status":"Ends"}"#),
        ]
        let session = KitchenFixture.session(status: status)
        #expect(KitchenBoard.flag(at: Self.s + 1_799_999, session: session) == .green)
        for ms: Int64 in [1_800_000, 2_100_000, 2_400_000] {
            #expect(KitchenBoard.flag(at: Self.s + ms, session: session) == .chequered)
        }
        #expect(KitchenBoard.flag(at: Self.s + 2_100_000, session: session).colour == .black)
        // Red beats it: a red flag out on the track while the session reads Finished.
        let red = KitchenFixture.session(track: trackLines([("00:31:00.000", 5)]), status: status)
        #expect(KitchenBoard.flag(at: Self.s + 1_800_000, session: red) == .chequered)
        #expect(KitchenBoard.flag(at: Self.s + 1_860_001, session: red) == .red)
        // Yellow does not: a yellow after the flag is still the chequered flag.
        let yellow = KitchenFixture.session(track: trackLines([("00:31:00.000", 2)]), status: status)
        #expect(KitchenBoard.flag(at: Self.s + 1_860_001, session: yellow) == .chequered)
    }

    // MARK: Rows and lines

    @Test func rowsTopTenThenYou() {
        let numbers = (0..<12).map { String($0 * 3 + 1) } // 1, 4, ..., 34: not equal to the positions
        let (timing, drivers) = KitchenFixture.cars(numbers)
        let stints = [line(#"00:00:01.000{"Lines":{"1":{"Stints":[{"Compound":"MEDIUM","TotalLaps":3}]}}}"#)]
        let session = KitchenFixture.session(timing: timing, drivers: drivers, stints: stints)
        let t = Self.s + 5_000

        let p12 = KitchenBoard.state(at: t, session: session, favourite: "34")
        #expect(p12.rows.count == 11)
        #expect(p12.rows.map(\.position) == Array(1...10).map { Optional($0) } + [12])
        #expect(p12.rows.last?.isYou == true)
        #expect(p12.rows.last?.number == "34")
        #expect(p12.rows.dropLast().allSatisfy { !$0.isYou })
        #expect(p12.you == p12.rows.last)
        #expect(p12.rows.first?.tla == "D1")
        #expect(p12.rows.first?.teamColour == "112233")
        #expect(p12.rows.first?.tyre == "M")
        #expect(p12.rows[1].tyre == nil)
        #expect(p12.rows[2].gap == "+2.500")
        #expect(p12.leader?.number == "1")
        #expect(p12.leader?.position == 1)

        let p4 = KitchenBoard.state(at: t, session: session, favourite: "10")
        #expect(p4.rows.count == 10)
        #expect(p4.rows.filter(\.isYou).map(\.position) == [4])
        #expect(p4.you?.number == "10")

        let none = KitchenBoard.state(at: t, session: session, favourite: nil)
        #expect(none.rows.count == 10)
        #expect(none.you == nil)
        #expect(none.rows.allSatisfy { !$0.isYou })
        // A favourite who is not on the grid adds nothing.
        let absent = KitchenBoard.state(at: t, session: session, favourite: "99")
        #expect(absent.rows.count == 10)
        #expect(absent.you == nil)
    }

    @Test func lapLineRaceOnly() {
        let lap = [line(#"00:00:01.000{"CurrentLap":23,"TotalLaps":71}"#)]
        let clock = [line(#"00:00:01.000{"Remaining":"00:12:34","Extrapolating":false}"#)]
        let race = KitchenFixture.session(type: "Race", lapCount: lap, clock: clock)
        let r = KitchenBoard.state(at: Self.s + 5_000, session: race, favourite: nil)
        #expect(r.lapLine == "LAP 23/71")
        #expect(r.clockLine == nil)
        // Qualifying has no lap, even with LapCount lines in the data: the session clock instead.
        let quali = KitchenFixture.session(type: "Qualifying", lapCount: lap, clock: clock)
        let q = KitchenBoard.state(at: Self.s + 5_000, session: quali, favourite: nil)
        #expect(q.lapLine == nil)
        #expect(q.clockLine == "12:34")
        // A race before its first lap has no lap line.
        #expect(
            KitchenBoard.state(at: Self.s, session: KitchenFixture.session(type: "Race", lapCount: lap), favourite: nil)
                .lapLine == nil)
    }

    @Test func lapLineOnTheRealRace() throws {
        let session = try RadioRaceTests.longRace()
        let state = KitchenBoard.state(at: RadioRaceTests.started + 3_600_000, session: session, favourite: nil)
        let line = try #require(state.lapLine)
        #expect(line.hasPrefix("LAP "))
        #expect(line.hasSuffix("/71"))
        #expect(state.clockLine == nil)
    }

    @Test func dimsTenMinutesAfterFlag() throws {
        let status = [line(#"00:00:10.000{"Status":"Started"}"#), line(#"00:30:00.000{"Status":"Finished"}"#)]
        let session = KitchenFixture.session(status: status)
        let flag = try #require(SessionFlag.time(session))
        #expect(flag == Self.s + 1_800_000)
        #expect(KitchenBoard.sleepAfterFlagMs == 600_000)
        #expect(!KitchenBoard.state(at: Self.s + 60_000, session: session, favourite: nil).dimmed)
        #expect(!KitchenBoard.state(at: flag, session: session, favourite: nil).dimmed)
        #expect(!KitchenBoard.state(at: flag + 599_999, session: session, favourite: nil).dimmed)
        #expect(KitchenBoard.state(at: flag + 600_000, session: session, favourite: nil).dimmed)
        // No finish, no dimming.
        let running = KitchenFixture.session(status: [line(#"00:00:10.000{"Status":"Started"}"#)])
        #expect(!KitchenBoard.state(at: Self.s + 9_000_000, session: running, favourite: nil).dimmed)
    }

    // MARK: SessionFlag

    private func statuses(_ pairs: [(String, String)]) -> [StreamLine] {
        pairs.map { line($0.0 + #"{"Status":""# + $0.1 + #""}"#) }
    }

    @Test func sessionFlagRaceQualiPractice() {
        // Race: the first Finished after lights out; a Finished before it (and a later one) don't count.
        let race = KitchenFixture.session(
            type: "Race",
            status: statuses([
                ("00:00:05.000", "Finished"), ("00:00:10.000", "Started"), ("00:10:00.000", "Aborted"),
                ("00:12:00.000", "Started"), ("00:30:00.000", "Finished"), ("00:40:00.000", "Finished"),
            ]))
        #expect(SessionFlag.time(race) == Self.s + 1_800_000)
        // A race that never finished has no flag.
        #expect(
            SessionFlag.time(KitchenFixture.session(type: "Race", status: statuses([("00:00:10.000", "Started")])))
                == nil)

        // Qualifying: the Finished of part 3. The first two parts' Finished lines don't count.
        let parts = [
            line(#"00:00:01.000{"SessionPart":1}"#), line(#"00:18:20.000{"SessionPart":2}"#),
            line(#"00:35:00.000{"SessionPart":3}"#),
        ]
        let qStatus = statuses([
            ("00:00:10.000", "Started"), ("00:18:00.000", "Finished"), ("00:34:00.000", "Finished"),
            ("00:50:00.000", "Finished"), ("00:55:00.000", "Finalised"),
        ])
        let quali = KitchenFixture.session(type: "Qualifying", timing: parts, status: qStatus)
        #expect(SessionFlag.time(quali) == Self.s + 3_000_000)
        #expect(
            SessionFlag.time(KitchenFixture.session(type: "Sprint Qualifying", timing: parts, status: qStatus)) == Self
                .s + 3_000_000)
        // Without part data, or before part 3 has begun, there is no flag.
        #expect(SessionFlag.time(KitchenFixture.session(type: "Qualifying", status: qStatus)) == nil)
        #expect(
            SessionFlag.time(
                KitchenFixture.session(type: "Qualifying", timing: Array(parts.prefix(2)), status: qStatus)) == nil)

        // Practice: the first Finished.
        let practice = KitchenFixture.session(
            type: "Practice 1",
            status: statuses([
                ("00:00:10.000", "Started"), ("01:00:10.000", "Finished"), ("01:30:00.000", "Finished"),
            ]))
        #expect(SessionFlag.time(practice) == Self.s + 3_610_000)
        #expect(SessionFlag.time(KitchenFixture.session(type: "Practice 1")) == nil)
    }

    @Test func sessionFlagWhenStartedIsNil() {
        // Joined with the race under way: the opening state is "Started", so there is no `started`.
        let joined = KitchenFixture.session(
            type: "Race", status: statuses([("00:00:00.000", "Started"), ("00:30:00.000", "Finished")]),
            snapshots: [0])
        #expect(joined.sessionStatus.started == nil)
        #expect(SessionFlag.time(joined) == Self.s + 1_800_000)
        // No Started at all: still the first Finished.
        let noStart = KitchenFixture.session(type: "Race", status: statuses([("00:30:00.000", "Finished")]))
        #expect(noStart.sessionStatus.started == nil)
        #expect(SessionFlag.time(noStart) == Self.s + 1_800_000)
        // A Finished that was only the state on joining is not the flag falling.
        let old = KitchenFixture.session(type: "Race", status: statuses([("00:00:00.000", "Finished")]), snapshots: [0])
        #expect(SessionFlag.time(old) == nil)
    }

    @Test func sessionFlagOnTheRealRace() throws {
        let session = try RadioRaceTests.longRace()
        #expect(SessionFlag.time(session) == RadioRaceTests.finished)
        let quali = try KitchenFixture.qualiLong()
        // No TimingData in that slice, so no part 3: no flag.
        #expect(SessionFlag.time(quali) == nil)
    }

    // MARK: The board's own clock

    @Test func programDateGivesPictureTime() {
        let now = Date(timeIntervalSince1970: 1_794_160_000.123)
        let nowMs: UTCms = 1_794_160_000_123
        for (delay, offset) in [(30, Int64(-7000)), (0, -7000), (600, 3000), (1, 0)] {
            let clock = PictureClock(offsetMs: offset)
            let date = BoardClock.programDate(now: now, delaySeconds: delay, offsetMs: offset)
            let picture = clock.time(programDate: date, sessionStart: nil, playerSeconds: 0)
            #expect(picture?.t == nowMs - Int64(delay) * 1000)
            #expect(picture?.estimated == false)
        }
    }

    @Test func delayStepsClamp() {
        #expect(BoardClock.steps == [-5, -1, 1, 5])
        #expect(BoardClock.step(2, by: -5) == 0)
        #expect(BoardClock.step(598, by: 5) == 600)
        #expect(BoardClock.step(30, by: 1) == 31)
        #expect(BoardClock.step(30, by: -5) == 25)
        #expect(BoardClock.step(600, by: 1) == 600)
        #expect(BoardClock.step(0, by: -1) == 0)
        #expect(BoardClock.step(Int.max, by: 5) == 600)
        #expect(BoardClock.step(Int.min, by: -5) == 0)
    }

    @Test func startingDelayOrder() {
        #expect(BoardClock.defaultDelay == 30)
        #expect(BoardClock.maxDelay == 600)
        #expect(BoardClock.startingDelay(saved: 40, measured: 20) == 40)
        #expect(BoardClock.startingDelay(saved: nil, measured: 20) == 20)
        #expect(BoardClock.startingDelay(saved: nil, measured: nil) == 30)
        #expect(BoardClock.startingDelay(saved: 0, measured: 20) == 0)
        #expect(BoardClock.startingDelay(saved: 700, measured: nil) == 600)
        // A measured delay under 5 s is ignored (fix round 1, M1): -4 now starts at 30 s.
        #expect(BoardClock.startingDelay(saved: nil, measured: -4) == 30)
    }

    /// A measured delay under 5 s is no TV's delay (a picture read at the live edge too early, or
    /// a clock off): the start falls back to 30 s. A value the viewer saved is never ignored.
    @Test func startingDelayIgnoresMeasuredUnderFive() {
        #expect(BoardClock.minMeasuredDelay == 5)
        #expect(BoardClock.startingDelay(saved: nil, measured: 4) == 30)
        #expect(BoardClock.startingDelay(saved: nil, measured: 0) == 30)
        #expect(BoardClock.startingDelay(saved: nil, measured: 5) == 5)
        #expect(BoardClock.startingDelay(saved: nil, measured: 6) == 6)
        #expect(BoardClock.startingDelay(saved: 2, measured: 4) == 2)
        #expect(BoardClock.startingDelay(saved: 0, measured: nil) == 0)
        #expect(BoardClock.startingDelay(saved: nil, measured: 900) == 600)
    }

    @Test func measuredDelayWholeSecondsNeverNegative() {
        let now = Date(timeIntervalSince1970: 1_794_160_000)
        let nowMs: UTCms = 1_794_160_000_000
        #expect(BoardClock.measuredDelay(now: now, pictureTime: nowMs - 30_000) == 30)
        #expect(BoardClock.measuredDelay(now: now, pictureTime: nowMs - 30_400) == 30)
        #expect(BoardClock.measuredDelay(now: now, pictureTime: nowMs - 30_500) == 31)
        #expect(BoardClock.measuredDelay(now: now, pictureTime: nowMs) == 0)
        #expect(BoardClock.measuredDelay(now: now, pictureTime: nowMs + 5_000) == 0)
    }

    /// The board's own clock gives `PictureClock` a real program date (not an estimate), made from
    /// the viewer's delay: measured, it hands that delay straight back. Only a player's picture counts.
    @Test func measuredDelayIgnoresSyntheticClock() {
        let now = Date(timeIntervalSince1970: 1_794_160_000)
        let offset: Int64 = -7000
        let date = BoardClock.programDate(now: now, delaySeconds: 42, offsetMs: offset)
        let picture = PictureClock(offsetMs: offset).time(programDate: date, sessionStart: nil, playerSeconds: 0)
        #expect(picture?.estimated == false)
        let t = picture?.t ?? 0
        // Unguarded, the board's clock measures the viewer's own 42 s.
        #expect(BoardClock.measuredDelay(now: now, pictureTime: t) == 42)
        #expect(BoardClock.measuredDelay(now: now, pictureTime: t, estimated: false, fromPlayer: false) == nil)
        #expect(BoardClock.measuredDelay(now: now, pictureTime: t, estimated: false, fromPlayer: true) == 42)
    }

    /// A player's picture without a program date is the session start plus its position: no delay.
    @Test func measuredDelayIgnoresEstimate() {
        let now = Date(timeIntervalSince1970: 1_794_160_000)
        let nowMs: UTCms = 1_794_160_000_000
        #expect(
            BoardClock.measuredDelay(now: now, pictureTime: nowMs - 25_000, estimated: true, fromPlayer: true) == nil)
        #expect(
            BoardClock.measuredDelay(now: now, pictureTime: nowMs - 25_000, estimated: false, fromPlayer: true) == 25)
    }

    // MARK: Words

    @Test func boardTexts() {
        #expect(BoardText.lap(23, total: 71) == "LAP 23/71")
        #expect(BoardText.lap(23, total: nil) == "LAP 23")
        #expect(BoardText.clock(seconds: 754) == "12:34")
        #expect(BoardText.clock(seconds: 3723) == "1:02:03")
        #expect(BoardText.clock(seconds: 3600) == "1:00:00")
        #expect(BoardText.clock(seconds: 59) == "0:59")
        #expect(BoardText.clock(seconds: 0) == "0:00")
        #expect(BoardText.clock(seconds: -5) == "0:00")
        #expect(BoardText.behind(seconds: 30) == "Timing 30 s behind live")
        #expect(BoardText.title == "Kitchen Board")
        #expect(BoardText.matchMyTV == "Match my TV")
        #expect(BoardText.close == "Close")
        #expect(BoardText.noLiveSession == "No live session — the board needs a session to follow")
        #expect(BoardText.keepScreenOn == "Keep the screen on")
        #expect(BoardText.reset == "Reset")
        #expect(KitchenBoard.topRows == 10)
        let words: [BoardFlag: String] = [
            .green: "GREEN", .yellow: "YELLOW", .safetyCar: "SAFETY CAR", .vsc: "VSC",
            .red: "RED FLAG", .chequered: "CHEQUERED",
        ]
        #expect(words.count == 6)
        for (flag, word) in words { #expect(flag.word == word) }
        #expect(BoardColour.black.hex == nil)
        #expect(BoardColour.yellow.hex == "#FFD60A")
        #expect(BoardColour.red.hex == "#FF3B30")
        #expect(!BoardColour.black.darkType)
        #expect(BoardColour.yellow.darkType)
        #expect(BoardColour.red.darkType)
    }
}
