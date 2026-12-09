import F1TV
import Foundation
import Testing

@testable import LiveTiming

@Suite struct AtlasTests {
    static let today = Date(timeIntervalSince1970: 1_796_083_200) // 2026-12-01

    static func sampleData() throws -> Data { try Fixture.data("race-history-sample.json") }
    static func sample() throws -> RaceHistory { try RaceHistory(data: try sampleData()) }

    /// The sample's JSON with `edit` applied.
    static func sample(_ edit: (inout [String: Any]) -> Void) throws -> RaceHistory {
        var json = try #require(try JSONSerialization.jsonObject(with: try sampleData()) as? [String: Any])
        edit(&json)
        return try RaceHistory(data: try JSONSerialization.data(withJSONObject: json))
    }

    static func video(_ id: Int, _ title: String, year: Int, meeting: String = "") -> CatalogItem {
        CatalogItem(
            contentId: id, title: title, subtype: "REPLAY", durationSeconds: 5_400, year: year, meeting: meeting)
    }

    static func interlagosRows(_ videos: [Int: [CatalogItem]], history: RaceHistory) -> [AtlasRow] {
        Atlas.rows(Atlas.races(at: "interlagos", history: history, today: today), history: history, videos: videos)
    }

    // MARK: Countries

    @Test func countriesSortedWithCounts() throws {
        let history = try Self.sample()
        let countries = Atlas.countries(history, query: "", today: Self.today)
        #expect(countries.map(\.name) == ["Brazil", "Monaco", "United Kingdom"])
        let interlagos = try #require(countries.first?.circuits.first)
        #expect(interlagos.id == "interlagos")
        #expect(interlagos.raceCount == 36)
        #expect(interlagos.raceCount == history.races(at: "interlagos").filter { $0.date <= "2026-12-01" }.count)
        #expect(interlagos.drawing?.id == "interlagos-2")
        #expect(countries.map { $0.circuits.map(\.raceCount) } == [[36], [45], [44]])
    }

    @Test func circuitsSortedByNameWithinACountry() throws {
        // One country, the circuits in the file in reverse (Silverstone, Monaco, Interlagos).
        let history = try Self.sample { json in
            var circuits = json["circuits"] as! [[String: Any]]
            for i in circuits.indices { circuits[i]["country"] = "Everywhere" }
            json["circuits"] = Array(circuits.reversed())
        }
        #expect(history.circuits.map(\.id) == ["silverstone", "monaco", "interlagos"])
        let countries = Atlas.countries(history, query: "", today: Self.today)
        #expect(countries.map(\.name) == ["Everywhere"])
        // By name: "José Carlos Pace", "Monaco", "Silverstone".
        #expect(countries[0].circuits.map(\.id) == ["interlagos", "monaco", "silverstone"])
    }

