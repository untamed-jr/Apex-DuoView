import F1TV
import Foundation
import Library
import LiveTiming
import Multiview
import Observation
import UserNotifications

enum AuthState: Equatable {
    case signedOut
    case signingIn
    case signedIn(Account)
}

@MainActor
@Observable
final class AppModel {
    static let expiredMessage = "Your F1 TV sign-in has expired. Sign in again."
    static let signInPrompt = "Sign in to watch."

    var auth: AuthState = .signedOut
    var message: String?
    /// A token is saved but the last launch attempt failed for network or server reasons (not
    /// refused). Foreground and the banner's "Try again" retry it; a refusal never does.
    private(set) var restorePending = false

    @ObservationIgnored let session: F1TVSession
    @ObservationIgnored let catalogue: Catalogue
    @ObservationIgnored let player: PlayCoordinator
    @ObservationIgnored let recents: RecentsStore
    @ObservationIgnored let history: WatchHistory
    /// The one player, shown full screen by the root while it has something to show.
    @ObservationIgnored let playback: PlayerController
    /// The one multiview store: its writes are atomic per instance only.
    @ObservationIgnored let multiviewStore: MultiviewStore
    /// The multiview player, shown full screen by the root while it has something to show.
    @ObservationIgnored let multiview: MultiviewController
    /// Timing for whatever plays (F1's archive with this sign-in, MultiViewer's circuits), with the
    /// one `TimingSettings` and `TimingArchive`; both players attach it.
    @ObservationIgnored let timing: TimingController
    /// The beta.4 choices (team radio, the closed phone, haptics), kept between launches.
    @ObservationIgnored let companion: CompanionSettings
    /// Team radio for whatever plays, beside the timing: both players attach it as its host, and
    /// it starts afresh with each session the timing loads. Clips come from F1's archive host only.
    @ObservationIgnored let radio: RadioController
    /// The closed phone's event cards and Unfold to See, and the events for haptics: both players
    /// attach it as its host (the single-feed player for haptics only).
    @ObservationIgnored let companionController: CompanionController
    /// The haptic vocabulary (Core Haptics): the companion plays what its schedule makes due, and
    /// Settings › Haptics' "Feel it" plays one directly. Its `lastShown` draws the debug label.
    @ObservationIgnored let haptics: HapticsPlayer
    /// The beta.5 choices (Mirror Lap, Then and Now, predictions), kept between launches.
    @ObservationIgnored let showpieces: ShowpieceSettings
    /// Mirror Lap: holds one of the multiview's onboards level with the other by track position.
    /// The multiview's view attaches it while it shows.
    @ObservationIgnored let mirrorLap: MirrorLapController
    /// The Strategy Lab: every car's stints, pace and "Pit now?", built while the multiview's
    /// `lab` region or the floating panel shows it.
    @ObservationIgnored let strategy: StrategyController
    /// Then and Now: a classic race at the session's circuit beside it, in a second player (or its
    /// card). The player showing the session attaches it while it shows. It holds F1DB's race
    /// history (CC BY 4.0), read once below from the app's own file.
    @ObservationIgnored let thenAndNow: ThenAndNowController
    /// Your calls, kept on this iPhone only (`predictions.` keys), never sent anywhere.
    @ObservationIgnored let predictionStore: PredictionStore
    /// The Prediction Pad: your calls for a race or sprint, locked at lights out and scored at
    /// picture time while the laptop's pad or the "Predictions" sheet shows.
    @ObservationIgnored let predictions: PredictionController
    /// Your driver (Settings › Multiview › My driver): their onboard is the second default feed.
    /// Mirrors the multiview store, which isn't observed.
    private(set) var favouriteDriver: String?
    /// The next live programme offered while a live one is watched (`NextLivePrompt`).
    private(set) var nextLive = NextLiveState()
    /// F1's live timing, one connection for the app (the timing listens while a live item plays).
    @ObservationIgnored let liveTiming: LiveConnection
    /// The 60 s "live now" check, only while a live programme is watched.
    @ObservationIgnored private var nextLiveTask: Task<Void, Never>?
    /// The beta.6 choices (reminders, the Kitchen Board, the recap, the Dynamic Island, Driver of
    /// the Day, the Atlas), kept between launches.
    @ObservationIgnored let between: BetweenRacesSettings
    /// The weekend under way, the next and the latest, refreshed when the app comes to the front
    /// and when the Calendar opens. Observed by the screens that show it.
    @ObservationIgnored let calendar: CalendarService
    /// Session reminders (local notifications only), re-planned after each calendar refresh. It is
    /// the notification centre's delegate from launch, so a tapped reminder reaches the app.
    @ObservationIgnored let reminders: ReminderService
    /// The Kitchen Board and the Countdown Lamp: the board over a player or by itself on live
    /// timing held back to match your TV, and the lamp counting to the next session. Its race
    /// history (the lamp's outline) arrives with the one load below.
    @ObservationIgnored let standing: StandingController
    /// The Archive Atlas: the race history by circuit, matched to F1 TV's videos once it shows.
    /// Its race history arrives with the one load below.
    @ObservationIgnored let atlas: AtlasController
    /// The Island Flag Ring: the Live Activity while a session plays, at picture time. Inert
    /// without the widget extension.
    @ObservationIgnored let island: IslandController
    /// The recap: six cards on the outer screen, once per session, when the phone is closed after
    /// the picture has passed the flag. The players show it and report the posture.
    @ObservationIgnored let recap: RecapController
    /// Driver of the Day: a note near the end of a live Grand Prix, and F1's vote page in a sheet.
    /// The players show it and tick it.
    @ObservationIgnored let vote: VoteController
    /// Up next: what to watch next at the top of Race Weekend, refreshed by the room only.
    /// Observed by the room.
    @ObservationIgnored let upNext: UpNextController
    /// Settings › Experiments: the beta.7 experiments' switches (`ExperimentSettings`, all off until
    /// turned on) and the gate each experiment in the build registers with below.
    @ObservationIgnored let experiments: ExperimentGate
    /// Settings › New in beta 8: the beta.8 features' switches (`FeatureSettings`, all on until
    /// turned off) and the gate each feature in the build registers with below.
    @ObservationIgnored let features: FeatureGate
    @ObservationIgnored private(set) var corner: CornerController? // E26 hook
    @ObservationIgnored private(set) var voice: VoiceController? // E27 hook
    @ObservationIgnored private(set) var tent: TentController? // E28 hook
    @ObservationIgnored private(set) var raceTable: RaceTableController? // E12 hook
    @ObservationIgnored private(set) var boardAuto: BoardAutoStartController? // EKB hook
    @ObservationIgnored private(set) var telemetry: TelemetryController? // B8-TEL hook
    @ObservationIgnored private(set) var weather: WeatherController? // B8-WX hook
    @ObservationIgnored private(set) var director: DirectorController? // B8-DIR hook
    @ObservationIgnored private(set) var watchFlags: WatchFlagsController? // B8-WCH hook
    @ObservationIgnored private(set) var moments: MomentsController? // B8-MOM hook
    @ObservationIgnored private(set) var shortcuts: ShortcutsController? // B8-AI hook
    @ObservationIgnored private(set) var spoilerFocus: SpoilerFocusController? // B8-FOC hook
    @ObservationIgnored private(set) var watchTogether: WatchTogetherController? // B8-SP hook
    /// The room the tab bar shows.
    var selectedTab: RoomTab = .raceWeekend
    /// A place for Race Weekend to push (a tapped reminder); the room takes it and sets it back to nil.
    var pendingRoute: Route?
    /// Counts tapped reminders, at the tap: the root closes Settings, which would cover the room
    /// (the Debug test reminder is scheduled from there).
    private(set) var reminderTaps = 0
    /// The tapped reminder's "live now" check.
    @ObservationIgnored private var reminderOpen: Task<Void, Never>?
    /// Pushes the Calendar once the check has taken `liveCheckWait`; true when it did.
    @ObservationIgnored private var reminderFallback: Task<Bool, Never>?
    /// How long a tapped reminder waits for "live now" before the Calendar shows anyway.
    static let liveCheckWait: Duration = .seconds(3)

