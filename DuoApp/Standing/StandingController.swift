import AVFoundation
import F1TV
import Foundation
import LiveTiming
import Multiview
import Observation
import UIKit

/// A player whose picture the Kitchen Board follows (the single-feed player, the multiview): its
/// seeks clear the board, and once the board dims its AVPlayers stop keeping the screen awake.
@MainActor
protocol BoardVideoHost: PlaybackHost {
    /// The session's AVPlayers now; feeds come and go, so read them each time.
    var boardPlayers: [AVPlayer] { get }
    /// Its full screen cover shows (false in picture in picture, where its timing stays attached).
    var isPresented: Bool { get }
}

extension PlayerController: BoardVideoHost {
    var boardPlayers: [AVPlayer] { player.map { [$0] } ?? [] }
}

extension MultiviewController: BoardVideoHost {
    var boardPlayers: [AVPlayer] { slots.compactMap { $0?.id }.compactMap { player(for: $0) } }
}

/// What a kept board was built from: the same key serves the same board.
struct BoardKey: Equatable, Sendable {
    /// Which loaded session (`TimingController.sessionRevision`).
    var session: Int
    /// Picture time: the cut.
    var t: UTCms
    /// Your driver's racing number.
    var favourite: String?
    /// The host's seek count (`PlaybackHost.seekGeneration`) when it was built; nil without a host.
    var generation: Int?
}

/// The Kitchen Board and the Countdown Lamp (build 29): the phone stood half-open like a book on a
/// table, the inner screen facing the room (spec Q3).
///
/// - **Board with a video** (`openBoardWithVideo(host:)`, from the players' "Kitchen Board"): it
///   follows the player's picture. It reads the timing that player attached and never attaches
///   it; the player's seeks (`PlaybackHost.seekGeneration`) clear it.
/// - **Board only** (`openBoardOnly(_:)`, from Race Weekend while something is live): live timing
///   held back to match your TV. It attaches the live item with itself as the owner and a clock
///   whose program date gives picture time `now − delay` (`BoardClock.programDate`), and detaches
///   on close. A live tile without a timing reference gets the video's (`Catalogue.video`).
///   Attaching sets the timing's `liveContentId`, so the root's next-live check runs while the
///   board shows; its offer shows only in the players (accepted, untested). It is refused while a
///   player holds the timing (picture in picture), which would lose it.
/// - **The board itself** (`board`): `KitchenBoard.state` at the timing's picture time, built at
///   2 Hz on the main actor (as the timing builds its tower). A guard runs every 250 ms: a seek of
///   the host, or a board from later than the picture (a rewind, a longer delay), clears it at once
///   and the next is built in the same pass, its colour with no fade (`afterSeek`); `adopt`
///   refuses a build from another seek generation or from later than the picture. Nothing shows
///   while the timing hides a live moment it hasn't got. Your driver's racing number is found once
///   per session (`Tower.carNumber`, F15).
/// - **The lamp** (`openLamp()`, or `switchToLamp()` from the board without a video): the next
///   session from the calendar's snapshot (or Debug's pretend target), and the F1DB outline of the
///   race near the next session (none without the race history). With nothing to count to, its
///   tick asks the calendar again: each minute until a first read, then every 15 minutes.
/// - **Readers**: each board mode registers with the timing as the reader "standing"
///   (`setExtraReader`), so its tick and a live rebuild keep going; the lamp reads no timing. In
///   the background (`setAppActive(false)`) the reader goes, and the idle timer and the players'
///   stay-awake are put back; on activation they are taken up again.
/// - **The tick**: every 250 ms while a board shows, once a second for the lamp.
/// - **The screen**: while the board shows, `isIdleTimerDisabled = keepScreenOn && !dimmed`. With a
///   video the player keeps the display awake by itself, so once the board dims its AVPlayers'
///   `preventsDisplaySleepDuringVideoPlayback` goes false (again each tick, as feeds change). The
///   lamp keeps the screen awake until 10 minutes after the start it counts to. All of it is put
///   back on every close.
@MainActor
@Observable
final class StandingController {
    enum Mode: Equatable {
        case off
        case boardWithVideo
        case boardOnly(CatalogItem)
        case lamp
    }

