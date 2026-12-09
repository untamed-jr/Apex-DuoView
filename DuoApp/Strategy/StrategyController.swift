import Foundation
import LiveTiming
import Observation

/// What the Strategy Lab shows at one moment: every car's stints, and for one car its pace in the
/// running stint and where a stop would put it. Plain values, built off the main actor.
struct StrategyState: Sendable, Equatable {
    /// Every car's stints, in race order.
    var rows: [StintRow]
    /// The race's laps (LapCount); nil outside races.
    var totalLaps: Int?
    /// The lap the picture is on (LapCount); nil outside races.
    var lap: Int?
    /// The running stint of `car`; nil outside races or without a car.
    var pace: PaceTrend?
    /// "Pit now?" for `car`; nil outside races, without a car, or for a car that can't stop now.
    var pitNow: PitNow?
    var pitLoss: PitLossInUse
    var isRace: Bool
    /// The car `pace` and `pitNow` are for: the one tapped, else your driver, else the leader.
    var car: String?
    /// A race under a safety car or VSC at `t`.
    var neutralised: Bool
    /// Under one, this session has a stop under one to measure (`Strategy.safetyCarLossMs`):
    /// only then may a number show.
    var scLossMeasured: Bool

    /// The Lab at `t`, reading nothing after it. `chosen`: the car tapped (if it is this
    /// session's); `favourite`: your driver's racing number.
    static func make(
        at t: UTCms, session: LoadedSession, chosen: String?, favourite: String?,
        storedPitLossMs: Int?
    ) -> StrategyState {
        let rows = Strategy.stints(at: t, session: session)
        let header = session.header.at(t)
        let isRace = session.info.isRace
        let pitLoss = Strategy.pitLoss(at: t, session: session, storedMs: storedPitLossMs)
        let known = Set(rows.map(\.number))
        let car =
            [chosen, favourite].compactMap { $0 }.first { known.contains($0) }
            ?? rows.first { $0.position == 1 }?.number
        var pace: PaceTrend?
        var pitNow: PitNow?
        if isRace, let car {
            pace = Strategy.pace(of: car, at: t, session: session)
            pitNow = Strategy.pitNow(car: car, at: t, session: session, pitLossMs: pitLoss.ms)
        }
        let status = session.flags.at(t).status
        let neutralised =
            isRace
            && (status == .safetyCar || status == .safetyCarInThisLap || status == .vsc || status == .vscEnding)
        let scLossMeasured = neutralised && Strategy.safetyCarLossMs(until: t, session: session) != nil
        return StrategyState(
            rows: rows, totalLaps: isRace ? header.totalLaps : nil, lap: isRace ? header.lap : nil,
            pace: pace, pitNow: pitNow, pitLoss: pitLoss, isRace: isRace, car: car,
            neutralised: neutralised, scLossMeasured: scLossMeasured)
    }
}

/// What a kept Lab build was made from: the same key serves the same state.
struct StrategyKey: Equatable, Sendable {
    /// Which loaded session (`TimingController.sessionRevision`).
    var session: Int
    /// Picture time: the cut.
    var t: UTCms
    var chosen: String?
    var favourite: String?
    var storedPitLossMs: Int?
    /// The host's seek count (`PlaybackHost.seekGeneration`) when it was started; nil without a host.
    var generation: Int?
}

