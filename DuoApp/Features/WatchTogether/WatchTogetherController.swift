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
/// - **Single player.** Its `AVPlayer`'s own coordinator, naming the item by the video
///   (`SharedItemIdentity`). A player is coordinated only once it has settled (ready, and playing or
///   ready for `settleAfter`), so its own start seek never moves the group; a tap-a-car's new player
///   is coordinated the same way. The coordinator then carries play, pause, seek and rate both ways,
///   and a joiner jumps to the group's time.
/// - **Multiview.** One `AVDelegatingPlaybackCoordinator` for the session: the main feed's time is
///   the group's, whatever feed each person has there; the other tiles follow the main feed by
///   the multiview's own sync. The viewer's play, pause, seek and speed (the multiview's hooks)
///   go to the group (`multiviewChanged`); the group's commands come back through
///   `MultiviewCommandRelay` and move the multiview only where it differs (`WatchTogetherSync`).
///   While a command is applied, the multiview's hooks tell nothing back (`applyingRemote`).
/// - **Leaving.** Closing the player or the multiview, or another video, leaves the session
///   (`leave()`, never `end()`: the others watch on). The stop button does too. Switched off: the
///   session is left and nothing here runs.
/// - Shared: the content id, time, rate, play and pause. Never an account, a token, a URL, a feed
///   choice, the session's name or anything from the timing.
@MainActor
@Observable
final class WatchTogetherController {
    static let tickInterval: Duration = .seconds(1)
    /// A single player ready this long counts as settled even while paused.
    static let settleAfter: TimeInterval = 3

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

    /// Single player: the player coordinated with the session, and the one settling.
    @ObservationIgnored private weak var coordinatedPlayer: AVPlayer?
    @ObservationIgnored private weak var settlingPlayer: AVPlayer?
    @ObservationIgnored private var settlingSince: Date?
    /// The coordinators hold their delegates weakly: kept here.
    @ObservationIgnored private var identity: SharedItemIdentity?
    @ObservationIgnored private var relay: MultiviewCommandRelay?

