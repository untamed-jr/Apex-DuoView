import AVFoundation
import F1TV
import GroupActivities
import Multiview
import Observation

/// B8-SP Watch together: SharePlay on a FaceTime call, each person on their own F1 TV account.
/// Made by `AppModel` (`registered`), which gives it to both players.
///
/// - **Offer.** While a player or the multiview shows a replay (`WatchTogetherAccess.offered`) and
///   this iPhone is on a FaceTime call (`GroupStateObserver`, read once a second while something
///   plays), the player's and the multiview's "Watch together" button shows. A tap activates
///   `WatchTogetherActivity` with the plan: the content id and whether it is a multiview.
/// - **Sessions.** Every session (shared here or by someone else) is taken from
///   `WatchTogetherActivity.sessions()`: its coordinator is set up, then it is joined. A
///   participant who isn't showing that video opens it (the single player on its default feed, or
///   the multiview on their own last-used feeds) once their account can play it
///   (`WatchTogetherAccess.allowed`); otherwise the app's banner says "This needs your own F1 TV
///   Premium" and the session is left.
/// - **One clock for every feed.** Each person may watch another feed (tap-a-car, their own
///   multiview slots), and each feed's own seconds count from its own start. So the group's time is
///   the picture's program date (`SharedClock`), and both players are coordinated the same way:
///   one `AVDelegatingPlaybackCoordinator` for the session, never an `AVPlayer`'s own coordinator
///   (which would share the feed's seconds and send its own start seeks and teardown pauses).
/// - **Both ways.** The viewer's play, pause, seek and speed (the players' hooks, `hostChanged`)
///   go to the group; the group's commands come back through `SharedCommandRelay` and move the
///   player only where it differs (`WatchTogetherSync`), through the player's own controls. While
///   a command is applied, the hooks tell nothing back (`applyingRemote`). Between commands, a
///   player that stays more than 2 s off the group's time is moved back (`DriftWatch`).
/// - **On the item** once the player has started (`WatchTogetherHost.sharedReady`), so its own
///   start or resume seek never moves the group; the one who shared proposes their time and speed.
///   A player that reloads (tap-a-car's new feed, a refresh) gets the group's state again when it is
///   ready.
/// - **Leaving.** Closing the player or the multiview, an error, or another video leaves the
///   session (`leave()`, never `end()`: the others watch on). So does "Stop watching together".
///   Switched off: the session is left and nothing here runs.
/// - Shared: the content id, the time, the rate, play and pause. Never an account, a token, a URL,
///   a feed choice, the session's name or anything from the timing.
@MainActor
@Observable
final class WatchTogetherController {
    static let tickInterval: Duration = .seconds(1)

    /// On a FaceTime call (SharePlay possible).
    private(set) var eligible = false
    /// In a session.
    private(set) var together = false
    /// The other people in the session.
    private(set) var others = 0

    @ObservationIgnored let gate: FeatureGate
    @ObservationIgnored private weak var model: AppModel?
    @ObservationIgnored private var stateObserver: GroupStateObserver?
    @ObservationIgnored private var session: GroupSession<WatchTogetherActivity>?
    /// The session's plan.
    @ObservationIgnored private var plan: WatchTogetherPlan?
    @ObservationIgnored private var sessionsTask: Task<Void, Never>?
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    /// Opening the shared video for a participant who wasn't showing it.
    @ObservationIgnored private var openTask: Task<Void, Never>?
    @ObservationIgnored private var opening = false
    /// Bumped by every observation pass, so a stale one's `onChange` does nothing.
    @ObservationIgnored private var watchToken = 0

    /// The session's coordinator, and its delegate (held weakly by it).
    @ObservationIgnored private var coordinator: AVDelegatingPlaybackCoordinator?
    @ObservationIgnored private var relay: SharedCommandRelay?
    /// The item the coordinator is on (`WatchTogetherPlan.itemIdentifier`); nil: none.
    @ObservationIgnored private var onItem: String?
    /// The player was ready at the last tick: one that becomes ready again gets the group's state.
    @ObservationIgnored private var wasReady = false
    @ObservationIgnored private var drift = DriftWatch()
    /// A group command is being applied: the players' hooks report nothing.
    @ObservationIgnored private var applyingRemote = false

