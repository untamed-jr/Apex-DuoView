import Foundation
import Library
import LiveTiming
import Multiview
import WatchConnectivity

/// Apple Watch flags (B8-WCH): flags, the safety car and your driver's moments on the watch, when
/// the picture reaches them. Wiring only: what to send and when is DuoCore's `WatchFeed`; the
/// events are the haptics' own (`CompanionController.hapticEvents`), so there is one source of
/// truth for both.
///
/// - **Switch on** (Settings › New in beta 8 › Apple Watch flags): WatchConnectivity is activated,
///   the haptics' events are read and a look is taken every 250 ms while a player is attached
///   (every second otherwise). **Off:** the watch is told nothing plays, and everything stops; with
///   the switch off at launch, WatchConnectivity is never activated.
/// - **A look:** with a watch paired and the app installed on it, the feed gets picture time, the
///   seek count, whether the picture moves, your driver's number and the events that came since
///   the last look; its messages go out (`WatchSessionLink`). Without a watch nothing is looked at.
/// - **The "watch" reader** of the timing is held while a player is attached and the watch app is
///   on screen, so the picture's motion is judged and a live session keeps being rebuilt, as the
///   Island holds its own.
@MainActor
final class WatchFlagsController {
    /// Its name as a reader of the timing.
    static let readerName = "watch"
    /// A look this often while a player is attached: a seek clears the watch within it.
    static let lookInterval: Duration = .milliseconds(250)
    /// And this often otherwise.
    static let idleInterval: Duration = .seconds(1)

    private let gate: FeatureGate
    private let timing: TimingController
    private let companion: CompanionController
    private var feed = WatchFeed(run: UUID().uuidString)
    private var link: WatchSessionLink?
    private var loopTask: Task<Void, Never>?
    private var eventsTask: Task<Void, Never>?
    /// The haptics' events since the last look.
    private var pending: [CompanionEvent] = []
    private var readerOn = false
    private var favourites = FavouriteNumberCache()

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

    /// Settings' line under the switch: no watch, the app not on it, or keep it open.
    var settingsNote: String? {
        gate.isOn(.watchAlerts) ? link?.note : nil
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
            stop()
        }
    }

    private func start() {
        guard loopTask == nil, WCSession.isSupported() else { return }
        if link == nil { link = WatchSessionLink() }
        let events = companion.hapticEvents
        eventsTask = Task { [weak self] in
            for await event in events {
                self?.pending.append(event)
            }
        }
        loopTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let wait = self?.look() else { return }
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
        setReader(false)
    }

    /// One look; returns how long until the next.
    private func look() -> Duration {
        guard let link, link.ready else {
            pending = []
            setReader(false)
            return Self.idleInterval
        }
        let attached = timing.attachedToPlayer
        setReader(attached && link.reachable)
        // Only what the tower may show: a player attached, its timing loaded and not held back.
        let session = attached && timing.hasTiming && !timing.timingHidden ? timing.loadedSession : nil
        let favourite = session.flatMap {
            favourites.number(in: $0, name: timing.favouriteDriverName, revision: timing.sessionRevision)
        }
        let input = WatchFeedInput(
            session: session, t: session == nil ? nil : timing.pictureTime, generation: timing.hostSeekGeneration,
            playing: attached && timing.pictureMoving, favourite: favourite, events: pending)
        pending = []
        for message in feed.step(input) { link.send(message) }
        return attached ? Self.lookInterval : Self.idleInterval
    }

    /// Registers or drops the "watch" reader of the timing.
    private func setReader(_ on: Bool) {
        guard readerOn != on else { return }
        readerOn = on
        timing.setExtraReader(Self.readerName, on)
    }
}
