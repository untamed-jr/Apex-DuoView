import F1TV
import Foundation

/// The circuit outline as a lap: how far round from the start/finish line a point is, in the
/// direction the cars drive. Geometry only, never shown as data.
public struct LapGeometry: Sendable {
    /// The outline turned to start at the line.
    private let geometry: TrackGeometry
    /// The cars go round in the outline's index order.
    public let forward: Bool
    /// The lap's length in archive units (1/10 m).
    let length: Double

    /// Nil under 4 points. `startIndex` is the outline point at the line (taken round the loop
    /// when out of range).
    public init?(outline: [TrackPoint], startIndex: Int, forward: Bool) {
        guard outline.count >= 4 else { return nil }
        geometry = TrackGeometry(outline: OutlineTracer.outline(outline, startingAt: startIndex))
        self.forward = forward
        length = geometry.length
    }

    /// How far round the lap `p` is, 0..<1 from the line, in the driving direction.
    public func fraction(of p: TrackPoint) -> Double {
        let f = geometry.progress(of: p)
        guard !forward else { return f }
        let back = 1 - f
        return back >= 1 ? 0 : back
    }

    /// Whether the cars go round in the outline's index order: a vote over a few hundred moments
    /// of the cars with the most samples (2 s apart, as far round as a car really moves). The
    /// one implementation; the app's track map uses it too.
    public static func drivesForward(_ geometry: TrackGeometry, positions: PositionSeries) -> Bool {
        let cars = positions.cars.values.sorted { ($0.times.count, $1.number) > ($1.times.count, $0.number) }.prefix(3)
        var votes = 0
        for car in cars {
            let step = max(car.times.count / 200, 1)
            for i in stride(from: 0, to: car.times.count, by: step) {
                let t = car.times[i]
                guard let a = car.mapPoint(at: t), let b = car.mapPoint(at: t + 2_000) else { continue }
                var d = geometry.progress(of: b) - geometry.progress(of: a)
                if d > 0.5 { d -= 1 } else if d < -0.5 { d += 1 }
                guard abs(d) > 0.000_5, abs(d) < 0.1 else { continue }
                votes += d > 0 ? 1 : -1
            }
        }
        return votes >= 0
    }

    /// The lap for `outline`: the line from `OutlineTracer.startFinish` over the whole session's
    /// crossings, the direction from `drivesForward`. Whole session by design (geometry, never
    /// shown as data). Nil while the crossings don't pin the line, or under 4 points.
    public static func make(outline: [TrackPoint], session: LoadedSession) -> LapGeometry? {
        guard outline.count >= 4,
            let start = OutlineTracer.startFinish(
                outline: outline, crossings: session.timing.lineCrossings(upTo: .max),
                tracks: session.positions.cars)
        else { return nil }
        return LapGeometry(
            outline: outline, startIndex: start,
            forward: drivesForward(TrackGeometry(outline: outline), positions: session.positions))
    }
}

/// One car's race distance through a session, in laps: its positions projected on the lap plus
/// its line crossings. Never decreasing.
///
/// - Each sample's fraction of the lap is added to a whole-lap base that goes up when the
///   fraction wraps at the line (and down if it wraps backwards).
/// - At each crossing the distance is put back on the lap count when it is more than half a
///   lap off (a wrap missed in a gap in the data, or the pit lane).
/// - A race starts at lights out (its last sample at or before them): before then the cars are
///   on the formation lap. A car whose
///   first fraction is past half a lap with no lap done sits on the grid behind the line, so it
///   starts just under 0 (only when lights out is known; otherwise the lap count stands).
/// - (0,0) samples (F1's first ones) are skipped. A sample whose step from the last one kept
///   is outside [−0.02 laps, 100 m/s × dt + 0.02 laps] is held back: one bad projection, ahead
///   or behind, would otherwise throw the distance off (ahead, held high by the clamp; behind,
///   as the base for every step after it). Three held-back samples in a row that step
///   consistently with each other (each inside the same window) are the car's new place (a real
///   jump in the feed), and are taken from the first of them. So a sample is taken, or not, once
///   the two after it are known: like `distance(at:)`, read a series extended past picture time.
/// - Built before lights out was known (a live race whose SessionStatus hadn't said "Started"),
///   the series starts again from the grid once it is.
public struct DistanceSeries: Sendable, Equatable {
    /// The fastest a car goes, in archive units (1/10 m) a second: 100 m/s.
    static let maxSpeed = 1_000.0
    /// Allowed either side of a step, in laps (projection noise near corners and crossovers).
    static let marginLaps = 0.02
    /// Held-back samples that, stepping consistently, are taken as the car's new place.
    static let consensus = 3

