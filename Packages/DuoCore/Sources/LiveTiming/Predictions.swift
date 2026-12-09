import Foundation

/// The calls of the Prediction Pad. The first five are made before the start, the last two
/// during the race.
public enum CallKind: String, Codable, Sendable, CaseIterable {
    case winner, podium, fastestLap, safetyCar, myDriverFinish, nextToPit, safetyCarInTen

    /// Made before lights out, locked at lights out.
    public var isPreStart: Bool {
        switch self {
        case .winner, .podium, .fastestLap, .safetyCar, .myDriverFinish: return true
        case .nextToPit, .safetyCarInTen: return false
        }
    }
}

/// What was picked: a car's racing number, three numbers in order, yes or no, or a finishing
/// place (`finish(nil)` is "Out").
public enum CallPick: Codable, Sendable, Equatable {
    case car(String)
    case podium([String])
    case yesNo(Bool)
    case finish(Int?)
}

/// One call. Pre-start kinds have the kind as their id (one of each); in-race kinds add the
/// moment they were made, so several "Next to pit" calls can each keep their points.
public struct Call: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var kind: CallKind
    public var pick: CallPick
    public var madeAt: UTCms
    /// Nil until it locks. Never goes back to nil.
    public var lockedAt: UTCms?
    /// The leader's lap in progress when "Safety car in the next 10 laps?" was called.
    public var startLap: Int?
    /// The racing number "{CODE} finishes" is about.
    public var driver: String?

    public init(
        kind: CallKind, pick: CallPick, madeAt: UTCms, lockedAt: UTCms? = nil, startLap: Int? = nil,
        driver: String? = nil
    ) {
        self.id = kind.isPreStart ? kind.rawValue : "\(kind.rawValue)@\(madeAt)"
        self.kind = kind
        self.pick = pick
        self.madeAt = madeAt
        self.lockedAt = lockedAt
        self.startLap = startLap
        self.driver = driver
    }
}

/// Where a call stands at picture time.
public enum CallOutcome: Sendable, Equatable {
    /// Not locked yet.
    case open
    /// Locked, and the picture has not reached its answer.
    case locked
    case right(points: Int)
    case partly(points: Int)
    case wrong
    /// "Next to pit" when nobody pitted before the flag.
    case void

    /// The points it scores; 0 unless right or partly.
    public var points: Int {
        switch self {
        case .right(let p), .partly(let p): return p
        case .open, .locked, .wrong, .void: return 0
        }
    }
}

/// The calls for one session.
public struct PredictionCard: Codable, Sendable, Equatable {
    /// The session's path, as `TimingSessionInfo.path`.
    public var sessionKey: String
    public var season: Int?
    public var title: String
    public var isReplay: Bool
    public var calls: [Call]
    /// Points by call id, kept once the picture reached the answer (rewinding hides the result
    /// on the pad, not here).
    public var settled: [String: Int]

    public init(
        sessionKey: String, season: Int?, title: String, isReplay: Bool, calls: [Call] = [],
        settled: [String: Int] = [:]
    ) {
        self.sessionKey = sessionKey
        self.season = season
        self.title = title
        self.isReplay = isReplay
        self.calls = calls
        self.settled = settled
    }
}

/// Making, locking, resolving and scoring calls. Every result is a function of picture time `t`:
/// nothing after it is read, so rewinding hides a result again. The one thing read over the
/// whole session is the lights-out time (`SessionStatusTimeline.started`), which only decides
/// when calls can be made and lock, and is never shown as data.
public enum Predictions {
    public static let winnerPoints = 5
    public static let podiumExact = 3
    public static let podiumNear = 1
    public static let fastestLapPoints = 3
    public static let safetyCarPoints = 2
    public static let finishExact = 3
    public static let finishNear = 1
    public static let nextToPitPoints = 2
    public static let safetyCarInTenPoints = 2
    public static let tenLaps = 10

    /// Lights out; nil when the feed joined after it, or (live) before it has happened.
    public static func lightsOut(_ session: LoadedSession) -> UTCms? {
        session.sessionStatus.started
    }

    /// Whether `t` is before the start, so the pre-start calls can be made. Never once a car has a
    /// lap done at `t` (a live feed that joined during a red flag: its snapshot is "Inactive" and
    /// the restart's "Started" reads as lights out). Otherwise, with lights out known (`lightsOut`,
    /// read over the whole session as everywhere here, never shown): `t` before it. Without it:
    /// only while there is at least one status change at or before `t` and every one of them is
    /// "Inactive" (a live feed joined before the start, still waiting for it). A feed that joined
    /// with the session under way, or an empty status timeline, is never before the start. Apart
    /// from the lights-out time, nothing after `t` is read.
    public static func beforeStart(_ session: LoadedSession, at t: UTCms) -> Bool {
        if leaderLaps(at: t, session: session) >= 1 { return false }
        if let start = lightsOut(session) { return t < start }
        var waiting = false
        for change in session.sessionStatus.changes {
            guard change.at <= t else { break }
            guard change.status == "Inactive" else { return false }
            waiting = true
        }
        return waiting
    }

