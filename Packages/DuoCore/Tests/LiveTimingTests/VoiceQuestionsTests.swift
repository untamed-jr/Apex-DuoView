import Testing
import Foundation
import F1TV
@testable import LiveTiming

@Suite struct VoiceQuestionsTests {
    // MARK: Parser

    /// The drivers of `sp26-race`'s DriverList.
    static func raceDrivers() throws -> [String: DriverInfo] {
        Drivers.parse(try Fixture.json("sp26-race/DriverList.json"))
    }

    static func parse(_ text: String, favourite: String? = nil) throws -> VoiceIntent {
        VoiceQuestion.parse(text, drivers: try raceDrivers(), favourite: favourite)
    }

    static func driver(_ number: String, _ tla: String, first: String, last: String) -> DriverInfo {
        DriverInfo(number: number, tla: tla, firstName: first, lastName: last, teamName: "T", teamColour: "FFFFFF")
    }

    @Test func parsesTheSpecExamples() throws {
        #expect(try Self.parse("Where is Hamilton?") == .position(car: "44"))
        #expect(try Self.parse("Gap between Norris and Piastri?") == .gap(car: "1", other: "81"))
        #expect(try Self.parse("What tyres is Verstappen on?") == .tyres(car: "3"))
        #expect(try Self.parse("How many laps to go?") == .lap)
        #expect(try Self.parse("When is the next race?") == .nextSession)
    }

    @Test func wordsFoldAndSplit() {
        #expect(VoiceQuestion.words("What's the gap, Pérez?") == ["what", "s", "the", "gap", "perez"])
        #expect(VoiceQuestion.words("  ") == [])
    }

    @Test func driverByCodeNumberAndFirstName() throws {
        let drivers = try Self.raceDrivers()
        // Verstappen: code VER, number 3, first name Max (held once in the DriverList).
        #expect(drivers.values.filter { $0.firstName == "Max" }.count == 1)
        for text in ["VER", "3", "Max", "ver"] {
            #expect(VoiceQuestion.drivers(in: VoiceQuestion.words(text), drivers: drivers, favourite: nil) == ["3"])
        }
        // A first name two drivers share names neither.
        let twins = [
            "7": Self.driver("7", "AAA", first: "Alex", last: "Albon"),
            "8": Self.driver("8", "BBB", first: "Alex", last: "Bright"),
        ]
        #expect(VoiceQuestion.drivers(in: ["alex"], drivers: twins, favourite: nil) == [])
        #expect(VoiceQuestion.drivers(in: ["alex", "bright"], drivers: twins, favourite: nil) == ["8"])
    }

    @Test func codesThatAreWordsAreTheWord() throws {
        let drivers = try Self.raceDrivers()
        // The race's DriverList has HAD, PER, LAW, GAS, NOR, ANT, BOT, CAM and COL.
        for word in VoiceQuestion.codeWords {
            #expect(word.count == 3 && word == word.lowercased(), Comment(rawValue: word))
            #expect(VoiceQuestion.drivers(in: [word], drivers: drivers, favourite: nil) == [], Comment(rawValue: word))
        }
        #expect(drivers.values.filter { VoiceQuestion.codeWords.contains($0.tla.lowercased()) }.count == 9)
        #expect(try Self.parse("Has anyone had a pit stop?") == .needsDriver)
        #expect(try Self.parse("What's the gap per lap to Norris?") == .gap(car: "1", other: nil))
        #expect(try Self.parse("Who is on the gas") == .help)
        #expect(try Self.parse("Show me the onboard cam") == .help)
        // The drivers themselves, by last name, first name or number.
        #expect(try Self.parse("Where is Hadjar") == .position(car: "6"))
        #expect(try Self.parse("Where is Gasly") == .position(car: "10"))
        #expect(try Self.parse("Where is Lawson") == .position(car: "30"))
        #expect(try Self.parse("Where is Sergio") == .position(car: "11"))
        #expect(try Self.parse("Where is 30") == .position(car: "30"))
        // Codes that are no word still name their driver; so does HAM.
        #expect(VoiceQuestion.drivers(in: ["ham", "lec", "pia"], drivers: drivers, favourite: nil) == ["44", "16", "81"])
    }

