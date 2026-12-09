import F1TV
import Foundation

public enum RaceHistoryError: Error, Sendable {
    case unreadable
    case unknownFormat(Int)
}

public struct HistoryPerson: Sendable, Equatable {
    public var id: String
    public var name: String
    public var code: String

    public init(id: String, name: String, code: String) {
        self.id = id
        self.name = name
        self.code = code
    }
}

public struct HistoryPodiumPlace: Sendable, Equatable {
    public var driver: HistoryPerson
    /// The constructor's name ("McLaren"), not its id.
    public var constructor: String

    public init(driver: HistoryPerson, constructor: String) {
        self.driver = driver
        self.constructor = constructor
    }
}

/// A circuit's outline, normalised so the larger side spans 0...1. y runs down, as in SVG.
public struct HistoryLayout: Sendable, Equatable {
    public var id: String
    public var points: [TrackPoint]

    public init(id: String, points: [TrackPoint]) {
        self.id = id
        self.points = points
    }
}

public struct HistoryCircuit: Sendable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var fullName: String
    public var previousNames: [String]
    public var place: String
    public var country: String
    public var layouts: [HistoryLayout]

    public init(
        id: String, name: String, fullName: String, previousNames: [String], place: String,
        country: String, layouts: [HistoryLayout]
    ) {
        self.id = id
        self.name = name
        self.fullName = fullName
        self.previousNames = previousNames
        self.place = place
        self.country = country
        self.layouts = layouts
    }
}

public struct HistoryResult: Sendable, Equatable {
    /// The places F1DB has, in finishing order. A disqualified or missing place is skipped, so
    /// this can hold fewer than three and an index is not a finishing position. The first is always
    /// the winner: a race without one has no result (`scripts/f1db-subset.py`, `build_result`).
    public var podium: [HistoryPodiumPlace]
    public var winnerTimeMs: Int?
    public var winnerLaps: Int?
    public var pole: HistoryPerson?
    public var fastestLap: HistoryPerson?
    public var fastestLapTime: String?

    public init(
        podium: [HistoryPodiumPlace], winnerTimeMs: Int? = nil, winnerLaps: Int? = nil,
        pole: HistoryPerson? = nil, fastestLap: HistoryPerson? = nil, fastestLapTime: String? = nil
    ) {
        self.podium = podium
        self.winnerTimeMs = winnerTimeMs
        self.winnerLaps = winnerLaps
        self.pole = pole
        self.fastestLap = fastestLap
        self.fastestLapTime = fastestLapTime
    }
}

public struct HistoryRace: Sendable, Equatable, Identifiable {
    /// "1991-02": the season and the round.
    public var id: String
    public var season: Int
    public var round: Int
    /// "1991-03-24".
    public var date: String
    public var grandPrix: String
    public var circuitId: String
    public var layoutId: String
    public var laps: Int
    /// nil for a race not yet run.
    public var result: HistoryResult?

    public init(
        id: String, season: Int, round: Int, date: String, grandPrix: String, circuitId: String,
        layoutId: String, laps: Int, result: HistoryResult? = nil
    ) {
        self.id = id
        self.season = season
        self.round = round
        self.date = date
        self.grandPrix = grandPrix
        self.circuitId = circuitId
        self.layoutId = layoutId
        self.laps = laps
        self.result = result
    }
}

/// The classic-race index: F1DB's circuits, outlines and results from 1981 (CC BY 4.0), read from the
/// bundled `RaceHistory.json` (format 1, made by `scripts/f1db-subset.py`).
public struct RaceHistory: Sendable {
    public static let resourceName = "RaceHistory"
    public static let resourceExtension = "json"

    public let commit: String
    public let firstSeason: Int
    public let circuits: [HistoryCircuit]
    public let races: [HistoryRace]

    private let circuitsById: [String: HistoryCircuit]
    private let layoutsById: [String: HistoryLayout]
    /// Race dates as whole days since 1970-01-01 (UTC), parallel to `races`.
    private let raceDays: [Int]