    public private(set) var times: [UTCms] = []
    public private(set) var distance: [Double] = []

    // Carried between `extend` calls, so extending is building.
    private var base = 0
    private var previous: Double?
    /// The last crossing already used to re-anchor.
    private var anchoredAt: UTCms?
    /// The race's lights out as known when the series was built (nil outside races).
    private var startedAt: UTCms?
    /// The last sample looked at, taken or not.
    private var seen: UTCms?
    /// Samples held back since the last one taken, consistent with each other (time, fraction).
    private var held: [Held] = []
    /// How many samples the never-decreasing clamp raised (for the tests).
    internal private(set) var clamped = 0

    private struct Held: Sendable, Equatable {
        var at: UTCms
        var p: Double
    }

    /// `car`'s distance from its samples at or before `t`.
    public static func build(car: String, session: LoadedSession, lap: LapGeometry, upTo t: UTCms) -> DistanceSeries {
        var series = DistanceSeries()
        series.extend(car: car, session: session, lap: lap, upTo: t)
        return series
    }

    /// Adds `car`'s samples after the last one, up to and including `t` (a live session).
    public mutating func extend(car: String, session: LoadedSession, lap: LapGeometry, upTo t: UTCms) {
        guard let track = session.positions.cars[car] else { return }
        let started = session.info.isRace ? session.sessionStatus.started : nil
        if started != startedAt {
            self = DistanceSeries()
            startedAt = started
        }
        let from: Int
        if let seen {
            from = (F1Values.lastIndex(in: track.times, atOrBefore: seen) ?? -1) + 1
        } else if let started {
            // From the last real sample at or before lights out (the car on the grid), so the
            // distance is known at lights out itself.
            var i = F1Values.lastIndex(in: track.times, atOrBefore: started) ?? 0
            while i > 0, track.point(i) == TrackPoint(x: 0, y: 0) { i -= 1 }
            from = i
        } else {
            from = 0
        }
        var crossings = session.timing.completedLaps(of: car, upTo: t)
            .filter { c in anchoredAt.map { c.crossedAt > $0 } ?? true }[...]
        for i in from..<track.times.count {
            let u = track.times[i]
            guard u <= t else { break }
            seen = u
            let point = track.point(i)
            if point.x == 0 && point.y == 0 { continue }
            let p = lap.fraction(of: point)
            guard let previous, let before = times.last,
                !Self.fits(from: previous, to: p, overMs: u - before, lap: lap)
            else {
                held = []
                take(u, p, started: started, crossings: &crossings)
                continue
            }
            if let last = held.last, !Self.fits(from: last.p, to: p, overMs: u - last.at, lap: lap) { held = [] }
            held.append(Held(at: u, p: p))
            if held.count == Self.consensus {
                let run = held
                held = []
                for sample in run { take(sample.at, sample.p, started: started, crossings: &crossings) }
            }
        }
    }

    /// Whether a step from fraction `a` to `b` in `ms` is one the car could make: no more than
    /// `marginLaps` back, no further on than `maxSpeed` allows plus `marginLaps`.
    private static func fits(from a: Double, to b: Double, overMs ms: Int64, lap: LapGeometry) -> Bool {
        var step = b - a
        if step < -0.5 { step += 1 } else if step > 0.5 { step -= 1 }
        return step >= -marginLaps && step <= maxSpeed * Double(ms) / 1_000 / lap.length + marginLaps
    }

