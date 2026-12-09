import F1TV
import Foundation
import LiveTiming
import Multiview
import Observation

/// The race history bundled with the app (`RaceHistory.json`, F1DB's subset, CC BY 4.0). It is a
/// file in the app, never fetched.
enum RaceHistoryLoad {
    /// The bundled index; nil when the resource is missing or can't be read (Then and Now's button
    /// then stays hidden). Never a crash or an alert. Reads and decodes the whole file: call it off
    /// the main actor.
    static func bundled() -> RaceHistory? {
        RaceHistory.load(
            contentsOf: Bundle.main.url(
                forResource: RaceHistory.resourceName,
                withExtension: RaceHistory.resourceExtension))
    }
}

/// The player showing the session beside the classic (the multiview or the single-feed player).
@MainActor
protocol ThenAndNowHost: AnyObject {
    /// The session it shows; nil while it shows none.
    var sessionItem: CatalogItem? { get }
    /// The session's own video stopped while it played (the multiview's main feed, or the single
    /// feed). A PLAY that failed for a feed just asked for (tap-a-car) is not a stop.
    var sessionStopped: Bool { get }
    /// The session's player shows an error, whatever caused it (a stop, or a PLAY that failed).
    var sessionShowsError: Bool { get }
    /// Every feed to picture time `t` (lights out). False when nothing moved.
    func jump(toPictureTime t: UTCms) -> Bool
    /// Then and Now shows the main feed only: the other feeds pause (`on`), or come back.
    func holdOthers(_ on: Bool)
    /// The classic has the sound (`silenced`): the session's feed is quiet. Applied on top of the
    /// radio's level, never in its place.
    func setSilencedForClassic(_ silenced: Bool)
    /// After a refusal, when the session's video stopped: asked for again once, at the place it
    /// had reached. False when it couldn't be asked.
    func askAgainAfterStop() -> Bool
    /// Plays at normal speed (1×), without changing the speed remembered for next time.
    func playAtNormalSpeed()
}

/// Then and Now (build 25): today's session beside a classic race at the same circuit.
///
/// - The button shows only where the session has a circuit (`circuit(for:)`): the bundled race
///   history knows a race within 3 days of the session, or its circuit by name.
/// - `open()`: the list, "Races at {circuit}", newest first, without the session's own race. Each
///   season's F1 TV videos are looked up (`raceReplays` from 2018, `seasonVideos` before), at most
///   4 seasons at a time, and kept for the app's run (`SeasonLists`, shared with the Atlas);
///   `ClassicMatch.video` finds each race's.
/// - `pick(_:)`: remembered for the circuit. Without a video, or once F1 TV refused two videos at
///   once this run (`besideRefused`), the card. Otherwise the session's other feeds pause, one
///   fresh `playBeside` (never a kept answer: its signed link may have expired) and a
///   `ClassicPlayer`, watched by `BesideCheck` for 30 s:
///   - F1 TV answers its PLAY no (`BesideCheck.secondFailed(error:)`: `.refused`, or another
///     client error below 500), it fails or ends, a stall of over 8 s begins after it played, or
///     the session's video stops: F1 TV refused. The classic stops, the card says so
///     (`ClassicText.refused`), and if the session's video stopped it is asked for again, once.
///     Remembered for the app's run.
///   - A DRM answer (`.protectedContent`, F16), or a PLAY that failed otherwise (the network, a
///     server error, signed out): the card, without the refusal line; nothing is remembered.
///   - A failure or end after the 30 s, or an end after the viewer moved the classic: the card,
///     without the refusal line.
/// - The system pausing the classic (background, an interruption, a route change), or the
///   session showing an error that isn't a refusal (a stop after the 30 s, a failed PLAY): the
///   classic pauses, and the sound goes back to the session. Only a stop of the session's playing
///   video counts towards a refusal (`ThenAndNowHost.sessionStopped`).
/// - One sound at a time: the session's (at first) or the classic's (`moveSound()`).
/// - "Line up the starts": Now jumps to lights out (`SessionStatusTimeline.started`), Then to its
///   mark, both at normal speed. Without a mark, "Mark lights out" stores the classic's place.
/// - A tick every second while the pane shows: the Now line, the classic's place and "About lap",
///   and the refusal checks. The pane goes when the host goes, or opens another session.
///
/// Every word comes from `ClassicText`. The classic's PLAY answer is never written down.
@MainActor
@Observable
final class ThenAndNowController {
    struct ClassicRow: Identifiable, Equatable {
        var race: HistoryRace
        /// Its F1 TV video; nil when F1 TV has none (or before its season is checked).
        var video: CatalogItem?
        /// Its season was looked up.
        var checked: Bool
        /// Its season's look-up failed (offline, an error): not known to have no video. The row
        /// offers to look it up again (`retrySeason(_:)`).
        var failed = false

