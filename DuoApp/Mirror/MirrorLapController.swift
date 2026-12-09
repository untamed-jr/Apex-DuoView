import Foundation
import LiveTiming
import Multiview
import Observation

/// Mirror Lap (build 23): two onboards held level by track position. The car that keeps the real
/// moment is the main feed (slot 0, the sound, picture time); the other is held back to when it
/// was at the same place (`MirrorLap`), never ahead.
///
/// - Every 250 ms while `book.mirror` shows, or while the closed phone's two stacked feeds show
///   with Mirror Lap on (`toggleClosed`): the reading at picture time, settled by `MirrorRoles`
///   (an overtake swaps the roles only after 1 s), its lag smoothed by `MirrorSmoother` (clocked
///   by picture time) and handed to the multiview as `mirrorHold`. A `MirrorPause` clears the hold,
///   so the held feed plays in plain step; a playback pause keeps it.
/// - A seek, scrub or jump of the multiview (`PlaybackHost.seekGeneration`): the reading, the
///   pill, the hinge's colour, the trend and the pause's line go at the next tick (within 250 ms),
///   before anything else is read; the roles, the smoothing and the trend start again. The hold
///   stays (a seek moves every feed alike), and the headers show no position or lap until the next
///   reading (`afterSeek`).
/// - Each car's `DistanceSeries` is built off the main actor, to the reach of the loaded data (the
///   engine reads up to about 1.3 s of positions past a sample), and again when the session's
///   revision changes: at most every 5 s live, where the kept series are extended.
/// - The pair is placed by `MultiviewController.placeMirrorPair` when it or its main changes; a
///   step that can't be done yet (a live feed still starting) is tried again, a refusal is not
///   (its notice says why).
/// - Racing: the remembered pair when both are this session's cars, else your driver and the
///   nearer car ahead or behind (`MirrorLap.defaultPair`, found once per session).
/// - Lap against lap: the two laps' windows are taken when they are picked (both laps have ended
///   then); the pair is placed first, and on a following tick every feed jumps to 3 s before the
///   later lap's start (so the picture never lands a held feed's old lag early). At `.lapDone`
///   the hold clears and "Pick two laps" shows.
/// - A new pair, laps or mode drops the hold: for 1 s after, the feed that was held (slot 1) isn't
///   made the main feed, so the multiview's sync can bring it level first (else the picture would
///   step back by the old lag).
/// - `unavailable`: no start/finish line on the map, no positions, or fewer than two onboards.
@MainActor
@Observable
final class MirrorLapController {
    /// The tick: a seek clears what was read for a later moment within this.
    static let tickInterval: Duration = .milliseconds(250)
    /// Live: the series are extended at most this often.
    static let liveRebuildSeconds: TimeInterval = 5
    /// A placement that couldn't be done yet is tried again this often.
    static let placeRetrySeconds: TimeInterval = 2
    /// After lap against lap's jump, ticks wait this long at most for picture time to land; before
    /// it, this long at most for the pair to be placed.
    static let jumpSettleSeconds: TimeInterval = 3
    /// After `restart()` drops a hold, the held feed isn't made the main one for this long.
    static let relevelSeconds: TimeInterval = 1

    /// The mirror now; nil while it can't be read (no picture time, the series still building,
    /// nothing picked, `unavailable`).
    private(set) var state: MirrorState?
    /// ▼ closing or ▲ growing over the last 3 s of picture time; nil without a gap to compare.
    private(set) var trend: GapTrend?
    private(set) var mode: MirrorMode
    /// The racing pair chosen (remembered); nil when none was, or after `setPair` is given a
    /// stored pair this session doesn't have. `shownPair` is the pair in use.
    private(set) var pair: (String, String)?
    /// Lap against lap's two laps (remembered).
    private(set) var laps: (LapPick, LapPick)?
    /// Mirror Lap needs two onboards and timing: not available for this race.
    private(set) var unavailable = false
    /// Mirror Lap on the closed phone (the closed controls' toggle); kept for the app's run.
    private(set) var closedOn = false
    /// The first-time hint shows while this showing of Mirror Lap lasts (once ever).
    private(set) var showsHint = false
    /// The pair's onboards are in slots 0 and 1 as the reading's roles say: only then is there a
    /// gap to show (the pill, the strip's colour and the trend).
    private(set) var pairPlaced = false
    /// A seek cleared the reading and none has come since: the held feed may still run behind, so
    /// the headers show no position or lap (they would be read past its picture).
    private(set) var afterSeek = false
    /// Settings' "Gap on the hinge" (off: the pill at the top of the right screen, no strip).
    var gapOnHinge: Bool {
        didSet { settings.mirrorGapOnHinge = gapOnHinge }
    }

