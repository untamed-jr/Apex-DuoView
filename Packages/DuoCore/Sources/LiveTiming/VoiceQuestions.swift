import Foundation
import F1TV

/// What a spoken question is asking for (Experiment E27). Cars are racing numbers.
public enum VoiceIntent: Sendable, Equatable {
    case position(car: String)
    case gap(car: String, other: String?)
    case leader
    case lap
    case tyres(car: String)
    case stops(car: String)
    case flag
    case fastestLap
    case nextSession
    /// A driver question without a driver we know.
    case needsDriver
    case help
}

/// Turning the words of a question into an intent. English only.
public enum VoiceQuestion {
    /// Listening stops at this many seconds.
    public static let maxListenSeconds = 10.0
    /// How long the answer card shows.
    public static let answerSeconds = 8.0
    public static let locale = "en-US"

    /// Lowercased, diacritics folded, anything that is not a letter or a digit a space, split.
    public static func words(_ text: String) -> [String] {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).lowercased()
        let spaced = String(folded.map { $0.isLetter || $0.isNumber ? $0 : " " })
        return spaced.split(separator: " ").map(String.init)
    }

    /// Words next to a bare number that make it a lap, a place or a turn, not a racing number.
    private static let numberNeighbours: Set<String> = ["lap", "laps", "p", "turn", "place", "position"]

    /// Three-letter codes of recent grids that are also English words a question may hold ("Has
    /// anyone had a pit stop?", "the gap per lap", "on the gas", "the onboard cam"): spoken, they
    /// are the word, never the driver, who is still named by last name, first name or number.
    /// HAM still names Hamilton: fans say it, and a race question has no other use for it.
    public static let codeWords: Set<String> = ["had", "per", "law", "gas", "nor", "ant", "bot", "cam", "col"]

    /// The racing numbers named in `words`, in spoken order, each once. A word names a driver by:
    /// - last name (one or two words);
    /// - three-letter code, unless it is an English word (`codeWords`);
    /// - racing number, for a number that stands alone and is not next to "lap", "p", "turn",
    ///   "place" or "position";
    /// - first name, only when no other driver has it;
    /// - "my driver" or "my guy": `favourite`.
    /// When the same last name or code belongs to two cars, the lower number is taken (as
    /// `Tower.carNumber(forDriver:in:)` does).
    public static func drivers(in words: [String], drivers: [String: DriverInfo], favourite: String?) -> [String] {
        let ordered = drivers.values.sorted { Tower.numberOrder($0.number, $1.number) }
        let lastNames = ordered.map { (number: $0.number, name: Self.words($0.lastName).joined(separator: " ")) }
        let codes = ordered.map { (number: $0.number, code: Self.words($0.tla).joined()) }
        let firstNames = ordered.map { (number: $0.number, name: Self.words($0.firstName).joined(separator: " ")) }
        let numbers = Set(ordered.map(\.number))

        var found: [String] = []
        func add(_ number: String) { if !found.contains(number) { found.append(number) } }

        var i = 0
        while i < words.count {
            let w = words[i]
            let next = i + 1 < words.count ? words[i + 1] : nil
            // "my driver", "my guy"
            if w == "my", let next, next == "driver" || next == "guy" {
                if let favourite { add(favourite) }
                i += 2
                continue
            }
            // A last name of two words, then of one.
            if let next, let hit = lastNames.first(where: { $0.name == w + " " + next }) {
                add(hit.number)
                i += 2
                continue
            }
            if let hit = lastNames.first(where: { !$0.name.isEmpty && $0.name == w }) {
                add(hit.number)
            } else if !codeWords.contains(w), let hit = codes.first(where: { !$0.code.isEmpty && $0.code == w }) {
                add(hit.number)
            } else if numbers.contains(w), w.allSatisfy(\.isNumber), standsAlone(words, i) {
                add(w)
            } else {
                let same = firstNames.filter { $0.name == w }
                if same.count == 1 { add(same[0].number) }
            }
            i += 1
        }
        return found
    }

    /// A number with no "lap", "p", "turn", "place" or "position" on either side.
    private static func standsAlone(_ words: [String], _ i: Int) -> Bool {
        if i > 0, numberNeighbours.contains(words[i - 1]) { return false }
        if i + 1 < words.count, numberNeighbours.contains(words[i + 1]) { return false }
        return true
    }

    /// The question's intent: the first rule that matches.
    public static func parse(_ text: String, drivers: [String: DriverInfo], favourite: String?) -> VoiceIntent {
        let list = words(text)
        let w = Set(list)
        func any(_ options: [String]) -> Bool { options.contains { w.contains($0) } }
        let d = Self.drivers(in: list, drivers: drivers, favourite: favourite)

        if (w.contains("next") && any(["session", "race", "qualifying", "practice", "sprint"]))
            || (w.contains("when") && w.contains("start")) {
            return .nextSession
        }
        if any(["gap", "behind", "ahead", "between"]) {
            return d.isEmpty ? .needsDriver : .gap(car: d[0], other: d.dropFirst().first)
        }
        if any(["tyre", "tyres", "tire", "tires", "compound", "soft", "softs", "medium", "mediums", "hard", "hards"]) {
            return d.isEmpty ? .needsDriver : .tyres(car: d[0])
        }
        if any(["stop", "stops", "stopped", "pit", "pits", "pitted"]) {
            return d.isEmpty ? .needsDriver : .stops(car: d[0])
        }
        if w.contains("fastest") { return .fastestLap }
        if any(["flag", "safety", "vsc", "yellow", "red"]) { return .flag }
        if (w.contains("lap") || w.contains("laps")) && d.isEmpty { return .lap }
        if any(["lead", "leads", "leading", "leader", "winning", "first", "p1"]) { return .leader }
        if let car = d.first { return .position(car: car) }
        if any(["where", "position", "place"]) { return .needsDriver }
        return .help
    }
}

