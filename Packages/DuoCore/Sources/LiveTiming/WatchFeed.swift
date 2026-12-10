import Foundation
import Library

/// One look at the picture for the Apple Watch (B8-WCH): what plays, where the picture is, and
/// the events the haptics' detector found since the last look (`CompanionController.hapticEvents`).
public struct WatchFeedInput: Sendable {
    /// The session in hand; nil when nothing plays, or its timing can't be shown (none, or held back).
    public var session: LoadedSession?
    /// Picture time; nil while the player has none to give.
    public var t: UTCms?
    /// The attached player's seek count.
    public var generation: Int?
    /// A player is attached and its picture moves (not paused).
    public var playing: Bool
    /// Your driver's racing number in this session, if any.
    public var favourite: String?
    /// The haptics' events that came since the last look, oldest first.
    public var events: [CompanionEvent]
    /// The watch app is on the watch's screen, so a flag can reach it now.
    public var reachable: Bool

    public init(
        session: LoadedSession?, t: UTCms?, generation: Int?, playing: Bool, favourite: String?,
        events: [CompanionEvent] = [], reachable: Bool = true
    ) {
        self.session = session
        self.t = t
        self.generation = generation
        self.playing = playing
        self.favourite = favourite
        self.events = events
        self.reachable = reachable
    }
}

/// What the phone sends the watch, as a value: the controller hands it a look every 250 ms and
/// sends the messages it returns.
///
/// - **Reused events:** yellow, safety car, VSC, red, chequered and your driver's pit stop are the
///   haptics' own (`EventDetector`, through the companion): already only in normal play, quiet
///   after a seek, a yellow at most once a minute. A yellow is a double yellow when a marshal
///   sector shows one (`TrackFlags.at`) at the event or at picture time.
/// - **Derived here:** green, when the Kitchen Board's flag (`KitchenBoard.flag`, the Island's
///   ring) steps back to green in normal play after a flag was sent; your driver's fastest lap,
///   from their own laps in the stretch just played (the Scrub Deck's rule in `RaceEvents`).
/// - **Never past the picture:** an event later than picture time, or more than `staleMs` behind
///   it, is dropped (one less than `EventDetector.backStepMs` after it, after a clock wobble,
///   waits for the next look); nothing goes while paused. A seek (the player's count moved, a step back of
///   `EventDetector.backStepMs` or more, a jump over `EventDetector.jumpMs`) or a new session
///   starts a new epoch, which clears the watch's flag, drops what came before it, and sends the
///   status at the new picture time at once. A smaller step back clears it too if the flag shown
///   is from after the new picture time.
/// - **Status:** the event, the session, the picture's lap (races) and whether it plays, sent
///   when any of them changes and with each new epoch.
public struct WatchFeed: Sendable {
    /// An event this far behind the picture when it reaches the feed is old news: not sent.
    public static let staleMs: Int64 = 5_000

    public let run: String
    public private(set) var epoch: Int = 0

    private var sessionID: String?
    private var lastStatus: WatchStatus?
    private var lastGeneration: Int?
    private var previousT: UTCms?
    private var quietUntil: UTCms = .min
    /// The board's flag at the last look in normal play.
    private var boardBefore: BoardFlag?
    /// A flag was sent since the last green (or the epoch began): a green may follow.
    private var greenWanted = false
    /// Picture time of the last flag sent in this epoch.
    private var lastFlagT: UTCms?
    /// Events just after the picture, kept for the next look.
    private var held: [CompanionEvent] = []
    /// The seek count moved while the player had no picture time: the watch was cleared, and
    /// the landing starts the epoch afresh.
    private var seekPending = false

    public init(run: String) {
        self.run = run
    }

    public var currentEpoch: WatchEpoch { WatchEpoch(run: run, count: epoch) }