    @ObservationIgnored private let settings: ShowpieceSettings
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private weak var multiview: MultiviewController?
    @ObservationIgnored private var bookShown = false
    @ObservationIgnored private var closedStackShown = false
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    /// The multiview's seek count at the last tick; nil after a new session or none.
    @ObservationIgnored private var lastSeek: Int?

    /// The session the per-session values below belong to (`TimingSessionInfo.path`).
    @ObservationIgnored private var sessionPath: String?
    /// With no pair chosen: the default once found, kept for the session so it doesn't flip.
    @ObservationIgnored private var heldDefault: (String, String)?
    /// Lap against lap's windows, taken at pick time (or when remembered laps have both ended).
    @ObservationIgnored private var windows: (LapWindow, LapWindow)?
    /// Lap against lap's jump: ticks wait for picture time to land near it.
    @ObservationIgnored private var jump: (target: UTCms, at: Date)?
    /// Lap against lap's jump still to make, once its pair (the later lap's car the main one) is
    /// placed, refused, or 3 s have passed.
    @ObservationIgnored private var pendingJump: (target: UTCms, main: String, held: String, since: Date)?
    /// When `restart()` last dropped a hold.
    @ObservationIgnored private var holdDroppedAt: Date?

    @ObservationIgnored private var roles = MirrorRoles()
    @ObservationIgnored private var smoother = MirrorSmoother()
    @ObservationIgnored private var gapTrend = MirrorTrend()
    /// Picture time of the trend's last update: a picture standing still adds nothing to it.
    @ObservationIgnored private var trendAt: UTCms?
    /// The main car of the last reading (a change is a role swap).
    @ObservationIgnored private var lastMain: String?

    /// The lap geometry, and what it was made from.
    @ObservationIgnored private var lap: (source: GeometrySource, geometry: LapGeometry, generation: Int)?
    @ObservationIgnored private var geometryGeneration = 0
    /// The series in hand, what they were built for and when.
    @ObservationIgnored private var series: [String: DistanceSeries] = [:]
    @ObservationIgnored private var seriesKey: SeriesKey?
    @ObservationIgnored private var seriesRevision: Int?
    @ObservationIgnored private var seriesBuiltAt: Date?
    @ObservationIgnored private var building: (key: SeriesKey, revision: Int)?
    @ObservationIgnored private var buildTask: Task<Void, Never>?

    /// The roles last asked of the multiview, and how that went.
    @ObservationIgnored private var placed: (main: String, held: String)?
    @ObservationIgnored private var placeRefused = false
    @ObservationIgnored private var placedAt: Date?

    private struct GeometrySource: Equatable {
        var outline: [TrackPoint]
        var startIndex: Int
        var forward: Bool
    }

    private struct SeriesKey: Equatable {
        var cars: [String]
        var geometry: Int
    }

    init(settings: ShowpieceSettings, timing: TimingController) {
        self.settings = settings
        self.timing = timing
        mode = settings.mirrorMode
        pair = settings.mirrorPair.map { ($0[0], $0[1]) }
        laps = settings.mirrorLaps.map { ($0[0], $0[1]) }
        gapOnHinge = settings.mirrorGapOnHinge
    }

    isolated deinit {
        tickTask?.cancel()
        buildTask?.cancel()
    }

    // MARK: Attaching

    /// The multiview the pair plays in (while it shows). What the view already reported
    /// (`setShown`) stands: the view may report before it attaches.
    func attach(_ multiview: MultiviewController) {
        if let current = self.multiview, current !== multiview { detach() }
        self.multiview = multiview
        updateTicking()
    }