        var id: String { race.id }
    }

    enum Phase: Equatable {
        case off
        case list
        case playing
        /// The classic as a card: its strip, result and drawing. `refused`: F1 TV won't play two
        /// races at once on this account (the line shows).
        case card(refused: Bool)
    }

    static let tickInterval: Duration = .seconds(1)
    /// Seasons looked up at once.
    static let seasonsAtOnce = 4
    /// From this season F1 TV lists race replays (`raceReplays`); before it, a season's videos.
    nonisolated static let replaysFrom = 2018

    /// The race history; nil until read, and for good when the app's file is missing or unreadable.
    private(set) var history: RaceHistory?
    /// The list: newest first, without the session's own race.
    private(set) var rows: [ClassicRow] = []
    /// The circuit the list and the pane are for.
    private(set) var circuit: HistoryCircuit?
    /// The classic picked.
    private(set) var picked: HistoryRace?
    private(set) var phase: Phase = .off
    /// The race the list opens on (`ClassicMatch.defaultPick`), once every season is checked.
    private(set) var defaultRaceId: String?
    /// F1 TV refused two videos at once on this account: kept for the app's run.
    var besideRefused = false
    /// "Show result" was tapped: the classic's result shows. Reset by each pick.
    var resultShown = false
    /// The classic's player, while it plays.
    private(set) var player: ClassicPlayer?
    /// Where the classic is and how long it is, in its own seconds (on the tick).
    private(set) var classicSeconds: Double = 0
    private(set) var classicDuration: Double?
    /// The classic is paused by its own button (finding its lights out).
    private(set) var classicPaused = false
    /// "About lap {n} (estimate)": nil without a mark, before it, or without the winner's time.
    private(set) var aboutLap: Int?
    /// The classic's video has a lights-out mark: "Line up the starts" shows instead of "Mark
    /// lights out".
    private(set) var hasMark = false
    /// The session has a lights-out time: "Line up the starts" can work.
    private(set) var sessionStarted = false
    /// "2026 · Lap 23/71" (picture time).
    private(set) var nowLine = ""

    /// The classic has the sound; the session's feed is quiet meanwhile. Setting it moves it.
    var soundOnClassic: Bool {
        get { classicHasSound }
        set {
            guard newValue != classicHasSound else { return }
            classicHasSound = newValue
            applySound()
        }
    }

    private var classicHasSound = false

    @ObservationIgnored private let catalogue: Catalogue
    @ObservationIgnored private let coordinator: PlayCoordinator
    @ObservationIgnored private let settings: ShowpieceSettings
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private weak var host: (any ThenAndNowHost)?
    /// Each season's F1 TV videos, kept for the app's run and shared with the Atlas (a failed
    /// look-up is not kept).
    @ObservationIgnored private let seasons: SeasonLists
    /// F1 TV's most watched races (`archiveRaces()`), for the default pick; kept for the app's run.
    @ObservationIgnored private var mostWatched: [CatalogItem]?
    @ObservationIgnored private var listTask: Task<Void, Never>?
    @ObservationIgnored private var playTask: Task<Void, Never>?
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    /// The last `stopBeside()` sent, so the next PLAY goes after it.
    @ObservationIgnored private var stopBesideTask: Task<Void, Never>?
    /// Bumped by every pick and stop: an answer for anything earlier is dropped.
    @ObservationIgnored private var playToken = 0
    /// The picked race's video.
    @ObservationIgnored private var pickedVideo: CatalogItem?
    /// Watching the first 30 s of the classic for a refusal.
    @ObservationIgnored private var check: BesideCheck?
    /// The session's video had stopped at the last tick (only a change to stopped counts).
    @ObservationIgnored private var sessionWasStopped = false
    /// The session showed an error at the last tick (only a change counts).
    @ObservationIgnored private var sessionHadError = false
    /// The session's video was asked for again after this refusal (once).
    @ObservationIgnored private var askedAgain = false
    /// The session the pane opened for; another one closes it.
    @ObservationIgnored private var openedFor: Int?
    /// F1 TV's circuit key for the session, for the catalogue match.
    @ObservationIgnored private var circuitKey: Int?