/// Answers from the loaded session at picture time `t`, and from the calendar snapshot. Nothing
/// later than `t` is read.
public enum VoiceAnswer {
    public static func answer(_ intent: VoiceIntent, at t: UTCms?, session: LoadedSession?, next: NextSession?,
                              now: Date, timeZone: TimeZone) -> String {
        switch intent {
        case .nextSession: return nextSession(next, now: now, timeZone: timeZone)
        case .help: return VoiceText.help
        default: break
        }
        guard let session, let t else { return VoiceText.playASession }
        switch intent {
        case .position(let car): return position(car, at: t, session: session)
        case .gap(let car, let other):
            guard let other else { return position(car, at: t, session: session) }
            return gap(car, other, at: t, session: session)
        case .leader: return leader(at: t, session: session)
        case .lap: return lap(at: t, session: session)
        case .tyres(let car): return tyres(car, at: t, session: session)
        case .stops(let car): return stops(car, at: t, session: session)
        case .flag: return VoiceText.flag(KitchenBoard.flag(at: t, session: session))
        case .fastestLap: return fastestLap(at: t, session: session)
        case .needsDriver: return VoiceText.whichDriver
        case .nextSession, .help: return VoiceText.help
        }
    }

    /// The driver's last name; the code, then the number, for a car DriverList doesn't name.
    static func name(_ car: String, _ session: LoadedSession) -> String {
        guard let d = session.drivers[car] else { return car }
        if !d.lastName.isEmpty { return d.lastName }
        return d.tla.isEmpty ? car : d.tla
    }

    /// "1.2 s": whole tenths, halves up.
    static func seconds(ms: Int) -> String {
        let tenths = (max(ms, 0) + 50) / 100
        return "\(tenths / 10).\(tenths % 10) s"
    }

    /// How many laps F1's words for a lapped gap stand for: "1L", "2 L", "LAP 7", "1 LAP", "2 LAPS".
    static func lapsBehind(_ text: String) -> Int? {
        let t = text.trimmingCharacters(in: .whitespaces).uppercased()
        func count(_ s: String) -> Int? {
            let digits = s.trimmingCharacters(in: .whitespaces)
            guard !digits.isEmpty, digits.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
            return Int(digits)
        }
        if t.hasPrefix("LAP "), let n = count(String(t.dropFirst(4))), n > 0 { return n }
        if t.hasSuffix("LAPS"), let n = count(String(t.dropLast(4))), n > 0 { return n }
        if t.hasSuffix("LAP"), let n = count(String(t.dropLast(3))), n > 0 { return n }
        if t.hasSuffix("L"), let n = count(String(t.dropLast(1))), n > 0 { return n }
        return nil
    }