    /// Adds the sample at `u` (fraction `p`): wrapped at the line, re-anchored on the latest
    /// crossing reached since the last sample, clamped never to decrease.
    private mutating func take(_ u: UTCms, _ p: Double, started: UTCms?, crossings: inout ArraySlice<CompletedLap>) {
        var crossing: CompletedLap?
        while let c = crossings.first, c.crossedAt <= u {
            crossing = c
            crossings.removeFirst()
        }
        if let c = crossing { anchoredAt = c.crossedAt }
        var d: Double
        if let previous {
            if p - previous < -0.5 { base += 1 } else if p - previous > 0.5 { base -= 1 }
            d = Double(base) + p
            if let c = crossing, abs(d - Double(c.lap)) > 0.5 {
                let fix = (Double(c.lap) - d).rounded()
                base += Int(fix)
                d += fix
            }
        } else {
            // The first sample: the laps done so far (crossings up to here are counted, not
            // re-anchored to), or the grid behind the line at lights out.
            let k = crossing?.lap ?? 0
            base = started != nil && k == 0 && p > 0.5 ? -1 : k
            d = Double(base) + p
        }
        previous = p
        if let last = distance.last, d < last {
            clamped += 1
            d = last
        }
        times.append(u)
        distance.append(d)
    }

    /// The distance at `t`, between the samples either side. Nil outside the series and between
    /// samples more than `CarTrack.maxGapMs` apart. Like `CarTrack.at`, it reads the first sample
    /// after `t` (at most 5 s on) to interpolate, so a series read at picture time must reach
    /// past it: extend it to the data's reach, not to picture time.
    public func distance(at t: UTCms) -> Double? {
        guard let lo = F1Values.lastIndex(in: times, atOrBefore: t) else { return nil }
        if times[lo] == t { return distance[lo] }
        let hi = lo + 1
        guard hi < times.count, times[hi] - times[lo] <= CarTrack.maxGapMs else { return nil }
        let f = Double(t - times[lo]) / Double(times[hi] - times[lo])
        return distance[lo] + (distance[hi] - distance[lo]) * f
    }

    /// When the car was at distance `d`: the last sample at or under it, interpolated to the
    /// next. Nil outside the series and between samples more than `CarTrack.maxGapMs` apart.
    public func time(atDistance d: Double) -> UTCms? {
        guard d.isFinite, let first = distance.first, let last = distance.last, d >= first, d <= last else {
            return nil
        }
        var lo = 0
        var hi = distance.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if distance[mid] <= d { lo = mid + 1 } else { hi = mid }
        }
        let i = lo - 1
        if distance[i] == d || i + 1 == distance.count { return times[i] }
        let span = times[i + 1] - times[i]
        guard span <= CarTrack.maxGapMs else { return nil }
        let f = (d - distance[i]) / (distance[i + 1] - distance[i])
        return times[i] + Int64((f * Double(span)).rounded())
    }

    /// Where `time(atDistance:)` lands when only samples at or before `limit` may be read.
    enum Match: Equatable {
        /// At or before `limit`.
        case at(UTCms)
        /// The car hadn't come that far by `limit`.
        case later
        /// Outside the series, across a gap of over `CarTrack.maxGapMs`, or after the car's
        /// data has ended.
        case none
    }

    /// When the car was at distance `d`, reading only samples at or before `limit` (as
    /// `time(atDistance:)` within them). Past the last of them it is `.later`, unless that sample
    /// is more than `CarTrack.maxGapMs` before `limit` (no position data at `limit`).
    func match(distance d: Double, notAfter limit: UTCms) -> Match {
        guard d.isFinite, let last = F1Values.lastIndex(in: times, atOrBefore: limit), d >= distance[0] else {
            return .none
        }
        var lo = 0
        var hi = last + 1
        while lo < hi {
            let mid = (lo + hi) / 2
            if distance[mid] <= d { lo = mid + 1 } else { hi = mid }
        }
        let i = lo - 1
        if distance[i] == d { return .at(times[i]) }
        if i == last {
            return F1Values.sub(limit, times[last]) > CarTrack.maxGapMs ? .none : .later
        }
        let span = times[i + 1] - times[i]
        guard span <= CarTrack.maxGapMs else { return .none }
        let f = (d - distance[i]) / (distance[i + 1] - distance[i])
        return .at(times[i] + Int64((f * Double(span)).rounded()))
    }
}

