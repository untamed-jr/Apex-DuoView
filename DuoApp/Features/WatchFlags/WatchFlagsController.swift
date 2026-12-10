import Foundation
import Library
import LiveTiming
import Multiview
import Observation
import WatchConnectivity

/// Apple Watch flags (B8-WCH): flags, the safety car and your driver's moments on the watch, when
/// the picture reaches them. Wiring only: what to send and when is DuoCore's `WatchFeed`; the
/// events are the haptics' own (`CompanionController.hapticEvents`), so there is one source of
/// truth for both.
///
/// - **Only in a build with the watch app** (made with `--watch`, `project-watch.yml`): without
///   it the row says how to get one and nothing runs.
/// - **Switch on** (Settings › New in beta 8 › Apple Watch flags): WatchConnectivity is activated
///   and the haptics' events are read. While a player is attached the loop wakes every 125 ms: a
///   look at once when the seek count moved or picture time went back, else every 250 ms (every
///   second with no player). **Off:** the watch is told nothing plays, and everything stops; with
///   the switch off at launch, WatchConnectivity is never activated.
/// - **A look:** with a watch paired and the app installed on it, the feed gets picture time, the
///   seek count, whether the picture moves, whether the watch app is on screen, your driver's
///   number and the events that came since the last look; its messages go out
///   (`WatchSessionLink`). The status goes again every 30 s while a session is in hand, so the
///   watch can tell a phone app that stopped. Without a watch nothing is looked at.
/// - **The "watch" reader** of the timing is held while a player is attached and the watch app is
///   on screen, so the picture's motion is judged and a live session keeps being rebuilt, as the
///   Island holds its own.
@MainActor
@Observable
final class WatchFlagsController {
    /// Its name as a reader of the timing.
    static let readerName = "watch"
    /// The loop's wake while a player is attached: a seek is seen within it.
    static let wakeInterval: Duration = .milliseconds(125)
    /// A full look every this many wakes (250 ms) when no seek is seen.
    static let wakesPerLook = 2
    /// The loop's wake otherwise.
    static let idleInterval: Duration = .seconds(1)

    /// Moves on when what Settings' line says may have changed (activation, pairing, install).
    private(set) var linkRevision = 0

    @ObservationIgnored private let gate: FeatureGate
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private let companion: CompanionController
    @ObservationIgnored private var feed = WatchFeed(run: UUID().uuidString)
    @ObservationIgnored private var link: WatchSessionLink?
    @ObservationIgnored private var loopTask: Task<Void, Never>?
    @ObservationIgnored private var eventsTask: Task<Void, Never>?
    /// The haptics' events since the last look.
    @ObservationIgnored private var pending: [CompanionEvent] = []
    @ObservationIgnored private var readerOn = false
    @ObservationIgnored private var favourites = FavouriteNumberCache()
    @ObservationIgnored private var wakes = 0
    /// The seek count and picture time at the last look, for the quick seek check between looks.
    @ObservationIgnored private var lookedGeneration: Int?
    @ObservationIgnored private var lookedT: UTCms?
    /// The last status sent with a session in hand, and when: it goes again every 30 s.
    @ObservationIgnored private var lastStatus: WatchMessage?
    @ObservationIgnored private var lastStatusAt: ContinuousClock.Instant?

    private init(gate: FeatureGate, timing: TimingController, companion: CompanionController) {
        self.gate = gate
        self.timing = timing
        self.companion = companion
    }

    isolated deinit {
        loopTask?.cancel()
        eventsTask?.cancel()
    }

    /// Registers the feature's row in Settings and starts when its switch is on.
    static func registered(gate: FeatureGate, timing: TimingController, companion: CompanionController)
        -> WatchFlagsController
    {
        let controller = WatchFlagsController(gate: gate, timing: timing, companion: companion)
        gate.register(.watchAlerts, note: { [weak controller] in controller?.settingsNote })
        gate.onChange(.watchAlerts) { [weak controller] on in controller?.switched(on) }
        if gate.isOn(.watchAlerts) { controller.start() }
        return controller
    }