    private static func position(_ car: String, at t: UTCms, session: LoadedSession) -> String {
        let me = name(car, session)
        guard let state = session.timing.state(of: car, at: t) else { return VoiceText.noPosition(me) }
        if state.retired || state.stopped { return VoiceText.isOut(me) }
        guard let place = state.position else { return VoiceText.noPosition(me) }
        if state.inPit { return VoiceText.inPits(me, place: place) }
        if place == 1 { return VoiceText.leads(me) }
        let rows = Tower.rows(at: t, session: session, favourite: nil)
        let ahead = rows.last { ($0.position ?? .max) < place }
        let mine = rows.first { $0.number == car }
        guard let ahead, let mine else { return VoiceText.isAt(me, place: place, behind: nil) }
        let other = name(ahead.number, session)
        let text = mine.interval.trimmingCharacters(in: .whitespaces)
        if let ms = PitCircle.gapMs(text) {
            return VoiceText.isAt(me, place: place, behind: VoiceText.behind(seconds(ms: ms), other))
        }
        if let laps = lapsBehind(text) {
            return VoiceText.isAt(me, place: place, behind: VoiceText.behind(VoiceText.lapsWord(laps), other))
        }
        return VoiceText.isAt(me, place: place, behind: nil)
    }

    private static func gap(_ a: String, _ b: String, at t: UTCms, session: LoadedSession) -> String {
        switch GapPair.reading(a, b, at: t, session: session) {
        case .gap(let ms, let ahead, let behind, _, _):
            return VoiceText.gap(behind: name(behind, session), by: seconds(ms: ms), ahead: name(ahead, session))
        case .lapped(let text, let ahead, let behind):
            let by = lapsBehind(text).map(VoiceText.lapsWord) ?? text
            return VoiceText.gap(behind: name(behind, session), by: by, ahead: name(ahead, session))
        case .inPit(let car), .out(let car):
            return position(car, at: t, session: session)
        case .beforeFirstLap: return VoiceText.gapsStartAfterLap
        case .notRace: return VoiceText.gapsOutsideRace
        case .sameCar: return VoiceText.help
        }
    }

    private static func leader(at t: UTCms, session: LoadedSession) -> String {
        guard let row = Tower.rows(at: t, session: session, favourite: nil).first(where: { $0.position == 1 }) else {
            return VoiceText.noLeader
        }
        let me = name(row.number, session)
        let header = session.header.at(t)
        if session.info.isRace, let lap = header.lap, let total = header.totalLaps { return VoiceText.leads(me, lap: lap, of: total) }
        return VoiceText.leads(me)
    }

    private static func lap(at t: UTCms, session: LoadedSession) -> String {
        let header = session.header.at(t)
        if session.info.isRace, let lap = header.lap {
            guard let total = header.totalLaps else { return VoiceText.lapOnly(lap) }
            return VoiceText.lap(lap, of: total, toGo: max(total - lap, 0))
        }
        if let clock = header.clockRemaining { return VoiceText.timeLeft(BoardText.clock(seconds: clock)) }
        return VoiceText.noLapCount
    }

    private static func tyres(_ car: String, at t: UTCms, session: LoadedSession) -> String {
        let me = name(car, session)
        guard let stint = session.stints.at(t)[car]?.last, let word = VoiceText.compound(stint.compound) else {
            return VoiceText.noTyres(me)
        }
        return VoiceText.tyres(me, new: stint.isNew && stint.totalLaps == 0, compound: word, laps: stint.totalLaps)
    }

    /// Stops are the car's pit-lane entries up to `t`; one still under way counts. "On lap L" is
    /// the car's own lap (the laps it had completed then, plus one) when timing has them, else the
    /// leader's lap from `RaceEvent.lap`; nil outside a race, and then no lap is spoken.
    private static func stops(_ car: String, at t: UTCms, session: LoadedSession) -> String {
        let me = name(car, session)
        let pits = RaceEvents.list(until: t, session: session).filter { $0.kind == .pit(car: car) }
        guard let last = pits.last else { return VoiceText.hasntStopped(me) }
        var lap: Int?
        if session.info.isRace {
            lap = session.timing.state(of: car, at: last.t)?.numberOfLaps.map { $0 + 1 } ?? last.lap
        }
        return VoiceText.stopped(me, times: pits.count, lap: lap)
    }

    private static func fastestLap(at t: UTCms, session: LoadedSession) -> String {
        let events = RaceEvents.list(until: t, session: session)
        for event in events.reversed() {
            guard case .fastestLap(let car) = event.kind else { continue }
            guard let ms = session.timing.state(of: car, at: t)?.bestLapMs else { break }
            return VoiceText.fastest(name(car, session), Tower.lapText(ms))
        }
        return VoiceText.noFastestLap
    }

    private static func nextSession(_ next: NextSession?, now: Date, timeZone: TimeZone) -> String {
        guard let next else { return VoiceText.nothingComingUp }
        if next.start > now { return VoiceText.next(next.title, CalendarText.when(next.start, timeZone: timeZone)) }
        return VoiceText.liveNow(next.title)
    }
}