    init() {
        let session = F1TVSession(http: URLSessionHTTPClient())
        let store = UserDefaultsStore()
        let catalogue = Catalogue(session: session)
        let player = PlayCoordinator(session: session)
        let recents = RecentsStore(store: store)
        let history = WatchHistory(store: store)
        self.session = session
        self.catalogue = catalogue
        self.player = player
        self.recents = recents
        self.history = history
        let between = BetweenRacesSettings(store: store)
        self.between = between
        let calendar = CalendarService(catalogue: catalogue)
        self.calendar = calendar
        let reminders = ReminderService(settings: between)
        self.reminders = reminders
        // Before any notification is handed over: the model is made at launch.
        UNUserNotificationCenter.current().delegate = reminders
        // Each refresh re-plans the reminders, so a moved session moves and a vanished one goes.
        calendar.onRefresh { [weak calendar, weak reminders] in
            guard let calendar, let reminders else { return }
            Task { await reminders.sync(calendar, now: Date()) }
        }
        // And saves the next sessions for the widget (nothing without the App Group).
        calendar.onRefresh { [weak calendar] in
            guard let snapshot = calendar?.snapshot else { return }
            WidgetShare.write(snapshot)
        }
        // Its own client: longer timeouts for the archive's large files, and the token never
        // follows a redirect to another host. The token is read from the session when needed.
        let timingHTTP = TimingHTTPClient()
        // Live timing: the same token, read when needed, only ever sent to F1's hub. The
        // recording goes to Caches/live; recordings older than 7 days go at launch.
        let liveTiming = LiveConnection(
            transport: URLSessionLiveTransport(), recorder: LiveRecorder(), token: { await session.bearerToken() })
        self.liveTiming = liveTiming
        Task.detached(priority: .background) {
            LiveRecorder.deleteOld(in: LiveRecorder.defaultDirectory, now: Date())
        }
        let timing = TimingController(
            archive: TimingArchive(http: timingHTTP, token: { await session.bearerToken() }),
            settings: TimingSettings(store: store),
            http: timingHTTP,
            live: liveTiming)
        self.timing = timing
        // Team radio: the timing's own client (the token never follows a redirect to another
        // host), sent only on a refused clip. Clips older than 7 days go at launch.
        let companion = CompanionSettings(store: store)
        self.companion = companion
        let radio = RadioController(settings: companion, timing: timing, http: timingHTTP,
                                    token: { await session.bearerToken() })
        self.radio = radio
        let companionController = CompanionController(settings: companion, timing: timing, radio: radio)
        let haptics = HapticsPlayer()
        companionController.playHaptic = { kind in haptics.play(kind) }
        self.companionController = companionController
        self.haptics = haptics
        if let radioCache = RadioFetch.defaultBase {
            Task.detached(priority: .background) {
                RadioFetch.deleteExpired(in: radioCache, now: Date())
            }
        }
        self.playback = PlayerController(
            coordinator: player, recents: recents, history: history, catalogue: catalogue, timing: timing,
            radio: radio, f1: session)
        let multiviewStore = MultiviewStore(store: store)
        self.multiviewStore = multiviewStore
        self.multiview = MultiviewController(
            coordinator: player, store: multiviewStore, recents: recents, history: history, timing: timing,
            radio: radio, f1: session)
        let showpieces = ShowpieceSettings(store: store)
        self.showpieces = showpieces
        self.mirrorLap = MirrorLapController(settings: showpieces, timing: timing)
        self.strategy = StrategyController(timing: timing)
        let predictionStore = PredictionStore(store: store)
        self.predictionStore = predictionStore
        self.predictions = PredictionController(store: predictionStore, timing: timing)
        // The race history arrives once read (below). Then and Now and the Atlas share the
        // seasons' F1 TV videos they look up.
        let seasonLists = SeasonLists()
        self.thenAndNow = ThenAndNowController(
            history: nil, catalogue: catalogue, coordinator: player, settings: showpieces, timing: timing,
            seasons: seasonLists)
        let standing = StandingController(
            settings: between, timing: timing, catalogue: catalogue, calendar: calendar, history: nil)
        self.standing = standing
        let atlas = AtlasController(history: nil, catalogue: catalogue, settings: between, showpieces: showpieces,
                                    seasons: seasonLists)
        self.atlas = atlas
        let island = IslandController(settings: between, timing: timing)
        self.island = island
        // Activities an earlier run left go first; none is asked for before.
        island.endLeftovers()
        let recap = RecapController(settings: between, timing: timing)
        // The radio card: the transcripts the radio holds at picture time, read on the main actor
        // when a recap is built (the script is built off it from this plain copy).
        recap.transcripts = { [weak radio, weak timing] t in
            guard let radio, let session = timing?.loadedSession else { return [:] }
            return RecapController.transcripts(in: radio.allRows, session: session, at: t)
        }
        self.recap = recap
        vote = VoteController(settings: between, timing: timing)
        let upNext = UpNextController(catalogue: catalogue, history: history, recents: recents, calendar: calendar)
        self.upNext = upNext
        let experiments = ExperimentGate(settings: ExperimentSettings(store: store))
        self.experiments = experiments
        self.features = FeatureGate(settings: FeatureSettings(store: store))
        experiments.register(.hingeDial, note: { HingeDialRules.note(mixerOn: companion.hingeMixer) }) // E24 hook
        favouriteDriver = multiviewStore.favouriteDriver
        // Your driver's battles glow in the tower.
        timing.setFavouriteDriver(favouriteDriver)
        // Both players tell Then and Now first when they close, so its classic stops before the
        // audio session is let go.
        multiview.thenAndNow = self.thenAndNow
        multiview.moreFeeds = MoreFeedsController.registered(gate: experiments) // E25 hook
        corner = CornerController.registered(gate: experiments, timing: timing, multiview: multiview) // E26 hook
        voice = VoiceController.registered(gate: experiments, timing: timing, calendar: calendar, radio: radio) // E27 hook
        tent = TentController.registered(gate: experiments, multiview: multiview, timing: timing, radio: radio, companion: companionController, companionSettings: companion) // E28 hook: before any scene connects
        raceTable = RaceTableController.registered(gate: experiments, timing: timing, multiview: multiview) // E12 hook
        boardAuto = BoardAutoStartController.registered(gate: experiments, standing: standing, timing: timing, playback: playback, multiview: multiview) // EKB hook
        telemetry = TelemetryController.registered(gate: features, timing: timing, multiview: multiview) // B8-TEL hook
        weather = WeatherController.registered(gate: features, timing: timing, companion: companion, haptics: haptics) // B8-WX hook
        director = DirectorController.registered(gate: features, timing: timing, multiview: multiview) // B8-DIR hook
        director?.otherDirectorRuns = { [weak corner] in corner?.gate.isOn(.watchThisCorner) == true && corner?.corner != nil } // B8-DIR hook: quiet while Watch This Corner (E26) runs
        watchFlags = WatchFlagsController.registered(gate: features, timing: timing, companion: companionController) // B8-WCH hook
        moments = MomentsController.registered(gate: features, store: store, timing: timing, multiview: multiview, playback: playback) // B8-MOM hook
        shortcuts = ShortcutsController.registered(gate: features, model: self) // B8-AI hook
        spoilerFocus = SpoilerFocusController.registered(gate: features) // B8-FOC hook
        multiview.subtitles = MultiviewSubtitlesController.registered(gate: features, multiview: multiview) // B8-SUB hook
        multiview.tv = TVAndDuoController.registered(gate: features, multiview: multiview) // B8-TV hook
        watchTogether = WatchTogetherController.registered(gate: features, model: self) // B8-SP hook
        playback.thenAndNow = self.thenAndNow
        // The race history is a file in the app (never fetched): read once, off the main actor,
        // and handed to Then and Now, to the lamp (its outline) and to the Atlas; nil leaves Then
        // and Now's button hidden, the lamp without an outline and the Atlas "Races by Grand Prix".
        let historyReader = self.thenAndNow
        Task {
            let history = await Task.detached(priority: .utility) { RaceHistoryLoad.bundled() }.value
            historyReader.historyLoaded(history)
            standing.history = history
            atlas.history = history
        }
        reminders.onOpen = { [weak self] weekendKey, contentId in
            self?.openFromReminder(weekendKey: weekendKey, contentId: contentId)
        }
    }

