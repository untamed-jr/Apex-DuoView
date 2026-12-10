import ActivityKit
import Foundation
import LiveTiming
import Multiview
import Observation
import SwiftUI

/// The Island Flag Ring (build 31): a Live Activity for the Dynamic Island and the Lock Screen, at
/// picture time, while a session plays.
///
/// Wiring only. Every decision (when to ask for the activity, when to end it, what to push, the
/// 2 s throttle, the 30 s refresh, the held alerts, the end at the flag + 10 min and the step back
/// before it) is DuoCore's `IslandTicker`; this class hands it the inputs and carries out its
/// `IslandCommand`s and `IslandPush`es with ActivityKit.
///
/// - **Only with the extension** (F23): without an `.appex` in the app's PlugIns folder nothing runs
///   (no loop, no request, no "island" timing reader) and Settings hides the section.
/// - **The loop** runs while the extension is there, the setting is on, Live Activities are enabled
///   and a session is watched (a player's cover or its picture in picture), also in the background.
///   It wakes every 250 ms and takes a step every second, and at once when the attached player's
///   seek count moved or picture time went back. A step: picture time read once, the ring built at
///   it (`FlagRing.state`, your driver's racing number found once per session, F15), then
///   `update`, `sessionOver` and `tick`, in that order, each command carried out.
/// - **A seek** (the count moved, or picture time went back since the previous step, whoever
///   called either) is told to the ticker (`seeked(landsOnState:)`) before `update` and `tick` in
///   the same step: the state at the new picture time goes out at once, past the 2 s rule, and with
///   no state there the activity ends.
/// - **The request** comes only from a foreground step (the ticker's rule), with the first push's
///   state as its content (a request and the session's end in one step is nothing). A throw goes to
///   `requestFailed()`: no retry until the app has been in the background and back. An activity
///   the viewer dismissed or iOS ended goes to `activityGone()`, the same.
/// - **Updates** carry a stale date 60 s on and, when the ticker gives one, an alert. They go out
///   one after another; each is dropped if the player seeked since it was built or picture time is
///   now before it, so the Lock Screen never shows a moment after the picture.
/// - **The "island" reader** (`TimingController.setExtraReader`) is held while the activity runs,
///   and from the step it is wanted (in the front, not after a failure), so the timing keeps
///   ticking in the background and the first request's `paused` is fresh: a request waits for one
///   step with the reader on.
/// - **Leftovers**: activities from an earlier run are ended at launch (`endLeftovers()`); the
///   ticker asks for nothing before that.
@MainActor
@Observable
final class IslandController {
    /// Its name as a reader of the timing.
    static let readerName = "island"
    /// The seek guard: a seek or a step back in picture time is seen within this.
    static let guardInterval: Duration = .milliseconds(250)
    /// A step every this many guard wakes (one a second).
    static let wakesPerStep = 4
    /// Each push's stale date: this long after it, so a suspended app reads "Paused".
    static let staleAfter: TimeInterval = 60

    /// The widget extension is in the app (F23). Without it nothing here runs.
    let available: Bool
    /// "Show on the Lock Screen and Dynamic Island", mirrored: the settings aren't observed.
    private(set) var islandOn: Bool
    /// "Alerts for red flags and safety cars", mirrored.
    private(set) var alertsOn: Bool

    @ObservationIgnored private let settings: BetweenRacesSettings
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private var ticker = IslandTicker()
    /// The activity asked for by this run; nil while none runs.
    @ObservationIgnored private var activity: Activity<FlagRingAttributes>?
    @ObservationIgnored private var loopTask: Task<Void, Never>?
    /// The last update or end handed to ActivityKit: the next waits for it, so they land in order.
    @ObservationIgnored private var pending: Task<Void, Never>?
    /// The app is in the front. `.inactive` (a passing banner, the app switcher) leaves it as it was.
    @ObservationIgnored private var active = false
    /// A session is watched: a player's cover shows, or its picture in picture.
    @ObservationIgnored private var watching = false
    @ObservationIgnored private var leftoversAsked = false
    /// The seek count and picture time (the last known) at the last step; only `step()` sets them,
    /// so a step from anywhere sees a seek since the one before.
    @ObservationIgnored private var lastGeneration: Int?
    @ObservationIgnored private var lastT: UTCms?
    /// A step has run (the first has nothing to compare with).
    @ObservationIgnored private var stepped = false
    /// A seek was seen and is not yet told to the ticker (no picture time since).
    @ObservationIgnored private var seekPending = false
    /// The "island" reader is registered with the timing.
    @ObservationIgnored private var readerOn = false
    @ObservationIgnored private var wakes = 0
    @ObservationIgnored private var favourites = FavouriteNumberCache()

    init(settings: BetweenRacesSettings, timing: TimingController) {
        self.settings = settings
        self.timing = timing
        available = Self.extensionInstalled
        islandOn = settings.islandOn
        alertsOn = settings.islandAlerts
    }

    isolated deinit {
        loopTask?.cancel()
    }