    /// Multiview: the session's coordinator, and whether it is on the shared video.
    @ObservationIgnored private var multiviewCoordinator: AVDelegatingPlaybackCoordinator?
    @ObservationIgnored private var multiviewOnItem = false
    /// A group command is being applied to the multiview: its hooks report nothing.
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
        if multiviewOnItem {
            multiviewCoordinator?.transitionToItem(withIdentifier: nil, proposingInitialTimingBasedOn: nil)
        }
        multiviewOnItem = false
        multiviewCoordinator = nil
        relay = nil
        coordinatedPlayer = nil
        settlingPlayer = nil
        settlingSince = nil
        identity = nil
        session?.leave()
        session = nil
        plan = nil
        if together { together = false }
        if others != 0 { others = 0 }
        updateTicking()
    }

    /// The multiview's play, pause, seek or speed (its hooks), told to the group.
    func multiviewChanged(_ change: SharedPlaybackChange) {
        guard !applyingRemote, gate.isOn(.watchTogether), multiviewOnItem, let coordinator = multiviewCoordinator,
            let multiview = model?.multiview
        else { return }
        if case .seek(let seconds) = change {
            coordinator.coordinateSeek(to: CMTime(seconds: seconds, preferredTimescale: 600), options: [])
        } else if let rate = WatchTogetherSync.reportedRate(
            for: change, paused: multiview.isPaused, rate: multiview.rate)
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
        identity = SharedItemIdentity(identifier: plan.itemIdentifier)
        if plan.multiview { makeMultiviewCoordinator(for: newSession) }
        // The coordinator first, then the join (as Apple's sample does).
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
            guard player.isPresented, !player.isLoading, player.errorText == nil,
                WatchTogetherAccess.offered(isLive: player.isLive),
                let contentId = player.sharedContentId
            else { return nil }
            return WatchTogetherPlan(contentId: contentId, multiview: true)
        }
        let player = model.playback
        guard player.isPresented, !player.isLoading, player.errorText == nil, player.player != nil,
            WatchTogetherAccess.offered(isLive: player.transport.isLive), let contentId = player.sharedContentId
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
        // From 0: the group's time comes with the coordinator once the player has settled.
        await model.playback.start(item: item, channel: channel, startAt: .position(0))
    }

    // MARK: Coordinating

    private func coordinate() {
        guard let model, let session, let plan else { return }
        if plan.multiview {
            coordinateMultiview(model.multiview, session: session, plan: plan)
        } else {
            coordinateSingle(model.playback, session: session, plan: plan)
        }
    }

    private func coordinateSingle(
        _ playback: PlayerController, session: GroupSession<WatchTogetherActivity>, plan: WatchTogetherPlan
    ) {
        guard let player = playback.player, playback.sharedContentId == plan.contentId, !playback.isLoading,
            playback.errorText == nil
        else {
            settlingPlayer = nil
            settlingSince = nil
            return
        }
        guard player !== coordinatedPlayer else { return }
        if settlingPlayer !== player {
            settlingPlayer = player
            settlingSince = Date()
        }
        let waited = settlingSince.map { Date().timeIntervalSince($0) } ?? 0
        guard player.rate != 0 || waited >= Self.settleAfter else { return }
        let coordinator = player.playbackCoordinator
        coordinator.delegate = identity
        coordinator.coordinateWithSession(session)
        coordinatedPlayer = player
    }

    private func makeMultiviewCoordinator(for session: GroupSession<WatchTogetherActivity>) {
        let relay = MultiviewCommandRelay { [weak self] command, done in
            onMainActor { [weak self] in
                self?.apply(command)
                done()
            }
        }
        let coordinator = AVDelegatingPlaybackCoordinator(playbackControlDelegate: relay)
        coordinator.coordinateWithSession(session)
        self.relay = relay
        multiviewCoordinator = coordinator
        multiviewOnItem = false
    }

    /// The multiview goes on the shared video once it has started (its own start seek done), and off
    /// it when it closes or shows another. The one who shared proposes where the group starts: their
    /// main feed's time and speed.
    private func coordinateMultiview(
        _ multiview: MultiviewController, session: GroupSession<WatchTogetherActivity>, plan: WatchTogetherPlan
    ) {
        guard let coordinator = multiviewCoordinator else { return }
        let ready =
            isShowing(plan) && !multiview.isLoading && multiview.timeline != nil
        if ready, !multiviewOnItem {
            multiviewOnItem = true
            let proposal = session.isLocallyInitiated ? Self.timebase(multiview) : nil
            coordinator.transitionToItem(withIdentifier: plan.itemIdentifier, proposingInitialTimingBasedOn: proposal)
        } else if !ready, multiviewOnItem {
            multiviewOnItem = false
            coordinator.transitionToItem(withIdentifier: nil, proposingInitialTimingBasedOn: nil)
        }
    }

    /// The multiview's main feed time and speed now, as a timebase on the host clock.
    private static func timebase(_ multiview: MultiviewController) -> CMTimebase? {
        guard let timebase = try? CMTimebase(sourceClock: CMClock.hostTimeClock) else { return nil }
        try? timebase.setTime(CMTime(seconds: multiview.position, preferredTimescale: 600))
        try? timebase.setRate(multiview.isPaused ? 0 : multiview.rate)
        return timebase
    }

    /// A group command, applied where the multiview differs from it.
    private func apply(_ command: SharedCommand) {
        guard gate.isOn(.watchTogether), multiviewOnItem, let plan, plan.multiview, let multiview = model?.multiview
        else { return }
        let local = LocalPlayback(position: multiview.position, paused: multiview.isPaused, rate: multiview.rate)
        let steps = WatchTogetherSync.steps(for: command, item: plan.itemIdentifier, local: local)
        applyingRemote = true
        defer { applyingRemote = false }
        if let seconds = steps.seek { multiview.seek(toSeconds: seconds) }
        if let rate = steps.rate { multiview.setRate(rate, remember: false) }
        if steps.play { multiview.play() }
        if steps.pause { multiview.pause() }
    }
}