    private init(gate: FeatureGate, model: AppModel) {
        self.gate = gate
        self.model = model
    }

    /// Registers the feature, gives the controller to both players, and listens for sessions while
    /// on.
    static func registered(gate: FeatureGate, model: AppModel) -> WatchTogetherController {
        let together = WatchTogetherController(gate: gate, model: model)
        model.playback.watchTogether = together
        model.multiview.watchTogether = together
        gate.register(.watchTogether)
        gate.onChange(.watchTogether) { [weak together] on in together?.switched(on: on) }
        if gate.isOn(.watchTogether) { together.start() }
        return together
    }

    isolated deinit {
        sessionsTask?.cancel()
        tickTask?.cancel()
        openTask?.cancel()
    }

    // MARK: What the buttons read and do

    /// The player's (`multiview` false) or the multiview's button shows: switched on, and either
    /// together, or on a FaceTime call with a replay showing there.
    func offers(multiview: Bool) -> Bool {
        guard gate.isOn(.watchTogether) else { return false }
        if together { return plan?.multiview == multiview }
        return eligible && currentPlan(multiview: multiview) != nil
    }

    /// Starts SharePlay with what this player shows. The session comes back through `sessions()`.
    func share(multiview: Bool) {
        guard gate.isOn(.watchTogether), !together, let plan = currentPlan(multiview: multiview) else { return }
        Task {
            _ = try? await WatchTogetherActivity(plan: plan).activate()
        }
    }

    /// Leaves the session; the others watch on.
    func leave() {
        openTask?.cancel()
        openTask = nil
        opening = false
        if onItem != nil { coordinator?.transitionToItem(withIdentifier: nil, proposingInitialTimingBasedOn: nil) }
        onItem = nil
        wasReady = false
        drift.reset()
        coordinator = nil
        relay = nil
        session?.leave()
        session = nil
        plan = nil
        if together { together = false }
        if others != 0 { others = 0 }
        updateTicking()
    }

    /// The viewer's play, pause, seek or speed in the single player (`multiview` false) or the
    /// multiview (the players' hooks), told to the group in its time.
    func hostChanged(_ change: SharedPlaybackChange, multiview: Bool) {
        guard !applyingRemote, gate.isOn(.watchTogether), let plan, plan.multiview == multiview, onItem != nil,
            let coordinator, let host = host(for: plan), host.sharedReady
        else { return }
        if case .seek(let seconds) = change {
            guard let time = SharedClock.sharedTime(atPlayerSeconds: seconds, host.sharedReading) else { return }
            drift.reset()
            coordinator.coordinateSeek(to: CMTime(seconds: time, preferredTimescale: 1_000), options: [])
        } else if let rate = WatchTogetherSync.reportedRate(
            for: change, paused: host.sharedPaused, rate: host.sharedRate)
        {
            coordinator.coordinateRateChange(to: Float(rate), options: [])
        }
    }

    // MARK: Switch and sessions

    private func switched(on: Bool) {
        if on {
            start()
        } else {
            leave()
            watchToken &+= 1
            sessionsTask?.cancel()
            sessionsTask = nil
            tickTask?.cancel()
            tickTask = nil
            stateObserver = nil
            if eligible { eligible = false }
        }
    }

    private func start() {
        guard sessionsTask == nil else { return }
        stateObserver = GroupStateObserver()
        sessionsTask = Task { [weak self] in
            for await session in WatchTogetherActivity.sessions() {
                guard let self else { return }
                self.received(session)
            }
        }
        watchPlayers()
    }

    private func received(_ newSession: GroupSession<WatchTogetherActivity>) {
        guard gate.isOn(.watchTogether) else {
            newSession.leave()
            return
        }
        leave()
        let plan = newSession.activity.plan
        session = newSession
        self.plan = plan
        // The coordinator first, then the join (as Apple's sample does).
        let relay = SharedCommandRelay { [weak self] command, done in
            onMainActor { [weak self] in
                self?.apply(command)
                done()
            }
        }
        let coordinator = AVDelegatingPlaybackCoordinator(playbackControlDelegate: relay)
        coordinator.coordinateWithSession(newSession)
        self.relay = relay
        self.coordinator = coordinator
        coordinate()
        newSession.join()
        together = true
        if !isShowing(plan) { openForGroup(plan) }
        updateTicking()
    }