    init(
        history: RaceHistory?, catalogue: Catalogue, coordinator: PlayCoordinator, settings: ShowpieceSettings,
        timing: TimingController, seasons: SeasonLists
    ) {
        self.history = history
        self.seasons = seasons
        self.catalogue = catalogue
        self.coordinator = coordinator
        self.settings = settings
        self.timing = timing
    }

    isolated deinit {
        listTask?.cancel()
        playTask?.cancel()
        tickTask?.cancel()
    }

    /// The app's file was read (off the main actor); nil leaves the button hidden.
    func historyLoaded(_ loaded: RaceHistory?) {
        history = loaded
    }

    // MARK: The host

    /// The player showing the session (as it attaches the companion).
    func attach(host newHost: any ThenAndNowHost) {
        if let host, host !== newHost { close() }
        host = newHost
    }

    /// Detaches only when `candidate` is the attached host; Then and Now closes with it.
    func detach(host candidate: any ThenAndNowHost) {
        guard let host, host === candidate else { return }
        close()
        self.host = nil
    }

    /// Then and Now shows for this host (the list, the classic or its card).
    func isOn(for candidate: any ThenAndNowHost) -> Bool {
        phase != .off && host === candidate
    }

    /// Its sheet is up over this host: the list, or the pane where the layout has no room for it
    /// (`paneAsSheet`). Driver of the Day offers no note under it.
    func sheetShown(for candidate: any ThenAndNowHost, paneAsSheet: Bool) -> Bool {
        isOn(for: candidate) && (phase == .list || paneAsSheet)
    }

    /// The pane shows for this host (the classic or its card): its layout replaces the chosen one.
    func showsPane(for candidate: any ThenAndNowHost) -> Bool {
        guard host === candidate else { return false }
        switch phase {
        case .playing, .card: return true
        case .off, .list: return false
        }
    }

    /// The picked race's circuit as it was drawn (its layout); nil without one.
    var pickedLayout: HistoryLayout? {
        guard let picked else { return nil }
        return history?.layout(picked.layoutId)
    }

    /// The picked race has a video on F1 TV.
    var pickedHasVideo: Bool { pickedVideo != nil }

    // MARK: The circuit

    /// The session's circuit in the race history: the race within 3 days of the item's start (or
    /// the timing session's), else its circuit by name (the timing's short name, else the
    /// meeting's). nil without the history or a match: the button stays hidden.
    func circuit(for item: CatalogItem) -> HistoryCircuit? {
        guard let history else { return nil }
        let info = timing.loadedSession?.info
        let name =
            info.map { $0.circuitShortName.isEmpty ? $0.meetingName : $0.circuitShortName }
            ?? item.timingRef?.meetingName ?? item.meeting
        guard let id = history.circuitId(sessionDate: sessionDate(item), circuitName: name) else { return nil }
        return history.circuit(id)
    }

    private func sessionDate(_ item: CatalogItem) -> Date? {
        item.start ?? item.timingRef?.start
            ?? timing.loadedSession?.info.start.map { Date(timeIntervalSince1970: Double($0) / 1000) }
    }

    // MARK: The list

    /// The list of races at the session's circuit; a classic playing stops, and the session's
    /// other feeds come back until the next pick.
    func open() {
        guard let host, let item = host.sessionItem, let history, let circuit = circuit(for: item) else { return }
        stopClassic()
        // The session's usual layout shows behind the list: its feeds play again until a pick.
        host.holdOthers(false)
        if openedFor != item.contentId { picked = nil }
        openedFor = item.contentId
        self.circuit = circuit
        circuitKey = item.timingRef?.circuitKey ?? timing.loadedSession?.info.circuitKey
        let date = sessionDate(item)
        let year = timing.loadedSession?.info.year ?? item.year ?? item.timingRef?.year
        // The session's own race: the one near its date, else (no date) this season's here.
        let own = date.flatMap { history.race(near: $0) }?.id
        let races = history.races(at: circuit.id).filter { race in
            if let own { return race.id != own }
            if date == nil, let year { return race.season != year }
            return true
        }
        rows = races.map { race in
            let items = seasons.items(race.season)
            return ClassicRow(race: race, video: items.flatMap { video(for: race, in: $0) }, checked: items != nil)
        }
        defaultRaceId = nil
        phase = .list
        updateNowLine()
        startTicking()
        checkSeasons()
    }