    public init(data: Data) throws {
        let file: File
        do { file = try JSONDecoder().decode(File.self, from: data) } catch { throw RaceHistoryError.unreadable }
        guard file.format == 1 else { throw RaceHistoryError.unknownFormat(file.format) }

        func person(_ id: String) throws -> HistoryPerson {
            guard let d = file.drivers[id] else { throw RaceHistoryError.unreadable }
            return HistoryPerson(id: id, name: d.name, code: d.code)
        }
        var circuits: [HistoryCircuit] = []
        for c in file.circuits {
            let layouts = c.layouts.map { l in
                HistoryLayout(
                    id: l.id, points: l.points.compactMap { $0.count == 2 ? TrackPoint(x: $0[0], y: $0[1]) : nil })
            }
            circuits.append(
                HistoryCircuit(
                    id: c.id, name: c.name, fullName: c.fullName,
                    previousNames: c.previousNames ?? [], place: c.place,
                    country: c.country, layouts: layouts))
        }
        let byId = Dictionary(circuits.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        var races: [HistoryRace] = []
        var days: [Int] = []
        for r in file.races {
            guard byId[r.circuit] != nil, let day = Self.dayNumber(r.date) else { throw RaceHistoryError.unreadable }
            var result: HistoryResult?
            if let x = r.result {
                let podium = try x.podium.map { place -> HistoryPodiumPlace in
                    guard let name = file.constructors[place.constructor] else { throw RaceHistoryError.unreadable }
                    return HistoryPodiumPlace(driver: try person(place.driver), constructor: name)
                }
                result = HistoryResult(
                    podium: podium,
                    winnerTimeMs: x.winnerTime.flatMap(Self.lapTimeMs),
                    winnerLaps: x.winnerLaps,
                    pole: try x.pole.map(person),
                    fastestLap: try x.fastestLap.map { try person($0.driver) },
                    fastestLapTime: x.fastestLap?.time)
            }
            races.append(
                HistoryRace(
                    id: String(format: "%d-%02d", r.season, r.round), season: r.season,
                    round: r.round, date: r.date, grandPrix: r.grandPrix, circuitId: r.circuit,
                    layoutId: r.layout, laps: r.laps, result: result))
            days.append(day)
        }

        self.commit = file.source.commit
        self.firstSeason = file.firstSeason
        self.circuits = circuits
        self.races = races
        self.circuitsById = byId
        self.layoutsById = Dictionary(
            circuits.flatMap(\.layouts).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.raceDays = days
    }

    /// The index at `url`: nil for a missing url, an unreadable file or corrupt data. Never throws.
    public static func load(contentsOf url: URL?) -> RaceHistory? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? RaceHistory(data: data)
    }

    public func circuit(_ id: String) -> HistoryCircuit? { circuitsById[id] }

    public func layout(_ id: String) -> HistoryLayout? { layoutsById[id] }

    /// Newest first.
    public func races(at circuitId: String) -> [HistoryRace] {
        races.filter { $0.circuitId == circuitId }.sorted { ($0.season, $0.round) > ($1.season, $1.round) }
    }

    /// The race held within `days` days of `date` (whole UTC days); the nearest if several.
    public func race(near date: Date, days: Int = 3) -> HistoryRace? {
        let day = Int((date.timeIntervalSince1970 / 86_400).rounded(.down))
        var best: (index: Int, gap: Int)?
        for (i, d) in raceDays.enumerated() {
            let gap = abs(d - day)
            if gap <= days, best == nil || gap < best!.gap { best = (i, gap) }
        }
        return best.map { races[$0.index] }
    }

    /// The circuit of the race near `sessionDate`, else the one `circuitName` names (case and
    /// diacritics ignored) by id, name, full name, earlier name or place.
    public func circuitId(sessionDate: Date?, circuitName: String) -> String? {
        if let sessionDate, let race = race(near: sessionDate) { return race.circuitId }
        let wanted = Self.fold(circuitName)
        guard !wanted.isEmpty else { return nil }
        return circuits.first { c in
            ([c.id, c.name, c.fullName, c.place] + c.previousNames).contains { Self.fold($0) == wanted }
        }?.id
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// "h:mm:ss.fff" or "m:ss.fff" in milliseconds.
    static func lapTimeMs(_ text: String) -> Int? {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard (2...3).contains(parts.count) else { return nil }
        let secs = parts[parts.count - 1].split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(secs.count), let s = Int(secs[0]) else { return nil }
        var ms = 0
        if secs.count == 2 {
            let frac = String(secs[1].prefix(3))
            guard let f = Int(frac) else { return nil }
            ms = f * (frac.count == 1 ? 100 : frac.count == 2 ? 10 : 1)
        }
        guard let minutes = Int(parts[parts.count - 2]), let hours = parts.count == 3 ? Int(parts[0]) : 0 else {
            return nil
        }
        return ((hours * 60 + minutes) * 60 + s) * 1000 + ms
    }

    /// "1991-03-24" as whole days since 1970-01-01 (proleptic Gregorian, no time zone).
    static func dayNumber(_ date: String) -> Int? {
        let p = date.split(separator: "-")
        guard p.count == 3, let y0 = Int(p[0]), let m = Int(p[1]), let d = Int(p[2]),
            (1...12).contains(m), (1...31).contains(d)
        else { return nil }
        let y = m <= 2 ? y0 - 1 : y0
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }

    // MARK: Format 1

    private struct File: Decodable {
        struct Source: Decodable { var commit: String }
        struct Driver: Decodable {
            var name: String
            var code: String
        }
        struct Layout: Decodable {
            var id: String
            var points: [[Double]]
        }
        struct Circuit: Decodable {
            var id: String
            var name: String
            var fullName: String
            var previousNames: [String]?
            var place: String
            var country: String
            var layouts: [Layout]
        }
        struct Place: Decodable {
            var driver: String
            var constructor: String
        }
        struct FastestLap: Decodable {
            var driver: String
            var time: String?
        }
        struct Result: Decodable {
            var podium: [Place]
            var winnerTime: String?
            var winnerLaps: Int?
            var pole: String?
            var fastestLap: FastestLap?
        }
        struct Race: Decodable {
            var season: Int
            var round: Int
            var date: String
            var grandPrix: String
            var circuit: String
            var layout: String
            var laps: Int
            var result: Result?
        }
        var format: Int
        var source: Source
        var firstSeason: Int
        var drivers: [String: Driver]
        var constructors: [String: String]
        var circuits: [Circuit]
        var races: [Race]
    }
}

/// Finds the F1 TV video of a classic race, and the estimates the Then and Now pane shows.
public enum ClassicMatch {
    /// The season's full-race video for `race`: the title names the Grand Prix, else the video is at
    /// `circuitKey`. Highlights, shows (a ":" in the title) and anything under an hour are left out.
    /// The longest wins, then the lowest content id.
    public static func video(for race: HistoryRace, in items: [CatalogItem], circuitKey: Int?) -> CatalogItem? {
        let candidates = items.filter { item in
            guard (item.year ?? firstYear(of: item.title)) == race.season,
                !item.title.contains(":"),
                !item.title.lowercased().contains("highlight")
            else { return false }
            return item.durationSeconds.map { $0 >= 3600 } ?? true
        }
        let full = RaceHistory.fold(race.grandPrix)
        let short = RaceHistory.fold(race.grandPrix.replacingOccurrences(of: "Grand Prix", with: "GP"))
        var pool = candidates.filter {
            let title = RaceHistory.fold($0.title)
            return title.contains(full) || title.contains(short)
        }
        if pool.isEmpty, let circuitKey {
            pool = candidates.filter { $0.timingRef?.circuitKey == circuitKey }
        }
        return pool.min {
            let a = $0.durationSeconds ?? 0
            let b = $1.durationSeconds ?? 0
            return a != b ? a > b : $0.contentId < $1.contentId
        }
    }

    private static func firstYear(of title: String) -> Int? {
        let digits = title.prefix(4)
        return digits.count == 4 && digits.allSatisfy(\.isASCII) ? Int(digits) : nil
    }

    /// The lap the winner would be on `elapsedMs` into the race, taking every lap as the same length.
    /// nil without a result, the winner's time or laps, and before the start.
    public static func aboutLap(elapsedMs: Int64, race: HistoryRace) -> Int? {
        guard elapsedMs >= 0, let result = race.result, let time = result.winnerTimeMs, time > 0,
            let laps = result.winnerLaps, laps > 0
        else { return nil }
        let done = Int((Double(elapsedMs) * Double(laps) / Double(time)).rounded(.down))
        return min(laps, done + 1)
    }

    /// The race to open with: the last one picked if it has a video; else the first of `mostWatched`
    /// (in `archiveRaces()` order) that is one of the races' videos; else the oldest race with a video.
    public static func defaultPick(
        races: [HistoryRace], videos: [String: CatalogItem], lastPicked: String?,
        mostWatched: [CatalogItem]
    ) -> HistoryRace? {
        if let lastPicked, videos[lastPicked] != nil, let race = races.first(where: { $0.id == lastPicked }) {
            return race
        }
        for item in mostWatched {
            if let race = races.first(where: { videos[$0.id]?.contentId == item.contentId }) { return race }
        }
        return races.filter { videos[$0.id] != nil }.min { ($0.season, $0.round) < ($1.season, $1.round) }
    }
}

/// Every word the Then and Now pane shows.
public enum ClassicText {
    public static let title = "Then and Now"
    public static let watch = "Watch"
    public static let noVideo = "No video on F1 TV"
    public static let showResult = "Show result"
    public static let markLightsOut = "Mark lights out"
    public static let lineUp = "Line up the starts"
    public static let refused = "F1 TV won't play two races at once on this account"
    public static let forgetMarks = "Forget lights-out marks"
    public static let credit = "Race history: F1DB, CC BY 4.0"

    public static func racesAt(_ circuit: HistoryCircuit) -> String { "Races at \(circuit.fullName)" }

    public static func nowLine(year: Int, lap: Int?, total: Int?) -> String {
        guard let lap else { return "\(year)" }
        return "\(year) · Lap \(lap)" + (total.map { "/\($0)" } ?? "")
    }

    public static func thenLine(_ race: HistoryRace) -> String { "\(race.season) · \(race.grandPrix)" }

    public static func aboutLap(_ n: Int) -> String { "About lap \(n) (estimate)" }

    public static func resultLines(_ result: HistoryResult) -> [String] {
        var lines: [String] = []
        if let winner = result.podium.first { lines.append("Winner \(winner.driver.name) · \(winner.constructor)") }
        if let pole = result.pole { lines.append("Pole \(pole.name)") }
        if let fastest = result.fastestLap {
            lines.append(["Fastest lap", fastest.name, result.fastestLapTime].compactMap { $0 }.joined(separator: " "))
        }
        return lines
    }
}