    /// Whether the app carries an app extension (the widgets) in its PlugIns folder.
    private static var extensionInstalled: Bool {
        guard let folder = Bundle.main.builtInPlugInsURL,
            let names = try? FileManager.default.contentsOfDirectory(
                at: folder, includingPropertiesForKeys: nil)
        else { return false }
        return names.contains { $0.pathExtension == "appex" }
    }

    // MARK: Inputs

    /// The scene phase changed, or what is watched did (`watching`: a player's cover or its
    /// picture in picture). In the foreground with a session loaded, the next step asks for the
    /// activity; leaving the app keeps it and the loop; not watching ends both at once.
    func appPhase(_ phase: ScenePhase, watching: Bool) {
        guard available else { return }
        switch phase {
        case .active: active = true
        case .background: active = false
        default: break
        }
        self.watching = watching
        refresh()
    }

    /// Ends the activity at once and stops the loop and the reader: the player closed, or the
    /// setting went off. The next `appPhase` with something watched starts again.
    func stop() {
        loopTask?.cancel()
        loopTask = nil
        // No longer wanted: the ticker goes idle (`.end` if it ran) and any activity goes now.
        _ = ticker.update(active: active, wanted: false, session: timing.loadedSession?.info.path ?? "")
        endActivity()
        setReader(false)
    }

    /// At launch: ends every activity an earlier run left, then lets the ticker ask for one.
    func endLeftovers() {
        guard available, !leftoversAsked else { return }
        leftoversAsked = true
        // Only ids cross to the end calls: an `Activity` is not Sendable (`Self.end`).
        let leftovers = Activity<FlagRingAttributes>.activities.map(\.id)
        Task { [weak self] in
            await Self.end(leftovers)
            guard let self else { return }
            self.ticker.leftoversEnded()
            if self.loopTask != nil { self.step() }
        }
    }

    // MARK: Settings

    /// "Show on the Lock Screen and Dynamic Island": off ends the activity at once.
    func setIslandOn(_ on: Bool) {
        settings.islandOn = on
        if islandOn != on { islandOn = on }
        refresh()
    }

    /// "Alerts for red flags and safety cars": read by the next step.
    func setAlertsOn(_ on: Bool) {
        settings.islandAlerts = on
        if alertsOn != on { alertsOn = on }
    }

    // MARK: The loop

    /// The loop may run: the extension, the setting, a session watched. (Live Activities being
    /// enabled is checked in each step: it costs a query to the system.)
    private var mayRun: Bool {
        available && islandOn && watching
    }

    /// Starts or stops the loop to match the inputs, with a step at once.
    private func refresh() {
        guard mayRun, ActivityAuthorizationInfo().areActivitiesEnabled else {
            stop()
            return
        }
        step()
        startLoop()
    }