    /// Its name as a reader of the timing (`TimingController.setExtraReader`).
    static let readerName = "standing"
    /// The guard's tick: a seek clears the board within this.
    static let tickInterval: Duration = .milliseconds(250)
    /// The lamp's tick: it checks the outline and the stay-awake, and asks the calendar again
    /// while it has nothing to count to.
    static let lampTickInterval: Duration = .seconds(1)
    /// With nothing to count to, the lamp asks the calendar again this often while it has never
    /// been read (no connection at launch)...
    static let lampRetryUnread: TimeInterval = 60
    /// ...and this often once it has (the listed sessions are all over).
    static let lampRetryEmpty: TimeInterval = 900
    /// The board is built at most this often (2 Hz); a seek or a nudge builds it at once.
    static let buildInterval: TimeInterval = 0.5
    /// The lamp keeps the screen awake until this long after the start it counts to.
    static let lampAwakeAfterStart: TimeInterval = 600

    private(set) var mode: Mode = .off
    /// The board now; nil while no board shows, before the first build, or while the timing has
    /// nothing at picture time.
    private(set) var board: BoardState?
    /// "Match my TV": how far the board without a video runs behind live timing, in seconds.
    private(set) var delaySeconds: Int
    /// "No live session — the board needs a session to follow": the timing has none for it.
    private(set) var noLiveSession = false
    /// A seek, or the picture moving back, dropped the board on the last tick: the board changes
    /// its colour without a fade, so the later moment's flag never lingers. False again a tick on.
    private(set) var afterSeek = false
    /// The lamp's circuit outline: the layout of the race near the next session; nil without one.
    private(set) var outline: HistoryLayout?
    /// "Keep the screen on" (Settings › Kitchen Board), mirrored: the settings aren't observed.
    private(set) var keepScreenOn: Bool
    /// Settings › Debug › "Pretend the next session is in 6 minutes": the lamp counts to this.
    /// Forgotten when the lamp closes after it.
    var pretendTarget: Date?
    /// F1DB's race history, for the lamp's outline: set by the model when its one load finishes
    /// (F12); nil gives no outline.
    @ObservationIgnored var history: RaceHistory? {
        didSet {
            outlineDirty = true
            if mode == .lamp { updateOutline(now: Date()) }
        }
    }

    @ObservationIgnored private let settings: BetweenRacesSettings
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private let catalogue: Catalogue
    @ObservationIgnored private let calendar: CalendarService
    /// The player the board follows; its seeks clear the board.
    @ObservationIgnored private weak var host: (any BoardVideoHost)?
    /// The host's seek count at the last tick.
    @ObservationIgnored private var lastGeneration: Int?
    @ObservationIgnored private var build: (key: BoardKey, state: BoardState)?
    /// When the last board was built; nil: the next one is built at once.
    @ObservationIgnored private var lastBuildAt: Date?
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    /// Board only: the video's details, read for a live tile without a timing reference.
    @ObservationIgnored private var attachTask: Task<Void, Never>?
    /// Your driver's racing number, found once per session (its path) and driver.
    @ObservationIgnored private var favourites = FavouriteNumberCache()
    /// The idle timer as it was before the first mode opened; put back on close.
    @ObservationIgnored private var savedIdleTimer = false
    /// The host's AVPlayers were let go of keeping the display awake.
    @ObservationIgnored private var playersReleased = false
    /// The outline was found for this start (the next session's), or must be found again.
    @ObservationIgnored private var outlineStart: Date?
    @ObservationIgnored private var outlineDirty = true
    /// When the lamp last asked the calendar to be read: it asks again while it has nothing to
    /// count to (`lampRetryUnread`, `lampRetryEmpty`).
    @ObservationIgnored private var lampAskedAt: Date?
    /// The app is in the front (not in the background).
    @ObservationIgnored private var appActive = true

    init(
        settings: BetweenRacesSettings, timing: TimingController, catalogue: Catalogue, calendar: CalendarService,
        history: RaceHistory?
    ) {
        self.settings = settings
        self.timing = timing
        self.catalogue = catalogue
        self.calendar = calendar
        self.history = history
        delaySeconds = BoardClock.startingDelay(saved: settings.tvDelaySeconds, measured: settings.tvDelayMeasured)
        keepScreenOn = settings.keepScreenOn
    }

    isolated deinit {
        tickTask?.cancel()
        attachTask?.cancel()
    }