    private func video(for race: HistoryRace, in items: [CatalogItem]) -> CatalogItem? {
        ClassicMatch.video(for: race, in: items, circuitKey: circuitKey)
    }

    /// Looks up every season the list needs that isn't kept, newest first, at most 4 at a time,
    /// then F1 TV's most watched races (once), then the default pick.
    private func checkSeasons() {
        listTask?.cancel()
        let wanted = Array(Set(rows.filter { !$0.checked }.map(\.race.season))).sorted(by: >)
        let catalogue = catalogue
        let needsMostWatched = mostWatched == nil
        listTask = Task { [weak self] in
            await withTaskGroup(of: (Int, [CatalogItem]?).self) { group in
                var queue = wanted[...]
                for _ in 0..<Self.seasonsAtOnce {
                    guard let season = queue.popFirst() else { break }
                    group.addTask { (season, await ThenAndNowController.fetch(season: season, catalogue)) }
                }
                while let result = await group.next() {
                    if Task.isCancelled { continue }
                    self?.seasonChecked(result.0, items: result.1)
                    if let next = queue.popFirst() {
                        group.addTask { (next, await ThenAndNowController.fetch(season: next, catalogue)) }
                    }
                }
            }
            guard !Task.isCancelled else { return }
            if needsMostWatched {
                let watched = try? await catalogue.archiveRaces()
                guard !Task.isCancelled else { return }
                self?.mostWatchedLoaded(watched)
            }
            self?.updateDefault()
        }
    }

    nonisolated static func fetch(season: Int, _ catalogue: Catalogue) async -> [CatalogItem]? {
        if season >= replaysFrom {
            return try? await catalogue.raceReplays(season: season)
        }
        return try? await catalogue.seasonVideos(season: season)
    }

    /// One season answered: its rows learn their videos. A failed look-up marks them `failed`
    /// (never "No video on F1 TV"): a tap on one, or the next `open()`, looks it up again.
    private func seasonChecked(_ season: Int, items: [CatalogItem]?) {
        if let items { seasons.keep(items, season: season) }
        for index in rows.indices where rows[index].race.season == season {
            rows[index].video = items.flatMap { video(for: rows[index].race, in: $0) }
            rows[index].checked = true
            rows[index].failed = items == nil
        }
    }

    /// A row whose season's look-up failed was tapped: that season is looked up again (with any
    /// still waiting), then the default pick.
    func retrySeason(_ season: Int) {
        guard phase == .list else { return }
        var any = false
        for index in rows.indices where rows[index].race.season == season && rows[index].failed {
            rows[index].checked = false
            rows[index].failed = false
            any = true
        }
        if any { checkSeasons() }
    }

    private func mostWatchedLoaded(_ items: [CatalogItem]?) {
        if let items { mostWatched = items }
    }

    private func updateDefault() {
        guard let circuit else { return }
        var videos: [String: CatalogItem] = [:]
        for row in rows { if let video = row.video { videos[row.race.id] = video } }
        defaultRaceId =
            ClassicMatch.defaultPick(
                races: rows.map(\.race), videos: videos, lastPicked: settings.classicPick(circuitId: circuit.id),
                mostWatched: mostWatched ?? [])?.id
    }

    // MARK: Picking

    /// A race from the list: remembered for the circuit, then the classic (or its card).
    func pick(_ race: HistoryRace) {
        guard let circuit, let row = rows.first(where: { $0.race.id == race.id }) else { return }
        settings.setClassicPick(race.id, circuitId: circuit.id)
        stopClassic()
        picked = race
        resultShown = false
        pickedVideo = row.video
        hasMark = row.video.flatMap { settings.lightsOutMark(contentId: $0.contentId) } != nil
        host?.holdOthers(true)
        startTicking()
        guard let video = row.video, !besideRefused else {
            phase = .card(refused: row.video != nil)
            return
        }
        phase = .playing
        requestClassic(video)
    }

    /// One fresh PLAY for the classic: any kept answer is dropped first (its signed link may have
    /// expired), after the last stop.
    private func requestClassic(_ video: CatalogItem) {
        playToken += 1
        let token = playToken
        let coordinator = coordinator
        let contentId = video.contentId
        let before = stopBesideTask
        playTask = Task { [weak self] in
            await before?.value
            await coordinator.stopBeside()
            let result: Result<URL, any Error>
            do {
                result = .success(try await coordinator.playBeside(contentId: contentId).url)
            } catch {
                result = .failure(error)
            }
            self?.classicAnswered(result, token: token)
        }
    }