    @Test func spokenOrderAndUnique() throws {
        let drivers = try Self.raceDrivers()
        let words = VoiceQuestion.words("Piastri, then Norris, then Piastri again, and VER")
        #expect(VoiceQuestion.drivers(in: words, drivers: drivers, favourite: nil) == ["81", "1", "3"])
    }

    @Test func twoWordLastName() {
        let drivers = ["9": Self.driver("9", "VRI", first: "Nyck", last: "de Vries")]
        #expect(VoiceQuestion.drivers(in: VoiceQuestion.words("Where is de Vries"), drivers: drivers, favourite: nil) == ["9"])
        #expect(VoiceQuestion.drivers(in: VoiceQuestion.words("Where is de"), drivers: drivers, favourite: nil) == [])
    }

    @Test func myDriverIsFavourite() throws {
        #expect(try Self.parse("Where is my driver?", favourite: "44") == .position(car: "44"))
        #expect(try Self.parse("What tyres is my guy on", favourite: "16") == .tyres(car: "16"))
        // No favourite: nobody is named.
        #expect(try Self.parse("Where is my driver?") == .needsDriver)
        #expect(try Self.parse("Gap between my driver and Norris", favourite: "44") == .gap(car: "44", other: "1"))
    }

    @Test func diacriticsFolded() throws {
        #expect(try Self.parse("Where is Camara") == .position(car: "51"))
        #expect(try Self.parse("Where is Câmara") == .position(car: "51"))
        #expect(try Self.parse("Where is Pérez") == .position(car: "11"))
        #expect(try Self.parse("Where is Perez") == .position(car: "11"))
    }

    @Test func bareNumbersNeedToStandAlone() throws {
        // F13: "lap 3", "P3" and "turn 11" are not Verstappen or Perez.
        #expect(try Self.parse("What lap is 3") == .position(car: "3"))
        #expect(try Self.parse("Who is in lap 3") == .lap)
        #expect(try Self.parse("Who is in P3") == .help)
        #expect(try Self.parse("Who is in p 3") == .help)
        #expect(try Self.parse("Who is in place 3") == .needsDriver)
        #expect(try Self.parse("Who is in position 3") == .needsDriver)
        #expect(try Self.parse("What happened at turn 11") == .help)
        #expect(try Self.parse("Where is 11") == .position(car: "11"))
        #expect(try Self.parse("Where is number 44") == .position(car: "44"))
        #expect(try Self.parse("How many laps is 3 laps") == .lap)
    }

    @Test func needsDriverWhenNoneNamed() throws {
        #expect(try Self.parse("What's the gap?") == .needsDriver)
        #expect(try Self.parse("What tyres are they on?") == .needsDriver)
        #expect(try Self.parse("How many stops?") == .needsDriver)
    }

    @Test func unknownNameNeedsDriver() throws {
        #expect(try Self.parse("Where is Senna?") == .needsDriver)
        #expect(try Self.parse("Make me a sandwich") == .help)
        #expect(try Self.parse("") == .help)
    }

    @Test func ruleOrder() throws {
        #expect(try Self.parse("Who is the leader") == .leader)
        #expect(try Self.parse("Is Hamilton leading") == .leader)
        #expect(try Self.parse("Who has the fastest lap") == .fastestLap)
        #expect(try Self.parse("Is there a safety car") == .flag)
        #expect(try Self.parse("Is it a red flag") == .flag)
        #expect(try Self.parse("When does the race start") == .nextSession)
        #expect(try Self.parse("When is the next qualifying") == .nextSession)
        #expect(try Self.parse("How many stops has Hamilton made") == .stops(car: "44"))
        #expect(try Self.parse("Has Norris pitted") == .stops(car: "1"))
        #expect(try Self.parse("Who is ahead of Hamilton") == .gap(car: "44", other: nil))
        #expect(try Self.parse("Which lap is Hamilton on") == .position(car: "44"))
        #expect(try Self.parse("Where am I") == .needsDriver)
    }

