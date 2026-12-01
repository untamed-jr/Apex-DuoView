import Foundation

/// The ring's colour: the track's, with white for the chequered flag.
public enum RingColour: String, Codable, Sendable, Hashable {
    case green, yellow, red, chequered
}

/// What the Dynamic Island and the Lock Screen show at one moment of picture time.
public struct FlagRingState: Codable, Sendable, Hashable {
    public var ring: RingColour
    /// "SC" for a safety car, "VSC" for a VSC, else nil.
    public var ringLabel: String?
    /// The board's word: "GREEN", "YELLOW", "SAFETY CAR", "VSC", "RED FLAG", "CHEQUERED".
    public var flagWord: String
    /// The car in the ring: your driver's, else the leader's.
    public var number: String
    public var tla: String
    public var isYou: Bool
    public var position: Int?
    /// Races only, as on the board.
    public var lap: Int?
    public var totalLaps: Int?
    public var session: String
    /// "+1.234 to VER": the car's interval and the car ahead's code.
    public var ahead: String?
    /// "+0.800 to NOR": the interval of the car behind and its code.
    public var behind: String?
    /// The picture is not moving (so nothing new is coming).
    public var paused: Bool

    public init(ring: RingColour, ringLabel: String? = nil, flagWord: String = "GREEN", number: String = "1", tla: String = "",
                isYou: Bool = false, position: Int? = nil, lap: Int? = nil, totalLaps: Int? = nil, session: String = "",
                ahead: String? = nil, behind: String? = nil, paused: Bool = false) {
        self.ring = ring
        self.ringLabel = ringLabel
        self.flagWord = flagWord
        self.number = number
        self.tla = tla
        self.isYou = isYou
        self.position = position
        self.lap = lap
        self.totalLaps = totalLaps
        self.session = session
        self.ahead = ahead
        self.behind = behind
        self.paused = paused
    }

    /// The ring, its label, the lap, the position and `paused`: only a change in these is a push.
    public var key: [String] {
        [ring.rawValue, ringLabel ?? "", lap.map(String.init) ?? "", position.map(String.init) ?? "", paused ? "paused" : "moving"]
    }
}

/// The Flag Ring's logic, at picture time `t` only (nothing later than `t` is read, except
/// `SessionFlag.time`, which only tests whether `t` is past it).
public enum FlagRing {
    /// The ring at `t`; nil without a tower (no car has timing yet). The ring follows the
    /// Kitchen Board's flag: green; yellow for yellow, safety car and VSC; red; white for the
    /// chequered flag. The car is your driver's, else the leader (the car in P1, else the first
    /// in running order). `favourite` is the favourite driver's racing number
    /// (`Tower.carNumber(forDriver:in:)`), or nil.
    public static func state(at t: UTCms, session: LoadedSession, favourite: String?, paused: Bool) -> FlagRingState? {
        let rows = Tower.rows(at: t, session: session, favourite: favourite)
        guard !rows.isEmpty else { return nil }
        let yours = favourite.flatMap { number in rows.first { $0.number == number } }
        let car = yours ?? rows.first { $0.position == 1 } ?? rows[0]
        let flag = KitchenBoard.flag(at: t, session: session)
        let header = session.header.at(t)
        let race = session.info.isRace

        var ahead: String?, behind: String?
        if let p = car.position {
            if p > 1, !car.interval.isEmpty, let other = rows.first(where: { $0.position == p - 1 }) {
                ahead = "\(car.interval) to \(other.tla)"
            }
            if let other = rows.first(where: { $0.position == p + 1 }), !other.interval.isEmpty {
                behind = "\(other.interval) to \(other.tla)"
            }
        }
        let ring: RingColour, label: String?
        switch flag {
        case .green: (ring, label) = (.green, nil)
        case .yellow: (ring, label) = (.yellow, nil)
        case .safetyCar: (ring, label) = (.yellow, "SC")
        case .vsc: (ring, label) = (.yellow, "VSC")
        case .red: (ring, label) = (.red, nil)
        case .chequered: (ring, label) = (.chequered, nil)
        }
        return FlagRingState(ring: ring, ringLabel: label, flagWord: flag.word, number: car.number, tla: car.tla,
                             isYou: yours != nil, position: car.position, lap: race ? header.lap : nil,
                             totalLaps: race ? header.totalLaps : nil, session: session.info.name,
                             ahead: ahead, behind: behind, paused: paused)
    }