/// The Strategy Lab (build 24): every car's stints, the tapped car's pace and "Pit now?".
///
/// - While the Lab shows (the `lab` region of `flat.strategy`, reported by the multiview through
///   `show(_:owner:)`) or its floating panel does (`panelShown`), the state is built off the main
///   actor at picture time, as `TimingController` builds the console: one build at a time, at most
///   one started a second, kept while picture time, the car and the session's revision stand.
/// - A guard runs every 250 ms (an Int compare and a clock read): a seek, scrub or jump of the
///   player that attached (`attach(host:)`, its `PlaybackHost.seekGeneration`), or a state from
///   later than the picture, clears the state and any build within 250 ms, and the next build
///   starts at once. A finished build from another seek generation, or from later than the
///   picture, is never adopted. With neither the Lab nor the panel showing, nothing is kept.
/// - While it shows, it registers with the timing as a reader (`setShowpieceReader`, again on each
///   tick, as the timing forgets its readers when it detaches): the timing's tick runs and a live
///   session keeps being rebuilt even with no other panel open.
/// - The panel goes when nothing is attached to the timing (the player closed), as the map's do.
/// - `car`: the car tapped (a row), else your driver, else the leader. A new session forgets the tap.
/// - `unavailable`: the session has no timing, or no stints (TimingAppData). Live, a session
///   whose TimingAppData hasn't arrived yet is only empty, never unavailable.
@MainActor
@Observable
final class StrategyController {
    /// The guard's tick: a seek clears the Lab within this.
    static let tickInterval: Duration = .milliseconds(250)
    /// Its name as a reader of the timing (`TimingController.setShowpieceReader`).
    static let readerID = "strategy"
    /// At most one build is started this often (a seek or a tap starts the next at once).
    static let buildInterval: TimeInterval = 1

    /// The Lab now; nil while nothing shows it, before the first build, after a rewind until the
    /// next one, or while the timing can't be read.
    private(set) var state: StrategyState?
    /// "Strategy needs timing — not available for this session".
    private(set) var unavailable = false
    /// The floating panel is switched on (the "Strategy" button).
    private(set) var panelShown = false
    /// The multiview's `lab` region shows: the floating panel and its button hide meanwhile.
    private(set) var labShown = false

    /// The car the Lab's Pace and "Pit now?" are for: the one tapped, else your driver, else the
    /// leader. Setting it (a row tap) builds again at once.
    var car: String? {
        get { chosen ?? state?.car }
        set {
            guard chosen != newValue else { return }
            chosen = newValue
            lastBuildAt = nil
            tick()
        }
    }

    /// The car tapped this session; nil for the default.
    private var chosen: String?

    @ObservationIgnored private let timing: TimingController
    /// Who shows the Lab in a region (the multiview).
    @ObservationIgnored private var owners: Set<ObjectIdentifier> = []
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var build: (key: StrategyKey, state: StrategyState)?
    @ObservationIgnored private var buildTask: Task<Void, Never>?
    /// The session the tap belongs to (`TimingSessionInfo.path`).
    @ObservationIgnored private var sessionPath: String?
    /// The player showing the session (the multiview or the single-feed player): its seeks clear
    /// the Lab.
    @ObservationIgnored private weak var host: (any PlaybackHost)?
    /// The host's seek count at the last tick.
    @ObservationIgnored private var lastGeneration: Int?
    /// When the last build started; nil: the next one starts at once.
    @ObservationIgnored private var lastBuildAt: Date?

    init(timing: TimingController) {
        self.timing = timing
    }

    isolated deinit {
        tickTask?.cancel()
        buildTask?.cancel()
    }

    // MARK: The player

    /// The player that shows the session (as it attaches the companion): its seeks clear the Lab.
    func attach(host newHost: any PlaybackHost) {
        if let host, host !== newHost { drop() }
        host = newHost
        lastGeneration = nil
    }

    /// Detaches only when `candidate` is the attached host.
    func detach(host candidate: any PlaybackHost) {
        guard let host, host === candidate else { return }
        self.host = nil
        lastGeneration = nil
        drop()
    }

    // MARK: Showing

    /// The Lab shows (`on`) in `owner`'s region, or no longer does.
    func show(_ on: Bool, owner: AnyObject) {
        let id = ObjectIdentifier(owner)
        if on { owners.insert(id) } else { owners.remove(id) }
        let shown = !owners.isEmpty
        if labShown != shown { labShown = shown }
        updateTicking()
    }

    /// The "Strategy" button: the floating panel on or off.
    func togglePanel() {
        panelShown.toggle()
        updateTicking()
    }

    /// The panel's own ✕.
    func hidePanel() {
        if panelShown { panelShown = false }
        updateTicking()
    }

    /// The floating panel draws: switched on, and the Lab isn't already in the layout.
    var showsPanel: Bool {
        panelShown && !labShown
    }

