import F1TV
import Foundation

public struct AtlasCircuit: Sendable, Equatable, Identifiable {
    public var circuit: HistoryCircuit
    /// Races since the index's first season, up to today.
    public var raceCount: Int
    /// The layout of its newest race; nil when the index has no outline for it.
    public var drawing: HistoryLayout?
    public var id: String { circuit.id }

    public init(circuit: HistoryCircuit, raceCount: Int, drawing: HistoryLayout?) {
        self.circuit = circuit
        self.raceCount = raceCount
        self.drawing = drawing
    }
}

public struct AtlasCountry: Sendable, Equatable, Identifiable {
    public var name: String
    public var circuits: [AtlasCircuit]
    public var id: String { name }

    public init(name: String, circuits: [AtlasCircuit]) {
        self.name = name
        self.circuits = circuits
    }
}

public struct AtlasRow: Sendable, Equatable, Identifiable {
    public var race: HistoryRace
    public var layout: HistoryLayout?
    public var video: CatalogItem?
    /// The video of the nearest newer race that has one: what Then and Now compares this race with.
    public var thenAndNowWith: CatalogItem?
    public var id: String { race.id }

    public init(race: HistoryRace, layout: HistoryLayout?, video: CatalogItem?, thenAndNowWith: CatalogItem?) {
        self.race = race
        self.layout = layout
        self.video = video
        self.thenAndNowWith = thenAndNowWith
    }
}

/// What an Atlas row shows of its race's result.
public enum AtlasResult: Sendable, Equatable {
    case hidden
    /// "Show result": the race's result shows only on a tap.
    case tapToShow
    /// `ClassicText.resultLines`: the winner, pole and fastest lap.
    case lines([String])
}

/// The Archive Atlas: the race history by country and circuit.
public enum Atlas {
    /// Countries A-Z, circuits A-Z. A circuit is kept only with a race since `firstSeason` on or
    /// before `today`. `query` matches name, full name, an earlier name, place or country, ignoring
    /// case and accents ("interlagos" finds José Carlos Pace by "Autódromo de Interlagos").
    public static func countries(_ history: RaceHistory, query: String, today: Date) -> [AtlasCountry] {
        let wanted = RaceHistory.fold(query)
        var byCountry: [String: [AtlasCircuit]] = [:]
        for circuit in history.circuits {
            if !wanted.isEmpty,
                !([circuit.name, circuit.fullName, circuit.place, circuit.country] + circuit.previousNames)
                    .contains(where: { RaceHistory.fold($0).contains(wanted) })
            {
                continue
            }
            let races = Self.races(at: circuit.id, history: history, today: today)
            guard let newest = races.first else { continue }
            byCountry[circuit.country, default: []].append(
                AtlasCircuit(circuit: circuit, raceCount: races.count, drawing: history.layout(newest.layoutId)))
        }
        return byCountry.keys.sorted(by: before).map { name in
            AtlasCountry(
                name: name, circuits: (byCountry[name] ?? []).sorted { before($0.circuit.name, $1.circuit.name) })
        }
    }

    /// Newest first; since `firstSeason`, and no later than `today`'s UTC day.
    public static func races(at circuitId: String, history: RaceHistory, today: Date) -> [HistoryRace] {
        let day = Int((today.timeIntervalSince1970 / 86_400).rounded(.down))
        return history.races(at: circuitId).filter { race in
            race.season >= history.firstSeason && (RaceHistory.dayNumber(race.date).map { $0 <= day } ?? false)
        }
    }