    /// A session is watched: a player's cover shows, or its picture in picture (the cover may be
    /// gone while the timing stays attached). The Island follows it.
    var watchingSession: Bool {
        playback.isPresented || playback.isInPictureInPicture || multiview.isPresented
            || multiview.isInPictureInPicture
    }

    // MARK: Reminders

    /// A tapped reminder: Race Weekend shows, then the session's page if it is live now, else the
    /// Calendar on its weekend ("" opens the Calendar on the weekend under way or next).
    func openFromReminder(weekendKey: String, contentId: Int) {
        reminderTaps += 1
        openSession(weekendKey: weekendKey, contentId: contentId)
    }

    /// A session to open (a tapped reminder, the Countdown Lamp's "Watch"): Race Weekend shows,
    /// then the session's page from F1 TV's "live now" list if it is live (so it plays live, not
    /// as a replay), else the Calendar on its weekend ("" opens the weekend under way or next).
    /// A check slower than `liveCheckWait` pushes the Calendar meanwhile; a late answer that the
    /// session is live still opens its page.
    func openSession(weekendKey: String, contentId: Int) {
        selectedTab = .raceWeekend
        reminderOpen?.cancel()
        reminderFallback?.cancel()
        // The test reminder (0) is never live: no check, so nothing to wait for.
        let fallback: Task<Bool, Never>? = contentId > 0 ? Task { [weak self] in
            do {
                try await Task.sleep(for: AppModel.liveCheckWait)
            } catch {
                return false
            }
            guard let self else { return false }
            self.pendingRoute = .calendar(focus: weekendKey.isEmpty ? nil : weekendKey)
            return true
        } : nil
        reminderFallback = fallback
        reminderOpen = Task { [weak self] in
            guard let self else { return }
            // A failed check opens the Calendar.
            var live: [CatalogItem] = []
            if contentId > 0, let read = try? await catalogue.liveNow() { live = read }
            fallback?.cancel()
            let calendarShown = await fallback?.value ?? false
            guard !Task.isCancelled else { return }
            if let item = live.first(where: { $0.contentId == contentId }) {
                pendingRoute = .detail(item)
            } else if !calendarShown {
                pendingRoute = .calendar(focus: weekendKey.isEmpty ? nil : weekendKey)
            }
        }
    }

