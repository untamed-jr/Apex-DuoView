import Foundation

/// B8-DIR Auto director: battles found in the timing at picture time, ranked, and offered one at
/// a time ("Battle for P4: NOR and PIA, 0.6 s. Show onboards?"). It offers, never switches: the
/// viewer's tap puts the pair's onboards in the multiview (`DirectorPlacement`, in Multiview).
///
/// A battle is two cars next to each other in a race, both on track (not in the pits, retired or
/// stopped), and either
/// - **close:** the one behind within 1.0 s of the one ahead (F1's interval) without a break for
///   at least 2 laps' worth of picture time (the chasing car's last lap time, else the leading
///   car's), or
/// - **closing:** the gap at the line shrinking on each of the last 3 laps they both finished,
///   by at least 0.3 s a lap in all, and now within 3.0 s (the 3.0 s is the builder's call: a car
///   closing from far back isn't a battle yet).
///
/// Only green running counts: a window (the 2 laps, or the 3 laps) that reaches back into a safety
/// car, a VSC or a red flag is no battle, so the pack a safety car bunched isn't offered the moment
/// the race restarts.
///
/// Everything is read at or before picture time: `battles(at:session:)` is a pure function of the
/// session and `t`, so a session cut at `t` gives the same answer.
public struct BattlePair: Sendable, Hashable {
    /// Racing numbers: the car ahead, and the one behind it.
    public var front: String
    public var back: String

    public init(front: String, back: String) {
        self.front = front
        self.back = back
    }

    /// The two cars, in either order: the same battle after one passes the other.
    public var cars: Set<String> { [front, back] }
}

public struct BattleCandidate: Sendable, Equatable {
    public enum Reason: Sendable, Equatable {
        case close, closing
    }

    public var pair: BattlePair
    /// The place they fight for: the car ahead's position.
    public var position: Int
    /// The one behind's gap to the one ahead at picture time (F1's interval), in ms.
    public var gapMs: Int
    public var reason: Reason

    public init(pair: BattlePair, position: Int, gapMs: Int, reason: Reason) {
        self.pair = pair
        self.position = position
        self.gapMs = gapMs
        self.reason = reason
    }
}

public enum BattleWatch {
    /// Close: within this (F1's interval), inclusive.
    public static let withinMs = 1_000
    /// Close for at least this many laps' worth of picture time.
    public static let closeLaps = 2
    /// Closing: by at least this much a lap…
    public static let closingPerLapMs = 300
    /// …over this many laps…
    public static let closingLaps = 3
    /// …and now within this.
    public static let closingWithinMs = 3_000

    /// The battles at `t`, front of the race first. None outside races.
    public static func battles(at t: UTCms, session: LoadedSession) -> [BattleCandidate] {
        guard session.info.isRace else { return [] }
        let timing = session.timing
        let states = timing.at(t)
        let order = states.filter { Battle.racing($0.value) }.sorted {
            ($0.value.position ?? .max, $0.key) < ($1.value.position ?? .max, $1.key)
        }
        var out: [BattleCandidate] = []
        for (front, back) in zip(order, order.dropFirst()) {
            guard let p = front.value.position, back.value.position == p + 1,
                let gapMs = Battle.gapSeconds(back.value.interval).map({ Int(($0 * 1000).rounded()) })
            else { continue }
            let pair = BattlePair(front: front.key, back: back.key)
            if gapMs <= withinMs, let lapMs = back.value.lastLapMs ?? front.value.lastLapMs, lapMs > 0,
                !session.flags.neutralised(from: F1Values.sub(t, Int64(closeLaps) * Int64(lapMs)), to: t),
                close(pair, for: Int64(closeLaps) * Int64(lapMs), at: t, timing: timing)
            {
                out.append(BattleCandidate(pair: pair, position: p, gapMs: gapMs, reason: .close))
            } else if gapMs <= closingWithinMs, closing(pair, at: t, timing: timing, flags: session.flags) {
                out.append(BattleCandidate(pair: pair, position: p, gapMs: gapMs, reason: .closing))
            }
        }
        return out
    }