/// Which two onboards Mirror Lap holds level.
public enum MirrorMode: String, Codable, Sendable, CaseIterable {
    /// Two cars in the race now: the car behind keeps the real moment.
    case racing
    /// Two laps of the session (two cars): the later lap keeps the real moment.
    case lapAgainstLap
}

/// A lap of a car, as lap against lap picks it.
public struct LapPick: Codable, Sendable, Hashable {
    public var car: String
    public var lap: Int

    public init(car: String, lap: Int) {
        self.car = car
        self.lap = lap
    }
}

/// A lap from the line to the line: the car's crossing before it to the lap's own.
public typealias LapWindow = (start: UTCms, end: UTCms)

/// Why the mirror isn't running.
public enum MirrorPause: Sendable, Equatable {
    /// Before both cars have crossed the line after the start (nothing to show).
    case beforeStart
    /// In the pit lane: "Mirror paused — {CODE} in the pits".
    case inPit(car: String)
    /// Retired or stopped: "{CODE} is out — pick another car".
    case out(car: String)
    /// No position data for over 5 s: "Mirror paused".
    case noPosition(car: String)
    /// More than a lap apart.
    case tooFarApart
    /// Lap against lap: the later lap ended over 2 s ago (nothing to show).
    case lapDone
    /// The pair can't be mirrored at all.
    case unavailable
}

/// The mirror at a moment.
public struct MirrorReading: Sendable, Equatable {
    /// The car that keeps the real moment (the main feed).
    public var main: String
    /// The car replayed beside it.
    public var held: String
    /// How far behind the main feed the held feed runs, ≥ 0.
    public var lagMs: Int64
    /// Racing: the time between the cars (≥ 0). Lap against lap: the running lap-time
    /// difference, + when the main car's lap is slower so far; nil while the held car hadn't
    /// come as far round its lap by `t` (the gap would come from after picture time: no pill).
    public var gapMs: Int?

    public init(main: String, held: String, lagMs: Int64, gapMs: Int?) {
        self.main = main
        self.held = held
        self.lagMs = lagMs
        self.gapMs = gapMs
    }
}

public enum MirrorState: Sendable, Equatable {
    case mirroring(MirrorReading)
    case paused(MirrorPause)
}

/// Mirror Lap: two onboards held level by track position, not by clock. The car that keeps
/// the real moment is read at `t` (picture time); the other is held back to when it was at the
/// same distance, never ahead.
public enum MirrorLap {
    /// More than this far apart (laps) is too far to mirror.
    public static let maxApartLaps = 1.0
    /// The pair's order must hold this long before the roles swap.
    public static let swapHoldMs: Int64 = 1_000
    /// Lap against lap: the main feed starts this long before the later lap's start.
    public static let leadInMs: Int64 = 3_000
    /// Lap against lap: the mirror runs this long past the later lap's line.
    public static let lapTailMs: Int64 = 2_000

    /// Two cars racing: the car behind is the main feed, the car ahead is held back to when it
    /// was where the car behind is now. Out beats the pits; either beats missing positions.
    public static func racing(
        _ a: String, _ b: String, at t: UTCms, session: LoadedSession,
        series: [String: DistanceSeries]
    ) -> MirrorState {
        let states = [a, b].map { session.timing.state(of: $0, at: t) }
        for (car, state) in zip([a, b], states) {
            guard let state, !state.retired, !state.stopped else { return .paused(.out(car: car)) }
        }
        for (car, state) in zip([a, b], states) where state?.inPit == true || state?.pitOut == true {
            return .paused(.inPit(car: car))
        }
        // Before lights out the race has no distance yet (an addition to the brief's sketch, so
        // the grid reads as "before the start", not as missing positions).
        if session.info.isRace, let started = session.sessionStatus.started, t < started {
            return .paused(.beforeStart)
        }
        guard let da = series[a]?.distance(at: t) else { return .paused(.noPosition(car: a)) }
        guard let db = series[b]?.distance(at: t) else { return .paused(.noPosition(car: b)) }
        if session.info.isRace, da < 0 || db < 0 { return .paused(.beforeStart) }
        let (ahead, behind) = da >= db ? (a, b) : (b, a)
        let (front, back) = (max(da, db), min(da, db))
        if front - back > maxApartLaps { return .paused(.tooFarApart) }
        guard let then = series[ahead]?.time(atDistance: back) else { return .paused(.noPosition(car: ahead)) }
        // A tie on a stretch where the car ahead stood still can find a time after `t`: no lag.
        let lag = max(F1Values.sub(t, then), 0)
        return .mirroring(MirrorReading(main: behind, held: ahead, lagMs: lag, gapMs: Int(clamping: lag)))
    }