    /// One look. The messages to send, in order.
    public mutating func step(_ input: WatchFeedInput) -> [WatchMessage] {
        guard let session = input.session else { return idle() }
        let id = "\(session.info.key.map { String($0) } ?? "")|\(session.info.path)"
        // The player has no picture time for a moment (it seeks, it loads): wait for it. A seek
        // seen meanwhile clears the watch at once (the last status in a new epoch).
        guard let t = input.t else { return seekWithoutPicture(id: id, generation: input.generation) }
        var out: [WatchMessage] = []
        var seeked = seekPending
        seekPending = false
        if id != sessionID {
            sessionID = id
            seeked = true
        } else if let last = lastGeneration, let now = input.generation, last != now {
            seeked = true
        } else if let from = previousT {
            if t < from, F1Values.sub(from, t) >= EventDetector.backStepMs { seeked = true }
            if t > from, F1Values.sub(t, from) > EventDetector.jumpMs { seeked = true }
        }
        lastGeneration = input.generation
        if !seeked, let shownT = lastFlagT, t < shownT { seeked = true }

        if seeked {
            newEpoch(at: t)
        }
        let status = Self.status(session, at: t, playing: input.playing)
        if status != lastStatus || seeked {
            lastStatus = status
            out.append(message(.status(status)))
        }
        // A seek drops whatever came before it (it may be from after the new picture time), and
        // the paused picture sends nothing. Nor does a watch whose app isn't on screen: what it
        // can't receive is not counted as sent (no green for a flag it never showed).
        let candidates = held + input.events
        held = []
        guard !seeked, input.playing, input.reachable, let from = previousT else {
            if !seeked, t >= (previousT ?? .min) { previousT = t }
            boardBefore = input.playing ? KitchenBoard.flag(at: t, session: session) : nil
            return out
        }

        // Only events from this epoch, at or before the picture, and not old news. One just after
        // the picture (the clock wobbled back a little since the haptics saw it) waits for the
        // next look.
        for event in candidates where event.t >= quietUntil && F1Values.sub(t, event.t) <= Self.staleMs {
            if event.t > t {
                if F1Values.sub(event.t, t) < EventDetector.backStepMs { held.append(event) }
                continue
            }
            guard let flag = Self.flag(event, session: session, at: t, favourite: input.favourite) else { continue }
            out.append(sent(flag, lap: event.lap, driver: driver(flag, session, input.favourite), at: event.t))
        }
        // A clock wobble back: nothing more in this look.
        guard t >= from else { return out }
        previousT = t
        if t > from, t >= quietUntil, let car = input.favourite {
            for at in Self.fastestLaps(car: car, from: max(from, quietUntil), to: t, session: session) {
                out.append(
                    sent(
                        .fastestLap, lap: Self.carLap(car, at: at, session: session), driver: session.drivers[car]?.tla,
                        at: at))
            }
        }
        let board = KitchenBoard.flag(at: t, session: session)
        if greenWanted, t >= quietUntil, board == .green, let before = boardBefore, before != .green,
            before != .chequered
        {
            greenWanted = false
            out.append(message(.flag(.green, lap: Self.leaderLap(session, at: t), driver: nil)))
            lastFlagT = t
        }
        boardBefore = board
        return out
    }

    // MARK: Pieces

    /// No picture time: a moved seek count (same session) clears the watch now; otherwise wait.
    private mutating func seekWithoutPicture(id: String, generation: Int?) -> [WatchMessage] {
        guard id == sessionID, let last = lastGeneration, let now = generation, last != now else { return [] }
        lastGeneration = now
        epoch += 1
        seekPending = true
        greenWanted = false
        lastFlagT = nil
        held = []
        boardBefore = nil
        guard let status = lastStatus else { return [] }
        return [message(.status(status))]
    }

    private mutating func newEpoch(at t: UTCms) {
        epoch += 1
        previousT = t
        quietUntil = F1Values.add(t, EventDetector.seekQuietMs)
        boardBefore = nil
        greenWanted = false
        lastFlagT = nil
        held = []
    }