    /// Ten minutes of picture time after the session's flag (the board's sleep time).
    public static func shouldEnd(at t: UTCms, session: LoadedSession) -> Bool {
        guard let flag = SessionFlag.time(session) else { return false }
        return t >= F1Values.add(flag, KitchenBoard.sleepAfterFlagMs)
    }
}

/// Keeps pushes to the Live Activity to changes of `FlagRingState.key`, at most one every 2 s,
/// and refreshes it every 30 s while the picture moves.
///
/// The refresh is the one push without a change: each push sets the activity's stale date, so
/// without it a quiet minute would read "Paused" while the picture plays. When the picture
/// stops, `paused` changes the key and goes out once; no refresh follows, so the activity goes
/// stale as it should.
public struct IslandThrottle: Sendable {
    public static let minInterval: TimeInterval = 2
    public static let keepAliveSeconds: TimeInterval = 30

    private var pushed: FlagRingState?
    private var pushedAt: TimeInterval = 0

    public init() {}

    /// The state to push now, or nil. A change of key goes out at once, or, when a push went out
    /// less than 2 s ago, with the first call 2 s after that push: the offered state is the one
    /// pushed then (the latest), and a change that reverted by then is no push. `now` is a
    /// monotonic clock in seconds; one that goes backwards counts as time passed.
    public mutating func offer(_ s: FlagRingState, now: TimeInterval) -> FlagRingState? {
        guard let last = pushed else { return push(s, now) }
        let elapsed = now - pushedAt
        if s.key != last.key {
            return elapsed >= Self.minInterval || elapsed < 0 ? push(s, now) : nil
        }
        if !s.paused, elapsed >= Self.keepAliveSeconds || elapsed < 0 { return push(s, now) }
        return nil
    }

    private mutating func push(_ s: FlagRingState, _ now: TimeInterval) -> FlagRingState {
        pushed = s
        pushedAt = now
        return s
    }
}

/// The Lock Screen alert for a step into a red flag or a safety car.
public enum IslandAlert {
    /// How far picture time may have moved since the previous reading for a step to count: a
    /// jump (a seek) or a step back is no alert.
    public static let windowMs: Int64 = 10_000

    /// "Red flag · Lap 12" or "Safety car · Lap 12" (without " · Lap n" when `current` has no
    /// lap) when `current` is a red flag, or a safety car (yellow with the label "SC"), and
    /// `previous` was not. A VSC gives nil, as does no previous reading and a `t` that is not
    /// 0 to 10 s after `previousT`. Only the two states and times given are compared.
    public static func text(previous: FlagRingState?, current: FlagRingState, previousT: UTCms?, t: UTCms) -> String? {
        guard let previous, let previousT else { return nil }
        let moved = F1Values.sub(t, previousT)
        guard moved >= 0, moved <= windowMs else { return nil }
        let word: String
        if current.ring == .red, previous.ring != .red {
            word = "Red flag"
        } else if current.ring == .yellow, current.ringLabel == "SC", !(previous.ring == .yellow && previous.ringLabel == "SC") {
            word = "Safety car"
        } else {
            return nil
        }
        return current.lap.map { "\(word) · Lap \($0)" } ?? word
    }
}

/// What the Live Activity's controller does next.
public enum IslandCommand: Sendable, Equatable {
    /// Ask ActivityKit for an activity (only the foreground may).
    case request
    /// End the activity now.
    case end
}

/// One push to the Live Activity: the state, and the alert to light the Lock Screen with.
public struct IslandPush: Sendable, Equatable {
    public var state: FlagRingState
    public var alert: String?

    public init(state: FlagRingState, alert: String?) {
        self.state = state
        self.alert = alert
    }
}

/// The Live Activity controller's decisions, as a value: when to ask for the activity, when to
/// end it, and what to push on each tick, with the throttle and the alerts. The controller only
/// wires it to ActivityKit.
///
/// - lifecycle: `idle` (no activity), `running` (a request was issued; ticks push), `ended` (the
///   session's end came; no new activity until the wish to run has gone away and come back);
/// - a request is only issued on a step with the app in the foreground, once leftover
///   activities from an earlier run are ended (`leftoversEnded()`), while the activity is wanted;
/// - a request that throws (`requestFailed()`) leaves it idle for the rest of that stay in the
///   foreground: no retry until the app has left the foreground and come back;
/// - an alert is worked out against the previous tick's reading, held while the throttle holds
///   its push back, and goes out with that push, only if the flag it was for still holds and the
///   push comes within two throttle intervals.
public struct IslandTicker: Sendable {
    public enum Phase: Sendable, Equatable { case idle, running, ended }