    @Test func countriesSortedWhateverTheFileOrder() throws {
        // Eight countries, listed in the file from Z down to a name that starts with an accent.
        let names = ["Zambia", "Yemen", "Wales", "Peru", "Ecuador", "Chad", "Åland", "Austria"]
        let history = try Self.sample { json in
            let circuits = json["circuits"] as! [[String: Any]]
            let races = json["races"] as! [[String: Any]]
            let monaco = circuits.first { $0["id"] as? String == "monaco" }!
            var extra: [[String: Any]] = []
            var extraRaces: [[String: Any]] = []
            for (k, name) in names.enumerated() {
                var c = monaco
                c["id"] = "extra-\(k)"
                c["name"] = "Circuit \(k)"
                c["country"] = name
                extra.append(c)
                for var r in races where r["circuit"] as? String == "monaco" {
                    r["circuit"] = "extra-\(k)"
                    extraRaces.append(r)
                }
            }
            json["circuits"] = extra + circuits
            json["races"] = races + extraRaces
        }
        let countries = Atlas.countries(history, query: "", today: Self.today)
        // Accents are ignored: "Åland" sorts as "aland", before "Austria".
        #expect(
            countries.map(\.name) == [
                "Åland", "Austria", "Brazil", "Chad", "Ecuador", "Monaco", "Peru",
                "United Kingdom", "Wales", "Yemen", "Zambia",
            ])
    }

    @Test func drawingIsTheNewestRacesLayout() throws {
        let history = try Self.sample()
        let circuits = Atlas.countries(history, query: "", today: Self.today).flatMap(\.circuits)
        // Monaco has 3 layouts and Silverstone 7: the newest race's is not the first or the last of the file.
        #expect(try #require(circuits.first { $0.id == "monaco" }).drawing?.id == "monaco-6")
        #expect(try #require(circuits.first { $0.id == "silverstone" }).drawing?.id == "silverstone-8")
        // Held to `today`: before the 2026 Monaco race the newest one is 2025's.
        let earlier = Atlas.countries(history, query: "", today: Self.date("2026-05-01")).flatMap(\.circuits)
        let newest2025 = try #require(history.races(at: "monaco").first { $0.season == 2025 })
        #expect(try #require(earlier.first { $0.id == "monaco" }).drawing?.id == newest2025.layoutId)
    }

    @Test func racesBeforeFirstSeasonAreLeftOut() throws {
        let history = try Self.sample { json in
            var races = json["races"] as! [[String: Any]]
            var old = races.first { $0["circuit"] as? String == "monaco" }!
            old["season"] = 1980
            old["round"] = 5
            old["date"] = "1980-05-18"
            var onlyOld = old
            onlyOld["circuit"] = "ghost"
            onlyOld["date"] = "1979-05-27"
            onlyOld["season"] = 1979
            races += [old, onlyOld]
            var circuits = json["circuits"] as! [[String: Any]]
            var ghost = circuits.first { $0["id"] as? String == "monaco" }!
            ghost["id"] = "ghost"
            ghost["name"] = "Ghost"
            ghost["country"] = "Ghostland"
            circuits.append(ghost)
            json["circuits"] = circuits
            json["races"] = races
        }
        #expect(history.races(at: "monaco").count == 46)
        #expect(Atlas.races(at: "monaco", history: history, today: Self.today).count == 45)
        let listed = Atlas.countries(history, query: "", today: Self.today)
        #expect(listed.flatMap(\.circuits).first { $0.id == "monaco" }?.raceCount == 45)
        // A circuit whose only races are before the first season is not listed.
        #expect(!listed.map(\.name).contains("Ghostland"))
    }

    @Test func searchFoldsDiacritics() throws {
        let history = try Self.sample()
        func ids(_ query: String) -> [String] {
            Atlas.countries(history, query: query, today: Self.today).flatMap(\.circuits).map(\.id)
        }
        #expect(ids("sao") == ["interlagos"])
        #expect(ids("SÃO") == ["interlagos"])
        #expect(ids("BRAZIL") == ["interlagos"])
        #expect(ids("jose carlos") == ["interlagos"]) // full name's accents
        #expect(ids("circuit de") == ["monaco"]) // full name
        #expect(ids("kingdom") == ["silverstone"]) // country
        #expect(ids("INTERLAGOS") == ["interlagos"]) // an earlier name
        #expect(ids("   ") == ["interlagos", "monaco", "silverstone"])
        #expect(ids("nowhere").isEmpty)
    }

    @Test func circuitsWithoutARaceYetAreLeftOut() throws {
        let history = try Self.sample()
        // Monaco's first race is 1981-05-31; Silverstone's 1981-07-18; Interlagos's 1990.
        let early = Atlas.countries(history, query: "", today: Self.date("1981-06-01")).flatMap(\.circuits)
        #expect(early.map(\.id) == ["monaco"])
        #expect(early.first?.raceCount == 1)
        #expect(Atlas.countries(history, query: "", today: Self.date("1980-12-31")).isEmpty)
    }

    @Test func circuitWithoutDrawingIsListed() throws {
        let history = try Self.sample { json in
            var circuits = json["circuits"] as! [[String: Any]]
            for i in circuits.indices where circuits[i]["id"] as? String == "monaco" {
                circuits[i]["layouts"] = [[String: Any]]()
            }
            json["circuits"] = circuits
        }
        let circuits = Atlas.countries(history, query: "", today: Self.today).flatMap(\.circuits)
        let monaco = try #require(circuits.first { $0.id == "monaco" })
        #expect(monaco.drawing == nil)
        #expect(monaco.raceCount == 45)
        #expect(try #require(circuits.first { $0.id == "interlagos" }).drawing != nil)
        // The race rows carry no outline either.
        let rows = Atlas.rows(
            Atlas.races(at: "monaco", history: history, today: Self.today), history: history, videos: [:])
        #expect(rows.count == 45 && rows.allSatisfy { $0.layout == nil })
    }

    // MARK: Races

    @Test func racesNewestFirstNotFuture() throws {
        let history = try Self.sample()
        let all = Atlas.races(at: "interlagos", history: history, today: Self.today)
        #expect(all.first?.id == "2026-20")
        #expect(all.count == 36)
        let keys = all.map { $0.season * 100 + $0.round }
        #expect(keys == keys.sorted(by: >))

        // The day before the 2026 race it is not listed; the day of it, it is.
        let before = Atlas.races(at: "interlagos", history: history, today: Self.date("2026-11-07"))
        #expect(before.first?.id == "2025-21")
        #expect(before.count == 35)
        #expect(Atlas.races(at: "interlagos", history: history, today: Self.date("2026-11-08")).first?.id == "2026-20")
        // Counted the same way in the circuit list.
        let listed = Atlas.countries(history, query: "", today: Self.date("2026-11-07")).first?.circuits.first
        #expect(listed?.raceCount == 35)
        #expect(Atlas.races(at: "nowhere", history: history, today: Self.today).isEmpty)
    }

    static func date(_ ymd: String) -> Date {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "UTC")
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.date(from: ymd)!
    }

    // MARK: Rows

    @Test func rowsMatchVideosBySeason() throws {
        let history = try Self.sample()
        let brazil91 = Self.video(9_101, "1991 Brazilian Grand Prix", year: 1991)
        let rows = Self.interlagosRows(
            [1991: [brazil91, Self.video(9_102, "1991 Monaco Grand Prix", year: 1991)]], history: history)
        #expect(rows.count == 36)
        let row = try #require(rows.first { $0.race.id == "1991-02" })
        #expect(row.video == brazil91)
        #expect(row.layout?.id == "interlagos-2")
        // A season without items has no video, and so do the rows of seasons not in the map.
        #expect(rows.filter { $0.race.season != 1991 }.allSatisfy { $0.video == nil })
        #expect(Self.interlagosRows([:], history: history).allSatisfy { $0.video == nil })
        // Items of another season are not matched to the race, even with the right title.
        let wrongSeason = Self.interlagosRows([1992: [brazil91]], history: history)
        #expect(wrongSeason.allSatisfy { $0.video == nil })
    }

    @Test func thenAndNowPointsNewer() throws {
        let history = try Self.sample()
        let v91 = Self.video(9_101, "1991 Brazilian Grand Prix", year: 1991)
        let v95 = Self.video(9_501, "1995 Brazilian Grand Prix", year: 1995)
        let v21 = Self.video(2_101, "2021 São Paulo Grand Prix", year: 2021)
        let videos: [Int: [CatalogItem]] = [1991: [v91], 1995: [v95], 2021: [v21]]
        let rows = Self.interlagosRows(videos, history: history)
        func row(_ id: String) throws -> AtlasRow { try #require(rows.first { $0.race.id == id }, "no race \(id)") }
        // Nearest newer race with a video: 1992 to 1994 have none, 1995 does.
        #expect(try row("1991-02").thenAndNowWith == v95)
        #expect(try row("1995-01").thenAndNowWith == v21)
        // No video, no comparison; the newest video compares with nothing.
        #expect(try row("1993-02").video == nil)
        #expect(try row("1993-02").thenAndNowWith == nil)
        #expect(try row("2021-19").thenAndNowWith == nil)

        // The order the races are passed in does not change the answer.
        let oldestFirst = Atlas.rows(
            Atlas.races(at: "interlagos", history: history, today: Self.today).reversed(),
            history: history, videos: videos)
        #expect(oldestFirst.first { $0.race.id == "1991-02" }?.thenAndNowWith == v95)
    }

    @Test func noThenAndNowWithoutNewerVideo() throws {
        let history = try Self.sample()
        // Only one race has a video: nothing newer to compare with.
        let alone = Self.interlagosRows(
            [1991: [Self.video(9_101, "1991 Brazilian Grand Prix", year: 1991)]], history: history)
        #expect(alone.contains { $0.video != nil })
        #expect(alone.allSatisfy { $0.thenAndNowWith == nil })

        // Only older races have videos: the newest of them still has none newer.
        let older = Self.interlagosRows(
            [
                1991: [Self.video(9_101, "1991 Brazilian Grand Prix", year: 1991)],
                1990: [Self.video(9_001, "1990 Brazilian Grand Prix", year: 1990)],
            ], history: history)
        #expect(older.first { $0.race.id == "1991-02" }?.thenAndNowWith == nil)
        #expect(older.first { $0.race.season == 1990 }?.thenAndNowWith?.contentId == 9_101)

        // A newer race without a video does not count, even when the list has many.
        #expect(Self.interlagosRows([:], history: history).allSatisfy { $0.thenAndNowWith == nil })
    }

    @Test func thenAndNowNotReadyWhileANewerSeasonIsUnknown() throws {
        let history = try Self.sample()
        let videos: [Int: [CatalogItem]] = [
            1991: [Self.video(9_101, "1991 Brazilian Grand Prix", year: 1991)],
            1995: [Self.video(9_501, "1995 Brazilian Grand Prix", year: 1995)],
        ]
        let rows = Self.interlagosRows(videos, history: history)
        let all = Set(rows.map(\.race.season))
        let r91 = try #require(rows.first { $0.race.id == "1991-02" })
        #expect(r91.thenAndNowWith?.contentId == 9_501)
        #expect(Atlas.thenAndNowReady(r91, rows: rows, lookedUp: all))
        // A newer season not looked up yet (2001) could hold a nearer video: not ready.
        #expect(!Atlas.thenAndNowReady(r91, rows: rows, lookedUp: all.subtracting([2001])))
        // So could its own season; an older one can't.
        #expect(!Atlas.thenAndNowReady(r91, rows: rows, lookedUp: all.subtracting([1991])))
        #expect(Atlas.thenAndNowReady(r91, rows: rows, lookedUp: all.subtracting([1990])))
        // Nothing to compare with: never ready.
        let r93 = try #require(rows.first { $0.race.season == 1993 })
        #expect(!Atlas.thenAndNowReady(r93, rows: rows, lookedUp: all))
        #expect(!Atlas.thenAndNowReady(r91, rows: rows, lookedUp: []))
    }

    // MARK: Results

    static func race(_ id: String) throws -> HistoryRace {
        try #require(try Self.sample().races.first { $0.id == id && $0.circuitId == "interlagos" }, "no race \(id)")
    }

    @Test func resultHiddenWithTheSwitchOff() throws {
        for id in ["1991-02", "2026-20"] {
            let race = try Self.race(id)
            for revealed in [false, true] {
                for season in [nil, 2026] as [Int?] {
                    #expect(
                        Atlas.result(race, showResults: false, tapToShowSeason: season, revealed: revealed) == .hidden)
                }
            }
        }
    }

    @Test func resultLinesForAnOlderSeason() throws {
        let race = try Self.race("1991-02")
        let lines = ClassicText.resultLines(try #require(race.result))
        #expect(!lines.isEmpty)
        #expect(Atlas.result(race, showResults: true, tapToShowSeason: 2026, revealed: false) == .lines(lines))
        #expect(Atlas.result(race, showResults: true, tapToShowSeason: nil, revealed: false) == .lines(lines))
        // Without a result there is nothing to show.
        var none = race
        none.result = nil
        #expect(Atlas.result(none, showResults: true, tapToShowSeason: 2026, revealed: true) == .hidden)
    }

    @Test func resultTapToShowForTheNewestSeasonAndLater() throws {
        let race = try Self.race("2026-20")
        #expect(Atlas.result(race, showResults: true, tapToShowSeason: 2026, revealed: false) == .tapToShow)
        #expect(Atlas.result(race, showResults: true, tapToShowSeason: 2025, revealed: false) == .tapToShow)
        // A season before it follows the switch.
        let lines = ClassicText.resultLines(try #require(race.result))
        #expect(Atlas.result(race, showResults: true, tapToShowSeason: 2027, revealed: false) == .lines(lines))
    }

    @Test func revealedResultShowsLines() throws {
        let race = try Self.race("2026-20")
        let lines = ClassicText.resultLines(try #require(race.result))
        #expect(Atlas.result(race, showResults: true, tapToShowSeason: 2026, revealed: true) == .lines(lines))
    }

    // MARK: Results only on a tap

    @Test func tapToShowSeasonIsTheNewestRaceHeld() throws {
        let history = try Self.sample()
        // The sample's newest race on or before 2026-12-01 is São Paulo 2026 (2026-11-08).
        #expect(Atlas.tapToShowSeason(history, today: Self.today) == 2026)
        // The day before the sample's first 2026 race (Monaco, 2026-06-07) it is still 2025; on the day, 2026.
        #expect(Atlas.tapToShowSeason(history, today: Self.date("2026-06-06")) == 2025)
        #expect(Atlas.tapToShowSeason(history, today: Self.date("2026-06-07")) == 2026)
        // In January, before any race of the new year, last season's races stay behind a tap.
        #expect(Atlas.tapToShowSeason(history, today: Self.date("2027-01-10")) == 2026)
    }

    @Test func noTapToShowSeasonBeforeAnyRace() throws {
        let history = try Self.sample()
        let first = try #require(history.races.map(\.date).min())
        #expect(Atlas.tapToShowSeason(history, today: Self.date("1950-01-01")) == nil)
        #expect(Atlas.tapToShowSeason(history, today: Self.date(first)) != nil)
        let empty = try Self.sample { $0["races"] = [[String: Any]]() }
        #expect(Atlas.tapToShowSeason(empty, today: Self.today) == nil)
    }

    // MARK: Fallback

    @Test func byGrandPrixWithoutIndex() {
        let items = [
            Self.video(1, "1995 Monaco Grand Prix", year: 1995),
            Self.video(2, "1991 Brazilian Grand Prix", year: 1991, meeting: "Brazilian Grand Prix"),
            Self.video(3, "2019 Brazilian Grand Prix", year: 2019, meeting: "Brazilian Grand Prix"),
            Self.video(4, "2003 Austrian Grand Prix", year: 2003),
            Self.video(5, "1999 Monaco Grand Prix", year: 1999, meeting: "Monaco Grand Prix"),
            Self.video(6, "Grand Prix of nothing", year: 2001),
        ]
        let groups = Atlas.byGrandPrix(items)
        #expect(
            groups.map(\.grandPrix) == [
                "Austrian Grand Prix", "Brazilian Grand Prix", "Grand Prix of nothing", "Monaco Grand Prix",
            ])
        #expect(groups.first { $0.grandPrix == "Brazilian Grand Prix" }?.items.map(\.contentId) == [3, 2])
        #expect(groups.first { $0.grandPrix == "Monaco Grand Prix" }?.items.map(\.contentId) == [5, 1])
        #expect(Atlas.byGrandPrix([]).isEmpty)
    }

    @Test func atlasTexts() {
        #expect(AtlasText.racesSince(12) == "12 races since 1981")
        #expect(AtlasText.racesSince(1) == "1 race since 1981")
        #expect(AtlasText.racesSince(0) == "0 races since 1981")
        #expect(AtlasText.title == "Atlas")
        #expect(AtlasText.pickCircuit == "Pick a circuit")
        #expect(AtlasText.watch == "Watch")
        #expect(AtlasText.noVideo == "No video on F1 TV")
        #expect(AtlasText.showResults == "Show results")
        #expect(AtlasText.byGrandPrix == "Races by Grand Prix")
        #expect(AtlasText.thenAndNow == "Then and Now")
    }
}