    /// Whether the pair has been next to each other with the one behind within 1.0 s for the
    /// whole of the `ms` before `t`: in the state each had at `t − ms` and after each of their
    /// timing updates since, up to `t`.
    static func close(_ pair: BattlePair, for ms: Int64, at t: UTCms, timing: TimingTimeline) -> Bool {
        let from = F1Values.sub(t, ms)
        var times: Set<UTCms> = [from]
        for car in [pair.front, pair.back] {
            guard let history = timing.cars[car], let last = F1Values.lastIndex(in: history.times, atOrBefore: t)
            else { return false }
            let first = (F1Values.lastIndex(in: history.times, atOrBefore: from) ?? -1) + 1
            if first <= last { times.formUnion(history.times[first...last]) }
        }
        return times.allSatisfy { u in
            var states: [String: DriverTimingState] = [:]
            states[pair.front] = timing.state(of: pair.front, at: u)
            states[pair.back] = timing.state(of: pair.back, at: u)
            return Battle.close(pair.back, pair.front, in: states)
        }
    }

    /// The gap at the line (the one behind's crossing less the one ahead's, lap for lap) shrank on
    /// each of the last `closingLaps` laps both finished by `t`, by `closingPerLapMs` a lap in all.
    /// With `flags`, those laps (from the first crossing compared, to `t`) are green throughout.
    static func closing(_ pair: BattlePair, at t: UTCms, timing: TimingTimeline, flags: TrackFlags? = nil) -> Bool {
        let ahead = Dictionary(timing.completedLaps(of: pair.front, upTo: t).map { ($0.lap, $0.crossedAt) }) {
            _, last in last
        }
        let behind = timing.completedLaps(of: pair.back, upTo: t)
        guard let last = behind.last(where: { ahead[$0.lap] != nil })?.lap else { return false }
        let crossings = Dictionary(behind.map { ($0.lap, $0.crossedAt) }) { _, last in last }
        if let flags, let since = ahead[last - closingLaps], flags.neutralised(from: since, to: t) { return false }
        var gaps: [Int64] = []
        for lap in (last - closingLaps)...last {
            guard let mine = crossings[lap], let theirs = ahead[lap] else { return false }
            gaps.append(F1Values.sub(mine, theirs))
        }
        guard zip(gaps, gaps.dropFirst()).allSatisfy({ $1 < $0 }), let first = gaps.first, let now = gaps.last,
            now > 0
        else { return false }
        return first - now >= Int64(closingLaps * closingPerLapMs)
    }

    /// Your driver's battles first (`favourite`: a racing number), then from the front of the race.
    public static func ranked(_ battles: [BattleCandidate], favourite: String?) -> [BattleCandidate] {
        battles.enumerated().sorted { a, b in
            let fa = favourite.map { a.element.pair.front == $0 || a.element.pair.back == $0 } ?? false
            let fb = favourite.map { b.element.pair.front == $0 || b.element.pair.back == $0 } ?? false
            if fa != fb { return fa }
            if a.element.position != b.element.position { return a.element.position < b.element.position }
            return a.offset < b.offset
        }.map(\.element)
    }

    /// No offers now: not a race, before the leader has finished the first lap, or under a safety
    /// car, a VSC or a red flag.
    public static func quiet(at t: UTCms, session: LoadedSession) -> Bool {
        guard session.info.isRace else { return true }
        if TrackFlags.neutralising(session.flags.status(at: t)) { return true }
        let leader = session.timing.at(t).values.first { $0.position == 1 }
        return (leader?.numberOfLaps ?? 0) < 1
    }
}

extension TrackFlags {
    /// A safety car, a VSC (ending too) or a red flag: no battles are offered.
    static func neutralising(_ status: TrackStatusKind) -> Bool {
        switch status {
        case .safetyCar, .safetyCarInThisLap, .vsc, .vscEnding, .red: return true
        case .clear, .yellow: return false
        }
    }

    /// Whether any of [`from`, `to`] was under a safety car, a VSC or a red flag: a red flag that
    /// overlaps it, or a TrackStatus 4, 5, 6 or 7 in force at `from` or set since. Reads nothing
    /// after `to`.
    func neutralised(from: UTCms, to: UTCms) -> Bool {
        if redFlags.contains(where: { $0.start <= to && ($0.end.map { $0 > from } ?? true) }) { return true }
        var code = 1
        for (i, time) in statusTimes.enumerated() {
            if time > to { break }
            if time <= from {
                code = statusCodes[i]
                continue
            }
            if [4, 5, 6, 7].contains(statusCodes[i]) { return true }
        }
        return [4, 5, 6, 7].contains(code)
    }
}