    // MARK: The next live programme

    /// What live programme plays (the timing's live item), and whether in multiview; nil when no
    /// live programme plays. The root reports it: the 60 s check runs only while one does.
    func liveWatchChanged(contentId: Int?, multiview: Bool) {
        guard let contentId else {
            nextLiveTask?.cancel()
            nextLiveTask = nil
            nextLive.stop()
            return
        }
        let same = nextLive.watching == contentId
        nextLive.watch(contentId: contentId, multiview: multiview)
        guard !same || nextLiveTask == nil else { return }
        nextLiveTask?.cancel()
        nextLiveTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.checkLiveNow()
                do {
                    try await Task.sleep(for: NextLiveState.checkInterval)
                } catch {
                    return
                }
            }
        }
    }

    /// One check of F1 TV's "live now" list. A failure learns nothing and offers nothing (and
    /// never signs anyone out). It also notes how far the live picture runs behind live timing,
    /// the Kitchen Board's starting "Match my TV" delay, first, whatever the list says.
    private func checkLiveNow() async {
        measureTVDelay()
        guard let live = try? await catalogue.liveNow(), !Task.isCancelled, nextLive.watching != nil else { return }
        nextLive.checked(live: live)
    }

    /// Keeps the live picture's delay behind timing (`TimingController.liveDelaySeconds`: a player's
    /// picture from a real program date) as `tvDelayMeasured`, only while that player is at the
    /// live edge: a picture paused or rewound behind live would measure the rewind, not the stream.
    private func measureTVDelay() {
        let atLiveEdge = multiview.isPresented ? multiview.isAtLiveEdge : playback.transport.isAtLiveEdge
        guard atLiveEdge, let measured = timing.liveDelaySeconds else { return }
        if between.tvDelayMeasured != measured { between.tvDelayMeasured = measured }
    }

    /// "Not now": that programme isn't offered again.
    func declineNextLive() {
        nextLive.decline()
    }

    /// "Switch": opens the offered programme at the live edge, in multiview when that is how the
    /// last one was watched (the multiview shows one feed as well as four), else the single-feed
    /// player on its default feed.
    func switchToNextLive() async {
        let watched = nextLive.watching
        guard let (offer, inMultiview) = nextLive.accept() else { return }
        // A failed fetch puts the prompt back rather than dropping it without a word.
        guard let detail = try? await catalogue.video(contentId: offer.contentId),
              let channel = detail.channels.first(where: \.isDefault) ?? detail.channels.first
        else {
            nextLive.restore(offer, watched: watched)
            return
        }
        var item = offer
        if item.title.isEmpty { item.title = detail.title }
        // The live list's tile may carry no metadata: the video's details say where its timing is.
        if item.timingRef == nil { item.timingRef = detail.timingRef }
        var multiviewAllowed = false
        if case .signedIn(let account) = auth { multiviewAllowed = account.hasMultiview }
        if (inMultiview || multiview.isPresented), multiviewAllowed {
            // The single-feed player's stop() must land before the multiview's PLAY.
            if playback.isPresented || playback.isInPictureInPicture { playback.close() }
            await playback.waitForStop()
            await multiview.open(item: item, detail: detail, startAt: .liveEdge)
        } else {
            await playback.play(item: item, channel: channel)
        }
    }

    // MARK: Your driver

    /// The first-run "Pick your driver" sheet was answered (a driver, or Skip).
    var driverPromptShown: Bool { multiviewStore.driverPromptShown }

    /// The drivers to choose from, by racing number: the onboard feeds of the newest race replay
    /// of this season that has them. If this season has none (or can't load), the newest of the
    /// archive's races (F1 TV's 100 most watched). Empty when those races list no onboards.
    func driverChoices() async throws -> [Channel] {
        let season = CalendarService.gregorian.component(.year, from: Date())
        if let thisSeason = try? await catalogue.raceReplays(season: season),
           let drivers = try? await newestDrivers(in: thisSeason), !drivers.isEmpty {
            return drivers
        }
        return try await newestDrivers(in: try await catalogue.archiveRaces())
    }

    /// The onboards of the newest of these races that lists some, trying the newest three. Throws
    /// the last failure when none of them could be read.
    private func newestDrivers(in races: [CatalogItem]) async throws -> [Channel] {
        var lastError: Error?
        var readAny = false
        for race in DriverChoice.newestFirst(races).prefix(3) {
            do {
                let detail = try await catalogue.video(contentId: race.contentId)
                readAny = true
                let drivers = DriverChoice.drivers(in: detail.channels)
                if !drivers.isEmpty { return drivers }
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                lastError = error
            }
        }
        if !readAny, let lastError { throw lastError }
        return []
    }

    /// Settings › Multiview › My driver. Only the driver changes; the last-used feeds stay.
    func setFavouriteDriver(_ lastName: String?) {
        multiviewStore.favouriteDriver = lastName
        favouriteDriver = multiviewStore.favouriteDriver
        timing.setFavouriteDriver(favouriteDriver)
    }

    /// The first-run sheet's answer: a driver (also resets the last-used feeds to the new
    /// default), or nil for "Skip". Either way it isn't asked again.
    func answerDriverPrompt(_ lastName: String?) {
        if let lastName {
            multiviewStore.favouriteDriver = lastName
            multiviewStore.resetToDefault()
            favouriteDriver = multiviewStore.favouriteDriver
            timing.setFavouriteDriver(favouriteDriver)
        }
        multiviewStore.driverPromptShown = true
    }

    /// Opens a session's multiview where its bookmark left off (a live one at the live edge, or at
    /// its start when the viewer chose "From the start").
    /// The two players share one play session, so the single-feed one closes first, also when only
    /// its picture in picture is showing (never two windows at once), and its stop() lands before
    /// the multiview's PLAY, which it would otherwise end.
    func openMultiview(item: CatalogItem, detail: VideoDetail, fromStart: Bool = false) async {
        if playback.isPresented || playback.isInPictureInPicture { playback.close() }
        await playback.waitForStop()
        let start: Start = fromStart ? .beginning : multiview.resumeStart(for: item)
        await multiview.open(item: item, detail: detail, startAt: start)
    }

    /// "Watch the main feed" on the multiview's "Not available for this race": closes the
    /// multiview and plays the session's main feed in the single-feed player, from where the
    /// multiview was asked to start. The multiview's stop() lands first, or it would end the PLAY.
    func watchMainFeed() async {
        guard let fallback = multiview.mainFeedFallback else { return }
        multiview.close()
        await multiview.waitForStop()
        await playback.start(item: fallback.item, channel: fallback.channel, startAt: fallback.start)
    }

    /// The resume banner. A bookmark saved in multiview opens multiview again (one fresh PLAY,
    /// the last-used feeds, at the saved place; live at the live edge) when the account has it;
    /// anything else resumes the single-feed player, as in beta.1.
    func resume(_ bookmark: WatchBookmark) async {
        if bookmark.multiview, case .signedIn(let account) = auth, account.hasMultiview {
            if playback.isPresented || playback.isInPictureInPicture { playback.close() }
            // The single-feed player's stop() must land before the multiview's PLAY.
            await playback.waitForStop()
            await multiview.resume(bookmark, catalogue: catalogue)
        } else {
            await playback.resume(bookmark)
        }
    }

    /// Launch: load the anonymous catalogue config, then sign in with the saved token.
    func restore() async {
        let saved = Keychain.loadToken()
        // With a saved token the sign-in screen must not show (or accept taps) while we prepare.
        if saved != nil { auth = .signingIn }
        // Browsing before sign-in needs the anonymous location; a failure here is retried by callers.
        try? await session.prepare()
        guard let token = saved else {
            restorePending = false
            auth = .signedOut
            message = Self.signInPrompt
            return
        }
        do {
            let account = try await session.signIn(token: token)
            restorePending = false
            auth = .signedIn(account)
            message = nil
        } catch is CancellationError {
            if Task.isCancelled { auth = .signedOut }
            return
        } catch F1TVError.refused {
            await expire(message: Self.expiredMessage)
        } catch {
            // The saved token stays: this may be only a bad connection. Foreground and
            // "Try again" retry it.
            restorePending = true
            auth = .signedOut
            message = Self.failureMessage(error)
        }
    }

    /// Retries a launch that failed for network or server reasons. Does nothing otherwise, and
    /// never retries a refused token (that token is already deleted).
    func retryRestore() async {
        guard restorePending, auth == .signedOut else { return }
        await restore()
    }

    func dismissMessage() { message = nil }

    func signIn(token: String) async {
        auth = .signingIn
        message = nil
        do {
            let account = try await session.signIn(token: token)
            Keychain.saveToken(token)
            auth = .signedIn(account)
        } catch is CancellationError {
            if Task.isCancelled { auth = .signedOut }
            return
        } catch F1TVError.refused {
            // A refused fresh paste leaves any saved token and the pending restore alone.
            await session.signOut()
            auth = .signedOut
            message = "F1 TV didn't accept that sign-in. Try again."
        } catch {
            auth = .signedOut
            message = Self.failureMessage(error)
        }
    }

    func signOut() {
        Keychain.deleteToken()
        restorePending = false
        auth = .signedOut
        message = Self.signInPrompt
        // Closing also stops the play session and keeps the bookmark. The board by itself or the
        // lamp goes too: nothing covers the signed-out rooms.
        playback.close()
        multiview.close()
        if standing.coversRoot { standing.close() }
        let session = session
        let player = player
        Task {
            await player.stop()
            await session.signOut()
        }
    }

    /// Foreground re-check of the saved sign-in.
    func revalidate() async {
        if case .signedOut = auth, restorePending {
            await retryRestore()
            return
        }
        guard case .signedIn = auth, let token = Keychain.loadToken() else { return }
        do {
            let account = try await session.signIn(token: token)
            // A sign-out the user made while we waited stands.
            guard case .signedIn = auth else { return }
            auth = .signedIn(account)
        } catch is CancellationError {
            return
        } catch F1TVError.refused {
            guard case .signedIn = auth else { return }
            await expire(message: Self.expiredMessage)
        } catch {
            // A bad connection doesn't end a sign-in that may still be good.
        }
    }

    /// The one path for a refused sign-in (restore, sign-in, foreground check): the same as
    /// signing out, plus the reason. The bookmark and recents stay; the token, playback and the
    /// play session go.
    private func expire(message newMessage: String) async {
        Keychain.deleteToken()
        restorePending = false
        // Saves the bookmark first, then closes the players (and the board by itself or the lamp)
        // and stops the play session.
        playback.close()
        multiview.close()
        if standing.coversRoot { standing.close() }
        await player.stop()
        await session.signOut()
        auth = .signedOut
        message = newMessage
    }

    private static func failureMessage(_ error: Error) -> String {
        if case F1TVError.network(let reason) = error {
            return "Couldn't load F1 TV: \(reason)"
        }
        return "Couldn't load F1 TV."
    }
}