    private func classicAnswered(_ result: Result<URL, any Error>, token: Int) {
        guard token == playToken, phase == .playing else { return }
        playTask = nil
        switch result {
        case .success(let url):
            let classic = ClassicPlayer(url: url)
            classic.onStop = { [weak self, weak classic] endedAfterSeek in
                guard let self, let classic, self.player === classic else { return }
                self.classicStopped(endedAfterSeek: endedAfterSeek)
            }
            classic.onSystemPause = { [weak self, weak classic] in
                guard let self, let classic, self.player === classic else { return }
                self.classicSystemPaused()
            }
            player = classic
            check = BesideCheck(startedAt: Self.now())
            sessionWasStopped = host?.sessionStopped ?? false
            sessionHadError = host?.sessionShowsError ?? false
            askedAgain = false
            classicSeconds = 0
            classicDuration = nil
            applySound()
        case .failure(let error):
            // Superseded: nothing to show.
            if error is CancellationError { return }
            // A protected classic (DRM, F16) is not a refusal: the card, nothing remembered.
            if let error = error as? F1TVError, error == .protectedContent {
                showCard(refused: false)
                return
            }
            // Only F1 TV's own answer is a refusal (`BesideCheck.secondFailed(error:)`); the
            // network, a server error or being signed out gives the card and remembers nothing.
            var failed = BesideCheck(startedAt: Self.now())
            if failed.secondFailed(error: error) { refused() } else { showCard(refused: false) }
        }
    }

    /// The classic failed or ended: a refusal within 30 s of its start, else only the card. An end
    /// after the viewer moved it (its scrubber, "Line up the starts") is the viewer's: the card,
    /// nothing remembered.
    private func classicStopped(endedAfterSeek: Bool) {
        guard !endedAfterSeek, var check else {
            showCard(refused: false)
            return
        }
        let isRefusal = check.stopped(at: Self.now())
        self.check = check
        if isRefusal { refused() } else { showCard(refused: false) }
    }

    /// The system paused the classic (the app left for the background, an interruption, a route
    /// change): it shows as paused (its first tap plays it), and the sound is the session's again,
    /// so nothing plays at volume 0 in picture in picture.
    private func classicSystemPaused() {
        if !classicPaused { classicPaused = true }
        soundOnClassic = false
    }

    /// F1 TV won't play two races at once on this account: the classic stops, the card says so,
    /// and the session's video, if it stopped, is asked for again once.
    private func refused() {
        besideRefused = true
        showCard(refused: true)
        guard let host, host.sessionStopped, !askedAgain else { return }
        askedAgain = true
        _ = host.askAgainAfterStop()
    }

    /// The classic stops; its card shows, and the sound is the session's again.
    private func showCard(refused: Bool) {
        stopClassic()
        phase = .card(refused: refused)
    }

    /// Stops the classic and drops its PLAY (any answer still to come is ignored).
    private func stopClassic() {
        playToken += 1
        playTask?.cancel()
        playTask = nil
        check = nil
        if let player {
            player.stop()
            self.player = nil
        }
        classicSeconds = 0
        classicDuration = nil
        classicPaused = false
        aboutLap = nil
        soundOnClassic = false
        let coordinator = coordinator
        let previous = stopBesideTask
        stopBesideTask = Task {
            await previous?.value
            await coordinator.stopBeside()
        }
    }

    /// Then and Now ends: the classic stops, the other feeds come back, the sound is the session's.
    func close() {
        finish(releasingHost: true)
    }

    /// The host is about to close (its `close()` or `dismiss()`, before it lets go of the audio
    /// session): the classic stops first. Its feeds are about to go, so they aren't brought back.
    func hostClosing(_ candidate: any ThenAndNowHost) {
        guard let host, host === candidate, phase != .off else { return }
        finish(releasingHost: false)
    }

    private func finish(releasingHost: Bool) {
        let wasOn = phase != .off
        stopClassic()
        listTask?.cancel()
        listTask = nil
        tickTask?.cancel()
        tickTask = nil
        phase = .off
        picked = nil
        pickedVideo = nil
        rows = []
        defaultRaceId = nil
        resultShown = false
        hasMark = false
        nowLine = ""
        openedFor = nil
        if wasOn, releasingHost {
            host?.holdOthers(false)
            host?.setSilencedForClassic(false)
        }
    }

    // MARK: The pane's controls