    private func startLoop() {
        guard loopTask == nil else { return }
        wakes = 0
        loopTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: IslandController.guardInterval)
                } catch {
                    return
                }
                self?.wake()
            }
        }
    }

    /// Every 250 ms: a step every fourth wake, and at once on a seek of the attached player or a
    /// step back in picture time (a longer delay, a rewind its count missed).
    private func wake() {
        guard mayRun else {
            stop()
            return
        }
        wakes &+= 1
        let seeked =
            timing.hostSeekGeneration != lastGeneration
            || (lastT.map { last in timing.pictureTime.map { $0 < last } ?? false } ?? false)
        if seeked || wakes % Self.wakesPerStep == 0 { step() }
    }

    /// One step, whoever calls it (the loop, `appPhase`, Settings, the end of the leftovers): an
    /// activity that went is let go; picture time and the seek count are read once, and a seek
    /// since the last step is told to the ticker; the ring is built at picture time; then
    /// `seeked` (on a seek), `update`, `sessionOver` and `tick`, each command carried out.
    private func step() {
        // The viewer dismissed the activity, or iOS ended it: nothing to update, and no new one
        // in this stay in the foreground.
        if let current = activity, current.activityState == .dismissed || current.activityState == .ended {
            activity = nil
            ticker.activityGone()
            setReader(false)
        }
        let session = timing.loadedSession
        let path = session?.info.path ?? ""
        let generation = timing.hostSeekGeneration
        let t = timing.pictureTime
        // A seek since the last step: the player's count moved, or picture time went back.
        if stepped, generation != lastGeneration || (t.flatMap { now in lastT.map { now < $0 } } ?? false) {
            seekPending = true
        }
        stepped = true
        lastGeneration = generation
        if let t { lastT = t }
        var state: FlagRingState?
        if let session, let t, timing.hasTiming, !timing.timingHidden {
            let favourite = favourites.number(
                in: session, name: timing.favouriteDriverName,
                revision: timing.sessionRevision)
            state = FlagRing.state(at: t, session: session, favourite: favourite, paused: !timing.pictureMoving)
        }
        if SpoilerFocusController.holding, let shown = state { state = SpoilerFocus.quiet(shown) } // B8-FOC hook
        // The state at the new time goes out in this step, past the throttle; with none there,
        // the activity ends (nothing from before the seek stays on the Lock Screen). Judged once
        // the player gives a picture time again (it can have none for a moment as it seeks).
        if seekPending, t != nil {
            seekPending = false
            if ticker.seeked(landsOnState: state != nil) == .end { endActivity() }
        }
        let enabled = ActivityAuthorizationInfo().areActivitiesEnabled
        // A new activity needs a state to show; a running (or ended) one stays wanted while the
        // tower is briefly gone, and goes stale meanwhile.
        let base = mayRun && enabled && session != nil && (state != nil || ticker.phase != .idle)
        // A first request waits until the "island" reader has run the timing's tick for a step,
        // so its `paused` and `hasTiming` are fresh, not left from before the reader.
        let wanted = base && (readerOn || ticker.phase != .idle)

        let command = ticker.update(active: active, wanted: wanted, session: path)
        var over: IslandCommand?
        if let session, let t {
            over = ticker.sessionOver(FlagRing.shouldEnd(at: t, session: session))
        }
        var push: IslandPush?
        if let t {
            push = ticker.tick(state: state, t: t, now: ProcessInfo.processInfo.systemUptime, alertsOn: alertsOn)
        }
        if SpoilerFocusController.alertsHeld { push?.alert = nil } // B8-FOC hook: held, not shown

        switch command {
        case .request:
            // Asked for and over in the same step (a session opened after its end): nothing.
            if over == .end { break }
            if let push, let session {
                request(push, title: session.info.meetingName.isEmpty ? session.info.name : session.info.meetingName)
            } else {
                // A new session in place of an ended one, with no tower yet: nothing to show. Back
                // to idle without counting a failure (no activity exists, so its `.end` is
                // nothing); the next step with a state asks again.
                _ = ticker.update(active: active, wanted: false, session: path)
            }
        case .end:
            endActivity()
        case nil:
            if over == .end {
                endActivity()
            } else if let push, let t {
                update(push, builtAt: t, generation: generation)
            }
        }
        // The reader: while running, and while a request may come (wanted, idle, in the front, not
        // after a failure or a gone activity); off when not wanted, when ended, and when away idle.
        setReader(
            base
                && (ticker.phase == .running
                    || (ticker.phase == .idle && active && !ticker.requestsBlocked))
        )
        // Switched off in the system's settings: nothing more to do until the app comes back.
        if !enabled { stop() }
    }

    /// Registers or drops the "island" reader of the timing.
    private func setReader(_ on: Bool) {
        readerOn = on
        timing.setExtraReader(Self.readerName, on)
    }

    // MARK: ActivityKit

    /// Asks for the activity, showing `push` (the first push of the ticker's run). A throw is
    /// reported to the ticker, which then asks for nothing until the app has left and come back.
    private func request(_ push: IslandPush, title: String) {
        if activity != nil { endActivity() }
        do {
            activity = try Activity<FlagRingAttributes>.request(
                attributes: FlagRingAttributes(title: title),
                content: ActivityContent(state: push.state, staleDate: Date().addingTimeInterval(Self.staleAfter)),
                pushType: nil)
        } catch {
            ticker.requestFailed()
        }
    }

    /// Hands `push` (built at picture time `t`, with the seek count `generation`) to the activity,
    /// after the previous update or end. Dropped if the player seeked since, or picture time is
    /// now before `t`: never a moment after the picture.
    private func update(_ push: IslandPush, builtAt t: UTCms, generation: Int?) {
        guard let id = activity?.id else { return }
        let content = ActivityContent(state: push.state, staleDate: Date().addingTimeInterval(Self.staleAfter))
        let alert = push.alert.map { text in
            AlertConfiguration(
                title: LocalizedStringResource(String.LocalizationValue(text)),
                body: LocalizedStringResource(String.LocalizationValue(push.state.session)),
                sound: .default)
        }
        let previous = pending
        pending = Task { [weak self] in
            await previous?.value
            guard let self, self.activity?.id == id,
                self.timing.hostSeekGeneration == generation,
                let now = self.timing.pictureTime, t <= now
            else { return }
            await Self.update(id, content, alert: alert)
        }
    }

    /// Ends the activity at once, after the previous update.
    private func endActivity() {
        guard let id = activity?.id else { return }
        activity = nil
        let previous = pending
        pending = Task {
            await previous?.value
            await Self.end([id])
        }
    }

    // MARK: Off the main actor

    // An `Activity` is not Sendable, so one held on the main actor can't be handed to its own
    // async `update` or `end`. These look the activity up by id where they run instead.

    /// Updates the activity with `id`, if it still runs.
    nonisolated private static func update(
        _ id: String, _ content: ActivityContent<FlagRingAttributes.ContentState>,
        alert: AlertConfiguration?
    ) async {
        guard let activity = Activity<FlagRingAttributes>.activities.first(where: { $0.id == id }) else { return }
        await activity.update(content, alertConfiguration: alert)
    }

    /// Ends at once every activity whose id is in `ids`.
    nonisolated private static func end(_ ids: [String]) async {
        for activity in Activity<FlagRingAttributes>.activities where ids.contains(activity.id) {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
