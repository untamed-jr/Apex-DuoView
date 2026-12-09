import Foundation

/// One set of tyres on a stint row: the laps it ran, by the race's lap numbers.
public struct StintBar: Sendable, Equatable {
    /// "SOFT", "MEDIUM", "HARD", "INTERMEDIATE", "WET" (F1's words).
    public var compound: String
    public var isNew: Bool
    /// 1 + the laps run on earlier stints.
    public var fromLap: Int
    /// `fromLap` + the laps run on this set − 1 (one less than `fromLap` for a set just fitted).
    public var toLap: Int
    /// The last stint: the one still going at picture time.
    public var running: Bool

    public init(compound: String, isNew: Bool, fromLap: Int, toLap: Int, running: Bool) {
        self.compound = compound
        self.isNew = isNew
        self.fromLap = fromLap
        self.toLap = toLap
        self.running = running
    }
}

/// One car's stints.
public struct StintRow: Sendable, Equatable {
    public var number: String
    /// The three-letter code; the number for a car DriverList doesn't name.
    public var tla: String
    /// "RRGGBB", or "" when unknown.
    public var teamColour: String
    public var position: Int?
    public var bars: [StintBar]

    public init(number: String, tla: String, teamColour: String, position: Int?, bars: [StintBar]) {
        self.number = number
        self.tla = tla
        self.teamColour = teamColour
        self.position = position
        self.bars = bars
    }
}

/// A timed lap of the running stint.
public struct PaceLap: Sendable, Equatable {
    public var lap: Int
    public var ms: Int
    public var clean: Bool

    public init(lap: Int, ms: Int, clean: Bool) {
        self.lap = lap
        self.ms = ms
        self.clean = clean
    }
}

/// The running stint's laps and the line fitted to the clean ones.
public struct PaceTrend: Sendable, Equatable {
    public var laps: [PaceLap]
    /// How much slower each lap is than the one before, with the fuel burnt off allowed for
    /// (`Strategy.fuelMsPerLap`): nil under 5 clean laps.
    public var slopeMsPerLap: Double?
    /// The fitted line's value at the stint's first lap; nil with the slope.
    public var interceptMs: Double?

    public init(laps: [PaceLap], slopeMsPerLap: Double?, interceptMs: Double?) {
        self.laps = laps
        self.slopeMsPerLap = slopeMsPerLap
        self.interceptMs = interceptMs
    }
}

/// Where a stop would put a car. Cars are by racing number.
public struct RejoinLine: Sendable, Equatable {
    public var position: Int
    /// The car it would come out behind; nil when it would come out in the lead.
    public var behind: String?
    /// How far behind `behind`; 0 when `behind` is nil.
    public var behindMs: Int
    /// The next car on track behind the rejoin point (the "ahead of {CODE}" car); nil when there is none.
    public var ahead: String?
    /// How far ahead of `ahead`; 0 when `ahead` is nil.
    public var aheadMs: Int

    public init(position: Int, behind: String?, behindMs: Int, ahead: String?, aheadMs: Int) {
        self.position = position
        self.behind = behind
        self.behindMs = behindMs
        self.ahead = ahead
        self.aheadMs = aheadMs
    }
}

/// "Pit now?" for one car.
public struct PitNow: Sendable, Equatable {
    /// A stop now.
    public var now: RejoinLine
    /// A stop in 1, 2 and 3 laps (`Strategy.projectedLaps`), from each car's pace trend.
    public var inLaps: [RejoinLine]
    /// The gap to the next car behind on track is more than the pit loss in use (also when there
    /// is no car behind).
    public var free: Bool
    /// The track is under a safety car or VSC.
    public var safetyCar: Bool
    /// What a stop under one costs, from this session's stops under one; nil with none. The
    /// lines use it, in place of the pit loss, when it exists and `safetyCar` is true.
    public var safetyCarLossMs: Int?

    public init(now: RejoinLine, inLaps: [RejoinLine], free: Bool, safetyCar: Bool, safetyCarLossMs: Int?) {
        self.now = now
        self.inLaps = inLaps
        self.free = free
        self.safetyCar = safetyCar
        self.safetyCarLossMs = safetyCarLossMs
    }
}

/// Where the pit loss in use came from.
public enum PitLossSource: Sendable, Equatable {
    /// This session's clean stops: how many.
    case session(stops: Int)
    /// The value stored for this circuit.
    case stored
    /// `PitCircle.typicalLossMs`.
    case typical
}

