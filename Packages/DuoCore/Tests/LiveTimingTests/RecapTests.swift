import F1TV
import Foundation
import Testing

@testable import LiveTiming

/// Sessions for the recap's and the Flag Ring's tests. The São Paulo race-long slice has no
/// safety car, VSC or red flag, no lap times, no stints and no pit stops (so no fastest lap,
/// tyres or stops), and its qualifying twin has no TimingData; those cases come from lines
/// written here, and each synthetic test below fails when the rule it checks is broken.
enum RecapFixture {
    static let start: UTCms = 1_000_000

    static func session(
        type: String = "Race", timing: [StreamLine] = [], track: [StreamLine] = [],
        raceControl: [StreamLine] = [], status: [StreamLine] = [], stints: [StreamLine] = [],
        lapCount: [StreamLine] = [], radio: [StreamLine] = [], numbers: [String] = []
    ) -> LoadedSession {
        var drivers: [String: DriverInfo] = [:]
        for n in numbers {
            drivers[n] = DriverInfo(
                number: n, tla: "T\(n)", firstName: "A", lastName: "N\(n)", teamName: "T", teamColour: "112233")
        }
        return LoadedSession(
            info: TimingSessionInfo(
                key: 1, name: type, type: type, path: "x/", start: start, gmtOffsetSeconds: 0,
                circuitKey: 14, meetingName: "Test", year: 2026),
            drivers: drivers,
            streamStart: start,
            positions: PositionSeries(cars: [:]),
            timing: TimingTimeline.build(lines: timing, streamStart: start),
            stints: StintTimeline.build(lines: stints, streamStart: start),
            header: HeaderTimeline.build(lapCount: lapCount, clock: [], weather: [], streamStart: start),
            flags: TrackFlags.build(
                trackStatus: track, raceControl: raceControl, streamStart: start, gmtOffsetSeconds: 0),
            sessionStatus: SessionStatusTimeline.build(lines: status, streamStart: start),
            missing: [],
            radio: RadioClips(lines: radio)
        )
    }

