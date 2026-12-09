import Foundation
import LiveTiming
import Observation

/// A car on the Prediction Pad's grid: its racing number, code and team colour, in tower order.
struct PadCar: Sendable, Equatable {
    var number: String
    var tla: String
    var teamColour: String
}

/// Where the race is at picture time: what the pad lets you call.
enum PadPhase: Sendable, Equatable {
    /// No lights-out time in the timing and not waiting for one: the feed joined with the session
    /// under way (F13). No call can be made.
    case noLightsOut
    /// Before the start (`Predictions.beforeStart`: before a known lights out, or a live feed still
    /// waiting for it): the five pre-start calls can be made and changed.
    case beforeLightsOut
    /// From lights out to the chequered flag: the two in-race calls can be made.
    case racing
    /// At or after the flag: nothing more to call.
    case finished
}

/// What the pad shows at one moment, built off the main actor from plain values.
struct PadState: Sendable, Equatable {
    /// The picture time it was built for.
    var t: UTCms
    /// The card after `Predictions.lock` and `settle` at `t`.
    var card: PredictionCard
    /// Each call's outcome at `t`, by call id.
    var outcomes: [String: CallOutcome]
    /// The points of the calls resolved at `t` (what `Predictions.score` gives).
    var score: Int
    var phase: PadPhase
    /// Every car in tower order at `t` (the grid's order; before the start, the starting grid).
    var cars: [PadCar]

    /// The pad at `t`, reading nothing after it but the lights-out time, which only decides when
    /// calls lock and is never shown as data.
    static func make(card input: PredictionCard, at t: UTCms, session: LoadedSession) -> PadState {
        var card = input
        Predictions.lock(&card, at: t, session: session)
        // Each outcome worked out once (some walk `RaceEvents.list`), then settled from them.
        var outcomes: [String: CallOutcome] = [:]
        for call in card.calls { outcomes[call.id] = Predictions.outcome(call, at: t, session: session) }
        Predictions.settle(&card, outcomes: outcomes)
        let score = outcomes.values.reduce(0) { $0 + $1.points }
        let phase: PadPhase
        if Predictions.beforeStart(session, at: t) {
            phase = .beforeLightsOut
        } else if Predictions.lightsOut(session) == nil {
            phase = .noLightsOut
        } else if Predictions.flag(session, upTo: t) != nil {
            phase = .finished
        } else {
            phase = .racing
        }
        let cars = Tower.rows(at: t, session: session, favourite: nil).map {
            PadCar(number: $0.number, tla: $0.tla, teamColour: $0.teamColour)
        }
        return PadState(t: t, card: card, outcomes: outcomes, score: score, phase: phase, cars: cars)
    }
}

/// What a kept pad build was made from: the same key serves the same state.
struct PadKey: Equatable, Sendable {
    /// Which loaded session (`TimingController.sessionRevision`).
    var session: Int
    /// Picture time: the cut.
    var t: UTCms
    /// The card it was given. A result for another card (a call made, a lock, "Clear my calls"
    /// since) is never adopted.
    var card: PredictionCard
    /// The host's seek count (`PlaybackHost.seekGeneration`) when it was started; nil without a host.
    var generation: Int?
}