    // MARK: The tick

    /// Ticks while a player or the multiview is presented, or a session is on (observed).
    private func watchPlayers() {
        guard gate.isOn(.watchTogether), let model else { return }
        watchToken &+= 1
        let token = watchToken
        withObservationTracking {
            _ = model.playback.isPresented
            _ = model.multiview.isPresented
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.watchToken == token else { return }
                self.watchPlayers()
            }
        }
        updateTicking()
    }

    private func updateTicking() {
        guard let model else { return }
        let wanted =
            gate.isOn(.watchTogether)
            && (model.playback.isPresented || model.multiview.isPresented || session != nil)
        if wanted, tickTask == nil {
            tickTask = Task { [weak self] in
                while !Task.isCancelled {
                    self?.tick()
                    try? await Task.sleep(for: Self.tickInterval)
                }
            }
        } else if !wanted, let task = tickTask {
            task.cancel()
            tickTask = nil
            if eligible { eligible = false }
        }
    }

    private func tick() {
        guard gate.isOn(.watchTogether) else { return }
        let onCall = stateObserver?.isEligibleForGroupSession ?? false
        if eligible != onCall { eligible = onCall }
        guard let session, let plan else { return }
        if case .invalidated = session.state {
            leave()
            return
        }
        let count = max(session.activeParticipants.count - 1, 0)
        if others != count { others = count }
        // Closed, failed or another video: this participant leaves; the others watch on.
        if !opening, !isShowing(plan) {
            leave()
            return
        }
        coordinate()
    }

    // MARK: Opening the shared video

    private func host(for plan: WatchTogetherPlan) -> (any WatchTogetherHost)? {
        guard let model else { return nil }
        return plan.multiview ? model.multiview : model.playback
    }

    /// The player or the multiview shows this plan's video (or is on its way to), without an error.
    private func isShowing(_ plan: WatchTogetherPlan) -> Bool {
        guard let model else { return false }
        if plan.multiview {
            let multiview = model.multiview
            return multiview.isPresented && multiview.sharedContentId == plan.contentId && multiview.errorText == nil
        }
        let playback = model.playback
        return playback.isPresented && playback.sharedContentId == plan.contentId && playback.errorText == nil
    }

    /// What this player shows, as a plan to share: a replay that has started.
    private func currentPlan(multiview: Bool) -> WatchTogetherPlan? {
        guard let model else { return nil }
        if multiview {
            let player = model.multiview
            guard player.sharedReady, WatchTogetherAccess.offered(isLive: player.isLive),
                let contentId = player.sharedContentId
            else { return nil }
            return WatchTogetherPlan(contentId: contentId, multiview: true)
        }
        let player = model.playback
        guard player.sharedReady, WatchTogetherAccess.offered(isLive: player.transport.isLive),
            let contentId = player.sharedContentId
        else { return nil }
        return WatchTogetherPlan(contentId: contentId, multiview: false)
    }

    /// A participant who isn't showing the shared video opens it, if their account can play it.
    private func openForGroup(_ plan: WatchTogetherPlan) {
        guard let model else { return }
        var allowed = false
        if case .signedIn(let account) = model.auth {
            allowed = WatchTogetherAccess.allowed(
                signedIn: true, hasVideoPlan: account.hasVideoPlan, hasMultiview: account.hasMultiview,
                multiview: plan.multiview)
        }
        guard allowed else {
            model.message = WatchTogetherText.needsPremium
            leave()
            return
        }
        opening = true
        openTask = Task { [weak self] in
            await self?.open(plan)
            self?.opening = false
        }
    }

    private func open(_ plan: WatchTogetherPlan) async {
        guard let model, let detail = try? await model.catalogue.video(contentId: plan.contentId) else {
            if !Task.isCancelled { leave() }
            return
        }
        guard !Task.isCancelled, self.plan == plan else { return }
        let item = CatalogItem(contentId: plan.contentId, title: detail.title, timingRef: detail.timingRef)
        if plan.multiview {
            await model.openMultiview(item: item, detail: detail)
            return
        }
        guard let channel = detail.channels.first(where: \.isDefault) ?? detail.channels.first else {
            leave()
            return
        }
        // The two players share one play session: the multiview's stop lands first.
        if model.multiview.isPresented || model.multiview.isInPictureInPicture {
            model.multiview.close()
            await model.multiview.waitForStop()
        }
        guard !Task.isCancelled, self.plan == plan else { return }
        // From 0: the group's time comes with the coordinator once the player has started.
        await model.playback.start(item: item, channel: channel, startAt: .position(0))
    }

    // MARK: Coordinating

    /// On the shared item once the player has started; the state again when it is ready after a
    /// reload; off the item when it no longer shows the video; caught up when it drifts.
    private func coordinate() {
        guard let session, let plan, let coordinator, let host = host(for: plan) else { return }
        let ready = isShowing(plan) && host.sharedReady
        defer { wasReady = ready }
        guard ready else {
            drift.reset()
            if onItem != nil, !isShowing(plan) {
                onItem = nil
                coordinator.transitionToItem(withIdentifier: nil, proposingInitialTimingBasedOn: nil)
            }
            return
        }
        let reading = host.sharedReading
        let identifier = plan.itemIdentifier(dated: reading.programDate != nil)
        if onItem != identifier {
            onItem = identifier
            drift.reset()
            // The one who shared proposes where the group starts; joiners take the group's.
            let proposal = session.isLocallyInitiated ? Self.timebase(host) : nil
            coordinator.transitionToItem(withIdentifier: identifier, proposingInitialTimingBasedOn: proposal)
        } else if !wasReady {
            drift.reset()
            coordinator.reapplyCurrentItemStateToPlaybackControlDelegate()
        } else {
            keepInStep(host, coordinator: coordinator, reading: reading)
        }
    }

    /// Playing, more than 2 s off the group's expected time for three ticks: back to it.
    private func keepInStep(
        _ host: any WatchTogetherHost, coordinator: AVDelegatingPlaybackCoordinator, reading: ClockReading
    ) {
        guard !host.sharedPaused, let now = SharedClock.now(reading) else {
            drift.reset()
            return
        }
        let expected = coordinator.expectedItemTime(atHostTime: CMClock.hostTimeClock.time)
        guard expected.isNumeric,
            let target = drift.read(local: now, group: expected.seconds),
            let seconds = SharedClock.playerSeconds(atShared: target, reading)
        else { return }
        applyingRemote = true
        defer { applyingRemote = false }
        host.sharedSeek(toSeconds: seconds)
    }

    /// The player's time and speed now, as a timebase on the host clock, in the group's time.
    private static func timebase(_ host: any WatchTogetherHost) -> CMTimebase? {
        guard let now = SharedClock.now(host.sharedReading),
            let timebase = try? CMTimebase(sourceClock: CMClock.hostTimeClock)
        else { return nil }
        try? timebase.setTime(CMTime(seconds: now, preferredTimescale: 1_000))
        try? timebase.setRate(host.sharedPaused ? 0 : host.sharedRate)
        return timebase
    }

    /// A group command, applied where the player differs from it, through its own controls.
    private func apply(_ command: SharedCommand) {
        guard gate.isOn(.watchTogether), let plan, let identifier = onItem, let host = host(for: plan),
            host.sharedReady
        else { return }
        let reading = host.sharedReading
        guard let now = SharedClock.now(reading) else { return }
        let local = LocalPlayback(position: now, paused: host.sharedPaused, rate: host.sharedRate)
        let steps = WatchTogetherSync.steps(for: command, item: identifier, local: local)
        applyingRemote = true
        defer { applyingRemote = false }
        if let time = steps.seek, let seconds = SharedClock.playerSeconds(atShared: time, reading) {
            drift.reset()
            host.sharedSeek(toSeconds: seconds)
        }
        if let rate = steps.rate { host.sharedSetRate(rate) }
        if steps.play { host.sharedPlay() }
        if steps.pause { host.sharedPause() }
    }
}