    // MARK: Opening and closing

    /// The board over the player that plays (`host`): it follows that player's picture.
    func openBoardWithVideo(host newHost: any BoardVideoHost) {
        close()
        host = newHost
        lastGeneration = nil
        begin(.boardWithVideo)
    }

    /// The board without a video, on `live` (a live item from Race Weekend), held back by "Match my
    /// TV". Does nothing while a player holds the timing (picture in picture).
    func openBoardOnly(_ live: CatalogItem) {
        guard !timing.attachedToPlayer else { return }
        close()
        reloadDelay()
        begin(.boardOnly(live))
        guard live.timingRef == nil else {
            attachBoardOnly(live)
            return
        }
        let catalogue = catalogue
        attachTask = Task { [weak self] in
            let detail = try? await catalogue.video(contentId: live.contentId)
            guard let self, !Task.isCancelled, self.mode == .boardOnly(live) else { return }
            self.attachTask = nil
            var item = live
            item.timingRef = detail?.timingRef
            // No reference still: the timing says "No timing for this session", and the board
            // that it has no live session.
            self.attachBoardOnly(item)
        }
    }

    /// The lamp, counting to the next session. The calendar is read again as it opens.
    func openLamp() {
        close()
        begin(.lamp)
        lampAskedAt = Date()
        refreshCalendar()
    }

    /// The board without a video's "Countdown Lamp": the timing goes, the lamp takes its place.
    func switchToLamp() {
        guard case .boardOnly = mode else { return }
        leaveBoard()
        mode = .lamp
        outlineDirty = true
        lampAskedAt = Date()
        refreshCalendar()
        tick()
    }

    /// Closes the board or the lamp: the timing (board only), the reader, the screen's stay-awake
    /// and the players' as they were.
    func close() {
        guard mode != .off else { return }
        tickTask?.cancel()
        tickTask = nil
        leaveBoard()
        host = nil
        if let pretendTarget, pretendTarget <= Date() { self.pretendTarget = nil }
        if UIApplication.shared.isIdleTimerDisabled != savedIdleTimer {
            UIApplication.shared.isIdleTimerDisabled = savedIdleTimer
        }
        mode = .off
    }

    /// The root shows the board without a video and the lamp; a player shows its own board.
    var coversRoot: Bool {
        switch mode {
        case .boardOnly, .lamp: return true
        case .off, .boardWithVideo: return false
        }
    }

    /// The board shows over the player `player` names (the one it follows).
    func covers(_ player: ObjectIdentifier) -> Bool {
        mode == .boardWithVideo && host.map { ObjectIdentifier($0) } == player
    }

    private func begin(_ next: Mode) {
        savedIdleTimer = UIApplication.shared.isIdleTimerDisabled
        mode = next
        if noLiveSession { noLiveSession = false }
        outlineDirty = true
        if next != .lamp, appActive { timing.setExtraReader(Self.readerName, true) }
        startTicking()
        tick()
    }

    private var showsBoard: Bool {
        mode == .boardWithVideo || isBoardOnly
    }

    /// The app went to the background (`false`) or came back to the front (`true`). Away, the
    /// board's timing reader goes (no tick and no live rebuild for a screen nobody sees), and the
    /// idle timer and the players' stay-awake are put back; back, the tick takes them up again.
    func setAppActive(_ active: Bool) {
        guard appActive != active else { return }
        appActive = active
        guard mode != .off else { return }
        if active {
            if showsBoard { timing.setExtraReader(Self.readerName, true) }
            tick()
        } else {
            if showsBoard { timing.setExtraReader(Self.readerName, false) }
            restorePlayers()
            setIdleTimerDisabled(savedIdleTimer)
        }
    }

    /// Everything a board holds: its attach (board only), the reader, the players' display sleep
    /// and the board itself.
    private func leaveBoard() {
        attachTask?.cancel()
        attachTask = nil
        if case .boardOnly = mode { timing.detach(owner: self) }
        timing.setExtraReader(Self.readerName, false)
        restorePlayers()
        lastGeneration = nil
        dropBoard()
        setAfterSeek(false)
        if noLiveSession { noLiveSession = false }
    }