    /// Two laps, held level from their lines: the lap that started later is the main feed, the
    /// earlier is held back to when its car had come as far round its own lap. `windows` are
    /// `x`'s and `y`'s, resolved with `lapWindow` once both laps have ended (at pick time), so
    /// the mirror runs while the later lap plays.
    public static func lapAgainstLap(
        _ x: LapPick, _ y: LapPick, windows: (LapWindow, LapWindow), at t: UTCms,
        session: LoadedSession, series: [String: DistanceSeries]
    ) -> MirrorState {
        let (wx, wy) = windows
        guard x.car != y.car, wx.start < wx.end, wy.start < wy.end else { return .paused(.unavailable) }
        // The lap that starts later keeps the real moment (x's on a tie).
        let (main, held, later, earlier) = wx.start >= wy.start ? (x.car, y.car, wx, wy) : (y.car, x.car, wy, wx)
        if t <= later.start {
            return .mirroring(
                MirrorReading(main: main, held: held, lagMs: F1Values.sub(later.start, earlier.start), gapMs: 0))
        }
        if t > F1Values.add(later.end, lapTailMs) { return .paused(.lapDone) }
        guard let mainSeries = series[main], let now = mainSeries.distance(at: t),
            let mainFrom = mainSeries.distance(at: later.start)
        else { return .paused(.noPosition(car: main)) }
        guard let heldSeries = series[held], let heldFrom = heldSeries.distance(at: earlier.start)
        else { return .paused(.noPosition(car: held)) }
        // Only the held car's samples at or before `t` are searched.
        switch heldSeries.match(distance: heldFrom + (now - mainFrom), notAfter: t) {
        case .none:
            return .paused(.noPosition(car: held))
        case .later:
            // Two laps that start closer together than the earlier one falls behind: the held car
            // reaches the place after picture time. Its feed runs level in time (never ahead) and
            // the gap is unknown until then.
            return .mirroring(MirrorReading(main: main, held: held, lagMs: 0, gapMs: nil))
        case .at(let then):
            let gap = F1Values.sub(F1Values.sub(t, later.start), F1Values.sub(then, earlier.start))
            return .mirroring(
                MirrorReading(
                    main: main, held: held, lagMs: F1Values.sub(t, then),
                    gapMs: Int(clamping: gap)))
        }
    }

    /// `pick`'s lap from the car's crossing before it to the lap's own crossing, both at or
    /// before `t`. Nil without a crossing before it (a race's lap 1), or before the lap ends.
    public static func lapWindow(_ pick: LapPick, at t: UTCms, session: LoadedSession) -> LapWindow? {
        let laps = session.timing.completedLaps(of: pick.car, upTo: t)
        guard let i = laps.firstIndex(where: { $0.lap == pick.lap }), i > 0 else { return nil }
        return (start: laps[i - 1].crossedAt, end: laps[i].crossedAt)
    }

    /// `car`'s laps with a window at `t`, oldest first.
    public static func pickableLaps(of car: String, at t: UTCms, session: LoadedSession) -> [CompletedLap] {
        Array(session.timing.completedLaps(of: car, upTo: t).dropFirst())
    }

    /// Each car's quickest pickable lap with a time (the earlier on a tie). Nil unless both have one.
    public static func fastestLaps(_ a: String, _ b: String, at t: UTCms, session: LoadedSession) -> (LapPick, LapPick)?
    {
        func best(_ car: String) -> LapPick? {
            let timed = pickableLaps(of: car, at: t, session: session).filter { $0.lapMs != nil }
            return timed.min { ($0.lapMs ?? 0) < ($1.lapMs ?? 0) }.map { LapPick(car: car, lap: $0.lap) }
        }
        guard let pa = best(a), let pb = best(b) else { return nil }
        return (pa, pb)
    }