public struct PitLossInUse: Sendable, Equatable {
    public var ms: Int
    public var source: PitLossSource

    public init(ms: Int, source: PitLossSource) {
        self.ms = ms
        self.source = source
    }
}

/// The Strategy Lab's numbers: every car's stints, the clean laps and pace trend of the
/// running one, and where a stop now, or in 1 to 3 laps, would put a car. Each function takes
/// the picture time `t` and reads nothing after it.
public enum Strategy {
    /// What a lap's time falls by for the fuel burnt, in ms (0.032 s/kg × 1.6 kg a lap). It is
    /// added back to each clean lap before the fit, so the slope left is the tyres'.
    public static let fuelMsPerLap = 51.2
    /// The trend needs this many clean laps.
    public static let minCleanLaps = 5
    /// A lap over this times the stint's median lap isn't clean.
    public static let cleanFactor = 1.07
    /// "In 1 lap", "In 2 laps", "In 3 laps".
    public static let projectedLaps = [1, 2, 3]

    /// A stop under a safety car or VSC costs this much, or isn't a stop to measure.
    static let safetyCarLossRangeMs: ClosedRange<Int> = 5_000...45_000
    /// The cars that did not stop a stop is measured against: at least this many.
    static let minFieldCars = 3

    // MARK: Stints

    /// One row per car in race order (by position); cars without a position follow, by number.
    /// A car with timing but no stints yet has a row with no bars. Any session.
    public static func stints(at t: UTCms, session: LoadedSession) -> [StintRow] {
        let states = session.timing.at(t)
        let numbers = Set(states.keys).union(
            session.stints.cars.keys.filter { stints(of: $0, at: t, session: session) != nil })
        let ranked = numbers.sorted { a, b in
            switch (states[a]?.position, states[b]?.position) {
            case let (x?, y?) where x != y: return x < y
            case (_?, nil): return true
            case (nil, _?): return false
            default: return Tower.numberOrder(a, b)
            }
        }
        return ranked.map { number in
            StintRow(
                number: number, tla: session.drivers[number]?.tla ?? number,
                teamColour: session.drivers[number]?.teamColour ?? "",
                position: states[number]?.position,
                bars: bars(of: stints(of: number, at: t, session: session) ?? []))
        }
    }

    static func stints(of car: String, at t: UTCms, session: LoadedSession) -> [Stint]? {
        guard let history = session.stints.cars[car], let i = F1Values.lastIndex(in: history.times, atOrBefore: t)
        else { return nil }
        return history.stints[i]
    }

    /// Each stint's laps run are `totalLaps − startLaps`; `fromLap` is 1 + the laps run before.
    static func bars(of stints: [Stint]) -> [StintBar] {
        var next = 1
        return stints.enumerated().map { i, stint in
            let run = max(stint.totalLaps - stint.startLaps, 0)
            defer { next += run }
            return StintBar(
                compound: stint.compound, isNew: stint.isNew, fromLap: next, toLap: next + run - 1,
                running: i == stints.count - 1)
        }
    }

    /// The car's running stint (the last): its compound and the lap it began on. Nil with no stints.
    static func runningStint(of car: String, at t: UTCms, session: LoadedSession) -> (compound: String, fromLap: Int)? {
        guard let stints = stints(of: car, at: t, session: session), let last = bars(of: stints).last else {
            return nil
        }
        return (last.compound, last.fromLap)
    }

    // MARK: Clean laps and pace

