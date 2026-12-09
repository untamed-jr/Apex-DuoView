import Foundation

/// A car on the recap's podium and result cards, as it stood at the flag.
public struct RecapPlace: Sendable, Equatable {
    public var position: Int
    public var number: String
    public var tla: String
    /// "RRGGBB", or "" when unknown.
    public var teamColour: String

    public init(position: Int, number: String, tla: String, teamColour: String) {
        self.position = position
        self.number = number
        self.tla = tla
        self.teamColour = teamColour
    }
}

/// "Your driver's race": where they started and finished, their stops and tyres, their best lap.
public struct RecapDriver: Sendable, Equatable {
    public var number: String
    public var tla: String
    /// The position at lights out; nil when there is no start (a live join with the race under
    /// way) or the car had no position then.
    public var start: Int?
    /// The position at the flag; nil when the car has none.
    public var finish: Int?
    /// Pit stops from lights out to the flag.
    public var stops: Int
    /// F1's compound names ("SOFT", "HARD"), oldest stint first, for the stints at the flag.
    public var compounds: [String]
    public var bestLapMs: Int?

    public init(
        number: String, tla: String, start: Int?, finish: Int?, stops: Int, compounds: [String], bestLapMs: Int?
    ) {
        self.number = number
        self.tla = tla
        self.start = start
        self.finish = finish
        self.stops = stops
        self.compounds = compounds
        self.bestLapMs = bestLapMs
    }

    /// "P8 → P3"; nil when the start or the finish is missing (the card then shows stops and
    /// best lap only).
    public var placesLine: String? {
        guard let start, let finish else { return nil }
        return RecapText.places(start: start, finish: finish)
    }
}

/// One beat on the story strip.
public enum RecapBeat: Sendable, Equatable {
    case lightsOut
    case safetyCar(lap: Int?)
    case vsc(lap: Int?)
    case red(lap: Int?)
    case chequered(lap: Int?)
}

/// One card of the 60-second recap.
public enum RecapCard: Sendable, Equatable {
    /// P1 to P3 large, then `rest` (P4 to P10). `qualifying` is only the card's title ("Top ten").
    case podium(top: [RecapPlace], rest: [RecapPlace], qualifying: Bool)
    case driver(RecapDriver)
    case fastestLap(RecapPlace, lapMs: Int, lap: Int?)
    case biggestGain(RecapPlace, from: Int, to: Int)
    case story([RecapBeat])
    case radio(clip: RadioClip, tla: String)
}

/// The recap on the closed phone: what it says (`script`) and when it plays (`RecapGate`).
public enum Recap {
    public static let cardSeconds = 10.0
    /// The last place the podium card lists.
    public static let restTo = 10

    /// Races, sprints and qualifying.
    public static func eligible(_ session: LoadedSession) -> Bool {
        session.info.isRace || session.info.isQualifying
    }

    /// Whether picture time `t` has reached the session's flag (`SessionFlag.time`).
    public static func flagPassed(at t: UTCms, session: LoadedSession) -> Bool {
        guard let flag = SessionFlag.time(session) else { return false }
        return t >= flag
    }