/// The Prediction Pad (build 26): your calls for a race or sprint, locked at lights out and scored
/// as the picture reaches each answer. Kept on this iPhone only (`PredictionStore`).
///
/// - The card: one per session (key `TimingSessionInfo.path`), read from the store or made on first
///   use, titled with the meeting and session name, `isReplay` when the item isn't live, season
///   `info.year`. Races and sprints only.
/// - While the pad shows (the `pad` region of `laptop.predictions`, reported through
///   `show(_:owner:)`) or its sheet does (`sheetShown`): once a second at most, a detached task is
///   given the card, the session and picture time as plain values and runs `lock`, `settle`, the
///   outcomes and the score (`RaceEvents.list` is too heavy for the main actor at 1 Hz). Its result
///   is adopted only if nothing moved since (see `adopt`); the card is saved only when that changed
///   it. With the pad hidden, while a player is attached and a locked call is still unsettled, a
///   settle build runs about every 10 s under the same rules (`adoptSettled`): it writes the card
///   only, and publishes nothing, so the season totals count answers reached with the pad closed.
///   These are the only places settled points reach the store, so a settle at picture time T is
///   never written before the picture has reached T.
/// - A guard runs every 250 ms (an Int compare and a clock read): a seek, scrub or jump of the
///   attached player (`attach(host:)`, its `PlaybackHost.seekGeneration`), or a build from later
///   than the picture, clears the outcomes and the score at once, and the next build starts at
///   once. Results are a function of picture time, so a rewind shows "Locked" again, never a tick
///   or cross the picture hasn't reached.
/// - While the guard runs it registers with the timing as a reader (`setShowpieceReader`, again on
///   each tick, as the timing forgets its readers when it detaches): the timing's tick runs and a
///   live session keeps being rebuilt, so "Started" arrives and the calls lock, even in the
///   single-feed player with no panel open.
/// - Locks never wait for a build: the guard locks the pre-start calls on the main actor as soon
///   as the picture passes lights out (a compare and an assignment), and keeps running for that
///   while a player is attached and a call is still unlocked, even with the pad hidden. From a
///   player's attach it runs at least until it has looked up the session's card (after a launch,
///   or another race opened in between, the card isn't in memory yet). So a rewind before lights
///   out can never reopen a call, whatever was showing when the picture passed it.
@MainActor
@Observable
final class PredictionController {
    /// The guard's tick: a seek clears the results within this.
    static let tickInterval: Duration = .milliseconds(250)
    /// Its name as a reader of the timing (`TimingController.setShowpieceReader`).
    static let readerID = "predictions"
    /// At most one build is started this often (a seek, a call made or a lock starts the next at once).
    static let buildInterval: TimeInterval = 1
    /// With the pad hidden, a settle build is started about this often while a locked call is
    /// unsettled.
    static let hiddenSettleInterval: TimeInterval = 10

    /// This session's card; nil outside races and sprints, or before the pad first showed.
    private(set) var card: PredictionCard?
    /// Each call's outcome at picture time, by call id; empty after a seek until the next build.
    /// A call without one shows by its lock alone ("Locks at lights out" or "Locked").
    private(set) var outcomes: [String: CallOutcome] = [:]
    /// The points of the calls resolved at picture time.
    private(set) var score = 0
    /// Where the race is at picture time; nil until a build lands (nothing can be called then).
    private(set) var phase: PadPhase?
    /// The grid's cars in tower order at picture time; empty until a build lands.
    private(set) var cars: [PadCar] = []
    /// The picture time the shown results are for; nil until a build lands. An in-race call made
    /// later than it (the picture was rewound) isn't shown.
    private(set) var builtAt: UTCms?
    /// Your driver's racing number in this session (Settings › Multiview › My driver), for
    /// "{CODE} finishes"; nil without one.
    private(set) var driver: String?
    /// The multiview's `pad` region shows: the sheet and its button hide meanwhile.
    private(set) var padShown = false
    /// The "Predictions" sheet shows (outside laptop's own layout).
    private(set) var sheetShown = false

    @ObservationIgnored private let store: PredictionStore
    @ObservationIgnored private let timing: TimingController
    /// Who shows the pad in a region (the multiview).
    @ObservationIgnored private var owners: Set<ObjectIdentifier> = []
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var build: (key: PadKey, state: PadState)?
    @ObservationIgnored private var buildTask: Task<Void, Never>?
    /// The player showing the session (the multiview or the single-feed player): its seeks clear
    /// the results.
    @ObservationIgnored private weak var host: (any PlaybackHost)?
    /// The host's seek count at the last tick.
    @ObservationIgnored private var lastGeneration: Int?
    /// When the last build started; nil: the next one starts at once.
    @ObservationIgnored private var lastBuildAt: Date?
    /// The hidden settle build under way, and when the last one started. Its own task: the hidden
    /// tick's `drop()` never cancels it.
    @ObservationIgnored private var settleTask: Task<Void, Never>?
    @ObservationIgnored private var lastSettleAt: Date?
    /// Since the host attached, or the session (its path) or the timing's status last changed, a
    /// tick has looked up the session's card (or found there is none to find: not a race, no timing
    /// for it, or the player closed). Until then the guard runs.
    @ObservationIgnored private var cardChecked = false
    /// The session whose card was looked up last.
    @ObservationIgnored private var checkedPath: String?