    /// The running stint's timed laps by `t`, oldest first, each marked clean or not. A lap is
    /// clean when it is not lap 1, not an in or out lap (a stop's time in the lane overlaps it),
    /// the track was clear (TrackStatus 1) for all of it, the lap before it was not under a
    /// safety car, VSC or red flag, all three sectors were set, the stint is not on intermediates
    /// or wets, and it is within 107 % of the stint's middle lap: the median time of the laps
    /// that pass every other test. The stint's first lap is 1 + the laps run on earlier stints
    /// (TimingAppData may lag the line by a few seconds, so the stint's end isn't used).
    public static func cleanLaps(of car: String, at t: UTCms, session: LoadedSession) -> [PaceLap] {
        guard let stint = runningStint(of: car, at: t, session: session) else { return [] }
        let wet = isWet(stint.compound)
        let completed = session.timing.completedLaps(of: car, upTo: t)
        var byLap: [Int: CompletedLap] = [:]
        for lap in completed { byLap[lap.lap] = lap }
        let stops = PitCircle.pitStops(of: car, upTo: t, timing: session.timing)
        func underNeutralisation(_ start: UTCms, _ end: UTCms) -> Bool {
            session.flags.spans.contains { $0.start < end && ($0.end ?? .max) > start }
        }
        let timed = completed.filter { $0.lap >= stint.fromLap && $0.lapMs != nil }
        let candidates: [(lap: Int, ms: Int, ok: Bool)] = timed.compactMap { lap in
            guard let ms = lap.lapMs else { return nil }
            let end = lap.crossedAt
            // The line before it, else as long before the line as the lap took.
            let start = byLap[lap.lap - 1]?.crossedAt ?? end - Int64(ms)
            let previousStart = byLap[lap.lap - 2]?.crossedAt ?? start - Int64(byLap[lap.lap - 1]?.lapMs ?? ms)
            let ok =
                !wet
                && lap.lap >= 2
                && lap.sectors.count == 3 && !lap.sectors.contains(.empty)
                && !stops.contains { $0.in < end && ($0.out ?? t) > start }
                && session.flags.clearThroughout(from: start, to: end)
                && !underNeutralisation(previousStart, start)
            return (lap.lap, ms, ok)
        }
        let middle = candidates.filter(\.ok).map(\.ms).sorted()
        let limit = middle.isEmpty ? 0 : Double(middle[middle.count / 2]) * cleanFactor
        return candidates.map { PaceLap(lap: $0.lap, ms: $0.ms, clean: $0.ok && Double($0.ms) <= limit) }
    }

    static func isWet(_ compound: String) -> Bool {
        compound == "INTERMEDIATE" || compound == "WET"
    }

    /// The running stint's laps and a line fitted to its clean ones: least squares of
    /// `ms + fuelMsPerLap × (lap − firstLap)` on `lap − firstLap`, `firstLap` being the stint's
    /// first lap. Slope and intercept are nil under `minCleanLaps` clean laps (so for a stint on
    /// intermediates or wets, which has none). Nil outside races and sprints.
    public static func pace(of car: String, at t: UTCms, session: LoadedSession) -> PaceTrend? {
        guard session.info.isRace else { return nil }
        let laps = cleanLaps(of: car, at: t, session: session)
        let clean = laps.filter(\.clean)
        guard clean.count >= minCleanLaps, let first = runningStint(of: car, at: t, session: session)?.fromLap else {
            return PaceTrend(laps: laps, slopeMsPerLap: nil, interceptMs: nil)
        }
        let xs = clean.map { Double($0.lap - first) }
        let ys = zip(clean, xs).map { Double($0.ms) + fuelMsPerLap * $1 }
        let n = Double(clean.count)
        let sx = xs.reduce(0, +)
        let sy = ys.reduce(0, +)
        let sxx = xs.reduce(0) { $0 + $1 * $1 }
        let sxy = zip(xs, ys).reduce(0) { $0 + $1.0 * $1.1 }
        let denominator = n * sxx - sx * sx
        guard denominator != 0 else { return PaceTrend(laps: laps, slopeMsPerLap: nil, interceptMs: nil) }
        let slope = (n * sxy - sx * sy) / denominator
        return PaceTrend(laps: laps, slopeMsPerLap: slope, interceptMs: (sy - slope * sx) / n)
    }

    // MARK: Pit loss

    /// The pit loss in use: this session's clean stops (`PitCircle.sessionStops`), else `storedMs`
    /// (this circuit's), else 22 s.
    public static func pitLoss(at t: UTCms, session: LoadedSession, storedMs: Int?) -> PitLossInUse {
        let stops = PitCircle.sessionStops(until: t, session: session)
        let ms = PitCircle.pitLossMs(sessionStops: stops, storedMs: storedMs)
        if !stops.isEmpty { return PitLossInUse(ms: ms, source: .session(stops: stops.count)) }
        return PitLossInUse(ms: ms, source: storedMs == nil ? .typical : .stored)
    }