    // MARK: Answers on the São Paulo race

    static let times: [UTCms] = [Fixture.raceLightsOut + 300_000, RaceFixture.raceT, Fixture.raceLightsOut + 700_000]

    static func ask(_ intent: VoiceIntent, _ t: UTCms, _ session: LoadedSession?, next: NextSession? = nil,
                    now: Date = Date(timeIntervalSince1970: 0), zone: String = "UTC") -> String {
        VoiceAnswer.answer(intent, at: t, session: session, next: next, now: now, timeZone: TimeZone(identifier: zone) ?? .gmt)
    }

    static func last(_ number: String, _ session: LoadedSession) -> String { session.drivers[number]?.lastName ?? number }

    /// "1.2 s" from F1's "+1.234", worked out here from the text.
    static func secondsText(_ interval: String) -> String {
        let value = Double(interval.dropFirst()) ?? -1
        return String(format: "%.1f s", value)
    }

    @Test func positionMatchesTiming() throws {
        let race = try RaceFixture.race()
        for t in Self.times {
            let timing = race.timing.at(t)
            let rows = Tower.rows(at: t, session: race, favourite: nil)
            #expect(rows.count > 6)
            // P1.
            let p1 = try #require(rows.first)
            #expect(timing[p1.number]?.position == 1)
            #expect(Self.ask(.position(car: p1.number), t, race) == "\(Self.last(p1.number, race)) leads.")
            // A running car with an interval in seconds: its place, its gap, the car ahead.
            var checked = 0
            for (i, row) in rows.enumerated() where i > 0 {
                let state = try #require(timing[row.number])
                guard !state.inPit, !state.retired, !state.stopped, state.position == i + 1,
                      state.interval.hasPrefix("+"), Double(state.interval.dropFirst()) != nil else { continue }
                let ahead = rows[i - 1].number
                let expected = "\(Self.last(row.number, race)) is P\(i + 1), \(Self.secondsText(state.interval)) behind \(Self.last(ahead, race))."
                #expect(Self.ask(.position(car: row.number), t, race) == expected)
                checked += 1
            }
            #expect(checked > 5)
            // The one-car gap is the same answer.
            let second = rows[1].number
            #expect(Self.ask(.gap(car: second, other: nil), t, race) == Self.ask(.position(car: second), t, race))
        }
    }

    @Test func gapMatchesGapPair() throws {
        let race = try RaceFixture.race()
        for t in Self.times {
            let rows = Tower.rows(at: t, session: race, favourite: nil)
            var checked = 0
            for i in 1..<rows.count {
                let (a, b) = (rows[i - 1].number, rows[i].number)
                let answer = Self.ask(.gap(car: b, other: a), t, race)
                switch GapPair.reading(a, b, at: t, session: race) {
                case .gap(let ms, let ahead, let behind, _, _):
                    let tenths = (ms + 50) / 100
                    #expect(answer == "\(Self.last(behind, race)) is \(tenths / 10).\(tenths % 10) s behind \(Self.last(ahead, race)).")
                    checked += 1
                case .lapped(_, let ahead, let behind):
                    #expect(answer.hasPrefix("\(Self.last(behind, race)) is "))
                    #expect(answer.hasSuffix(" behind \(Self.last(ahead, race))."))
                case .inPit, .out:
                    #expect(answer.contains("is in the pits") || answer.contains("is out."))
                default:
                    Issue.record("unexpected reading in the race slice")
                }
            }
            #expect(checked > 5)
            // Order of the two names doesn't matter.
            let (a, b) = (rows[2].number, rows[5].number)
            #expect(Self.ask(.gap(car: a, other: b), t, race) == Self.ask(.gap(car: b, other: a), t, race))
        }
    }