    /// The multiview went: the tick, the hold, the series being built and everything kept for its
    /// session go with it. What the view last reported (`setShown`) stays, as the companion keeps
    /// whether its cards show: a view that reports before it attaches isn't forgotten.
    func detach() {
        stopTicking()
        multiview?.mirrorHold = nil
        multiview = nil
        showsHint = false
        forgetSession()
    }

    /// What the multiview's layout shows (the view reports it): `book.mirror`, or the closed
    /// phone's two stacked feeds.
    func setShown(book: Bool, closedStack: Bool) {
        let wasBook = bookShown
        bookShown = book
        closedStackShown = closedStack
        if book, !wasBook, !settings.mirrorHintShown {
            showsHint = true
            settings.mirrorHintShown = true
        }
        if !book { showsHint = false }
        updateTicking()
    }

    // MARK: Choosing

    /// The racing pair in use: the chosen one when both are this session's cars, else the default.
    var shownPair: (String, String)? {
        if let pair, let drivers = timing.loadedSession?.drivers, drivers[pair.0] != nil, drivers[pair.1] != nil {
            return pair
        }
        return heldDefault
    }

    /// `shownPair`, finding the default first when there is none to show.
    private func racingPair(at t: UTCms, session: LoadedSession) -> (String, String)? {
        if shownPair == nil {
            let favourite = timing.favouriteDriverName.flatMap { Tower.carNumber(forDriver: $0, in: session) }
            heldDefault = MirrorLap.defaultPair(favourite: favourite, at: t, session: session)
        }
        return shownPair
    }

    /// "Pick two cars" or a header in racing: these two, remembered.
    func setPair(_ a: String, _ b: String) {
        guard a != b, !a.isEmpty, !b.isEmpty else { return }
        pair = (a, b)
        settings.mirrorPair = [a, b]
        restart()
    }

    /// "Pick two laps": these two laps (two different cars), remembered. The pair is placed, then
    /// every feed jumps to 3 s before the later lap's start (`pendingJump`, on a following tick),
    /// and the mirror runs from there.
    func setLaps(_ x: LapPick, _ y: LapPick) {
        guard x.car != y.car else { return }
        laps = (x, y)
        settings.mirrorLaps = [x, y]
        if mode != .lapAgainstLap {
            mode = .lapAgainstLap
            settings.mirrorMode = .lapAgainstLap
        }
        restart()
        windows = nil
        guard let session = timing.loadedSession, let t = timing.pictureTime,
            let wx = MirrorLap.lapWindow(x, at: t, session: session),
            let wy = MirrorLap.lapWindow(y, at: t, session: session),
            multiview != nil
        else { return }
        let target = max(wx.start, wy.start) - MirrorLap.leadInMs
        // The later lap's car keeps the real moment (`MirrorLap.lapAgainstLap`, x's on a tie).
        let roles = wx.start >= wy.start ? (main: x.car, held: y.car) : (main: y.car, held: x.car)
        windows = (wx, wy)
        pendingJump = (target: target, main: roles.main, held: roles.held, since: Date())
    }

    /// "Fastest laps": each car's quickest lap so far, of the laps' cars (else the racing pair).
    func useFastestLaps() {
        guard let session = timing.loadedSession, let t = timing.pictureTime else { return }
        let cars = laps.map { ($0.0.car, $0.1.car) } ?? racingPair(at: t, session: session)
        guard let cars, let best = MirrorLap.fastestLaps(cars.0, cars.1, at: t, session: session) else { return }
        setLaps(best.0, best.1)
    }

    /// "Racing" · "Lap against lap".
    func setMode(_ m: MirrorMode) {
        guard m != mode else { return }
        mode = m
        settings.mirrorMode = m
        restart()
    }

    /// The closed controls' "Mirror Lap".
    func toggleClosed() {
        closedOn.toggle()
        updateTicking()
    }

    /// The cars the laps' picker and the headers offer, in race order at picture time.
    func order() -> [String] {
        guard let session = timing.loadedSession else { return [] }
        return ClosedPager.raceOrder(at: timing.pictureTime ?? .min, session: session)
    }