    private func attachBoardOnly(_ item: CatalogItem) {
        timing.attach(
            item: item, owner: self,
            clock: { [weak self] in
                guard let self else { return (programDate: nil, playerSeconds: 0) }
                return (
                    programDate: BoardClock.programDate(
                        now: Date(), delaySeconds: self.delaySeconds,
                        offsetMs: self.timing.offsetMs),
                    playerSeconds: 0
                )
            })
        tick()
    }

    private func refreshCalendar() {
        let calendar = calendar
        Task { await calendar.refresh() }
    }

    // MARK: Match my TV

    /// −5, −1, +1 or +5 seconds, within 0…600, remembered. A longer delay moves picture time back:
    /// the board from the later moment goes at once.
    func nudgeDelay(by step: Int) {
        let next = BoardClock.step(delaySeconds, by: step)
        settings.tvDelaySeconds = next
        if delaySeconds != next { delaySeconds = next }
        tick()
    }

    /// Forgets the nudged delay: back to the measured one, else 30 s.
    func resetDelay() {
        settings.tvDelaySeconds = nil
        reloadDelay()
        tick()
    }

    /// The delay from the settings again (the measured one may have moved since).
    func reloadDelay() {
        let next = BoardClock.startingDelay(saved: settings.tvDelaySeconds, measured: settings.tvDelayMeasured)
        if delaySeconds != next { delaySeconds = next }
    }

    /// Settings' "Keep the screen on".
    func setKeepScreenOn(_ on: Bool) {
        settings.keepScreenOn = on
        if keepScreenOn != on { keepScreenOn = on }
        tick()
    }

    // MARK: The lamp

    /// What the lamp counts to at `now`: Debug's pretend target (named after the next session, or
    /// the test reminder's made-up one, never watchable), else the next session from the
    /// calendar's snapshot (one under way for 2 h counts); nil when none is listed.
    func lampSession(at now: Date) -> NextSession? {
        let real = calendar.snapshot?.next(after: now)
        guard let pretendTarget else { return real }
        return NextSession(
            contentId: 0, title: real?.title ?? ReminderText.testSession,
            weekend: real?.weekend ?? ReminderText.testWeekend, weekendKey: real?.weekendKey ?? "",
            start: pretendTarget, raceStart: real?.raceStart)
    }

    /// The calendar has been read and lists no session at all: "Next season's calendar isn't on F1
    /// TV yet". Before a read, or with sessions listed that are all over, the lamp waits (and asks
    /// again, from its tick).
    var calendarEmpty: Bool { calendar.loadedOnce && calendar.snapshot?.sessions.isEmpty != false }

    /// The outline of the race near the next listed session, found again when that session changes
    /// or the history arrives.
    private func updateOutline(now: Date) {
        let start = calendar.snapshot?.next(after: now)?.start
        guard outlineDirty || start != outlineStart else { return }
        outlineDirty = false
        outlineStart = start
        let history = history
        let next = start.flatMap { history?.race(near: $0) }.flatMap { history?.layout($0.layoutId) }
        if outline != next { outline = next }
    }

    // MARK: The tick