    init(store: PredictionStore, timing: TimingController) {
        self.store = store
        self.timing = timing
        watchStatus()
    }

    /// Another session coming in (a new attach of the timing, the next live programme in the same
    /// player) changes the timing's status: the guard looks the card up again, even if it had
    /// stopped.
    private func watchStatus() {
        withObservationTracking {
            _ = timing.status
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in self?.statusChanged() }
        }
    }

    private func statusChanged() {
        watchStatus()
        guard host != nil else { return }
        cardChecked = false
        updateTicking()
    }

    isolated deinit {
        tickTask?.cancel()
        buildTask?.cancel()
        settleTask?.cancel()
    }

    // MARK: The player

    /// The player that shows the session: its seeks clear the results, and while it is attached a
    /// call waiting for lights out locks even with the pad hidden.
    func attach(host newHost: any PlaybackHost) {
        if let host, host !== newHost { drop() }
        host = newHost
        lastGeneration = nil
        cardChecked = false
        checkedPath = nil
        updateTicking()
    }

    /// Detaches only when `candidate` is the attached host.
    func detach(host candidate: any PlaybackHost) {
        guard let host, host === candidate else { return }
        self.host = nil
        lastGeneration = nil
        cardChecked = false
        checkedPath = nil
        stopHiddenSettle()
        drop()
        updateTicking()
    }

    // MARK: Showing

    /// The pad shows (`on`) in `owner`'s region, or no longer does. The sheet gives way to it.
    func show(_ on: Bool, owner: AnyObject) {
        let id = ObjectIdentifier(owner)
        if on { owners.insert(id) } else { owners.remove(id) }
        let shown = !owners.isEmpty
        if padShown != shown { padShown = shown }
        if shown, sheetShown { sheetShown = false }
        updateTicking()
    }

    /// The "Predictions" button: the sheet.
    func showSheet() {
        guard !padShown else { return }
        if !sheetShown { sheetShown = true }
        updateTicking()
    }

    /// The sheet closed (Done, or swiped away).
    func hideSheet() {
        if sheetShown { sheetShown = false }
        updateTicking()
    }

    // MARK: Calls

    /// Makes a call at picture time (`Predictions.make`: races and sprints, pre-start kinds only
    /// before lights out, in-race kinds from lights out to the flag; nothing without a lights-out
    /// time). Saved at once; nothing happens when it can't be made.
    func make(_ kind: CallKind, pick: CallPick) {
        guard var card, let session = timing.loadedSession, session.info.path == card.sessionKey,
            !timing.timingHidden, let t = timing.pictureTime
        else { return }
        let who = kind == .myDriverFinish ? driver : nil
        guard Predictions.make(kind, pick: pick, driver: who, card: &card, at: t, session: session) else { return }
        self.card = card
        store.save(card)
        // A build under way carries the card before this call (it won't be adopted): the next
        // starts at once.
        restartBuild()
        // A pre-start call: the guard now locks it at lights out, even with the pad hidden.
        updateTicking()
    }

    /// Every card on this iPhone, for "Your calls".
    func allCards() -> [PredictionCard] {
        store.all()
    }

    /// "Clear my calls": every card goes; this session's starts again empty.
    func clearCalls() {
        store.clear()
        if let card {
            self.card = PredictionCard(
                sessionKey: card.sessionKey, season: card.season, title: card.title,
                isReplay: card.isReplay)
        }
        drop()
        updateTicking()
    }

    // MARK: The tick

    /// The pad or its sheet shows: the results are built.
    private var active: Bool {
        padShown || sheetShown
    }

    /// The guard runs while the pad shows, or while a player is attached and its session's card is
    /// still to be looked up, has a call waiting for lights out, or a locked call still to settle.
    private var guarding: Bool {
        active || (host != nil && (!cardChecked || hasUnlockedCall || hasUnsettledLockedCall))
    }

    private var hasUnlockedCall: Bool {
        card?.calls.contains { $0.lockedAt == nil } ?? false
    }

    private var hasUnsettledLockedCall: Bool {
        guard let card else { return false }
        return card.calls.contains { $0.lockedAt != nil && card.settled[$0.id] == nil }
    }

    /// Starts the guard when it should run, stops it (and forgets the results) when it shouldn't.
    /// The first tick comes on the next turn of the main actor.
    private func updateTicking() {
        guard guarding else {
            stopTicking()
            return
        }
        // Hidden, only the lock guard runs: nothing built is kept.
        if !active { drop() }
        guard tickTask == nil else { return }
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                do {
                    try await Task.sleep(for: Self.tickInterval)
                } catch {
                    return
                }
            }
        }
    }

    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
        timing.setShowpieceReader(Self.readerID, reading: false)
        stopHiddenSettle()
        drop()
    }

    /// Cancels the hidden settle build, if any; the next waits its 10 s.
    private func stopHiddenSettle() {
        settleTask?.cancel()
        settleTask = nil
    }

    /// Forgets the results and any build (never the card); the next build starts at once.
    private func drop() {
        restartBuild()
        build = nil
        if !outcomes.isEmpty { outcomes = [:] }
        if score != 0 { score = 0 }
        if phase != nil { phase = nil }
        if !cars.isEmpty { cars = [] }
        if builtAt != nil { builtAt = nil }
    }

    /// Cancels the build under way, if any; the next one starts at once.
    private func restartBuild() {
        buildTask?.cancel()
        buildTask = nil
        lastBuildAt = nil
    }

    private func tick() {
        guard guarding else {
            stopTicking()
            return
        }
        // A reader of the timing while the guard runs (registered again after the timing
        // detached): a live session keeps being rebuilt, so lights out and the answers arrive.
        timing.setShowpieceReader(Self.readerID, reading: true)
        guard let session = timing.loadedSession, timing.hasTiming else {
            // Nothing attached (the player closed): the sheet goes, as the Strategy panel does.
            if timing.status == .idle, sheetShown { sheetShown = false }
            // No card to look up: the player closed, or the session has no timing (a load still
            // under way, or being tried again, keeps the guard waiting).
            switch timing.status {
            case .idle: cardChecked = true
            case .unavailable(let reason) where reason != TimingController.retrying: cardChecked = true
            default: break
            }
            drop()
            return
        }
        guard session.info.isRace else {
            if card != nil { card = nil }
            if driver != nil { driver = nil }
            cardChecked = true
            drop()
            return
        }
        let info = session.info
        if info.path != checkedPath {
            checkedPath = info.path
            cardChecked = false
        }
        if !cardChecked || card?.sessionKey != info.path {
            // A card with no calls is made afresh, so it carries this item's live flag (a replay's
            // empty card is never kept for a live viewing, nor the other way round).
            let stored = store.card(sessionKey: info.path).flatMap { $0.calls.isEmpty ? nil : $0 }
            let found =
                stored ?? (card.flatMap { $0.sessionKey == info.path && !$0.calls.isEmpty ? $0 : nil })
                ?? PredictionCard(
                    sessionKey: info.path, season: info.year, title: Self.title(info),
                    isReplay: !timing.isLiveContent)
            if card != found {
                card = found
                drop()
            }
        }
        cardChecked = true
        let favourite = timing.favouriteDriverName.flatMap { Tower.carNumber(forDriver: $0, in: session) }
        if driver != favourite { driver = favourite }
        guard let t = timing.pictureTime else {
            drop()
            return
        }
        lockIfDue(at: t, session: session)
        // Hidden, the guard locks, and settles now and then.
        guard active else {
            drop()
            settleHidden(at: t, session: session)
            if !guarding { stopTicking() }
            return
        }
        // Live, before the join and past the archive's reach: nothing to show at this moment.
        guard !timing.timingHidden else {
            drop()
            return
        }
        // A seek, scrub or jump (the host's count moved), or a build from later than the picture
        // (a rewind): the results go now, with any build under way, and the next starts at once.
        let generation = host?.seekGeneration
        let seeked = generation != lastGeneration
        lastGeneration = generation
        if seeked || (build.map { $0.key.t > t } ?? false) {
            drop()
        }
        // One build at a time, at most one started (or found unneeded) a second.
        guard buildTask == nil, let card else { return }
        let started = Date()
        if let lastBuildAt, started.timeIntervalSince(lastBuildAt) < Self.buildInterval { return }
        lastBuildAt = started
        let key = PadKey(session: timing.sessionRevision, t: t, card: card, generation: generation)
        // Nothing moved (paused): the kept build serves.
        if let built = build, built.key == key {
            publish(built.state)
            return
        }
        buildTask = Task { [weak self] in
            let made = await Task.detached(priority: .userInitiated) {
                PadState.make(card: card, at: t, session: session)
            }.value
            guard let self, !Task.isCancelled else { return }
            self.buildTask = nil
            self.adopt(made, key: key)
        }
    }

    /// Locks the pre-start calls once the picture is at or past lights out (`Predictions.lock`),
    /// and saves the card when that changed it. Nothing ever unlocks.
    private func lockIfDue(at t: UTCms, session: LoadedSession) {
        guard var locked = card, locked.calls.contains(where: { $0.lockedAt == nil }) else { return }
        Predictions.lock(&locked, at: t, session: session)
        guard locked != card else { return }
        card = locked
        store.save(locked)
        // A build under way carries the card before the lock: the next starts at once.
        restartBuild()
    }

    /// A finished build, dropped when superseded: nothing shows the pad, another session, a seek
    /// since it started, the picture moved back before its moment, or the card changed since (a
    /// call made, a lock, "Clear my calls"). Only then is its card (with its settled points) kept
    /// and saved: the picture has reached every answer it settled.
    private func adopt(_ made: PadState, key: PadKey) {
        guard active, timing.sessionRevision == key.session, key.generation == host?.seekGeneration,
            let now = timing.pictureTime, key.t <= now, card == key.card
        else { return }
        build = (key, made)
        if made.card != card {
            card = made.card
            store.save(made.card)
        }
        publish(made)
    }

    /// Hidden: about every 10 s while a locked call is unsettled, a build off the main actor settles
    /// the card at picture time. Live, nothing before the join is settled (`timingHidden`).
    private func settleHidden(at t: UTCms, session: LoadedSession) {
        guard host != nil, hasUnsettledLockedCall, !timing.timingHidden, settleTask == nil, let card else { return }
        let started = Date()
        if let lastSettleAt, started.timeIntervalSince(lastSettleAt) < Self.hiddenSettleInterval { return }
        lastSettleAt = started
        let key = PadKey(session: timing.sessionRevision, t: t, card: card, generation: host?.seekGeneration)
        settleTask = Task { [weak self] in
            let settled = await Task.detached(priority: .utility) {
                var next = card
                Predictions.settle(&next, at: t, session: session)
                return next
            }.value
            guard let self, !Task.isCancelled else { return }
            self.settleTask = nil
            self.adoptSettled(settled, key: key)
        }
    }

    /// A hidden settle, kept under `adopt`'s rules (the same session, no seek since, the picture at
    /// or past its moment, the card unchanged since); it writes the card only, and publishes
    /// nothing.
    private func adoptSettled(_ settled: PredictionCard, key: PadKey) {
        guard host != nil, timing.sessionRevision == key.session, key.generation == host?.seekGeneration,
            let now = timing.pictureTime, key.t <= now, card == key.card, settled != card
        else { return }
        card = settled
        store.save(settled)
    }

    /// Publishes a build's results, each only when it changed.
    private func publish(_ state: PadState) {
        if outcomes != state.outcomes { outcomes = state.outcomes }
        if score != state.score { score = state.score }
        if phase != state.phase { phase = state.phase }
        if cars != state.cars { cars = state.cars }
        if builtAt != state.t { builtAt = state.t }
    }

    /// "{meeting} · {session}", e.g. "São Paulo Grand Prix · Race".
    private static func title(_ info: TimingSessionInfo) -> String {
        [info.meetingName, info.name].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