    /// The Gap Thermometer's default pair: your driver and the nearer car ahead or behind.
    public static func defaultPair(favourite: String?, at t: UTCms, session: LoadedSession) -> (String, String)? {
        GapPair.defaultPair(favourite: favourite, at: t, session: session)
    }
}

/// Keeps the main feed from flicking between two cars side by side: after an overtake the
/// previous main stays until the new order has held `MirrorLap.swapHoldMs` of picture time,
/// with the held feed level (lag 0), never ahead. A pause or a step back starts again.
public struct MirrorRoles: Sendable {
    private var main: String?
    private var pair: Set<String> = []
    /// When the readings first put the other car as main.
    private var swapSince: UTCms?
    private var last: UTCms?

    public init() {}

    public mutating func settle(_ state: MirrorState, at t: UTCms) -> MirrorState {
        if let last, t < last { reset() }
        last = t
        guard case .mirroring(let reading) = state else {
            reset()
            return state
        }
        let cars: Set<String> = [reading.main, reading.held]
        guard let main, cars == pair, reading.main != main else {
            if main == nil || cars != pair {
                self.main = reading.main
                pair = cars
            }
            swapSince = nil
            return state
        }
        let since = swapSince ?? t
        swapSince = since
        if F1Values.sub(t, since) >= MirrorLap.swapHoldMs {
            self.main = reading.main
            swapSince = nil
            return state
        }
        return .mirroring(MirrorReading(main: main, held: reading.main, lagMs: 0, gapMs: reading.gapMs))
    }

    private mutating func reset() {
        main = nil
        pair = []
        swapSince = nil
    }
}

/// Mirror Lap's words.
public enum MirrorText {
    public static let title = "Mirror Lap"
    public static let racing = "Racing"
    public static let lapAgainstLap = "Lap against lap"
    public static let pickTwoCars = "Pick two cars"
    public static let pickTwoLaps = "Pick two laps"
    public static let fastestLaps = "Fastest laps"
    public static let gapOnHinge = "Gap on the hinge"
    public static let notAvailable = "Mirror Lap needs two onboards and timing \u{2014} not available for this race"
    /// Shown the first time only.
    public static let firstTimeHint =
        "Both cars reach each corner together. The gap on the hinge is the time between them."

    /// The hinge pill: racing "+0.84"; lap against lap "+0.21" or "−0.21" (U+2212). Two
    /// decimals; a gap that rounds to 0 is "+0.00".
    public static func pill(gapMs: Int, mode: MirrorMode) -> String {
        let ms = mode == .racing ? max(gapMs, 0) : gapMs
        let text = seconds(ms)
        return (ms < 0 && text != "0.00" ? "\u{2212}" : "+") + text
    }

    /// "HAM is 0.84 s behind here".
    public static func behindHere(tla: String, gapMs: Int) -> String {
        "\(tla) is \(seconds(max(gapMs, 0))) s behind here"
    }

    /// The line for a pause; nil when there is nothing to say (before the start, a lap done).
    public static func pause(_ p: MirrorPause, session: LoadedSession) -> String? {
        func code(_ car: String) -> String { session.drivers[car]?.tla ?? car }
        switch p {
        case .beforeStart, .lapDone: return nil
        case .inPit(let car): return "Mirror paused \u{2014} \(code(car)) in the pits"
        case .out(let car): return "\(code(car)) is out \u{2014} pick another car"
        case .noPosition: return "Mirror paused"
        case .tooFarApart: return "Too far apart to mirror \u{2014} pick a closer car"
        case .unavailable: return notAvailable
        }
    }

    /// |ms| in seconds to two decimals, rounded half away from zero: "0.84".
    private static func seconds(_ ms: Int) -> String {
        let hundredths = (ms.magnitude + 5) / 10
        let rest = hundredths % 100
        return "\(hundredths / 100).\(rest < 10 ? "0" : "")\(rest)"
    }
}