    /// The cards at picture time `t`, in order; empty unless the session is eligible and `t` has
    /// reached its flag. Everything is read at the flag (which is at or before `t`) except the
    /// radio, which is read up to `t`: nothing after `t` is read. `favourite` is the favourite
    /// driver's racing number (`Tower.carNumber(forDriver:in:)`), or nil.
    ///
    /// - podium: the positions at the flag (P1 to P3, then P4 to P10; the same split in
    ///   qualifying, whose card is titled "Top ten"). Skipped when no car has a position;
    /// - driver (races, with a favourite on the timing): the position at lights out
    ///   (`sessionStatus.started`; nil without one), the position at the flag, the `.pit` events of
    ///   the car from lights out to the flag, the compounds of its stints at the flag and its best
    ///   lap;
    /// - fastest lap: the last `.fastestLap` at or before the flag, with that car's best lap (its
    ///   last lap when the timing has no best). Skipped without one, or without the car's position;
    /// - biggest gain (races, with a lights out): the most places made from lights out to the
    ///   flag by a car not retired or stopped at it; ties go to the better finish. Skipped when
    ///   no one gained;
    /// - story: lights out, each safety car, VSC and red flag starting before the flag, and the
    ///   chequered flag at the session's flag (qualifying's earlier parts' flags are left out);
    /// - radio: the winner's last clip in (flag, t] that has a transcript. Skipped without one.
    ///
    /// `hasTranscript` is called while the script is built, which the app does off the main actor:
    /// build it from a Sendable value (a set of clip paths), not from a main-actor object.
    ///
    /// Qualifying keeps the podium, the fastest lap, the story and the radio.
    public static func script(
        at t: UTCms, session: LoadedSession, favourite: String?,
        hasTranscript: (RadioClip) -> Bool
    ) -> [RecapCard] {
        guard eligible(session), let flag = SessionFlag.time(session), t >= flag else { return [] }
        let race = session.info.isRace
        let timing = session.timing
        let placed: [RecapPlace] = Tower.rows(at: flag, session: session, favourite: nil).compactMap { row in
            row.position.map { RecapPlace(position: $0, number: row.number, tla: row.tla, teamColour: row.teamColour) }
        }
        let events = RaceEvents.list(until: flag, session: session)
        var cards: [RecapCard] = []

        let top = placed.filter { (1...3).contains($0.position) }
        if !top.isEmpty {
            cards.append(
                .podium(top: top, rest: placed.filter { (4...restTo).contains($0.position) }, qualifying: !race))
        }

        if race, let favourite, let state = timing.state(of: favourite, at: flag) {
            let start = session.sessionStatus.started.flatMap { timing.state(of: favourite, at: $0)?.position }
            let stops = events.filter { $0.kind == .pit(car: favourite) }.count
            let compounds = (session.stints.at(flag)[favourite] ?? []).compactMap { compoundName($0.compound) }
            cards.append(
                .driver(
                    RecapDriver(
                        number: favourite, tla: session.drivers[favourite]?.tla ?? favourite,
                        start: start, finish: state.position, stops: stops, compounds: compounds,
                        bestLapMs: state.bestLapMs)))
        }

        if let event = events.last(where: { if case .fastestLap = $0.kind { return true } else { return false } }),
            case .fastestLap(let car) = event.kind, let place = placed.first(where: { $0.number == car }),
            let ms = timing.state(of: car, at: flag)?.bestLapMs ?? timing.state(of: car, at: event.t)?.lastLapMs
        {
            cards.append(.fastestLap(place, lapMs: ms, lap: event.lap))
        }

        if race, let gain = biggestGain(session: session, flag: flag, placed: placed) {
            cards.append(.biggestGain(gain.place, from: gain.from, to: gain.place.position))
        }

        var beats: [RecapBeat] = []
        for event in events {
            switch event.kind {
            case .lightsOut: beats.append(.lightsOut)
            case .safetyCar: beats.append(.safetyCar(lap: event.lap))
            case .vsc: beats.append(.vsc(lap: event.lap))
            case .red: beats.append(.red(lap: event.lap))
            case .chequered where event.t == flag: beats.append(.chequered(lap: event.lap))
            case .chequered, .pit, .fastestLap, .retirement: break
            }
        }
        if !beats.contains(where: { if case .chequered = $0 { return true } else { return false } }) {
            beats.append(.chequered(lap: nil))
        }
        cards.append(.story(beats))

        if let winner = placed.first(where: { $0.position == 1 }),
            let clip = session.radio.visible(at: t, driver: winner.number).last(where: {
                $0.utc > flag && hasTranscript($0)
            })
        {
            cards.append(.radio(clip: clip, tla: winner.tla))
        }
        return cards
    }