    /// Settings' line under the switch: no watch app in this build, no watch, the app not on it,
    /// or keep it open.
    var settingsNote: String? {
        _ = linkRevision
        guard gate.isOn(.watchAlerts) else { return nil }
        guard WatchSessionLink.watchAppInBuild else { return WatchText.notInBuild }
        return link?.note
    }

    private func switched(_ on: Bool) {
        if on {
            start()
        } else {
            // The watch is told nothing plays, then nothing more goes.
            if let link, link.ready {
                for message in feed.step(
                    WatchFeedInput(session: nil, t: nil, generation: nil, playing: false, favourite: nil))
                {
                    link.send(message)
                }
            }
            link?.setWanted(false)
            stop()
        }
    }

    private func start() {
        guard loopTask == nil, WCSession.isSupported(), WatchSessionLink.watchAppInBuild else { return }
        if let link {
            link.setWanted(true)
            if WCSession.default.activationState == .notActivated { WCSession.default.activate() }
        } else {
            link = WatchSessionLink(changed: { [weak self] in
                Task { @MainActor in self?.linkRevision &+= 1 }
            })
        }
        let events = companion.hapticEvents
        eventsTask = Task { [weak self] in
            for await event in events {
                self?.pending.append(event)
            }
        }
        loopTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let wait = self?.wake() else { return }
                do {
                    try await Task.sleep(for: wait)
                } catch {
                    return
                }
            }
        }
    }

    private func stop() {
        loopTask?.cancel()
        loopTask = nil
        eventsTask?.cancel()
        eventsTask = nil
        pending = []
        lastStatus = nil
        lastStatusAt = nil
        setReader(false)
    }

    /// One wake: a look when a seek is seen or it's time for one; returns how long until the next.
    private func wake() -> Duration {
        guard timing.attachedToPlayer else {
            wakes = 0
            look()
            return Self.idleInterval
        }
        wakes &+= 1
        let t = timing.pictureTime
        let seeked =
            timing.hostSeekGeneration != lookedGeneration
            || (lookedT.map { last in t.map { $0 < last } ?? false } ?? false)
        if seeked || wakes % Self.wakesPerLook == 0 { look() }
        return Self.wakeInterval
    }

    /// One look.
    private func look() {
        lookedGeneration = timing.hostSeekGeneration
        guard let link, link.ready else {
            pending = []
            setReader(false)
            return
        }
        let attached = timing.attachedToPlayer
        let reachable = link.reachable
        setReader(attached && reachable)
        // Only what the tower may show: a player attached, its timing loaded and not held back.
        let session = attached && timing.hasTiming && !timing.timingHidden ? timing.loadedSession : nil
        let favourite = session.flatMap {
            favourites.number(in: $0, name: timing.favouriteDriverName, revision: timing.sessionRevision)
        }
        let t = session == nil ? nil : timing.pictureTime
        if let t { lookedT = t }
        let input = WatchFeedInput(
            session: session, t: t, generation: timing.hostSeekGeneration,
            playing: attached && timing.pictureMoving, favourite: favourite, events: pending, reachable: reachable)
        pending = []
        var statusSent = false
        for message in feed.step(input) {
            link.send(message)
            if case .status(let status) = message.body {
                statusSent = true
                lastStatus = status.session == nil ? nil : message
                lastStatusAt = .now
            }
        }
        // The status again every 30 s while a session is in hand, newly stamped.
        if !statusSent, let lastStatus, let at = lastStatusAt,
            at.duration(to: .now) >= .seconds(WatchStatus.refreshSeconds)
        {
            link.send(lastStatus)
            lastStatusAt = .now
        }
    }

    /// Registers or drops the "watch" reader of the timing.
    private func setReader(_ on: Bool) {
        guard readerOn != on else { return }
        readerOn = on
        timing.setExtraReader(Self.readerName, on)
    }
}