    @Test func tyresMatchStints() throws {
        let race = try RaceFixture.race()
        for t in Self.times {
            let stints = race.stints.at(t)
            var checked = 0
            for (number, list) in stints.sorted(by: { Tower.numberOrder($0.key, $1.key) }) {
                let stint = try #require(list.last)
                let word = ["SOFT": "softs", "MEDIUM": "mediums", "HARD": "hards", "INTERMEDIATE": "intermediates", "WET": "wets"][stint.compound]
                let answer = Self.ask(.tyres(car: number), t, race)
                guard let word else {
                    #expect(answer == "\(Self.last(number, race)) has no tyre data yet.")
                    continue
                }
                let n = stint.totalLaps
                let clause = n == 0 ? "." : ", \(n) \(n == 1 ? "lap" : "laps") on them."
                #expect(answer == "\(Self.last(number, race)) is on \(stint.isNew && n == 0 ? "new " : "")\(word)\(clause)")
                checked += 1
            }
            #expect(checked > 10)
        }
        // A car with no stint at all.
        #expect(Self.ask(.tyres(car: "999"), Self.times[0], race) == "999 has no tyre data yet.")
    }

    @Test func leaderMatchesTower() throws {
        let race = try RaceFixture.race()
        for t in Self.times {
            let rows = Tower.rows(at: t, session: race, favourite: nil)
            let p1 = try #require(rows.first { $0.position == 1 })
            let header = race.header.at(t)
            let lap = try #require(header.lap), total = try #require(header.totalLaps)
            #expect(Self.ask(.leader, t, race) == "\(Self.last(p1.number, race)) leads, lap \(lap) of \(total).")
            #expect(Self.ask(.lap, t, race) == "Lap \(lap) of \(total), \(total - lap) to go.")
        }
    }

    @Test func raceFlagAndFastestLapAtT() throws {
        let race = try RaceFixture.race()
        let t = RaceFixture.raceT
        #expect(Self.ask(.flag, t, race) == VoiceText.flag(KitchenBoard.flag(at: t, session: race)))
        let fastest = RaceEvents.list(until: t, session: race).last {
            if case .fastestLap = $0.kind { return true } else { return false }
        }
        guard case .fastestLap(let car)? = fastest?.kind else {
            Issue.record("the slice should hold a fastest lap by now")
            return
        }
        let best = try #require(race.timing.state(of: car, at: t)?.bestLapMs)
        #expect(Self.ask(.fastestLap, t, race) == "\(Self.last(car, race)) has the fastest lap, \(Tower.lapText(best)).")
    }