    /// Nothing plays: "nothing playing" once, and the session forgotten (the next one starts a
    /// new epoch).
    private mutating func idle() -> [WatchMessage] {
        sessionID = nil
        previousT = nil
        boardBefore = nil
        held = []
        seekPending = false
        guard lastStatus != WatchStatus.none else { return [] }
        lastStatus = WatchStatus.none
        return [message(.status(.none))]
    }

    private func message(_ body: WatchMessage.Body) -> WatchMessage {
        WatchMessage(epoch: currentEpoch, body: body)
    }

    private mutating func sent(_ flag: WatchFlag, lap: Int?, driver: String?, at t: UTCms) -> WatchMessage {
        if !flag.isYourDriver, flag != .chequered { greenWanted = true }
        if flag == .chequered { greenWanted = false }
        lastFlagT = max(lastFlagT ?? t, t)
        return message(.flag(flag, lap: lap, driver: driver))
    }

    private func driver(_ flag: WatchFlag, _ session: LoadedSession, _ favourite: String?) -> String? {
        guard flag.isYourDriver, let favourite else { return nil }
        return session.drivers[favourite]?.tla
    }

    /// The watch's status at picture time `t`: the lap only in a race, as the Island's.
    static func status(_ session: LoadedSession, at t: UTCms, playing: Bool) -> WatchStatus {
        let header = session.header.at(t)
        let race = session.info.isRace
        return WatchStatus(
            event: session.info.meetingName.isEmpty ? nil : session.info.meetingName, session: session.info.name,
            lap: race ? header.lap : nil, totalLaps: race ? header.totalLaps : nil, playing: playing)
    }

    /// The watch's flag for one of the haptics' events; nil for what the watch doesn't show
    /// (radio, a car out, a pass, a purple sector, another car's pit stop).
    static func flag(_ event: CompanionEvent, session: LoadedSession, at t: UTCms, favourite: String?) -> WatchFlag? {
        switch event.kind {
        case .yellow:
            let double = [event.t, t].contains { session.flags.at($0).yellowSectors.values.contains(2) }
            return double ? .doubleYellow : .yellow
        case .safetyCar: return .safetyCar
        case .vsc: return .vsc
        case .red: return .red
        case .chequered: return .chequered
        case .pit(let car): return car == favourite ? .pit : nil
        case .radio, .out, .passed, .purpleSector: return nil
        }
    }

    /// The moments in `(from, to]` at which `car` set a lap F1 marks as the session's fastest:
    /// its last lap turning overall best, with a new time (a flag sent again is not a new lap).
    static func fastestLaps(car: String, from: UTCms, to: UTCms, session: LoadedSession) -> [UTCms] {
        guard let history = session.timing.cars[car], to > from else { return [] }
        let first = F1Values.lastIndex(in: history.times, atOrBefore: from).map { $0 + 1 } ?? 0
        guard first > 0, first < history.times.count else { return [] }
        var before = history.states[first - 1]
        var out: [UTCms] = []
        for i in first..<history.times.count where history.times[i] <= to {
            let state = history.states[i]
            defer { before = state }
            if state.lastLapPace == .overallBest, state.lastLapMs != nil,
                before.lastLapPace != .overallBest || before.lastLapMs != state.lastLapMs
            {
                out.append(history.times[i])
            }
        }
        return out
    }

    /// The car's lap as the radio and the haptics label it; nil unless a race lap.
    static func carLap(_ car: String, at t: UTCms, session: LoadedSession) -> Int? {
        if case .lap(let lap) = RadioClips.lapLabel(for: RadioClip(utc: t, racingNumber: car, path: ""), in: session) {
            return lap
        }
        return nil
    }

    /// The picture's lap for a track flag, in a race.
    static func leaderLap(_ session: LoadedSession, at t: UTCms) -> Int? {
        session.info.isRace ? session.header.at(t).lap : nil
    }
}