    /// Stores the classic's place as its lights out.
    func markLightsOut() {
        guard let player, let video = pickedVideo else { return }
        settings.setLightsOutMark(player.seconds, contentId: video.contentId)
        hasMark = settings.lightsOutMark(contentId: video.contentId) != nil
        updateClassic()
    }

    /// Settings' "Forget lights-out marks": every classic's mark goes ("Mark lights out" again).
    func forgetMarks() {
        settings.forgetLightsOutMarks()
        hasMark = false
        aboutLap = nil
    }

    /// Now to lights out, Then to its mark; both play at normal speed from there.
    func lineUpStarts() {
        guard phase == .playing, let player, let video = pickedVideo,
            let mark = settings.lightsOutMark(contentId: video.contentId),
            let started = timing.loadedSession?.sessionStatus.started
        else { return }
        _ = host?.jump(toPictureTime: started)
        host?.playAtNormalSpeed()
        player.seek(toSeconds: mark)
        player.play()
        classicPaused = false
    }

    /// One sound at a time: from the session to the classic, or back.
    func moveSound() {
        soundOnClassic = !soundOnClassic && player != nil
    }

    /// The classic's own play and pause (for finding its lights out).
    func toggleClassicPlay() {
        guard let player else { return }
        if player.wantsPlay { player.pause() } else { player.play() }
        classicPaused = !player.wantsPlay
    }

    /// The classic's own scrubber, in its seconds.
    func seekClassic(toSeconds seconds: Double) {
        player?.seek(toSeconds: seconds)
        classicSeconds = max(seconds, 0)
    }

    private func applySound() {
        let onClassic = classicHasSound && player != nil
        player?.setMuted(!onClassic)
        host?.setSilencedForClassic(onClassic)
    }

    // MARK: The tick

    private func startTicking() {
        guard tickTask == nil else { return }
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

    private func tick() {
        guard phase != .off else { return }
        // The host went, or opened another session in the same cover: Then and Now goes.
        guard let host, let item = host.sessionItem, item.contentId == openedFor else {
            close()
            return
        }
        updateNowLine()
        guard phase == .playing, let player, var check else {
            updateClassic()
            return
        }
        updateClassic()
        let now = Self.now()
        let stopped = host.sessionStopped
        var isRefusal = false
        // Only a change to stopped counts (a stop already there when the classic started is the
        // host's own).
        if stopped, !sessionWasStopped { isRefusal = check.stopped(at: now) }
        sessionWasStopped = stopped
        if !isRefusal, let stall = player.stalledSeconds(now: now) {
            isRefusal = check.stalled(for: stall, at: now)
        }
        self.check = check
        if isRefusal {
            refused()
            return
        }
        // The session shows an error that isn't a refusal (its video stopped after the 30 s, or a
        // PLAY failed): the classic doesn't play on under it, nor keep the sound.
        let erred = host.sessionShowsError
        if erred, !sessionHadError {
            player.pause()
            classicPaused = true
            soundOnClassic = false
        }
        sessionHadError = erred
    }

    /// The classic's place, length and "About lap".
    private func updateClassic() {
        guard let player else { return }
        let seconds = player.seconds
        if classicSeconds != seconds { classicSeconds = seconds }
        let duration = player.duration
        if classicDuration != duration { classicDuration = duration }
        var lap: Int?
        if let picked, let video = pickedVideo, let mark = settings.lightsOutMark(contentId: video.contentId) {
            lap = ClassicMatch.aboutLap(elapsedMs: Int64(((seconds - mark) * 1000).rounded(.down)), race: picked)
        }
        if aboutLap != lap { aboutLap = lap }
    }

    /// "2026 · Lap 23/71" at picture time, and whether the session has a lights-out time.
    private func updateNowLine() {
        let session = timing.loadedSession
        let started = session?.sessionStatus.started != nil
        if sessionStarted != started { sessionStarted = started }
        guard let year = session?.info.year ?? host?.sessionItem?.year else {
            if !nowLine.isEmpty { nowLine = "" }
            return
        }
        let header = session.flatMap { s in timing.pictureTime.map { s.header.at($0) } }
        let line = ClassicText.nowLine(year: year, lap: header?.lap, total: header?.totalLaps)
        if nowLine != line { nowLine = line }
    }

    /// One monotonic clock for `BesideCheck` and the stall times.
    private static func now() -> TimeInterval {
        ProcessInfo.processInfo.systemUptime
    }
}