    /// One row per race. `videos` maps a season to its F1 TV items.
    public static func rows(_ races: [HistoryRace], history: RaceHistory, videos: [Int: [CatalogItem]]) -> [AtlasRow] {
        let found = races.map { ClassicMatch.video(for: $0, in: videos[$0.season] ?? [], circuitKey: nil) }
        return races.indices.map { i in
            let race = races[i]
            var newer: (season: Int, round: Int, video: CatalogItem)?
            if found[i] != nil {
                for j in races.indices where j != i {
                    let other = races[j]
                    guard (other.season, other.round) > (race.season, race.round), let v = found[j] else { continue }
                    if newer == nil || (other.season, other.round) < (newer!.season, newer!.round) {
                        newer = (other.season, other.round, v)
                    }
                }
            }
            return AtlasRow(
                race: race, layout: history.layout(race.layoutId), video: found[i], thenAndNowWith: newer?.video)
        }
    }

    /// Whether "Then and Now" can show on `row`: it has a newer video to compare with, and every
    /// season of `rows` as new as its own has been looked up (`lookedUp`), so that newer video is
    /// the nearest one.
    public static func thenAndNowReady(_ row: AtlasRow, rows: [AtlasRow], lookedUp: Set<Int>) -> Bool {
        guard row.thenAndNowWith != nil else { return false }
        return rows.allSatisfy { $0.race.season < row.race.season || lookedUp.contains($0.race.season) }
    }

    /// A row's result: nothing with "Show results" off (or without a result); "Show result" for a
    /// race of `tapToShowSeason` or later until it is `revealed`; otherwise its lines.
    public static func result(_ race: HistoryRace, showResults: Bool, tapToShowSeason: Int?, revealed: Bool)
        -> AtlasResult
    {
        guard showResults, let result = race.result else { return .hidden }
        if let season = tapToShowSeason, race.season >= season, !revealed { return .tapToShow }
        let lines = ClassicText.resultLines(result)
        return lines.isEmpty ? .hidden : .lines(lines)
    }

    /// The season whose results show only on a tap, never in a list (whatever "Show results" says):
    /// that of the newest race on or before `today`'s UTC day, so a race not watched yet is never
    /// spoiled, in January too. Every later season counts as well. nil when no race has been held.
    public static func tapToShowSeason(_ history: RaceHistory, today: Date) -> Int? {
        let day = Int((today.timeIntervalSince1970 / 86_400).rounded(.down))
        return history.races.filter { RaceHistory.dayNumber($0.date).map { $0 <= day } ?? false }.map(\.season).max()
    }

    /// The fallback without an index: items grouped by Grand Prix, A-Z, each group newest first.
    public static func byGrandPrix(_ items: [CatalogItem]) -> [(grandPrix: String, items: [CatalogItem])] {
        let groups = Dictionary(grouping: items, by: grandPrix)
        return groups.keys.sorted(by: before).map { name in
            (
                grandPrix: name,
                items: (groups[name] ?? []).sorted {
                    let a = $0.year ?? 0
                    let b = $1.year ?? 0
                    return a != b ? a > b : $0.contentId < $1.contentId
                }
            )
        }
    }

    /// The item's `meeting`, else its title without a leading year and space.
    private static func grandPrix(_ item: CatalogItem) -> String {
        if !item.meeting.isEmpty { return item.meeting }
        let t = item.title
        let year = t.prefix(4)
        if year.count == 4, year.allSatisfy({ $0.isASCII && $0.isNumber }), t.dropFirst(4).first == " " {
            return String(t.dropFirst(5))
        }
        return t
    }

    private static func before(_ a: String, _ b: String) -> Bool {
        let x = RaceHistory.fold(a)
        let y = RaceHistory.fold(b)
        return x != y ? x < y : a < b
    }
}

/// Every word of the Atlas.
public enum AtlasText {
    public static let title = "Atlas"
    public static let pickCircuit = "Pick a circuit"
    public static let watch = "Watch"
    public static let noVideo = "No video on F1 TV"
    public static let showResults = "Show results"
    public static let byGrandPrix = "Races by Grand Prix"
    public static let thenAndNow = "Then and Now"

    /// "12 races since 1981", "1 race since 1981".
    public static func racesSince(_ n: Int) -> String { "\(n) \(n == 1 ? "race" : "races") since 1981" }
}