    /// What a stop under a safety car or VSC costs, in ms: the median over this session's stops
    /// by `t` whose pit entry fell in one. A stop's cost is the time from the line before it
    /// went in to the line after it came out, less the median time the cars that did not stop
    /// took between the same two crossings (the same lap numbers; at least 3 such cars), as
    /// laps under a safety car are far slower than green pace, so the green-pace measure of
    /// `PitCircle.sessionStops` doesn't hold. A stop counts when that is 5-45 s and no red flag
    /// overlaps it. Races only; nil with no stop to measure.
    public static func safetyCarLossMs(until t: UTCms, session: LoadedSession) -> Int? {
        let spans = session.flags.spans
        func neutralised(_ at: UTCms) -> Bool {
            spans.contains { ($0.kind == .safetyCar || $0.kind == .vsc) && $0.start <= at && at < ($0.end ?? .max) }
        }
        var laps: [String: [Int: UTCms]] = [:]
        func crossings(_ car: String) -> [Int: UTCms] {
            if let known = laps[car] { return known }
            let made = Dictionary(session.timing.completedLaps(of: car, upTo: t).map { ($0.lap, $0.crossedAt) }) {
                _, last in last
            }
            laps[car] = made
            return made
        }
        var stopsOf: [String: [(in: UTCms, out: UTCms?)]] = [:]
        func stops(_ car: String) -> [(in: UTCms, out: UTCms?)] {
            if let known = stopsOf[car] { return known }
            let made = PitCircle.pitStops(of: car, upTo: t, timing: session.timing)
            stopsOf[car] = made
            return made
        }
        var costs: [Int] = []
        for walk in PitCircle.stopWalks(until: t, session: session) {
            guard neutralised(walk.stop.in),
                !spans.contains(where: { $0.kind == .red && $0.start < walk.after && ($0.end ?? .max) > walk.before })
            else { continue }
            let mine = crossings(walk.car)
            guard let from = mine.first(where: { $0.value == walk.before })?.key,
                let to = mine.first(where: { $0.value == walk.after })?.key
            else { continue }
            var field: [Int] = []
            for other in session.timing.cars.keys where other != walk.car {
                let theirs = crossings(other)
                guard let a = theirs[from], let b = theirs[to],
                    !stops(other).contains(where: { $0.in < b && ($0.out ?? t) > a })
                else { continue }
                field.append(Int(b - a))
            }
            guard field.count >= minFieldCars else { continue }
            let cost = Int(walk.after - walk.before) - field.sorted()[field.count / 2]
            if safetyCarLossRangeMs.contains(cost) { costs.append(cost) }
        }
        return costs.isEmpty ? nil : costs.sorted()[costs.count / 2]
    }

    // MARK: Pit now?

    /// Where `car` would come out if it stopped at `t`, and in 1, 2 and 3 laps. Nil outside races,
    /// and for a car in the pits, retired, stopped, or whose gap isn't known.
    ///
    /// For a car on track, `lapMs(c, k)` is its raw lap time k laps ahead, for lap L + k (L the
    /// laps it has finished): with a trend, `intercept + (slope − fuel) × (L + k − firstLap)`
    /// (the fuel allowance comes back out, so stints that began on different laps compare
    /// fairly); without one, its typical lap, flat. Its gap to the leader after n laps is the gap
    /// now plus the sum over k of its lap less the leader's, rounded once at the end; a car with
    /// no lap time to go on (or a leader with none) keeps its gap. "In n laps" is
    /// `PitCircle.rejoin` over those gaps. The lines use `safetyCarLossMs` instead of `pitLossMs`
    /// under a safety car or VSC when there is one.
    public static func pitNow(car: String, at t: UTCms, session: LoadedSession, pitLossMs: Int) -> PitNow? {
        guard session.info.isRace else { return nil }
        let states = session.timing.at(t)
        guard let me = states[car], !me.inPit, !me.retired, !me.stopped else { return nil }
        let gaps = PitCircle.gapsToLeader(states, at: t, timing: session.timing)
        guard gaps[car] != nil else { return nil }
        let inPit = Set(states.filter { $0.value.inPit }.keys)
        let leader = states.first { $0.value.position == 1 }?.key

        let status = session.flags.at(t).status
        let neutralised =
            status == .safetyCar || status == .safetyCarInThisLap || status == .vsc || status == .vscEnding
        let scLoss = neutralised ? safetyCarLossMs(until: t, session: session) : nil
        let loss = scLoss ?? pitLossMs

        func line(_ at: [String: Int]) -> RejoinLine? {
            guard let place = PitCircle.rejoin(car: car, gaps: at, inPit: inPit, leader: leader, pitLossMs: loss) else {
                return nil
            }
            return RejoinLine(
                position: place.position, behind: place.behind?.car, behindMs: place.behind?.gapMs ?? 0,
                ahead: place.ahead?.car, aheadMs: place.ahead?.gapMs ?? 0)
        }
        guard let now = line(gaps) else { return nil }

        var lapTimes: [String: (Int) -> Double?] = [:]
        for number in gaps.keys {
            lapTimes[number] = lapTimeModel(
                of: number, laps: states[number]?.numberOfLaps ?? 0, at: t, session: session)
        }
        let inLaps = projectedLaps.compactMap { n -> RejoinLine? in
            var projected = gaps
            if let leader, let leaderLap = lapTimes[leader] {
                for (number, gap) in gaps where number != leader {
                    guard let lap = lapTimes[number] else { continue }
                    var drift = 0.0
                    for k in 1...n {
                        if let mine = lap(k), let theirs = leaderLap(k) { drift += mine - theirs }
                    }
                    projected[number] = PitCircle.finiteMs(Double(gap) + drift) ?? gap
                }
            }
            return line(projected)
        }

        // A free stop: the next car behind on track is further back than the stop costs.
        let onTrack = PitCircle.ordered(gaps.filter { $0.key == car || !inPit.contains($0.key) }, leader: leader)
        let behindMe = onTrack.firstIndex { $0.key == car }.flatMap { i in onTrack.dropFirst(i + 1).first }
        let free = behindMe.map { $0.value - (gaps[car] ?? 0) > loss } ?? true
        return PitNow(now: now, inLaps: inLaps, free: free, safetyCar: neutralised, safetyCarLossMs: scLoss)
    }