/// The offers, one at a time, in picture time:
/// - at most one new offer a minute (`offerSpacingMs`), none while `quiet`;
/// - an offer stays while its pair still battles, for at most 30 s untouched (`offerLifeMs`, the
///   builder's call), then goes and its pair rests as a dismissed one would;
/// - dismissed (or accepted: their onboards are on screen), a pair isn't offered for 5 minutes
///   (`restMs`), in either order: a pass inside the pair is the same battle;
/// - a seek, a step back of `EventDetector.backStepMs` or more, or a jump of over
///   `EventDetector.jumpMs`: the offer goes at once, and what was decided at a picture time later
///   than the new one (a rest, the last offer's time) is forgotten, as the companion forgets a
///   yellow after a rewind.
public struct DirectorCoach: Sendable {
    public static let offerSpacingMs: Int64 = 60_000
    public static let offerLifeMs: Int64 = 30_000
    public static let restMs: Int64 = 300_000

    public private(set) var offer: BattleCandidate?
    private var offeredAt: UTCms?
    private var lastOfferAt: UTCms?
    /// By the two cars, in either order (`BattlePair.cars`).
    private var rests: [Set<String>: UTCms] = [:]
    private var previous: UTCms?

    public init() {}

    /// One look at `t`: `battles` ranked best first; `offerable` says whether a pair's onboards
    /// can be shown (both exist, and not both on screen already). The offer now, if any.
    @discardableResult
    public mutating func step(
        at t: UTCms, motion: PictureMotion, battles: [BattleCandidate], quiet: Bool,
        offerable: (BattlePair) -> Bool
    ) -> BattleCandidate? {
        let jumped =
            previous.map {
                t < $0 ? F1Values.sub($0, t) >= EventDetector.backStepMs : F1Values.sub(t, $0) > EventDetector.jumpMs
            }
            ?? false
        previous = t
        if motion == .seek || jumped {
            rebase(at: t)
            return nil
        }
        if quiet {
            withdraw()
            return nil
        }
        if let current = offer {
            // The same two cars, in either order: after a pass the chip follows them.
            if let now = battles.first(where: { $0.pair.cars == current.pair.cars }), offerable(now.pair) {
                if let since = offeredAt, F1Values.sub(t, since) > Self.offerLifeMs {
                    rests[current.pair.cars] = t
                    withdraw()
                } else {
                    offer = now
                }
            } else {
                withdraw()
            }
        }
        if offer == nil, lastOfferAt.map({ F1Values.sub(t, $0) >= Self.offerSpacingMs }) ?? true,
            let next = battles.first(where: { !resting($0.pair, at: t) && offerable($0.pair) })
        {
            offer = next
            offeredAt = t
            lastOfferAt = t
        }
        return offer
    }

    /// "Dismiss": the offer goes, and its pair rests for 5 minutes from `t`.
    public mutating func dismiss(at t: UTCms) {
        guard let pair = offer?.pair else { return }
        rests[pair.cars] = t
        withdraw()
    }

    /// The viewer took the offer: the pair's onboards show; it rests as a dismissed one.
    public mutating func accepted(at t: UTCms) {
        dismiss(at: t)
    }

    /// The offer goes, and nothing else: the rests and the minute's spacing stay (the director was
    /// unavailable for a moment, or its chip left the screen).
    public mutating func withdraw() {
        offer = nil
        offeredAt = nil
    }

    /// Everything goes (another session, the multiview closed).
    public mutating func reset() {
        self = DirectorCoach()
    }

    func resting(_ pair: BattlePair, at t: UTCms) -> Bool {
        guard let from = rests[pair.cars] else { return false }
        return t >= from && F1Values.sub(t, from) < Self.restMs
    }

    private mutating func rebase(at t: UTCms) {
        withdraw()
        rests = rests.filter { $0.value <= t }
        if let last = lastOfferAt, last > t { lastOfferAt = nil }
    }
}

/// The chip's words.
public enum DirectorText {
    public static let dismiss = "Dismiss"
    public static let hint = "Puts both onboards in the multiview"

    /// "Battle for P4: NOR and PIA, 0.6 s. Show onboards?"
    public static func offer(position: Int, front: String, back: String, gapMs: Int) -> String {
        "Battle for P\(position): \(front) and \(back), \(gap(gapMs)). Show onboards?"
    }

    /// "0.6 s", to a tenth.
    public static func gap(_ ms: Int) -> String {
        String(format: "%.1f s", Double(max(ms, 0)) / 1000)
    }
}