    private func startTicking() {
        guard tickTask == nil else { return }
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                let interval =
                    self?.mode == .lamp ? StandingController.lampTickInterval : StandingController.tickInterval
                do {
                    try await Task.sleep(for: interval)
                } catch {
                    return
                }
                self?.tick()
            }
        }
    }

    private func tick() {
        // In the background nothing is held: activation ticks again.
        guard appActive else { return }
        let now = Date()
        switch mode {
        case .off:
            return
        case .lamp:
            updateOutline(now: now)
            // Nothing to count to: the calendar is read again, each minute until a first read
            // succeeds, then every 15 minutes (a read in flight is joined, not repeated).
            if lampSession(at: now) == nil,
                now.timeIntervalSince(lampAskedAt ?? .distantPast)
                    >= (calendar.loadedOnce ? Self.lampRetryEmpty : Self.lampRetryUnread)
            {
                lampAskedAt = now
                refreshCalendar()
            }
            let start = lampSession(at: now)?.start
            let awake = keepScreenOn && (start.map { now < $0.addingTimeInterval(Self.lampAwakeAfterStart) } ?? false)
            setIdleTimerDisabled(awake)
        case .boardWithVideo, .boardOnly:
            tickBoard(now: now)
        }
    }

    private func tickBoard(now: Date) {
        // The player closed under the board (an error, a sign-out) and took its timing with it, or
        // went to picture in picture: its cover, and the board's over it, went.
        if mode == .boardWithVideo, host?.isPresented != true || timing.status == .idle {
            close()
            return
        }
        // A seek, scrub or jump: the host's count moved (read before the timing's guard, so a seek
        // that lands with no picture time yet still drops the board without a fade).
        let generation = host?.seekGeneration
        let seeked = generation != lastGeneration
        lastGeneration = generation
        guard let session = timing.loadedSession, timing.hasTiming, !timing.timingHidden,
            let t = timing.pictureTime
        else {
            var none = false
            if case .unavailable(let reason) = timing.status { none = reason != TimingController.retrying }
            if noLiveSession != none { noLiveSession = none }
            setAfterSeek(seeked && board != nil)
            dropBoard()
            applyScreen(dimmed: false)
            return
        }
        if noLiveSession { noLiveSession = false }
        // A seek, or a board from later than the picture (a rewind, a longer delay): it goes now,
        // with no fade, and the next is built below at once.
        let cut = seeked || (build.map { $0.key.t > t } ?? false)
        setAfterSeek(cut && board != nil)
        if cut { dropBoard() }
        if build != nil, let lastBuildAt, now.timeIntervalSince(lastBuildAt) < Self.buildInterval {
            applyScreen(dimmed: board?.dimmed ?? false)
            return
        }
        lastBuildAt = now
        let favourite = favouriteNumber(in: session)
        let key = BoardKey(session: timing.sessionRevision, t: t, favourite: favourite, generation: generation)
        // Nothing moved (paused): the kept board serves.
        if let built = build, built.key == key {
            if board != built.state { board = built.state }
        } else {
            adopt(KitchenBoard.state(at: t, session: session, favourite: favourite), key: key)
        }
        applyScreen(dimmed: board?.dimmed ?? false)
    }

    /// A board, dropped when superseded: no board shows, another session, a seek since it was
    /// built, or the picture is now before its moment (nothing from ahead of the picture).
    private func adopt(_ made: BoardState, key: BoardKey) {
        guard showsBoard, timing.sessionRevision == key.session,
            key.generation == host?.seekGeneration, let now = timing.pictureTime, key.t <= now
        else { return }
        build = (key, made)
        if board != made { board = made }
    }

    private var isBoardOnly: Bool {
        if case .boardOnly = mode { return true }
        return false
    }

    private func dropBoard() {
        build = nil
        lastBuildAt = nil
        if board != nil { board = nil }
    }

    private func setAfterSeek(_ cut: Bool) {
        if afterSeek != cut { afterSeek = cut }
    }

    /// Your driver's racing number in `session` (F15): found once per session and driver.
    private func favouriteNumber(in session: LoadedSession) -> String? {
        favourites.number(in: session, name: timing.favouriteDriverName, revision: timing.sessionRevision)
    }

    // MARK: The screen

    /// The board's rule: awake while "Keep the screen on" is on and the board hasn't dimmed. With a
    /// video, its players let the display sleep once the board dims.
    private func applyScreen(dimmed: Bool) {
        setIdleTimerDisabled(keepScreenOn && !dimmed)
        guard mode == .boardWithVideo else { return }
        if dimmed {
            releasePlayers()
        } else {
            restorePlayers()
        }
    }

    private func setIdleTimerDisabled(_ disabled: Bool) {
        if UIApplication.shared.isIdleTimerDisabled != disabled {
            UIApplication.shared.isIdleTimerDisabled = disabled
        }
    }

    /// The host's players stop keeping the display awake (again each tick: a feed may be new).
    private func releasePlayers() {
        guard let host else { return }
        for player in host.boardPlayers where player.preventsDisplaySleepDuringVideoPlayback {
            player.preventsDisplaySleepDuringVideoPlayback = false
        }
        playersReleased = true
    }

    /// The host's players keep the display awake again, as AVPlayer does by default.
    private func restorePlayers() {
        guard playersReleased else { return }
        playersReleased = false
        guard let host else { return }
        for player in host.boardPlayers where !player.preventsDisplaySleepDuringVideoPlayback {
            player.preventsDisplaySleepDuringVideoPlayback = true
        }
    }
}