    /// The car's raw lap time k laps ahead (see `pitNow`); nil when it has neither a trend nor a
    /// typical lap.
    static func lapTimeModel(of car: String, laps: Int, at t: UTCms, session: LoadedSession) -> ((Int) -> Double?)? {
        if let trend = pace(of: car, at: t, session: session), let slope = trend.slopeMsPerLap,
            let intercept = trend.interceptMs, let first = runningStint(of: car, at: t, session: session)?.fromLap
        {
            return { k in intercept + (slope - fuelMsPerLap) * Double(laps + k - first) }
        }
        if let typical = PitCircle.typicalLapMs(of: car, at: t, session: session) {
            return { _ in Double(typical) }
        }
        return nil
    }
}

/// The Strategy Lab's words.
public enum StrategyText {
    public static let title = "Strategy"
    public static let stints = "Stints"
    public static let pace = "Pace"
    public static let pitNowTitle = "Pit now?"
    public static let freeStop = "A free stop"
    public static let safetyCarNote = "A stop now costs less (safety car)"
    public static let notEnoughCleanLaps = "Not enough clean laps yet"
    public static let racesOnly = "Pit now? works in races and sprints."
    public static let noTiming = "Strategy needs timing \u{2014} not available for this session"

    /// "Out P7".
    public static func out(_ position: Int) -> String { "Out P\(position)" }

    /// "1.4 s behind ALO".
    public static func behind(ms: Int, tla: String) -> String { "\(PitCircle.secondsText(ms)) behind \(tla)" }

    /// "2.0 s ahead of GAS".
    public static func ahead(ms: Int, tla: String) -> String { "\(PitCircle.secondsText(ms)) ahead of \(tla)" }

    /// "In 1 lap", "In 2 laps".
    public static func inLaps(_ n: Int) -> String { n == 1 ? "In 1 lap" : "In \(n) laps" }

    /// "+0.07 s a lap (estimate)"; "\u{2212}0.02 s a lap (estimate)" (a minus sign) when the lap
    /// times fall. To the hundredth; a slope that rounds to 0.00 reads "+0.00".
    public static func trend(slopeMsPerLap: Double) -> String {
        let hundredths = Int((abs(slopeMsPerLap) / 10).rounded())
        let sign = slopeMsPerLap < 0 && hundredths > 0 ? "\u{2212}" : "+"
        return "\(sign)\(hundredths / 100).\(hundredths % 100 < 10 ? "0" : "")\(hundredths % 100) s a lap (estimate)"
    }

    /// "Pit loss 21.8 s (this race, 6 stops)", "Pit loss 22.5 s (Interlagos, stored)" ("(stored)"
    /// with no circuit name), "Pit loss 22.0 s (typical)".
    public static func pitLoss(_ loss: PitLossInUse, circuit: String) -> String {
        let what: String
        switch loss.source {
        case .session(let stops): what = "this race, \(stops) \(stops == 1 ? "stop" : "stops")"
        case .stored: what = circuit.isEmpty ? "stored" : "\(circuit), stored"
        case .typical: what = "typical"
        }
        return "Pit loss \(PitCircle.secondsText(loss.ms)) (\(what))"
    }
}