    // MARK: The tick

    private var active: Bool {
        multiview != nil && (bookShown || (closedStackShown && closedOn))
    }

    /// The mirror runs and places its own pair (book.mirror, or the closed stack with it on): a
    /// tile tap doesn't swap slots 0 and 1 meanwhile.
    var placesPair: Bool { active }

    private func updateTicking() {
        guard active else {
            stopTicking()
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

    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
        multiview?.mirrorHold = nil
        restart()
    }

    /// A new pair, laps or mode, or the mirror stopping: the roles, the smoothing and the trend
    /// start again, the hold clears and the pair is placed afresh.
    private func restart() {
        roles = MirrorRoles()
        smoother.reset()
        resetTrend()
        lastMain = nil
        placed = nil
        placeRefused = false
        jump = nil
        pendingJump = nil
        if multiview?.mirrorHold != nil { holdDroppedAt = Date() }
        multiview?.mirrorHold = nil
        if state != nil { state = nil }
        if pairPlaced { pairPlaced = false }
        if afterSeek { afterSeek = false }
    }

    /// The trend starts again: no history, no ▼ or ▲.
    private func resetTrend() {
        gapTrend = MirrorTrend()
        trendAt = nil
        if trend != nil { trend = nil }
    }

    /// Another session (or none): nothing of the last one is kept.
    private func forgetSession() {
        restart()
        lastSeek = nil
        sessionPath = nil
        heldDefault = nil
        windows = nil
        buildTask?.cancel()
        buildTask = nil
        building = nil
        series = [:]
        seriesKey = nil
        seriesRevision = nil
        seriesBuiltAt = nil
        lap = nil
        if unavailable { unavailable = false }
    }

    private func tick() {
        guard active, let multiview, multiview.isPresented else { return }
        // A seek, scrub or jump (the multiview's count moved): what was read for the moment before
        // goes now, before any early return below. The placement, the lap jump and the hold stay:
        // a seek moves every feed alike, so the held feed is as far behind as before.
        let generation = multiview.seekGeneration
        if generation != lastSeek {
            let first = lastSeek == nil
            lastSeek = generation
            if !first {
                seeked()
                return
            }
        }
        guard let session = timing.loadedSession, timing.hasTiming else {
            waiting()
            return
        }
        if session.info.path != sessionPath {
            forgetSession()
            sessionPath = session.info.path
        }
        // Just after a placement or a seek the main feed may have no time yet: skip, change nothing.
        guard let t = timing.pictureTime else { return }
        if let jump {
            if abs(t - jump.target) > 2_000, Date().timeIntervalSince(jump.at) < Self.jumpSettleSeconds {
                return
            }
            self.jump = nil
        }

        // Availability: the map's start/finish line, positions and two onboards.
        guard !multiview.channels.isEmpty else {
            waiting()
            return
        }
        let onboards = multiview.channels.filter(\.isOnboard).count
        let map = timing.map
        let noMap = map == nil ? timing.mapMessage != nil : map?.startIndex == nil
        let isUnavailable = session.positions.cars.isEmpty || onboards < 2 || noMap
        if unavailable != isUnavailable { unavailable = isUnavailable }
        guard !isUnavailable, let map, let start = map.startIndex, let geometry = lapGeometry(map, start: start) else {
            waiting()
            return
        }

        // The cars.
        let cars: (String, String)
        switch mode {
        case .racing:
            guard let shown = racingPair(at: t, session: session) else {
                waiting()
                return
            }
            cars = shown
        case .lapAgainstLap:
            guard let laps, laps.0.car != laps.1.car else {
                waiting()
                return
            }
            if windows == nil, let wx = MirrorLap.lapWindow(laps.0, at: t, session: session),
                let wy = MirrorLap.lapWindow(laps.1, at: t, session: session)
            {
                windows = (wx, wy)
            }
            cars = (laps.0.car, laps.1.car)
            if let pending = pendingJump {
                jumpWhenPlaced(pending, multiview: multiview)
                return
            }
        }

        // The series: until they are in, nothing is read.
        let key = SeriesKey(cars: [cars.0, cars.1].sorted(), geometry: geometry.generation)
        buildSeries(key: key, session: session, lap: geometry.geometry, live: multiview.isLive)
        guard seriesKey == key else {
            waiting()
            return
        }

        let raw: MirrorState
        switch mode {
        case .racing:
            raw = MirrorLap.racing(cars.0, cars.1, at: t, session: session, series: series)
        case .lapAgainstLap:
            guard let laps, let windows else {
                // Remembered laps that haven't both ended by now: "Pick two laps".
                show(.paused(.lapDone), multiview: multiview)
                placePair(main: cars.0, held: cars.1, multiview: multiview)
                return
            }
            raw = MirrorLap.lapAgainstLap(laps.0, laps.1, windows: windows, at: t, session: session, series: series)
        }
        let settled = roles.settle(raw, at: t)

        switch settled {
        case .mirroring(let reading):
            if lastMain != nil, reading.main != lastMain {
                // The roles swapped: the held feed is the other car now.
                smoother.reset()
            }
            lastMain = reading.main
            placePair(main: reading.main, held: reading.held, multiview: multiview)
            let smoothed = smoother.update(lagSeconds: Double(reading.lagMs) / 1_000, at: Double(t) / 1_000)
            let placedNow = isPlaced(main: reading.main, held: reading.held, multiview: multiview)
            if pairPlaced != placedNow { pairPlaced = placedNow }
            if placedNow, let held = multiview.slots[1]?.id {
                multiview.mirrorHold = MultiviewController.MirrorHold(
                    channelId: held, lagSeconds: smoothed.lag, lagRate: smoothed.rate)
            } else {
                multiview.mirrorHold = nil
            }
            // No pill and no trend until the pair is on its screens (a car with no onboard).
            if placedNow, let gap = reading.gapMs {
                if t != trendAt {
                    let next = gapTrend.update(gapMs: gap, at: t)
                    trendAt = t
                    if trend != next { trend = next }
                }
            } else {
                resetTrend()
            }
        case .paused:
            // The held feed plays in plain step; the pair stays on its screens.
            multiview.mirrorHold = nil
            smoother.reset()
            resetTrend()
            if pairPlaced { pairPlaced = false }
            // The roles last placed (or last read) for these cars, else the pair's order.
            let target: (String, String)
            if let placed, Set([placed.main, placed.held]) == Set([cars.0, cars.1]) {
                target = (placed.main, placed.held)
            } else if let lastMain, lastMain == cars.0 || lastMain == cars.1 {
                target = (lastMain, lastMain == cars.0 ? cars.1 : cars.0)
            } else {
                target = cars
            }
            placePair(main: target.0, held: target.1, multiview: multiview)
        }
        if state != settled { state = settled }
        if afterSeek { afterSeek = false }
    }

    /// A seek: the reading, the roles, the smoothing and the trend start again; nothing shows until
    /// the next reading.
    private func seeked() {
        roles = MirrorRoles()
        smoother.reset()
        resetTrend()
        lastMain = nil
        if state != nil { state = nil }
        if pairPlaced { pairPlaced = false }
        if !afterSeek { afterSeek = true }
    }

    /// Nothing to read this tick: no hold, no state.
    private func waiting() {
        multiview?.mirrorHold = nil
        smoother.reset()
        resetTrend()
        if state != nil { state = nil }
        if pairPlaced { pairPlaced = false }
        if afterSeek { afterSeek = false }
    }

    private func show(_ next: MirrorState, multiview: MultiviewController) {
        multiview.mirrorHold = nil
        smoother.reset()
        resetTrend()
        if state != next { state = next }
        if pairPlaced { pairPlaced = false }
        if afterSeek { afterSeek = false }
    }

    /// Lap against lap's jump, made once its pair is placed (the main feed level, so picture time
    /// lands where it should), or refused, or after 3 s. Nothing is read meanwhile.
    private func jumpWhenPlaced(
        _ pending: (target: UTCms, main: String, held: String, since: Date),
        multiview: MultiviewController
    ) {
        waiting()
        placePair(main: pending.main, held: pending.held, multiview: multiview)
        let ready =
            isPlaced(main: pending.main, held: pending.held, multiview: multiview) || placeRefused
            || Date().timeIntervalSince(pending.since) >= Self.jumpSettleSeconds
        guard ready else { return }
        pendingJump = nil
        if multiview.jump(toPictureTime: pending.target) {
            jump = (target: pending.target, at: Date())
        } else {
            // Nothing moved (no picture time, a refresh): no mirror until the laps are picked again.
            windows = nil
        }
    }

    // MARK: Placing the pair

    private func isPlaced(main: String, held: String, multiview: MultiviewController) -> Bool {
        multiview.onboardNumber(inSlot: 0) == main && multiview.onboardNumber(inSlot: 1) == held
    }

    /// `main`'s onboard in slot 0 and `held`'s in slot 1, asked once per change of the roles; a
    /// step that couldn't be done yet is asked again every 2 s, a refusal never (its notice was
    /// shown).
    private func placePair(main: String, held: String, multiview: MultiviewController) {
        guard let m = Int(main), let h = Int(held) else { return }
        // A hold dropped less than 1 s ago: the held feed (slot 1) may still run behind. Made the
        // main feed now, it would step the picture back by the old lag; asked again next tick.
        if multiview.onboardNumber(inSlot: 1) == main,
            Date().timeIntervalSince(holdDroppedAt ?? .distantPast) < Self.relevelSeconds
        {
            return
        }
        let same = placed.map { $0.main == main && $0.held == held } ?? false
        if same {
            guard !placeRefused, !isPlaced(main: main, held: held, multiview: multiview),
                Date().timeIntervalSince(placedAt ?? .distantPast) >= Self.placeRetrySeconds
            else { return }
        }
        placed = (main: main, held: held)
        placedAt = Date()
        placeRefused = multiview.placeMirrorPair(main: m, held: h) != nil
    }

    // MARK: Geometry and series

    /// The lap from the timing's map (its outline, start/finish line and direction); made again
    /// when any of them changes (a live map gaining its line), which rebuilds the series.
    private func lapGeometry(_ map: TrackMap, start: Int) -> (geometry: LapGeometry, generation: Int)? {
        let source = GeometrySource(outline: map.geometry.outline, startIndex: start, forward: map.forward)
        if let lap, lap.source == source { return (lap.geometry, lap.generation) }
        guard let made = LapGeometry(outline: source.outline, startIndex: start, forward: source.forward) else {
            lap = nil
            return nil
        }
        geometryGeneration += 1
        lap = (source: source, geometry: made, generation: geometryGeneration)
        return (made, geometryGeneration)
    }

    /// Builds the two cars' series off the main actor, to the data's reach: once per session
    /// revision, at most every 5 s live (extending the kept ones, so the mirror carries on
    /// without a fresh alignment). Readings use them only once they match `key`.
    private func buildSeries(key: SeriesKey, session: LoadedSession, lap: LapGeometry, live: Bool) {
        let revision = timing.sessionRevision
        if seriesKey == key, seriesRevision == revision { return }
        if let building, building.key == key, building.revision == revision { return }
        if seriesKey == key, live, let seriesBuiltAt, Date().timeIntervalSince(seriesBuiltAt) < Self.liveRebuildSeconds
        {
            return
        }
        let kept = seriesKey == key ? series : [:]
        let cars = key.cars
        buildTask?.cancel()
        building = (key: key, revision: revision)
        buildTask = Task { [weak self] in
            let built = await Task.detached(priority: .userInitiated) {
                var out: [String: DistanceSeries] = [:]
                for car in cars {
                    if var one = kept[car] {
                        one.extend(car: car, session: session, lap: lap, upTo: .max)
                        out[car] = one
                    } else {
                        out[car] = DistanceSeries.build(car: car, session: session, lap: lap, upTo: .max)
                    }
                }
                return out
            }.value
            guard let self, !Task.isCancelled, let building = self.building,
                building.key == key, building.revision == revision
            else { return }
            self.series = built
            self.seriesKey = key
            self.seriesRevision = revision
            self.seriesBuiltAt = Date()
            self.building = nil
            self.buildTask = nil
        }
    }
}