    /// The car that made the most places from lights out to the flag.
    private static func biggestGain(session: LoadedSession, flag: UTCms, placed: [RecapPlace]) -> (
        place: RecapPlace, from: Int
    )? {
        guard let started = session.sessionStatus.started else { return nil }
        let atStart = session.timing.at(started)
        var best: (number: String, from: Int, to: Int)?
        for (number, state) in session.timing.at(flag) where !state.retired && !state.stopped {
            guard let to = state.position, let from = atStart[number]?.position, from > to else { continue }
            if let b = best {
                let gain = from - to
                let bestGain = b.from - b.to
                guard
                    gain > bestGain
                        || (gain == bestGain && (to < b.to || (to == b.to && Tower.numberOrder(number, b.number))))
                else { continue }
            }
            best = (number, from, to)
        }
        guard let best, let place = placed.first(where: { $0.number == best.number }) else { return nil }
        return (place, best.from)
    }

    /// F1's compound word, trimmed and upper case; nil for none or one F1 doesn't know yet.
    private static func compoundName(_ compound: String) -> String? {
        let name = compound.trimmingCharacters(in: .whitespaces).uppercased()
        return name.isEmpty || name.contains("UNKNOWN") ? nil : name
    }
}

/// When the recap plays: once, when the phone is shut after the flag.
///
/// It is an event, not a state: the recap plays on the step from open to closed, so someone who
/// watches the whole race on the outer screen (closed from before the flag) gets no recap. A
/// second trigger, the rising edge of "closed and flag passed", is the cheap change if that is
/// wanted. The caller decides `eligible` (the setting is on, and this session's recap has not
/// been shown), so "once per session" lives there.
///
/// A first step that is already closed is no transition (nothing is known of before it). With the
/// app in the background at the moment of closing, the recap is marked pending and plays at the
/// next closed, foreground step, if that is within 30 minutes, inclusive.
public struct RecapGate: Sendable {
    /// How long a pending recap waits for the outer screen.
    public static let waitSeconds: TimeInterval = 1_800

    private var wasClosed: Bool?
    private var pendingSince: Date?

    public init() {}

    /// True means play the recap now. `flagPassed` is whether picture time is at or after the
    /// session's flag at this step: a pending recap is dropped when it no longer is (the picture
    /// went back before the flag), so a recap never shows what the picture has not reached.
    public mutating func step(closed: Bool, foreground: Bool, flagPassed: Bool, eligible: Bool, now: Date) -> Bool {
        let before = wasClosed
        wasClosed = closed
        if let since = pendingSince, now.timeIntervalSince(since) > Self.waitSeconds { pendingSince = nil }
        guard eligible, closed else {
            pendingSince = nil
            return false
        }
        guard flagPassed else {
            pendingSince = nil
            return false
        }
        if before == false, pendingSince == nil {
            // The step from open to closed after the flag.
            if foreground { return true }
            pendingSince = now
            return false
        }
        if foreground, pendingSince != nil {
            pendingSince = nil
            return true
        }
        return false
    }
}

/// The recap's words.
public enum RecapText {
    public static let title = "Recap"
    public static let podium = "Podium"
    public static let topTen = "Top ten"
    public static let fastestLap = "Fastest lap"
    public static let mostPlacesGained = "Most places gained"
    public static let teamRadio = "Team radio"
    public static let swipeToSkip = "Swipe to skip"
    /// The Settings row.
    public static let setting = "Recap after the flag"

    /// "HAM's race".
    public static func driverTitle(tla: String) -> String { "\(tla)'s race" }

    /// "P8 → P3".
    public static func places(start: Int, finish: Int) -> String { "P\(start) → P\(finish)" }

    /// "2 stops", "1 stop".
    public static func stops(_ n: Int) -> String { n == 1 ? "1 stop" : "\(n) stops" }
}