    // MARK: The tick

    private var active: Bool {
        labShown || panelShown
    }

    private func updateTicking() {
        guard active else {
            tickTask?.cancel()
            tickTask = nil
            timing.setShowpieceReader(Self.readerID, reading: false)
            drop()
            return
        }
        guard tickTask == nil else { return }
        tick()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: Self.tickInterval)
                } catch {
                    return
                }
                self?.tick()
            }
        }
    }

    /// Forgets the state and any build (never the car tapped); the next build starts at once.
    private func drop() {
        buildTask?.cancel()
        buildTask = nil
        build = nil
        lastBuildAt = nil
        if state != nil { state = nil }
    }

    private func tick() {
        guard active else { return }
        // A reader of the timing while it shows (registered again after the timing detached).
        timing.setShowpieceReader(Self.readerID, reading: true)
        guard let session = timing.loadedSession, timing.hasTiming else {
            // Nothing attached (the player closed): the panel goes, as the map's panels do, and
            // with nothing showing the tick stops.
            if timing.status == .idle, panelShown {
                panelShown = false
                updateTicking()
                return
            }
            let none: Bool
            if case .unavailable(let reason) = timing.status {
                none = reason != TimingController.retrying
            } else {
                none = false
            }
            if unavailable != none { unavailable = none }
            drop()
            return
        }
        if session.info.path != sessionPath {
            sessionPath = session.info.path
            if chosen != nil { chosen = nil }
            drop()
        }
        let noStints = session.missing.contains("TimingAppData") || session.failed.contains("TimingAppData")
        // Live, TimingAppData may simply not have arrived yet: empty, not unavailable.
        let noStrategy = noStints && timing.liveContentId == nil
        if unavailable != noStrategy { unavailable = noStrategy }
        // Live, before the join and past the archive's reach: nothing to show at this moment.
        guard !noStints, !timing.timingHidden, let t = timing.pictureTime else {
            drop()
            return
        }
        // A seek, scrub or jump (the host's count moved), or a state from later than the picture
        // (a rewind): it goes now, with any build under way, and the next starts at once. A live
        // rebuild (a new revision) keeps it up until the next build.
        let generation = host?.seekGeneration
        let seeked = generation != lastGeneration
        lastGeneration = generation
        if seeked || (build.map { $0.key.t > t } ?? false) {
            drop()
        }
        // One build at a time, at most one started (or found unneeded) a second: until then the
        // guard does no more than the checks above.
        guard buildTask == nil else { return }
        let started = Date()
        if let lastBuildAt, started.timeIntervalSince(lastBuildAt) < Self.buildInterval { return }
        lastBuildAt = started
        let favourite = timing.favouriteDriverName.flatMap { Tower.carNumber(forDriver: $0, in: session) }
        let stored = timing.storedPitLossForStrategy
        let key = StrategyKey(
            session: timing.sessionRevision, t: t, chosen: chosen, favourite: favourite,
            storedPitLossMs: stored, generation: generation)
        // Nothing moved (paused): the kept build serves.
        if let built = build, built.key == key {
            if state != built.state { state = built.state }
            return
        }
        let chosenNow = chosen
        buildTask = Task { [weak self] in
            let made = await Task.detached(priority: .userInitiated) {
                StrategyState.make(
                    at: t, session: session, chosen: chosenNow, favourite: favourite,
                    storedPitLossMs: stored)
            }.value
            guard let self, !Task.isCancelled else { return }
            self.buildTask = nil
            self.adopt(made, key: key)
        }
    }

    /// A finished build, dropped when superseded: nothing shows the Lab, another session, a seek
    /// since it started, or the picture moved back before its moment (no data ahead of the
    /// picture). A tap made while it was built builds again now.
    private func adopt(_ made: StrategyState, key: StrategyKey) {
        guard active, timing.sessionRevision == key.session, key.generation == host?.seekGeneration,
            let now = timing.pictureTime, key.t <= now
        else { return }
        build = (key, made)
        if state != made { state = made }
        if key.chosen != chosen {
            lastBuildAt = nil
            tick()
        }
    }
}