    /// The chequered flag: the first "Finished" after lights out, once it is at or before `t`.
    public static func flag(_ session: LoadedSession, upTo t: UTCms) -> UTCms? {
        let start = lightsOut(session)
        let first = session.sessionStatus.changes.first { change in
            change.status == "Finished" && !change.isSnapshot && (start.map { change.at > $0 } ?? true)
        }
        guard let at = first?.at, at <= t else { return nil }
        return at
    }

    // MARK: Making and locking

    /// Makes a call; false when it can't be made. Races and sprints only. A pre-start kind needs
    /// `t` before the start (`beforeStart`: before a known lights out, or a live feed still
    /// waiting for it) and no lock on that kind yet (making it again replaces it). `myDriverFinish`
    /// needs a driver. An in-race kind needs a known lights out: it is made from lights out until
    /// the flag, one open call of each kind at a time, and is locked as it is made. A feed that
    /// joined with the session under way gets no call of either kind.
    public static func make(
        _ kind: CallKind, pick: CallPick, driver: String?, card: inout PredictionCard,
        at t: UTCms, session: LoadedSession
    ) -> Bool {
        guard session.info.isRace, fits(pick, kind) else { return false }
        if kind.isPreStart {
            guard beforeStart(session, at: t) else { return false }
            var who: String?
            if kind == .myDriverFinish {
                guard let driver, !driver.isEmpty else { return false }
                who = driver
            }
            let call = Call(kind: kind, pick: pick, madeAt: t, driver: who)
            if let i = card.calls.firstIndex(where: { $0.kind == kind }) {
                guard card.calls[i].lockedAt == nil else { return false }
                card.calls[i] = call
            } else {
                card.calls.append(call)
            }
            return true
        }
        guard let start = lightsOut(session), t >= start, flag(session, upTo: t) == nil else { return false }
        if card.calls.contains(where: { $0.kind == kind && outcome($0, at: t, session: session) == .locked }) {
            return false
        }
        var call = Call(kind: kind, pick: pick, madeAt: t, lockedAt: t)
        if kind == .safetyCarInTen { call.startLap = leaderLaps(at: t, session: session) + 1 }
        card.calls.append(call)
        return true
    }

    /// At or after lights out, the pre-start calls lock at lights out. Nothing ever unlocks.
    public static func lock(_ card: inout PredictionCard, at t: UTCms, session: LoadedSession) {
        guard let start = lightsOut(session), t >= start else { return }
        for i in card.calls.indices where card.calls[i].lockedAt == nil { card.calls[i].lockedAt = start }
    }

    // MARK: Resolving

    /// The call at picture time `t`.
    public static func outcome(_ call: Call, at t: UTCms, session: LoadedSession) -> CallOutcome {
        guard call.lockedAt != nil else { return .open }
        guard session.info.isRace, let start = lightsOut(session) else { return .locked }
        let end = flag(session, upTo: t)
        switch call.kind {
        case .winner:
            guard let end, case .car(let pick) = call.pick else { return .locked }
            return cars(inPlaces: 1...1, at: end, session: session)[1] == pick ? .right(points: winnerPoints) : .wrong
        case .podium:
            guard let end, case .podium(let pick) = call.pick else { return .locked }
            let placed = cars(inPlaces: 1...3, at: end, session: session)
            let actual = (1...3).map { placed[$0] }
            var points = 0
            for (i, number) in pick.prefix(3).enumerated() {
                if actual[i] == number {
                    points += podiumExact
                } else if actual.contains(number) {
                    points += podiumNear
                }
            }
            if points == podiumExact * 3 { return .right(points: points) }
            return points > 0 ? .partly(points: points) : .wrong
        case .fastestLap:
            guard let end, case .car(let pick) = call.pick else { return .locked }
            var holder: String?
            for event in RaceEvents.list(until: end, session: session) {
                if case .fastestLap(let car) = event.kind { holder = car }
            }
            return holder == pick ? .right(points: fastestLapPoints) : .wrong
        case .myDriverFinish:
            guard let end, case .finish(let pick) = call.pick, let driver = call.driver else { return .locked }
            var actual: Int?
            if let state = session.timing.state(of: driver, at: end), !state.retired, !state.stopped {
                actual = state.position
            }
            if pick == actual { return .right(points: finishExact) }
            if let pick, let actual, abs(pick - actual) <= 2 { return .partly(points: finishNear) }
            return .wrong
        case .safetyCar:
            guard case .yesNo(let yes) = call.pick else { return .locked }
            let seen = firstSafetyCar(from: start, upTo: t, before: end, session: session) != nil
            if yes, seen { return .right(points: safetyCarPoints) }
            guard end != nil else { return .locked }
            return yes == seen ? .right(points: safetyCarPoints) : .wrong
        case .nextToPit:
            guard case .car(let pick) = call.pick else { return .locked }
            for event in RaceEvents.list(until: t, session: session) where event.t > call.madeAt {
                if let end, event.t >= end { break }
                if case .pit(let car) = event.kind { return car == pick ? .right(points: nextToPitPoints) : .wrong }
            }
            return end == nil ? .locked : .void
        case .safetyCarInTen:
            guard case .yesNo(let yes) = call.pick, let startLap = call.startLap else { return .locked }
            let lapsEnd = lapReached(startLap + tenLaps - 1, upTo: t, session: session)
            let window = [lapsEnd, end].compactMap { $0 }.min()
            if firstSafetyCar(from: call.madeAt + 1, upTo: t, before: window, session: session) != nil {
                return yes ? .right(points: safetyCarInTenPoints) : .wrong
            }
            guard window != nil else { return .locked }
            return yes ? .wrong : .right(points: safetyCarInTenPoints)
        }
    }

