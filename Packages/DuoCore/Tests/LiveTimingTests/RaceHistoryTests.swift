import F1TV
import Foundation
import Testing

@testable import LiveTiming

@Suite struct RaceHistoryTests {
    static func sample() throws -> RaceHistory { try RaceHistory(data: try Fixture.data("race-history-sample.json")) }

    /// The bundled index, read straight from the app's resources.
    static func bundledURL() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("DuoApp/Resources/RaceHistory.json")
    }

    static func bundled() throws -> RaceHistory { try RaceHistory(data: try Data(contentsOf: bundledURL())) }

    /// The sample with `edit` applied to its JSON.
    static func edited(_ edit: (inout [String: Any]) -> Void) throws -> Data {
        var json = try #require(
            try JSONSerialization.jsonObject(with: try Fixture.data("race-history-sample.json")) as? [String: Any])
        edit(&json)
        return try JSONSerialization.data(withJSONObject: json)
    }

    static func date(_ ymd: String) -> Date {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "UTC")
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.date(from: ymd)!
    }

    static func race(_ id: String) throws -> HistoryRace { try #require(try sample().races.first { $0.id == id }) }

    // MARK: Loading

    @Test func loadsSample() throws {
        let history = try Self.sample()
        #expect(history.circuits.map(\.id) == ["interlagos", "monaco", "silverstone"])
        #expect(history.races.count == 125)
        #expect(Set(history.races.map(\.circuitId)) == ["interlagos", "monaco", "silverstone"])
        #expect(history.circuit("monaco")?.layouts.isEmpty == false)
        #expect(history.layout("interlagos-2")?.points.isEmpty == false)
    }

    @Test func bundledFileHas1991Brazil() throws {
        let history = try Self.bundled()
        #expect(history.commit == "4e06358bab6493eec219e9479283cced5f40c8e3")
        #expect(history.firstSeason == 1981)
        let race = try #require(history.races.first { $0.id == "1991-02" })
        #expect(race.date == "1991-03-24")
        #expect(race.layoutId == "interlagos-2")
        #expect(race.laps == 71)
        let result = try #require(race.result)
        #expect(result.podium.map(\.driver.id) == ["ayrton-senna", "riccardo-patrese", "gerhard-berger"])
        #expect(result.podium.map(\.constructor) == ["McLaren", "Williams", "McLaren"])
        #expect(result.winnerTimeMs == 5_908_128)
        #expect(result.winnerLaps == 71)
        #expect(result.pole?.id == "ayrton-senna")
        #expect(result.fastestLap?.name == "Nigel Mansell")
        #expect(result.fastestLapTime == "1:20.436")
        for circuit in history.circuits {
            for layout in circuit.layouts {
                #expect(!layout.points.isEmpty, "\(layout.id)")
                let xs = layout.points.map(\.x)
                let ys = layout.points.map(\.y)
                #expect((xs + ys).allSatisfy { (0...1).contains($0) }, "\(layout.id)")
                let side = max(xs.max()! - xs.min()!, ys.max()! - ys.min()!)
                #expect(abs(side - 1) <= 0.001, "\(layout.id)")
            }
        }
        // Every race's circuit and layout exist.
        for race in history.races {
            #expect(history.circuit(race.circuitId) != nil, "\(race.id)")
            #expect(history.layout(race.layoutId) != nil, "\(race.id)")
        }
    }

    /// F1DB skips a disqualified or missing place, so the podium's index is not the finishing place.
    @Test func podiumCanHoldFewerThanThree() throws {
        let history = try Self.bundled()
        let race = try #require(history.races.first { $0.id == "1983-01" })
        let result = try #require(race.result)
        #expect(result.podium.count == 2)
        #expect(result.podium.allSatisfy { !$0.constructor.isEmpty })
        #expect(ClassicText.resultLines(result).first?.hasPrefix("Winner ") == true)
        // No podium in the full file is empty, so the winner is always there.
        #expect(history.races.compactMap(\.result).allSatisfy { !$0.podium.isEmpty })
    }

    @Test func unrunRaceHasNoResult() throws {
        let history = try Self.bundled()
        #expect(history.races.filter { $0.result == nil }.map(\.id) == ["2026-23"])
    }

    @Test func missingFileGivesNil() {
        #expect(RaceHistory.load(contentsOf: nil) == nil)
        #expect(RaceHistory.load(contentsOf: URL(fileURLWithPath: "/nonexistent/RaceHistory.json")) == nil)
    }

    @Test func corruptFileGivesNil() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(
            "RaceHistory-corrupt-\(UUID().uuidString).json")
        try Data("{\"format\":1,".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(RaceHistory.load(contentsOf: url) == nil)
    }

    @Test func loadsBundledFileByUrl() throws {
        let history = try #require(RaceHistory.load(contentsOf: Self.bundledURL()))
        #expect(history.races.count > 800)
    }

    @Test func corruptDataThrows() {
        #expect(throws: RaceHistoryError.self) { try RaceHistory(data: Data("not json".utf8)) }
        #expect(throws: RaceHistoryError.self) { try RaceHistory(data: Data("{}".utf8)) }
    }

    @Test func unknownFormatThrows() throws {
        let data = try Self.edited { $0["format"] = 2 }
        do {
            _ = try RaceHistory(data: data)
            Issue.record("expected a throw")
        } catch RaceHistoryError.unknownFormat(let n) {
            #expect(n == 2)
        }
    }

    @Test func unknownCircuitDriverOrConstructorThrows() throws {
        func mutate(_ edit: @escaping (inout [String: Any]) -> Void) throws -> Data {
            try Self.edited { json in
                var races = json["races"] as! [[String: Any]]
                var race = races[0]
                edit(&race)
                races[0] = race
                json["races"] = races
            }
        }
        let badCircuit = try mutate { $0["circuit"] = "atlantis" }
        #expect(throws: RaceHistoryError.self) { try RaceHistory(data: badCircuit) }
        let badDriver = try mutate { race in
            var result = race["result"] as! [String: Any]
            var podium = result["podium"] as! [[String: Any]]
            podium[0]["driver"] = "nobody"
            result["podium"] = podium
            race["result"] = result
        }
        #expect(throws: RaceHistoryError.self) { try RaceHistory(data: badDriver) }
        let badConstructor = try mutate { race in
            var result = race["result"] as! [String: Any]
            var podium = result["podium"] as! [[String: Any]]
            podium[0]["constructor"] = "nobody"
            result["podium"] = podium
            race["result"] = result
        }
        #expect(throws: RaceHistoryError.self) { try RaceHistory(data: badConstructor) }
    }

    // MARK: Lookup

    @Test func racesAtNewestFirst() throws {
        let history = try Self.sample()
        let races = history.races(at: "interlagos")
        #expect(races.count == history.races.filter { $0.circuitId == "interlagos" }.count)
        #expect(races.first?.id == "2026-20")
        let keys: [Int] = races.map { $0.season * 100 + $0.round }
        #expect(keys == keys.sorted(by: >))
        #expect(history.races(at: "nowhere").isEmpty)
    }

    @Test func circuitByDate() throws {
        let history = try Self.sample()
        #expect(history.circuitId(sessionDate: Self.date("2026-11-08"), circuitName: "") == "interlagos")
        #expect(history.circuitId(sessionDate: Self.date("2026-11-06"), circuitName: "") == "interlagos")
        #expect(history.race(near: Self.date("2026-11-10"))?.id == "2026-20")
        #expect(history.race(near: Self.date("2026-11-12")) == nil)
        #expect(history.race(near: Self.date("2026-11-12"), days: 4)?.id == "2026-20")
    }

    @Test func circuitByName() throws {
        let history = try Self.sample()
        #expect(history.race(near: Self.date("1970-01-01")) == nil)
        #expect(history.circuitId(sessionDate: Self.date("1970-01-01"), circuitName: "Interlagos") == "interlagos")
        #expect(history.circuitId(sessionDate: nil, circuitName: "INTERLAGOS") == "interlagos")
        #expect(history.circuitId(sessionDate: nil, circuitName: "Autodromo Jose Carlos Pace") == "interlagos")
        #expect(history.circuitId(sessionDate: nil, circuitName: "Autódromo de Interlagos") == "interlagos")
        #expect(history.circuitId(sessionDate: nil, circuitName: "sao paulo") == "interlagos")
        #expect(history.circuitId(sessionDate: nil, circuitName: "Monaco") == "monaco")
    }

    @Test func unknownCircuitGivesNil() throws {
        let history = try Self.sample()
        #expect(history.circuitId(sessionDate: nil, circuitName: "Atlantis") == nil)
        #expect(history.circuitId(sessionDate: Self.date("1970-01-01"), circuitName: "") == nil)
        #expect(history.circuit("atlantis") == nil)
        #expect(history.layout("atlantis-1") == nil)
    }

    // MARK: Catalogue match

    static func item(_ id: Int, _ title: String, year: Int? = 1991, minutes: Int? = 100, circuitKey: Int? = nil)
        -> CatalogItem
    {
        CatalogItem(
            contentId: id, title: title, subtype: "REPLAY", genre: "Race",
            durationSeconds: minutes.map { $0 * 60 }, year: year,
            timingRef: circuitKey.map {
                TimingRef(year: year ?? 0, meetingKey: "1", circuitKey: $0, meetingName: "", title: title)
            })
    }

    @Test func matchByName() throws {
        let race = try Self.race("1991-02")
        let items = [
            Self.item(1, "1991 Monaco Grand Prix"), Self.item(2, "1991 Brazilian Grand Prix"),
            Self.item(3, "1990 Brazilian Grand Prix", year: 1990),
        ]
        #expect(ClassicMatch.video(for: race, in: items, circuitKey: nil)?.contentId == 2)
        #expect(
            ClassicMatch.video(for: race, in: [Self.item(4, "1991 BRAZILIAN GRAND PRIX")], circuitKey: nil)?.contentId
                == 4)
    }

    @Test func matchByShortGP() throws {
        let race = try Self.race("1991-02")
        #expect(
            ClassicMatch.video(
                for: race, in: [Self.item(5, "1991 Brazilian GP"), Self.item(6, "1991 Monaco GP")], circuitKey: nil)?
                .contentId == 5)
        // A title with no year field starts with it.
        #expect(
            ClassicMatch.video(for: race, in: [Self.item(7, "1991 Brazilian GP", year: nil)], circuitKey: nil)?
                .contentId == 7)
    }

    @Test func skipsHighlightsAndReviews() throws {
        let race = try Self.race("1991-02")
        let items = [
            Self.item(1, "1991 Brazilian Grand Prix Highlights"),
            Self.item(2, "1991 Brazilian Grand Prix HIGHLIGHTS"),
            Self.item(3, "1991 Brazilian Grand Prix: Race Review"),
            Self.item(4, "1991 Brazilian Grand Prix", minutes: 59),
            Self.item(5, "1991 Brazilian Grand Prix", minutes: 60),
        ]
        #expect(ClassicMatch.video(for: race, in: items, circuitKey: nil)?.contentId == 5)
        #expect(ClassicMatch.video(for: race, in: Array(items.prefix(4)), circuitKey: nil) == nil)
        #expect(
            ClassicMatch.video(
                for: race, in: [Self.item(8, "1991 Brazilian Grand Prix", minutes: nil)], circuitKey: nil)?.contentId
                == 8)
    }

    @Test func matchByCircuitKey() throws {
        let race = try Self.race("1991-02")
        let items = [
            Self.item(1, "Senna's Home Win", circuitKey: 14), Self.item(2, "Monte Carlo 1991", circuitKey: 22),
        ]
        #expect(ClassicMatch.video(for: race, in: items, circuitKey: 14)?.contentId == 1)
        #expect(ClassicMatch.video(for: race, in: items, circuitKey: nil) == nil)
        // A name match comes before the circuit key.
        let both = items + [Self.item(3, "1991 Brazilian Grand Prix")]
        #expect(ClassicMatch.video(for: race, in: both, circuitKey: 14)?.contentId == 3)
    }

    @Test func noVideoMatchGivesNil() throws {
        let race = try Self.race("1991-02")
        #expect(ClassicMatch.video(for: race, in: [], circuitKey: 14) == nil)
        #expect(
            ClassicMatch.video(for: race, in: [Self.item(1, "1991 Monaco Grand Prix", circuitKey: 22)], circuitKey: 14)
                == nil)
        #expect(
            ClassicMatch.video(for: race, in: [Self.item(2, "1992 Brazilian Grand Prix", year: 1992)], circuitKey: nil)
                == nil)
    }

    @Test func prefersLongest() throws {
        let race = try Self.race("1991-02")
        let items = [
            Self.item(30, "1991 Brazilian Grand Prix", minutes: 100),
            Self.item(20, "1991 Brazilian Grand Prix - Full Race", minutes: 150),
            Self.item(10, "1991 Brazilian Grand Prix - Full", minutes: 150),
        ]
        #expect(ClassicMatch.video(for: race, in: items, circuitKey: nil)?.contentId == 10)
    }

    // MARK: Estimates and picks

    @Test func aboutLap() throws {
        let race = try Self.race("1991-02")
        #expect(ClassicMatch.aboutLap(elapsedMs: 0, race: race) == 1)
        #expect(ClassicMatch.aboutLap(elapsedMs: 83_213, race: race) == 1)
        #expect(ClassicMatch.aboutLap(elapsedMs: 83_214, race: race) == 2)
        #expect(ClassicMatch.aboutLap(elapsedMs: 10 * 3_600_000, race: race) == 71)
        #expect(ClassicMatch.aboutLap(elapsedMs: -1, race: race) == nil)
        var unrun = race
        unrun.result = nil
        #expect(ClassicMatch.aboutLap(elapsedMs: 0, race: unrun) == nil)
        var noTime = race
        noTime.result?.winnerTimeMs = nil
        #expect(ClassicMatch.aboutLap(elapsedMs: 0, race: noTime) == nil)
        var noLaps = race
        noLaps.result?.winnerLaps = nil
        #expect(ClassicMatch.aboutLap(elapsedMs: 0, race: noLaps) == nil)
    }

    @Test func defaultPickOrder() throws {
        func race(_ season: Int, _ round: Int = 1) -> HistoryRace {
            HistoryRace(
                id: String(format: "%d-%02d", season, round), season: season, round: round, date: "\(season)-03-01",
                grandPrix: "GP", circuitId: "interlagos", layoutId: "interlagos-2", laps: 70)
        }
        let races = [race(2024), race(1991), race(2005), race(1988)]
        let v91 = Self.item(91, "1991")
        let v05 = Self.item(5, "2005")
        let v24 = Self.item(24, "2024")
        let videos = ["1991-01": v91, "2005-01": v05, "2024-01": v24]
        // The last pick, when it has a video.
        #expect(
            ClassicMatch.defaultPick(races: races, videos: videos, lastPicked: "2005-01", mostWatched: [v24])?.id
                == "2005-01")
        // Not when it has none, nor when it is no longer there.
        #expect(
            ClassicMatch.defaultPick(races: races, videos: videos, lastPicked: "1988-01", mostWatched: [v24, v05])?.id
                == "2024-01")
        #expect(
            ClassicMatch.defaultPick(races: races, videos: videos, lastPicked: "1970-01", mostWatched: [v05])?.id
                == "2005-01")
        // The first most-watched video that is one of the races' videos.
        let other = Self.item(999, "other")
        #expect(
            ClassicMatch.defaultPick(races: races, videos: videos, lastPicked: nil, mostWatched: [other, v05, v24])?.id
                == "2005-01")
        // Else the oldest with a video.
        #expect(
            ClassicMatch.defaultPick(races: races, videos: videos, lastPicked: nil, mostWatched: [other])?.id
                == "1991-01")
        #expect(ClassicMatch.defaultPick(races: races, videos: [:], lastPicked: nil, mostWatched: [v05]) == nil)
        #expect(ClassicMatch.defaultPick(races: [], videos: videos, lastPicked: nil, mostWatched: []) == nil)
    }

    @Test func lapTimesParse() {
        #expect(RaceHistory.lapTimeMs("1:38:28.128") == 5_908_128)
        #expect(RaceHistory.lapTimeMs("1:20.436") == 80_436)
        #expect(RaceHistory.lapTimeMs("59.9") == nil)
        #expect(RaceHistory.lapTimeMs("1:x") == nil)
    }

    // MARK: Text

    @Test func classicTexts() throws {
        let history = try Self.bundled()
        let race = try #require(history.races.first { $0.id == "1991-02" })
        let circuit = try #require(history.circuit("interlagos"))
        #expect(ClassicText.racesAt(circuit) == "Races at Autódromo José Carlos Pace")
        #expect(ClassicText.nowLine(year: 2026, lap: 23, total: 71) == "2026 · Lap 23/71")
        #expect(ClassicText.nowLine(year: 2026, lap: nil, total: 71) == "2026")
        #expect(ClassicText.thenLine(race) == "1991 · Brazilian Grand Prix")
        #expect(ClassicText.aboutLap(12) == "About lap 12 (estimate)")
        #expect(
            ClassicText.resultLines(try #require(race.result)) == [
                "Winner Ayrton Senna · McLaren", "Pole Ayrton Senna", "Fastest lap Nigel Mansell 1:20.436",
            ])
        #expect(ClassicText.resultLines(HistoryResult(podium: [])) == [])
        #expect(ClassicText.title == "Then and Now")
        #expect(ClassicText.watch == "Watch")
        #expect(ClassicText.noVideo == "No video on F1 TV")
        #expect(ClassicText.showResult == "Show result")
        #expect(ClassicText.markLightsOut == "Mark lights out")
        #expect(ClassicText.lineUp == "Line up the starts")
        #expect(ClassicText.refused == "F1 TV won't play two races at once on this account")
        #expect(ClassicText.forgetMarks == "Forget lights-out marks")
        #expect(ClassicText.credit == "Race history: F1DB, CC BY 4.0")
    }
}