/// The words of Voice questions. The sentences are the app's own; none comes from the question.
public enum VoiceText {
    public static let ask = "Ask"
    public static let holdToAsk = "Hold to ask"
    public static let listening = "Listening…"
    public static let permissionsOff = "Microphone or speech recognition is off for Apex DuoView — turn them on in Settings"
    public static let notEnglish = "Voice questions need on-device English speech on this iPhone"
    public static let typeAQuestion = "Type a question"

    public static let playASession = "Play a session to ask about the race."
    public static let whichDriver = "Which driver? Say a name, like Hamilton."
    public static let help = "Ask about positions, gaps, tyres, stops, the lap, the flag, the fastest lap or the next session."
    public static let gapsStartAfterLap = "Gaps start after the first lap."
    public static let gapsOutsideRace = "Gaps are lap-time differences outside a race."
    public static let noLapCount = "No lap count yet."
    public static let noFastestLap = "No fastest lap yet."
    public static let nothingComingUp = "Nothing coming up on F1 TV's calendar yet."
    /// Added with the plan: nobody is in P1 at `t`.
    public static let noLeader = "No leader yet."

    public static func leads(_ name: String) -> String { "\(name) leads." }
    public static func leads(_ name: String, lap: Int, of total: Int) -> String { "\(name) leads, lap \(lap) of \(total)." }
    public static func isOut(_ name: String) -> String { "\(name) is out." }
    public static func noPosition(_ name: String) -> String { "\(name) has no position yet." }
    public static func inPits(_ name: String, place: Int) -> String { "\(name) is in the pits, P\(place)." }

    /// "{Last} is P{n}, {behind}." or, with nothing to say about the car ahead, "{Last} is P{n}.".
    public static func isAt(_ name: String, place: Int, behind: String?) -> String {
        guard let behind else { return "\(name) is P\(place)." }
        return "\(name) is P\(place), \(behind)."
    }

    /// "1.2 s behind Norris", "a lap behind Norris".
    public static func behind(_ by: String, _ name: String) -> String { "\(by) behind \(name)" }

    /// "a lap", "2 laps".
    public static func lapsWord(_ n: Int) -> String { n == 1 ? "a lap" : "\(n) laps" }

    public static func gap(behind: String, by: String, ahead: String) -> String { "\(behind) is \(by) behind \(ahead)." }

    public static func lap(_ lap: Int, of total: Int, toGo: Int) -> String { "Lap \(lap) of \(total), \(toGo) to go." }
    /// Added with the plan: a lap but no total.
    public static func lapOnly(_ lap: Int) -> String { "Lap \(lap)." }
    public static func timeLeft(_ clock: String) -> String { "\(clock) left." }

    /// "softs", "mediums", "hards", "intermediates" or "wets" for F1's compound; nil for any other.
    public static func compound(_ f1: String) -> String? {
        switch f1.trimmingCharacters(in: .whitespaces).uppercased() {
        case "SOFT": return "softs"
        case "MEDIUM": return "mediums"
        case "HARD": return "hards"
        case "INTERMEDIATE": return "intermediates"
        case "WET": return "wets"
        default: return nil
        }
    }

    /// "{Last} is on {new }softs, 12 laps on them." With no laps on the set the clause is dropped
    /// ("is on new softs."); one lap is "1 lap on them".
    public static func tyres(_ name: String, new: Bool, compound: String, laps: Int) -> String {
        let base = "\(name) is on \(new ? "new " : "")\(compound)"
        guard laps > 0 else { return base + "." }
        return base + ", \(laps) \(laps == 1 ? "lap" : "laps") on them."
    }
    public static func noTyres(_ name: String) -> String { "\(name) has no tyre data yet." }

    public static func hasntStopped(_ name: String) -> String { "\(name) hasn't stopped yet." }
    public static func stopped(_ name: String, times: Int, lap: Int?) -> String {
        if times == 1 { return "\(name) has stopped once" + (lap.map { ", on lap \($0)" } ?? "") + "." }
        return "\(name) has stopped \(times) times" + (lap.map { ", last on lap \($0)" } ?? "") + "."
    }

    public static func flag(_ f: BoardFlag) -> String {
        switch f {
        case .green: return "The track is clear."
        case .yellow: return "Yellow flag."
        case .safetyCar: return "Safety car."
        case .vsc: return "Virtual safety car."
        case .red: return "Red flag."
        case .chequered: return "Chequered flag."
        }
    }

    public static func fastest(_ name: String, _ time: String) -> String { "\(name) has the fastest lap, \(time)." }

    public static func next(_ title: String, _ when: String) -> String { "Next: \(title), \(when)." }
    public static func liveNow(_ title: String) -> String { "Live now: \(title)." }
}