    /// Car `order[i]` is in P(i + 1).
    static func grid(_ stamp: String, _ order: [String]) -> StreamLine {
        timingLine(stamp, order.enumerated().map { ($1, #""Position":"\#($0 + 1)""#) })
    }

    static func lap(_ value: String) -> String {
        #""LastLapTime":{"Value":"\#(value)","OverallFastest":true,"PersonalFastest":true}"#
    }

    static func statuses(_ pairs: [(String, String)]) -> [StreamLine] {
        pairs.map { line($0.0 + #"{"Status":""# + $0.1 + #""}"#) }
    }

    static let order0 = ["1", "2", "3", "4", "5", "6", "7", "44", "9", "10"]
    /// 44 gains five places (P8 to P3). 10 is retired and gains six (P10 to P4): not the biggest gain.
    static let finalOrder = ["1", "2", "44", "10", "3", "4", "5", "6", "7", "9"]

    /// A 50-minute race with lights out at 00:00:10 and the flag at 00:50:00 (offset 3 000 s):
    /// car 44 stops twice (00:10:00 and 00:30:00); a safety car 00:10:00 to 00:15:00, a VSC
    /// 00:20:00 to 00:23:00 and a red flag 00:30:00 to 00:34:00; car 7 sets the fastest lap at
    /// 00:20:00 and car 3 at 00:35:00; after the flag cars 1 and 2 swap places and car 5 sets a
    /// faster lap. The leader finishes lap 9, 19, 29 and 49 at 00:09:30, 00:19:30, 00:29:30
    /// and 00:48:00.
    static func race() -> LoadedSession {
        session(
            timing: [
                grid("00:00:00.000", order0),
                timingLine("00:09:30.000", [("1", #""NumberOfLaps":9"#)]),
                timingLine("00:10:00.000", [("44", #""InPit":true"#)]),
                timingLine("00:10:25.000", [("44", #""InPit":false,"PitOut":true"#)]),
                timingLine("00:19:30.000", [("1", #""NumberOfLaps":19"#)]),
                timingLine("00:20:00.000", [("7", lap("1:20.100") + #","BestLapTime":{"Value":"1:20.100"}"#)]),
                timingLine("00:29:30.000", [("1", #""NumberOfLaps":29"#)]),
                timingLine("00:30:00.000", [("44", #""InPit":true"#)]),
                timingLine("00:30:24.000", [("44", #""InPit":false,"PitOut":true"#)]),
                timingLine("00:35:00.000", [("3", lap("1:19.900") + #","BestLapTime":{"Value":"1:19.900"}"#)]),
                timingLine("00:38:00.000", [("10", #""Retired":true"#)]),
                grid("00:40:00.000", finalOrder),
                timingLine("00:41:00.000", [("44", #""BestLapTime":{"Value":"1:21.500"}"#)]),
                timingLine("00:48:00.000", [("1", #""NumberOfLaps":49"#)]),
                grid("00:55:00.000", ["2", "1", "44", "10", "3", "4", "5", "6", "7", "9"]),
                timingLine("00:56:00.000", [("5", lap("1:19.000") + #","BestLapTime":{"Value":"1:19.000"}"#)]),
            ],
            track: lines(
                #"00:10:00.000{"Status":"4"}"#, #"00:15:00.000{"Status":"1"}"#, #"00:20:00.000{"Status":"6"}"#,
                #"00:22:00.000{"Status":"7"}"#, #"00:23:00.000{"Status":"1"}"#),
            raceControl: lines(
                #"00:30:00.000{"Messages":{"1":{"Category":"Flag","Flag":"RED","Scope":"Track","Message":"RED FLAG"}}}"#,
                #"00:34:00.000{"Messages":{"2":{"Category":"Flag","Flag":"GREEN","Scope":"Track","Message":"GREEN LIGHT"}}}"#
            ),
            status: statuses([("00:00:10.000", "Started"), ("00:50:00.000", "Finished")]),
            stints: lines(
                #"00:00:05.000{"Lines":{"44":{"Stints":[{"Compound":"MEDIUM","TotalLaps":10},{"Compound":"HARD","TotalLaps":20},{"Compound":"SOFT","TotalLaps":5}]}}}"#
            ),
            numbers: order0)
    }

    static var raceFlag: UTCms { start + 3_000_000 }

    /// A three-part qualifying whose parts begin at 00:00:01, 00:20:00 and 00:40:00 and end (a
    /// "Finished" each) at 00:18:00, 00:38:00 and 00:58:00; car 5 sets the fastest lap at
    /// 00:50:00; a red flag from 00:25:00 to 00:30:00; the pole sitter's radio clip comes one
    /// minute after the flag, another car's two.
    static func qualifying() -> LoadedSession {
        let order = (1...12).map(String.init)
        let flag = start + 3_480_000
        func capture(_ at: UTCms, _ car: String, _ name: String) -> StreamLine {
            line(
                "00:59:00.000" + #"{"Captures":[{"Utc":""# + iso(at) + #"","RacingNumber":""# + car
                    + #"","Path":"TeamRadio/\#(name)_\#(car)_20261108_141229.mp3"}]}"#)
        }
        return session(
            type: "Qualifying",
            timing: [
                line(#"00:00:01.000{"SessionPart":1}"#),
                grid("00:00:02.000", order),
                line(#"00:20:00.000{"SessionPart":2}"#),
                line(#"00:40:00.000{"SessionPart":3}"#),
                timingLine("00:50:00.000", [("5", lap("1:18.000") + #","BestLapTime":{"Value":"1:18.000"}"#)]),
            ],
            raceControl: lines(
                #"00:25:00.000{"Messages":{"1":{"Category":"Flag","Flag":"RED","Scope":"Track","Message":"RED FLAG"}}}"#,
                #"00:30:00.000{"Messages":{"2":{"Category":"Flag","Flag":"GREEN","Scope":"Track","Message":"GREEN LIGHT"}}}"#
            ),
            status: statuses([
                ("00:00:10.000", "Started"), ("00:18:00.000", "Finished"), ("00:38:00.000", "Finished"),
                ("00:58:00.000", "Finished"),
            ]),
            radio: [
                capture(flag + 60_000, "1", "AAA"), capture(flag + 90_000, "2", "BBB"),
                capture(flag - 60_000, "1", "CCC"),
            ],
            numbers: order)
    }

    /// `RadioRaceTests.longRace()` cut at `t`: no line later than `t` (a radio line by its
    /// captures' own times), whatever it holds.
    static func longRace(cutAt t: UTCms) throws -> LoadedSession {
        let folder = "sp26-race-long"
        let start = Fixture.raceStart
        func stream(_ name: String, radio: Bool = false) throws -> [StreamLine] {
            try Fixture.lines("\(folder)/\(name).jsonStream").filter { line in
                if radio {
                    return F1Values.ordered(line.json["Captures"]).allSatisfy {
                        (F1Values.utc($0["Utc"].string) ?? .max) <= t
                    }
                }
                return F1Values.add(start, line.offsetMs) <= t
            }
        }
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
            missing: [],
            radio: RadioClips(lines: try stream("TeamRadio", radio: true)),
            raceControl: RaceControlLog.parse(lines: try stream("RaceControlMessages"), streamStart: start)
        )
    }
}

@Suite struct RecapTests {
    private static func script(
        _ session: LoadedSession, at t: UTCms, favourite: String? = nil,
        transcribed: @escaping (RadioClip) -> Bool = { _ in true }
    ) -> [RecapCard] {
        Recap.script(at: t, session: session, favourite: favourite, hasTranscript: transcribed)
    }

    private static func kinds(_ cards: [RecapCard]) -> [String] {
        cards.map {
            switch $0 {
            case .podium: return "podium"
            case .driver: return "driver"
            case .fastestLap: return "fastestLap"
            case .biggestGain: return "biggestGain"
            case .story: return "story"
            case .radio: return "radio"
            }
        }
    }

    private static func story(_ cards: [RecapCard]) -> [RecapBeat]? {
        for case .story(let beats) in cards { return beats }
        return nil
    }

    /// LapCount's CurrentLap at `t`, from the raw lines.
    private static func rawLapCount(upTo t: UTCms) throws -> (lap: Int, total: Int) {
        var lap = 0
        var total = 0
        for line in try Fixture.lines("sp26-race-long/LapCount.jsonStream")
        where F1Values.add(Fixture.raceStart, line.offsetMs) <= t {
            lap = F1Values.lapCount(line.json["CurrentLap"]) ?? lap
            total = F1Values.lapCount(line.json["TotalLaps"]) ?? total
        }
        return (lap, total)
    }

    // MARK: The São Paulo race

    @Test func podiumAtTheFlag() throws {
        let session = try RadioRaceTests.longRace()
        let flag = try #require(SessionFlag.time(session))
        #expect(flag == RadioRaceTests.finished)
        let cards = Self.script(session, at: flag)
        guard case .podium(let top, let rest, let qualifying)? = cards.first else {
            Issue.record("no podium first")
            return
        }
        #expect(!qualifying)
        let states = session.timing.at(flag)
        func car(_ p: Int) throws -> String {
            let holders = states.filter { $0.value.position == p }.map(\.key)
            #expect(holders.count == 1)
            return try #require(holders.first)
        }
        #expect(top.map(\.position) == [1, 2, 3])
        #expect(rest.map(\.position) == Array(4...10))
        #expect(Recap.restTo == 10)
        for place in top + rest {
            #expect(place.number == (try car(place.position)))
            #expect(place.tla == session.drivers[place.number]?.tla)
            #expect(place.teamColour == session.drivers[place.number]?.teamColour)
        }
        // The podium is the flag's, not a later moment's.
        #expect(Self.script(session, at: flag + 3_600_000).first == cards.first)
    }

    @Test func storyMatchesSpans() throws {
        let session = try RadioRaceTests.longRace()
        let flag = try #require(SessionFlag.time(session))
        let started = try #require(session.sessionStatus.started)
        let beats = try #require(Self.story(Self.script(session, at: flag)))
        // The chequered flag's lap is LapCount's: 71 of 71 (the leader's NumberOfLaps for it comes
        // after "Finished", so counting those alone gave 70).
        let (laps, total) = try Self.rawLapCount(upTo: flag)
        #expect(laps == total)
        #expect(total == 71)
        #expect(beats.first == .lightsOut)
        #expect(beats.last == .chequered(lap: laps))
        // One beat per safety car, VSC or red span starting before the flag, in order. This slice
        // has none (the synthetic story test covers them), so none are between.
        func tag(_ beat: RecapBeat) -> String {
            switch beat {
            case .lightsOut: return "lightsOut"
            case .safetyCar: return "safetyCar"
            case .vsc: return "vsc"
            case .red: return "red"
            case .chequered: return "chequered"
            }
        }
        let spans = session.flags.spans.filter { $0.start < flag }.map { span -> String in
            switch span.kind {
            case .safetyCar: return "safetyCar"
            case .vsc: return "vsc"
            case .red: return "red"
            }
        }
        #expect(beats.map(tag) == ["lightsOut"] + spans + ["chequered"])
        #expect(started < flag)
    }

    @Test func noScriptBeforeFlag() throws {
        let session = try RadioRaceTests.longRace()
        let flag = try #require(SessionFlag.time(session))
        #expect(Self.script(session, at: flag - 1, favourite: "1").isEmpty)
        #expect(Self.script(session, at: Fixture.raceLightsOut).isEmpty)
        #expect(!Recap.flagPassed(at: flag - 1, session: session))
        #expect(Recap.flagPassed(at: flag, session: session))
        #expect(!Self.script(session, at: flag).isEmpty)
    }

    @Test func biggestGainFromGrid() throws {
        let session = try RadioRaceTests.longRace()
        let flag = try #require(SessionFlag.time(session))
        let lightsOut = try #require(session.sessionStatus.started)
        let cards = Self.script(session, at: flag)
        var found: (RecapPlace, Int, Int)?
        for case .biggestGain(let place, let from, let to) in cards { found = (place, from, to) }
        let (place, from, to) = try #require(found)
        #expect(from == session.timing.state(of: place.number, at: lightsOut)?.position)
        #expect(to == session.timing.state(of: place.number, at: flag)?.position)
        #expect(place.position == to)
        #expect(from > to)
        let mine = session.timing.state(of: place.number, at: flag)
        #expect(mine?.retired == false)
        #expect(mine?.stopped == false)
        // Nobody still running made more places, and any other car with as many finished lower.
        for (number, state) in session.timing.at(flag) where !state.retired && !state.stopped {
            guard let finish = state.position, let grid = session.timing.state(of: number, at: lightsOut)?.position
            else { continue }
            #expect(grid - finish <= from - to)
            if grid - finish == from - to { #expect(finish >= to) }
        }
    }

    @Test func radioNeedsTranscript() throws {
        let session = try RadioRaceTests.longRace()
        let flag = try #require(SessionFlag.time(session))
        let winner = try #require(session.timing.at(flag).first { $0.value.position == 1 }?.key)
        let after = session.radio.all.filter { $0.racingNumber == winner && $0.utc > flag }
        let first = try #require(after.first)
        let last = try #require(after.last)
        #expect(after.count >= 2)
        // Other cars' clips after the flag exist, and are not the winner's.
        #expect(session.radio.all.contains { $0.racingNumber != winner && $0.utc > flag })

        func radio(_ cards: [RecapCard]) -> (RadioClip, String)? {
            for case .radio(let clip, let tla) in cards { return (clip, tla) }
            return nil
        }
        let late = last.utc + 1_000
        #expect(radio(Self.script(session, at: late, transcribed: { _ in false })) == nil)
        let (clip, tla) = try #require(radio(Self.script(session, at: late)))
        #expect(clip == last)
        #expect(tla == session.drivers[winner]?.tla)
        // Not before the clip exists; the winner's last clip at or before t; at the clip's own moment.
        #expect(radio(Self.script(session, at: flag)) == nil)
        #expect(radio(Self.script(session, at: first.utc - 1)) == nil)
        #expect(radio(Self.script(session, at: first.utc))?.0 == first)
        #expect(radio(Self.script(session, at: last.utc - 1))?.0 == first)
        #expect(radio(Self.script(session, at: last.utc))?.0 == last)
        // The last clip with a transcript, not the last clip.
        #expect(radio(Self.script(session, at: late, transcribed: { $0 == first }))?.0 == first)
        // Only after the flag: the winner's earlier clips do not count.
        let before = session.radio.all.filter { $0.racingNumber == winner && $0.utc <= flag }
        #expect(!before.isEmpty)
        #expect(radio(Self.script(session, at: late, transcribed: { before.contains($0) })) == nil)
        // The script's cards are in the spec's order.
        #expect(Self.kinds(Self.script(session, at: late)) == ["podium", "biggestGain", "story", "radio"])
    }

    @Test func nothingFromAfterPictureTime() throws {
        let full = try RadioRaceTests.longRace()
        let flag = try #require(SessionFlag.time(full))
        let winner = try #require(full.timing.at(flag).first { $0.value.position == 1 }?.key)
        let after = try #require(full.radio.all.first { $0.racingNumber == winner && $0.utc > flag })
        for t in [flag, after.utc + 1_000, after.utc + 600_000] {
            let cut = try RecapFixture.longRace(cutAt: t)
            #expect(SessionFlag.time(cut) == flag)
            #expect(Self.script(cut, at: t, favourite: "12") == Self.script(full, at: t, favourite: "12"))
        }
    }

    // MARK: Lines written here

    @Test func driverCardSkippedWithoutDriver() {
        let session = RecapFixture.race()
        let t = RecapFixture.raceFlag
        #expect(
            Self.kinds(Self.script(session, at: t, favourite: nil)) == ["podium", "fastestLap", "biggestGain", "story"])
        // A favourite who is not on the timing gets no card either.
        #expect(!Self.kinds(Self.script(session, at: t, favourite: "99")).contains("driver"))
        #expect(
            Self.kinds(Self.script(session, at: t, favourite: "44")) == [
                "podium", "driver", "fastestLap", "biggestGain", "story",
            ])
    }

    @Test func driverStopsAndPlaces() throws {
        let session = RecapFixture.race()
        var driver: RecapDriver?
        for case .driver(let d) in Self.script(session, at: RecapFixture.raceFlag, favourite: "44") { driver = d }
        let d = try #require(driver)
        #expect(d.number == "44")
        #expect(d.tla == "T44")
        #expect(d.start == 8)
        #expect(d.finish == 3)
        #expect(d.stops == 2)
        #expect(d.compounds == ["MEDIUM", "HARD", "SOFT"])
        #expect(d.bestLapMs == 81_500)
        #expect(d.placesLine == "P8 → P3")
        #expect(RecapText.places(start: d.start ?? 0, finish: d.finish ?? 0) == "P8 → P3")
        #expect(RecapText.stops(d.stops) == "2 stops")
        #expect(RecapText.driverTitle(tla: d.tla) == "T44's race")
        // Another car's card: no stops, no tyres.
        for case .driver(let early) in Self.script(session, at: RecapFixture.raceFlag, favourite: "10") {
            #expect(early.stops == 0)
            #expect(early.compounds.isEmpty)
            #expect(early.start == 10)
            #expect(early.finish == 4)
        }
    }

    @Test func cardsAreTheFlagsNotALaterMoments() throws {
        // After the flag cars 1 and 2 swap places (00:55:00): the recap, asked later, still
        // reads the flag's order, and the driver's card the flag's place.
        let session = RecapFixture.race()
        for t in [RecapFixture.raceFlag, RecapFixture.raceFlag + 600_000] {
            let cards = Self.script(session, at: t, favourite: "1")
            guard case .podium(let top, _, _)? = cards.first else {
                Issue.record("no podium")
                return
            }
            #expect(top.map(\.number) == ["1", "2", "44"])
            for case .driver(let d) in cards { #expect(d.finish == 1) }
        }
    }

    @Test func driverCardWithoutPlacesKeepsTheRest() throws {
        // No lights out (a live join with the race under way): no start, so no places line, but
        // stops and the best lap stay; and no biggest gain, which needs the grid.
        let joined = RecapFixture.session(
            timing: [
                RecapFixture.grid("00:00:00.000", ["1", "44"]),
                timingLine("00:10:00.000", [("44", #""InPit":true,"BestLapTime":{"Value":"1:30.000"}"#)]),
                timingLine("00:10:20.000", [("44", #""InPit":false,"PitOut":true"#)]),
            ],
            status: RecapFixture.statuses([("00:30:00.000", "Finished")]), numbers: ["1", "44"])
        #expect(joined.sessionStatus.started == nil)
        let cards = Self.script(joined, at: RecapFixture.start + 1_800_000, favourite: "44")
        #expect(Self.kinds(cards) == ["podium", "driver", "story"])
        guard case .driver(let d) = cards[1] else { return }
        #expect(d.start == nil)
        #expect(d.finish == 2)
        #expect(d.placesLine == nil)
        #expect(d.stops == 1)
        #expect(d.bestLapMs == 90_000)
        #expect(Self.story(cards) == [.chequered(lap: 1)])

        // A car with timing but no position at the flag: no finish, no places line.
        let unplaced = RecapFixture.session(
            timing: [
                RecapFixture.grid("00:00:00.000", ["1"]),
                timingLine("00:00:01.000", [("44", #""BestLapTime":{"Value":"1:30.000"}"#)]),
            ],
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:30:00.000", "Finished")]),
            numbers: ["1", "44"])
        let cards2 = Self.script(unplaced, at: RecapFixture.start + 1_800_000, favourite: "44")
        guard case .driver(let d2)? = cards2.dropFirst().first else {
            Issue.record("no driver card")
            return
        }
        #expect(d2.start == nil)
        #expect(d2.finish == nil)
        #expect(d2.placesLine == nil)
        #expect(d2.bestLapMs == 90_000)
    }

    @Test func fastestLapSkippedWithoutOne() {
        let none = RecapFixture.session(
            timing: [RecapFixture.grid("00:00:00.000", RecapFixture.order0)],
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:50:00.000", "Finished")]),
            numbers: RecapFixture.order0)
        #expect(Self.kinds(Self.script(none, at: RecapFixture.raceFlag)) == ["podium", "story"])
        // A fastest lap only after the flag is none.
        let late = RecapFixture.session(
            timing: [
                RecapFixture.grid("00:00:00.000", RecapFixture.order0),
                timingLine("00:55:00.000", [("5", RecapFixture.lap("1:19.000"))]),
            ],
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:50:00.000", "Finished")]),
            numbers: RecapFixture.order0)
        #expect(!Self.kinds(Self.script(late, at: RecapFixture.raceFlag + 600_000)).contains("fastestLap"))
    }

    @Test func fastestLapCardFromEvent() throws {
        let session = RecapFixture.race()
        // The last fastest lap before the flag is car 3's, at P5; car 7's earlier one and car 5's
        // later one (after the flag) are not it. Lap 30: car 1 had finished 29 by 00:35:00.
        var card: (RecapPlace, Int, Int?)?
        for case .fastestLap(let place, let ms, let lap) in Self.script(session, at: RecapFixture.raceFlag + 600_000) {
            card = (place, ms, lap)
        }
        let (place, ms, lap) = try #require(card)
        #expect(place == RecapPlace(position: 5, number: "3", tla: "T3", teamColour: "112233"))
        #expect(ms == 79_900)
        #expect(lap == 30)
        // Without the car's best lap, its last lap stands for it.
        let lastOnly = RecapFixture.session(
            timing: [
                RecapFixture.grid("00:00:00.000", ["1", "2"]),
                timingLine("00:20:00.000", [("2", RecapFixture.lap("1:22.250"))]),
            ],
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:50:00.000", "Finished")]),
            numbers: ["1", "2"])
        for case .fastestLap(_, let ms, _) in Self.script(lastOnly, at: RecapFixture.raceFlag) { #expect(ms == 82_250) }
        #expect(Self.kinds(Self.script(lastOnly, at: RecapFixture.raceFlag)).contains("fastestLap"))
    }

    @Test func biggestGainOnLinesWrittenHere() throws {
        let session = RecapFixture.race()
        var gain: (RecapPlace, Int, Int)?
        for case .biggestGain(let place, let from, let to) in Self.script(session, at: RecapFixture.raceFlag) {
            gain = (place, from, to)
        }
        let (place, from, to) = try #require(gain)
        // 44 made five places; 10 made six but retired.
        #expect(place.number == "44")
        #expect(from == 8)
        #expect(to == 3)

        func card(_ grid: [String], _ finish: [String]) -> RecapCard? {
            let s = RecapFixture.session(
                timing: [RecapFixture.grid("00:00:00.000", grid), RecapFixture.grid("00:40:00.000", finish)],
                status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:50:00.000", "Finished")]),
                numbers: grid)
            return Self.script(s, at: RecapFixture.raceFlag).first {
                if case .biggestGain = $0 { return true } else { return false }
            }
        }
        // A tie in places made goes to the better finish: 3 (P3 to P1) and 4 (P4 to P2) made two each.
        guard case .biggestGain(let tie, 3, 1)? = card(["1", "2", "3", "4"], ["3", "4", "1", "2"]) else {
            Issue.record("tie not won by the better finish")
            return
        }
        #expect(tie.number == "3")
        // No one gained: no card.
        #expect(card(["1", "2", "3"], ["1", "2", "3"]) == nil)
        #expect(
            card(["1", "2", "3"], ["3", "2", "1"]).map {
                if case .biggestGain(let p, _, _) = $0 { return p.number } else { return "" }
            } == "3")
    }

    @Test func storyHasSafetyCarVscAndRed() throws {
        let beats = try #require(Self.story(Self.script(RecapFixture.race(), at: RecapFixture.raceFlag)))
        // Lights out, then each span in order with the leader's lap in progress, then the flag
        // (the laps the leader had finished: 49).
        #expect(beats == [.lightsOut, .safetyCar(lap: 10), .vsc(lap: 20), .red(lap: 30), .chequered(lap: 49)])
        // The story is cut at the flag: a span starting after it is no beat.
        let later = RecapFixture.session(
            timing: [RecapFixture.grid("00:00:00.000", ["1", "2"])],
            track: lines(#"00:55:00.000{"Status":"4"}"#, #"00:57:00.000{"Status":"1"}"#),
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:50:00.000", "Finished")]),
            numbers: ["1", "2"])
        #expect(
            Self.story(Self.script(later, at: RecapFixture.raceFlag + 3_600_000)) == [.lightsOut, .chequered(lap: 1)])
    }

    @Test func chequeredLapWhenFinishedComesBeforeTheLastLapCount() throws {
        // "Finished" at 00:50:00, then the leader's NumberOfLaps 50 at 00:50:00.3; LapCount says
        // lap 50 from 00:48:00. NumberOfLaps alone would say 49.
        let session = RecapFixture.session(
            timing: [
                RecapFixture.grid("00:00:00.000", ["1", "2"]),
                timingLine("00:48:00.000", [("1", #""NumberOfLaps":49"#)]),
                timingLine("00:50:00.300", [("1", #""NumberOfLaps":50"#)]),
            ],
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:50:00.000", "Finished")]),
            lapCount: [line(#"00:00:01.000{"CurrentLap":1,"TotalLaps":50}"#), line(#"00:48:00.000{"CurrentLap":50}"#)],
            numbers: ["1", "2"])
        #expect(Self.story(Self.script(session, at: RecapFixture.raceFlag)) == [.lightsOut, .chequered(lap: 50)])
        let event = RaceEvents.list(until: RecapFixture.raceFlag, session: session).last
        #expect(event?.kind == .chequered)
        #expect(event?.lap == 50)
        // Without LapCount the lap count at the flag stands.
        let bare = RecapFixture.session(
            timing: [
                RecapFixture.grid("00:00:00.000", ["1", "2"]),
                timingLine("00:48:00.000", [("1", #""NumberOfLaps":49"#)]),
            ],
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:50:00.000", "Finished")]),
            numbers: ["1", "2"])
        #expect(Self.story(Self.script(bare, at: RecapFixture.raceFlag)) == [.lightsOut, .chequered(lap: 49)])
    }

    @Test func qualifyingHasFourKinds() throws {
        let session = RecapFixture.qualifying()
        let flag = RecapFixture.start + 3_480_000
        #expect(SessionFlag.time(session) == flag)
        let t = flag + 120_000
        // With a favourite there is still no driver card, and no biggest gain.
        let cards = Self.script(session, at: t, favourite: "5")
        #expect(Self.kinds(cards) == ["podium", "fastestLap", "story", "radio"])
        guard case .podium(let top, let rest, let qualifying) = cards[0] else { return }
        #expect(qualifying)
        #expect(top.map(\.number) == ["1", "2", "3"])
        #expect(rest.map(\.position) == Array(4...10))
        guard case .fastestLap(let place, let ms, let lap) = cards[1] else { return }
        #expect(place.number == "5")
        #expect(ms == 78_000)
        #expect(lap == nil)
        // The story: lights out, the red flag (no laps in qualifying), the flag.
        #expect(Self.story(cards) == [.lightsOut, .red(lap: nil), .chequered(lap: nil)])
        // The pole sitter's clip after the flag; his earlier one and the other car's do not count.
        guard case .radio(let clip, let tla) = cards[3] else { return }
        #expect(clip.path.contains("AAA_1_"))
        #expect(tla == "T1")
        #expect(Recap.eligible(session))
        // Before the flag of the last part, nothing; the earlier parts' flags are no recap.
        #expect(Self.script(session, at: flag - 1).isEmpty)
        #expect(Self.script(session, at: RecapFixture.start + 1_100_000).isEmpty)
    }

    @Test func qualifyingStoryUsesOnlyQ3Flag() throws {
        // São Paulo qualifying's own status and flags (three "Finished", two red flags), with
        // the part and position lines it lacks.
        let folder = "sp26-quali-long"
        let start = Fixture.qualiStart
        func stream(_ name: String) throws -> [StreamLine] { try Fixture.lines("\(folder)/\(name).jsonStream") }
        let info = try #require(TimingSessionInfo.parse(try Fixture.json("\(folder)/SessionInfo.json")))
        let session = LoadedSession(
            info: info, drivers: Drivers.parse(try Fixture.json("\(folder)/DriverList.json")), streamStart: start,
            positions: PositionSeries(cars: [:]),
            timing: TimingTimeline.build(
                lines: [
                    line(#"00:00:01.000{"SessionPart":1}"#),
                    RecapFixture.grid("00:00:02.000", ["1", "12", "44"]),
                    line(#"01:56:40.000{"SessionPart":2}"#), line(#"02:20:00.000{"SessionPart":3}"#),
                ],
                streamStart: start),
            stints: StintTimeline.build(lines: [], streamStart: start),
            header: HeaderTimeline.build(lapCount: [], clock: [], weather: [], streamStart: start),
            flags: TrackFlags.build(
                trackStatus: try stream("TrackStatus"), raceControl: try stream("RaceControlMessages"),
                streamStart: start, gmtOffsetSeconds: info.gmtOffsetSeconds),
            sessionStatus: SessionStatusTimeline.build(lines: try stream("SessionStatus"), streamStart: start),
            missing: [])
        let finished = session.sessionStatus.changes.filter { $0.status == "Finished" && !$0.isSnapshot }.map(\.at)
        #expect(finished.count == 3)
        let flag = try #require(SessionFlag.time(session))
        #expect(flag == finished[2])
        #expect(RaceEvents.list(until: flag, session: session).filter { $0.kind == .chequered }.count == 3)
        let spans = session.flags.spans.filter { $0.start < flag }
        #expect(spans.filter { $0.kind == .red }.count == 2)
        let beats = try #require(Self.story(Self.script(session, at: flag)))
        let expected: [RecapBeat] =
            [.lightsOut]
            + spans.map {
                switch $0.kind {
                case .safetyCar: return .safetyCar(lap: nil)
                case .vsc: return .vsc(lap: nil)
                case .red: return .red(lap: nil)
                }
            } + [.chequered(lap: nil)]
        #expect(beats == expected)
        #expect(beats.filter { if case .chequered = $0 { return true } else { return false } }.count == 1)
        #expect(beats.last == .chequered(lap: nil))
    }

    @Test func practiceNotEligible() {
        let practice = RecapFixture.session(
            type: "Practice 1", timing: [RecapFixture.grid("00:00:00.000", ["1", "2", "3"])],
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("01:00:10.000", "Finished")]),
            numbers: ["1", "2", "3"])
        #expect(!Recap.eligible(practice))
        #expect(SessionFlag.time(practice) != nil)
        #expect(Self.script(practice, at: RecapFixture.start + 4_000_000, favourite: "1").isEmpty)
        #expect(Recap.eligible(RecapFixture.race()))
        #expect(Recap.eligible(RecapFixture.qualifying()))
        for type in ["Race", "Sprint Qualifying", "Qualifying"] {
            #expect(Recap.eligible(RecapFixture.session(type: type)))
        }
    }

    @Test func noTowerStillTellsTheStory() {
        let empty = RecapFixture.session(
            status: RecapFixture.statuses([("00:00:10.000", "Started"), ("00:30:00.000", "Finished")]))
        let cards = Self.script(empty, at: RecapFixture.start + 1_800_000, favourite: "1")
        #expect(Self.kinds(cards) == ["story"])
    }

    // MARK: The gate

    private static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private static func play(
        _ g: inout RecapGate, closed: Bool, foreground: Bool = true, flag: Bool = true,
        eligible: Bool = true, at seconds: TimeInterval = 0
    ) -> Bool {
        g.step(
            closed: closed, foreground: foreground, flagPassed: flag, eligible: eligible,
            now: t0.addingTimeInterval(seconds))
    }

    @Test func gatePlaysOnCloseAfterFlag() {
        var g = RecapGate()
        #expect(!Self.play(&g, closed: false, at: 0))
        #expect(Self.play(&g, closed: true, at: 1))
        // Once for that close: further steps with the phone shut do not play again.
        #expect(!Self.play(&g, closed: true, at: 2))
        #expect(!Self.play(&g, closed: true, at: 3))
        #expect(!Self.play(&g, closed: false, at: 4))
        // Another close is another event; the caller's `eligible` is what limits a session to one.
        #expect(Self.play(&g, closed: true, at: 5))
    }

    @Test func gateNotBeforeFlag() {
        var g = RecapGate()
        #expect(!Self.play(&g, closed: false, flag: false, at: 0))
        #expect(!Self.play(&g, closed: true, flag: false, at: 1))
        // The flag passes while the phone is shut: that is no close after the flag.
        #expect(!Self.play(&g, closed: true, flag: true, at: 2))
        #expect(!Self.play(&g, closed: true, foreground: false, flag: true, at: 3))
        #expect(!Self.play(&g, closed: true, flag: true, at: 4))
    }

    @Test func gateNotWhenAlreadyClosedAtFlag() {
        // Closed before the flag, still closed after it: no transition, so no play.
        var g = RecapGate()
        #expect(!Self.play(&g, closed: true, flag: false, at: 0))
        #expect(!Self.play(&g, closed: true, flag: true, at: 1))
        #expect(!Self.play(&g, closed: true, flag: true, at: 2))
        // A first step that is already closed (the app was started shut) is no transition either.
        var first = RecapGate()
        #expect(!Self.play(&first, closed: true, flag: true, at: 0))
        #expect(!Self.play(&first, closed: true, flag: true, at: 1))
        // Opened and shut again after the flag is a transition.
        #expect(!Self.play(&g, closed: false, at: 3))
        #expect(Self.play(&g, closed: true, at: 4))
    }

    @Test func gateWaitsInBackground() {
        var g = RecapGate()
        #expect(!Self.play(&g, closed: false, at: 0))
        // Shut while the app is in the background (the screen went off): pending.
        #expect(!Self.play(&g, closed: true, foreground: false, at: 10))
        #expect(!Self.play(&g, closed: true, foreground: false, at: 600))
        // The outer screen shows the app 29 minutes later: plays, once.
        #expect(Self.play(&g, closed: true, foreground: true, at: 10 + 29 * 60))
        #expect(!Self.play(&g, closed: true, foreground: true, at: 10 + 29 * 60 + 1))
    }

    @Test func gateExpiresAfter30Minutes() {
        var late = RecapGate()
        #expect(!Self.play(&late, closed: false, at: 0))
        #expect(!Self.play(&late, closed: true, foreground: false, at: 0))
        #expect(!Self.play(&late, closed: true, foreground: true, at: 1_801))
        // It was cleared, not only skipped: later foreground steps do not play either.
        #expect(!Self.play(&late, closed: true, foreground: true, at: 1_802))
        // Exactly 30 minutes is still within the wait.
        var edge = RecapGate()
        #expect(RecapGate.waitSeconds == 1_800)
        #expect(!Self.play(&edge, closed: false, at: 0))
        #expect(!Self.play(&edge, closed: true, foreground: false, at: 0))
        #expect(Self.play(&edge, closed: true, foreground: true, at: 1_800))
    }

    @Test func gateOpeningClearsPending() {
        var g = RecapGate()
        #expect(!Self.play(&g, closed: false, at: 0))
        #expect(!Self.play(&g, closed: true, foreground: false, at: 0)) // pending since 0
        #expect(!Self.play(&g, closed: false, foreground: false, at: 60)) // opened: cleared
        #expect(!Self.play(&g, closed: true, foreground: false, at: 120)) // pending again, since 120
        // 31 minutes after the first close but 29 after the second: the second wait counts.
        #expect(Self.play(&g, closed: true, foreground: true, at: 120 + 29 * 60))
        // Opened for good: shut in the foreground later is its own event; but opening alone
        // never plays.
        var h = RecapGate()
        #expect(!Self.play(&h, closed: false, at: 0))
        #expect(!Self.play(&h, closed: true, foreground: false, at: 1))
        #expect(!Self.play(&h, closed: false, foreground: true, at: 2))
        #expect(!Self.play(&h, closed: false, foreground: true, at: 3))
    }

    @Test func gateDropsPendingWhenPictureGoesBackBeforeFlag() {
        var g = RecapGate()
        #expect(!Self.play(&g, closed: false, at: 0))
        #expect(!Self.play(&g, closed: true, foreground: false, at: 1))
        // Picture time went back before the flag meanwhile: no recap of what it has not reached.
        #expect(!Self.play(&g, closed: true, foreground: true, flag: false, at: 60))
        // Even when it comes forward again while still shut.
        #expect(!Self.play(&g, closed: true, foreground: true, flag: true, at: 120))
    }

    @Test func gateNeverPlaysWhenNotEligible() {
        // Switched off or already shown: not on a close, and not later from a pending recap.
        var g = RecapGate()
        #expect(!Self.play(&g, closed: false, eligible: false, at: 0))
        #expect(!Self.play(&g, closed: true, eligible: false, at: 1))
        var h = RecapGate()
        #expect(!Self.play(&h, closed: false, at: 0))
        #expect(!Self.play(&h, closed: true, foreground: false, at: 1))
        #expect(!Self.play(&h, closed: true, foreground: true, eligible: false, at: 2))
        #expect(!Self.play(&h, closed: true, foreground: true, eligible: true, at: 3))
    }

    // MARK: Words

    @Test func recapTexts() {
        #expect(RecapText.title == "Recap")
        #expect(RecapText.podium == "Podium")
        #expect(RecapText.topTen == "Top ten")
        #expect(RecapText.fastestLap == "Fastest lap")
        #expect(RecapText.mostPlacesGained == "Most places gained")
        #expect(RecapText.teamRadio == "Team radio")
        #expect(RecapText.swipeToSkip == "Swipe to skip")
        #expect(RecapText.setting == "Recap after the flag")
        #expect(RecapText.driverTitle(tla: "HAM") == "HAM's race")
        #expect(RecapText.places(start: 8, finish: 3) == "P8 → P3")
        #expect(RecapText.stops(2) == "2 stops")
        #expect(RecapText.stops(1) == "1 stop")
        #expect(RecapText.stops(0) == "0 stops")
        #expect(Recap.cardSeconds == 10.0)
        #expect(Recap.restTo == 10)
    }
}