    /// Records the calls resolved at `t` in `settled`: points for right and partly, 0 for wrong and
    /// void. Only adds; what is already there stays, whatever `t` is.
    public static func settle(_ card: inout PredictionCard, at t: UTCms, session: LoadedSession) {
        var outcomes: [String: CallOutcome] = [:]
        for call in card.calls where card.settled[call.id] == nil {
            outcomes[call.id] = outcome(call, at: t, session: session)
        }
        settle(&card, outcomes: outcomes)
    }

    /// `settle(_:at:session:)` from outcomes already worked out at one `t` (by call id), so a
    /// caller that shows them doesn't work each out twice. A call without one is left as it is.
    public static func settle(_ card: inout PredictionCard, outcomes: [String: CallOutcome]) {
        for call in card.calls where card.settled[call.id] == nil {
            switch outcomes[call.id] {
            case nil, .open?, .locked?: continue
            case .right(let p)?, .partly(let p)?: card.settled[call.id] = p
            case .wrong?, .void?: card.settled[call.id] = 0
            }
        }
    }

    /// The points of the calls resolved at picture time `t`.
    public static func score(_ card: PredictionCard, at t: UTCms, session: LoadedSession) -> Int {
        card.calls.reduce(0) { $0 + outcome($1, at: t, session: session).points }
    }

    /// Settled points by season, newest season first; cards without a season are left out.
    public static func seasonTotals(_ cards: [PredictionCard]) -> [(season: Int, points: Int, cards: [PredictionCard])]
    {
        var bySeason: [Int: [PredictionCard]] = [:]
        for card in cards { if let season = card.season { bySeason[season, default: []].append(card) } }
        return bySeason.keys.sorted(by: >).map { season in
            let list = bySeason[season] ?? []
            return (season: season, points: list.reduce(0) { $0 + $1.settled.values.reduce(0, +) }, cards: list)
        }
    }

    // MARK: Private

    private static func fits(_ pick: CallPick, _ kind: CallKind) -> Bool {
        switch (kind, pick) {
        case (.winner, .car(let c)), (.fastestLap, .car(let c)), (.nextToPit, .car(let c)): return !c.isEmpty
        case (.podium, .podium(let list)): return list.count == 3 && Set(list).count == 3 && !list.contains("")
        case (.safetyCar, .yesNo), (.safetyCarInTen, .yesNo): return true
        case (.myDriverFinish, .finish(let place)): return place.map { $0 >= 1 } ?? true
        default: return false
        }
    }

    /// The car in each of `places` by timing at `t`, from one read. Two cars giving the same place:
    /// a retired or stopped car is left out, then the lower racing number (`Tower.numberOrder`)
    /// takes it, so the answer never depends on the dictionary's order.
    private static func cars(inPlaces places: ClosedRange<Int>, at t: UTCms, session: LoadedSession) -> [Int: String] {
        var out: [Int: String] = [:]
        for (number, state) in session.timing.at(t) {
            guard let place = state.position, places.contains(place), !state.retired, !state.stopped else { continue }
            if let held = out[place], Tower.numberOrder(held, number) { continue }
            out[place] = number
        }
        return out
    }

    /// The laps the leader has finished at `t`.
    private static func leaderLaps(at t: UTCms, session: LoadedSession) -> Int {
        session.timing.at(t).values.compactMap(\.numberOfLaps).max() ?? 0
    }

    /// When the first car finished `lap` laps, if that is at or before `t`.
    private static func lapReached(_ lap: Int, upTo t: UTCms, session: LoadedSession) -> UTCms? {
        var first: UTCms?
        for history in session.timing.cars.values {
            for (i, state) in history.states.enumerated() where history.times[i] <= t {
                if let n = state.numberOfLaps, n >= lap {
                    first = first.map { min($0, history.times[i]) } ?? history.times[i]
                    break
                }
            }
        }
        return first
    }

    /// The first safety car (not a VSC or a red flag) starting from `from` to `t`, and before
    /// `limit` when there is one.
    private static func firstSafetyCar(from: UTCms, upTo t: UTCms, before limit: UTCms?, session: LoadedSession)
        -> UTCms?
    {
        session.flags.spans.first {
            $0.kind == .safetyCar && $0.start >= from && $0.start <= t && $0.start < (limit ?? .max)
        }?.start
    }
}