    @Test func answersReadNothingAfterT() throws {
        let full = try RaceFixture.race()
        let next = NextSession(contentId: 1, title: "Race", weekend: "W", weekendKey: "k", start: Date(timeIntervalSince1970: 2_000_000_000))
        let now = Date(timeIntervalSince1970: 1_900_000_000)
        for t in Self.times {
            let cut = try RaceFixture.load("sp26-race", streamStart: Fixture.raceStart, cutAt: t)
            let rows = Tower.rows(at: t, session: full, favourite: nil)
            var intents: [VoiceIntent] = [.leader, .lap, .flag, .fastestLap, .nextSession, .needsDriver, .help]
            for row in rows.prefix(8) {
                intents += [.position(car: row.number), .tyres(car: row.number), .stops(car: row.number)]
            }
            for (a, b) in zip(rows, rows.dropFirst()).prefix(8) { intents.append(.gap(car: b.number, other: a.number)) }
            for intent in intents {
                #expect(VoiceAnswer.answer(intent, at: t, session: cut, next: next, now: now, timeZone: .gmt)
                        == VoiceAnswer.answer(intent, at: t, session: full, next: next, now: now, timeZone: .gmt), "\(intent) at \(t)")
            }
        }
    }

    // MARK: Synthetic

    /// Cars 1, 2 and 3 with names; `lines` follow the opening timing.
    static func synthetic(type: String = "Race", timing: [StreamLine], lapCount: [StreamLine] = [], status: [StreamLine] = [],
                          track: [StreamLine] = [], stints: [StreamLine] = []) -> LoadedSession {
        RaceFixture.synthetic(
            type: type, timing: timing, trackStatus: track, sessionStatus: status, lapCount: lapCount,
            drivers: [
                "1": driver("1", "NOR", first: "Lando", last: "Norris"),
                "2": driver("2", "PIA", first: "Oscar", last: "Piastri"),
                "3": driver("3", "VER", first: "Max", last: "Verstappen"),
            ],
            stints: stints, start: s)
    }

    static let s: UTCms = 1_000_000
    static let t: UTCms = s + 200_000

    @Test func positionInPitAndOut() {
        let session = Self.synthetic(timing: [
            timingLine("00:00:00.000", [
                ("1", #""Position":"1""#),
                ("2", #""Position":"2","InPit":true,"IntervalToPositionAhead":{"Value":"+1.200"}"#),
                ("3", #""Position":"3","Retired":true,"Stopped":true"#),
            ]),
            timingLine("00:01:00.000", [("1", #""NumberOfLaps":1"#)]),
        ])
        #expect(Self.ask(.position(car: "2"), Self.t, session) == "Piastri is in the pits, P2.")
        #expect(Self.ask(.position(car: "3"), Self.t, session) == "Verstappen is out.")
        #expect(Self.ask(.position(car: "1"), Self.t, session) == "Norris leads.")
        // A car with no timing yet, and one DriverList doesn't name.
        let none = Self.synthetic(timing: [timingLine("00:00:00.000", [("1", #""Position":"1""#), ("2", #""GapToLeader":"""#)])])
        #expect(Self.ask(.position(car: "2"), Self.t, none) == "Piastri has no position yet.")
        #expect(Self.ask(.position(car: "3"), Self.t, none) == "Verstappen has no position yet.")
        #expect(Self.ask(.position(car: "77"), Self.t, none) == "77 has no position yet.")
        // The gap answer for a car in the pits or out says as Position does.
        #expect(Self.ask(.gap(car: "1", other: "2"), Self.t, session) == "Piastri is in the pits, P2.")
        #expect(Self.ask(.gap(car: "1", other: "3"), Self.t, session) == "Verstappen is out.")
    }

    @Test func positionLappedAndNoInterval() {
        let session = Self.synthetic(timing: [
            timingLine("00:00:00.000", [
                ("1", #""Position":"1""#),
                ("2", #""Position":"2","IntervalToPositionAhead":{"Value":"1L"}"#),
                ("3", #""Position":"3","IntervalToPositionAhead":{"Value":"LAP 2"}"#),
            ]),
            timingLine("00:01:00.000", [("1", #""NumberOfLaps":1"#), ("2", #""NumberOfLaps":1"#), ("3", #""NumberOfLaps":1"#)]),
        ])
        #expect(Self.ask(.position(car: "2"), Self.t, session) == "Piastri is P2, a lap behind Norris.")
        #expect(Self.ask(.position(car: "3"), Self.t, session) == "Verstappen is P3, 2 laps behind Piastri.")
        #expect(Self.ask(.gap(car: "3", other: "2"), Self.t, session) == "Verstappen is 2 laps behind Piastri.")
        let blank = Self.synthetic(timing: [timingLine("00:00:00.000", [("1", #""Position":"1""#), ("2", #""Position":"2""#)])])
        #expect(Self.ask(.position(car: "2"), Self.t, blank) == "Piastri is P2.")
        #expect(VoiceAnswer.lapsBehind("2 LAPS") == 2)
        #expect(VoiceAnswer.lapsBehind("1 LAP") == 1)
        #expect(VoiceAnswer.lapsBehind("+1.2") == nil)
        #expect(VoiceAnswer.lapsBehind("L") == nil)
    }

    @Test func gapReadingsWithoutATime() {
        // Before any car has crossed the line.
        let early = Self.synthetic(timing: [
            timingLine("00:00:00.000", [("1", #""Position":"1""#), ("2", #""Position":"2","IntervalToPositionAhead":{"Value":"+1.0"}"#)]),
        ])
        #expect(Self.ask(.gap(car: "1", other: "2"), Self.t, early) == "Gaps start after the first lap.")
        #expect(Self.ask(.gap(car: "2", other: "2"), Self.t, early) == VoiceText.help)
    }

    @Test func gapOutsideRace() {
        let quali = Self.synthetic(type: "Qualifying", timing: [
            timingLine("00:00:00.000", [("1", #""Position":"1""#), ("2", #""Position":"2","IntervalToPositionAhead":{"Value":"+0.200"}"#)]),
        ])
        #expect(Self.ask(.gap(car: "1", other: "2"), Self.t, quali) == "Gaps are lap-time differences outside a race.")
    }

    @Test func lapInQualifying() {
        let clock = [line(#"00:00:01.000{"Remaining":"00:12:34","Extrapolating":false}"#)]
        let lap = [line(#"00:00:01.000{"CurrentLap":23,"TotalLaps":71}"#)]
        let session = LoadedSession(
            info: Self.synthetic(type: "Qualifying", timing: []).info, drivers: [:], streamStart: Self.s,
            positions: PositionSeries(cars: [:]), timing: TimingTimeline.build(lines: [], streamStart: Self.s),
            stints: StintTimeline.build(lines: [], streamStart: Self.s),
            header: HeaderTimeline.build(lapCount: lap, clock: clock, weather: [], streamStart: Self.s),
            flags: TrackFlags.build(trackStatus: [], raceControl: [], streamStart: Self.s, gmtOffsetSeconds: 0),
            missing: [])
        #expect(Self.ask(.lap, Self.t, session) == "12:34 left.")
        // A race with no lap yet, and nothing else.
        let race = Self.synthetic(timing: [])
        #expect(Self.ask(.lap, Self.t, race) == "No lap count yet.")
        // A lap without a total.
        let open = Self.synthetic(timing: [], lapCount: [line(#"00:00:01.000{"CurrentLap":4}"#)])
        #expect(Self.ask(.lap, Self.t, open) == "Lap 4.")
        #expect(Self.ask(.leader, Self.t, open) == "No leader yet.")
    }

    @Test func leaderWithoutLap() {
        let session = Self.synthetic(timing: [timingLine("00:00:00.000", [("2", #""Position":"1""#)])])
        #expect(Self.ask(.leader, Self.t, session) == "Piastri leads.")
    }

    @Test func stopsCounts() {
        let drivers = [
            timingLine("00:00:00.000", [("1", #""Position":"1""#), ("2", #""Position":"2""#), ("3", #""Position":"3""#)]),
        ]
        let status = lines(#"00:00:10.000{"Status":"Started"}"#)
        // Car 2 stops once (from 60 s to 70 s); car 3 twice (60-70 s and 120-130 s), and has not
        // completed as many laps as the leader.
        let stops = [
            timingLine("00:00:50.000", [("1", #""NumberOfLaps":2"#), ("2", #""NumberOfLaps":2"#), ("3", #""NumberOfLaps":1"#)]),
            timingLine("00:01:00.000", [("2", #""InPit":true"#), ("3", #""InPit":true"#)]),
            timingLine("00:01:10.000", [("2", #""InPit":false,"PitOut":true"#), ("3", #""InPit":false,"PitOut":true"#)]),
            timingLine("00:01:40.000", [("1", #""NumberOfLaps":3"#), ("2", #""NumberOfLaps":3"#), ("3", #""NumberOfLaps":2"#)]),
            timingLine("00:02:00.000", [("3", #""InPit":true"#)]),
            timingLine("00:02:10.000", [("3", #""InPit":false,"PitOut":true"#)]),
        ]
        let laps = lines(#"00:00:00.000{"CurrentLap":1,"TotalLaps":50}"#, #"00:00:50.000{"CurrentLap":3,"TotalLaps":50}"#,
                         #"00:01:40.000{"CurrentLap":4,"TotalLaps":50}"#)
        let session = Self.synthetic(timing: drivers + stops, lapCount: laps, status: status)
        let end = Self.s + 300_000
        #expect(Self.ask(.stops(car: "1"), end, session) == "Norris hasn't stopped yet.")
        // Leader's lap at 60 s is 3, but car 2's own is its completed 2, plus one: lap 3; car 3's own is 2.
        #expect(Self.ask(.stops(car: "2"), end, session) == "Piastri has stopped once, on lap 3.")
        #expect(Self.ask(.stops(car: "3"), Self.s + 100_000, session) == "Verstappen has stopped once, on lap 2.")
        #expect(Self.ask(.stops(car: "3"), end, session) == "Verstappen has stopped 2 times, last on lap 3.")
        // A stop in progress counts.
        #expect(Self.ask(.stops(car: "3"), Self.s + 125_000, session) == "Verstappen has stopped 2 times, last on lap 3.")
        // Before the first stop.
        #expect(Self.ask(.stops(car: "3"), Self.s + 55_000, session) == "Verstappen hasn't stopped yet.")

        // No laps anywhere: no lap is spoken; a qualifying session never speaks one.
        let bare = Self.synthetic(timing: [
            timingLine("00:00:00.000", [("2", #""Position":"1""#)]),
            timingLine("00:01:00.000", [("2", #""InPit":true"#)]),
            timingLine("00:01:10.000", [("2", #""InPit":false,"PitOut":true"#)]),
            timingLine("00:02:00.000", [("2", #""InPit":true"#)]),
            timingLine("00:02:10.000", [("2", #""InPit":false,"PitOut":true"#)]),
        ], status: status)
        // The race still has the leader's lap (LapCount-less: one more than laps done), so a lap is spoken.
        #expect(Self.ask(.stops(car: "2"), end, bare) == "Piastri has stopped 2 times, last on lap 1.")
        let quali = Self.synthetic(type: "Qualifying", timing: [
            timingLine("00:00:00.000", [("2", #""Position":"1""#)]),
            timingLine("00:01:00.000", [("2", #""InPit":true"#)]),
            timingLine("00:01:10.000", [("2", #""InPit":false,"PitOut":true"#)]),
        ], status: status)
        #expect(Self.ask(.stops(car: "2"), end, quali) == "Piastri has stopped once.")
    }

    @Test func noFastestLapYet() {
        let none = Self.synthetic(timing: [timingLine("00:00:00.000", [("1", #""Position":"1""#)])])
        #expect(Self.ask(.fastestLap, Self.t, none) == "No fastest lap yet.")
        let some = Self.synthetic(timing: [
            timingLine("00:00:00.000", [("1", #""Position":"1""#), ("2", #""Position":"2""#)]),
            timingLine("00:01:00.000", [("2", #""LastLapTime":{"Value":"1:30.123","OverallFastest":true},"BestLapTime":{"Value":"1:30.123"}"#)]),
        ])
        #expect(Self.ask(.fastestLap, Self.s + 30_000, some) == "No fastest lap yet.")
        #expect(Self.ask(.fastestLap, Self.t, some) == "Piastri has the fastest lap, 1:30.123.")
    }

    @Test func flagWords() {
        let status = lines(#"00:00:10.000{"Status":"Started"}"#)
        func flag(_ code: String?, finished: Bool = false) -> String {
            let track = code.map { [line(#"00:00:20.000{"Status":"\#($0)"}"#)] } ?? []
            let st = finished ? status + lines(#"00:00:30.000{"Status":"Finished"}"#) : status
            let session = Self.synthetic(timing: [timingLine("00:00:00.000", [("1", #""Position":"1""#)])], status: st, track: track)
            return Self.ask(.flag, Self.t, session)
        }
        #expect(flag(nil) == "The track is clear.")
        #expect(flag("1") == "The track is clear.")
        #expect(flag("2") == "Yellow flag.")
        #expect(flag("4") == "Safety car.")
        #expect(flag("6") == "Virtual safety car.")
        #expect(flag("5") == "Red flag.")
        #expect(flag("1", finished: true) == "Chequered flag.")
        for f in [BoardFlag.green, .yellow, .safetyCar, .vsc, .red, .chequered] { #expect(!VoiceText.flag(f).isEmpty) }
    }

    @Test func nothingComingUp() {
        #expect(Self.ask(.nextSession, Self.t, nil, next: nil) == "Nothing coming up on F1 TV's calendar yet.")
    }

    @Test func nextSessionAndLiveNow() {
        // Sun 22 Nov 2026, 2:00 PM in São Paulo (UTC-3).
        let start = Date(timeIntervalSince1970: 1_795_366_800)
        let next = NextSession(contentId: 1, title: "Race", weekend: "São Paulo", weekendKey: "k", start: start)
        let zone = "America/Sao_Paulo"
        let before = start.addingTimeInterval(-3600)
        #expect(Self.ask(.nextSession, Self.t, nil, next: next, now: before, zone: zone) == "Next: Race, Sun 22 Nov · 2:00 PM.")
        #expect(Self.ask(.nextSession, Self.t, nil, next: next, now: start, zone: zone) == "Live now: Race.")
        #expect(Self.ask(.nextSession, Self.t, nil, next: next, now: start.addingTimeInterval(60), zone: zone) == "Live now: Race.")
    }

    @Test func answersWithoutSession() {
        let intents: [VoiceIntent] = [.position(car: "1"), .gap(car: "1", other: "2"), .gap(car: "1", other: nil), .leader, .lap,
                                      .tyres(car: "1"), .stops(car: "1"), .flag, .fastestLap, .needsDriver]
        for intent in intents {
            #expect(Self.ask(intent, Self.t, nil) == "Play a session to ask about the race.", "\(intent)")
        }
        // A session with no picture time is the same.
        let session = Self.synthetic(timing: [])
        #expect(VoiceAnswer.answer(.leader, at: nil, session: session, next: nil, now: Date(), timeZone: .gmt)
                == "Play a session to ask about the race.")
        // The next session and the help line still answer.
        #expect(Self.ask(.help, Self.t, nil) == VoiceText.help)
        #expect(Self.ask(.nextSession, Self.t, nil, next: nil) == VoiceText.nothingComingUp)
    }

    @Test func voiceTexts() {
        #expect(VoiceQuestion.maxListenSeconds == 10.0)
        #expect(VoiceQuestion.answerSeconds == 8.0)
        #expect(VoiceQuestion.locale == "en-US")
        #expect(VoiceText.ask == "Ask")
        #expect(VoiceText.holdToAsk == "Hold to ask")
        #expect(VoiceText.listening == "Listening…")
        #expect(VoiceText.typeAQuestion == "Type a question")
        #expect(VoiceText.notEnglish == "Voice questions need on-device English speech on this iPhone")
        #expect(VoiceText.permissionsOff == "Microphone or speech recognition is off for Apex DuoView — turn them on in Settings")
        #expect(VoiceText.whichDriver == "Which driver? Say a name, like Hamilton.")
        #expect(VoiceText.help == "Ask about positions, gaps, tyres, stops, the lap, the flag, the fastest lap or the next session.")
        #expect(VoiceText.tyres("Norris", new: true, compound: "softs", laps: 0) == "Norris is on new softs.")
        #expect(VoiceText.tyres("Norris", new: false, compound: "mediums", laps: 1) == "Norris is on mediums, 1 lap on them.")
        #expect(VoiceText.tyres("Norris", new: false, compound: "hards", laps: 12) == "Norris is on hards, 12 laps on them.")
        #expect(VoiceText.compound("INTERMEDIATE") == "intermediates")
        #expect(VoiceText.compound("WET") == "wets")
        #expect(VoiceText.compound("UNKNOWN") == nil)
        #expect(VoiceText.stopped("Norris", times: 1, lap: nil) == "Norris has stopped once.")
        #expect(VoiceText.stopped("Norris", times: 3, lap: nil) == "Norris has stopped 3 times.")
        #expect(VoiceText.stopped("Norris", times: 3, lap: 40) == "Norris has stopped 3 times, last on lap 40.")
        #expect(VoiceText.noTyres("Norris") == "Norris has no tyre data yet.")
        #expect(VoiceAnswer.seconds(ms: 1250) == "1.3 s")
        #expect(VoiceAnswer.seconds(ms: 800) == "0.8 s")
        #expect(VoiceAnswer.seconds(ms: 12_034) == "12.0 s")
    }
}