    public private(set) var phase: Phase = .idle

    private var throttle = IslandThrottle()
    private var leftoversDone = false
    private var failedThisForeground = false
    private var reading: FlagRingState?
    private var readingT: UTCms?
    private var held: (text: String, ring: RingColour, label: String?, at: TimeInterval)?

    public init() {}

    /// Call at launch once every activity left by an earlier run is ended. No request before.
    public mutating func leftoversEnded() {
        leftoversDone = true
    }

    /// Call on every change of the scene phase (`active`) and of what is wanted. `wanted` is
    /// every condition for an activity together: the setting on, Live Activities enabled, a
    /// session being watched and loaded. Leaving the foreground keeps a running activity.
    /// Returns `.request` (the ticker is then `running`; report a throw with `requestFailed()`),
    /// `.end` when it was running and is no longer wanted, or nil.
    public mutating func update(active: Bool, wanted: Bool) -> IslandCommand? {
        if !active { failedThisForeground = false }
        if !wanted {
            let wasRunning = phase == .running
            phase = .idle
            clearReadings()
            return wasRunning ? .end : nil
        }
        guard phase == .idle, active, leftoversDone, !failedThisForeground else { return nil }
        phase = .running
        throttle = IslandThrottle()
        clearReadings()
        return .request
    }

    /// The request threw: idle, with no retry until the app leaves the foreground and returns.
    public mutating func requestFailed() {
        guard phase == .running else { return }
        phase = .idle
        failedThisForeground = true
        clearReadings()
    }

    /// The session's end (`FlagRing.shouldEnd`): `.end` once, then `ended`.
    public mutating func finish() -> IslandCommand? {
        guard phase == .running else { return nil }
        phase = .ended
        clearReadings()
        return .end
    }

    /// One reading at picture time `t` (`now` is a monotonic clock in seconds). A push, or nil.
    /// `state` nil (no tower) is no push and forgets the reading.
    public mutating func tick(state: FlagRingState?, t: UTCms, now: TimeInterval, alertsOn: Bool) -> IslandPush? {
        guard phase == .running else { return nil }
        defer { reading = state; readingT = t }
        guard let state else { held = nil; return nil }

        let moved = readingT.map { (0...IslandAlert.windowMs).contains(F1Values.sub(t, $0)) } ?? false
        if !moved || !alertsOn { held = nil }
        if alertsOn, let text = IslandAlert.text(previous: reading, current: state, previousT: readingT, t: t) {
            held = (text, state.ring, state.ringLabel, now)
        }
        // An alert the throttle would have released long ago (two throttle intervals, so a slow
        // tick still delivers) is not coming: what it waited for already went out. Dropped, not
        // delivered late by a refresh.
        if let h = held, now - h.at > 2 * IslandThrottle.minInterval || now < h.at { held = nil }
        if let h = held, h.ring != state.ring || h.label != state.ringLabel { held = nil }

        guard let pushed = throttle.offer(state, now: now) else { return nil }
        defer { held = nil }
        return IslandPush(state: pushed, alert: held?.text)
    }

    private mutating func clearReadings() {
        reading = nil
        readingT = nil
        held = nil
    }
}

/// The Island's and the Lock Screen's words.
public enum IslandText {
    public static let paused = "Paused"
    public static let settingShow = "Show on the Lock Screen and Dynamic Island"
    public static let settingAlerts = "Alerts for red flags and safety cars"
    public static let footer = "Race data only: flag, lap and positions. It shows on the Lock Screen."

    /// "Lap 23/71", or "Lap 23" without a total.
    public static func lap(_ n: Int, total: Int?) -> String {
        total.map { "Lap \(n)/\($0)" } ?? "Lap \(n)"
    }

    /// "P4".
    public static func position(_ n: Int) -> String { "P\(n)" }

    /// The right of the compact Island: "P4" for your driver, else "L23/71" ("L23" without a
    /// total), else "P{n}" for the leader before a lap count; empty with none of them.
    public static func compactTrailing(_ s: FlagRingState) -> String {
        if s.isYou, let p = s.position { return position(p) }
        if let lap = s.lap { return s.totalLaps.map { "L\(lap)/\($0)" } ?? "L\(lap)" }
        return s.position.map(position) ?? ""
    }
}
