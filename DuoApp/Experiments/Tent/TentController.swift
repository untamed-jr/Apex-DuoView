import AVFoundation
import Foundation
import LiveTiming
import Multiview
import Observation

/// E28 Two-audience tent: with the phone open as a book or a laptop, the outer screen shows the
/// closed pager's pages (Picture, Radio Scanner, Gap Thermometer) to the person opposite, while
/// the inner screen keeps the multiview. Made by `AppModel` (`registered`) before any scene
/// connects; `current` is how the app and scene delegates reach it.
///
/// - The outer screen: `TentSceneDelegate` calls `connected()` and `disconnected()`. The outer
///   view shows a page while `showing` (`TentPlan.isActive`, and a multiview open), else black.
/// - The page and driver (`state`) are remembered (`ExperimentSettings.tentState`) and stepped from
///   the multiview's Tent panel. The driver steps from the one shown (`shownDriver` first: with no
///   driver chosen, `TentPlan.driver` would start from the list's start, not the one on screen).
/// - `run(fold:)` ticks every `tickInterval` while the multiview shows with the switch on:
///   - the shown driver, read at picture time `t` only (`ClosedPager.raceOrder` at `t`; with no
///     driver chosen, your driver, else the leader at `t`). A seek, scrub or jump
///     (`PlaybackHost.seekGeneration`) clears it at the next tick and reads it again at the new
///     `t`, and bumps `generation`, which rebuilds the outer page (the reused pages redraw only
///     twice a second). The read is synchronous, so nothing built for an earlier moment can land
///     later;
///   - the radio surface: while the outer screen shows the Radio page, `radioSurface` is
///     registered with the radio, so the clips' transcripts are made. The outer page never takes
///     the radio's listener, so its clips never play by themselves: Rivals and the closed phone's
///     Scanner keep theirs;
///   - the "not offered" check: a multiview open for `TentPlan.notOfferedAfterSeconds` in book or
///     laptop, without the outer screen ever having connected, stores `tentOuterSeen = false`
///     and the row says "The outer screen isn't offered to apps while the phone is open". One
///     connection stores true, for good.
/// - With the switch off nothing here runs: no tick, no chip, no scene (the app delegate hands
///   iOS its default configuration).
@MainActor
@Observable
final class TentController {
    /// The tick: a seek clears the driver read before it within this.
    static let tickInterval: Duration = .milliseconds(250)
    /// The radio surface the outer Radio page counts as (transcripts run while it shows). Its own
    /// name, registered here rather than by the page, which is rebuilt on every seek.
    static let radioSurface = "tent.scanner"

    /// The controller `AppModel` made, for the app and scene delegates (their only way in).
    static weak var current: TentController?

    /// An outer screen is connected (the tent's scene).
    private(set) var outerConnected = false
    /// The outer page and driver; saved on every change.
    var state: TentState {
        didSet {
            if state != oldValue { gate.settings.tentState = state }
        }
    }
    /// The multiview's Tent panel is up.
    var panelShown = false
    /// The driver the outer pages show, read at picture time by the tick; nil with no session, no
    /// cars, or nothing read yet.
    private(set) var shown: String?
    /// Bumped by every seek the tick sees: the outer page is rebuilt for the new moment.
    private(set) var generation = 0
    /// The fold, handed over by the multiview's view (`run(fold:)`); the app keeps one for good.
    private(set) var fold: FoldState?

    @ObservationIgnored let gate: ExperimentGate
    @ObservationIgnored let timing: TimingController
    @ObservationIgnored let radio: RadioController
    @ObservationIgnored let companion: CompanionController
    @ObservationIgnored let companionSettings: CompanionSettings
    @ObservationIgnored private(set) weak var multiview: MultiviewController?

    /// `tentOuterSeen`, read once: true once an outer screen connected, false once a multiview
    /// went by without one, nil before either.
    @ObservationIgnored private var outerSeen: Bool?
    /// Outer scenes connected now (one, in practice).
    @ObservationIgnored private var outerScenes = 0
    /// When the current stretch of an open multiview in book or laptop without the outer screen
    /// began; nil outside one.
    @ObservationIgnored private var waitingSince: ContinuousClock.Instant?
    /// The multiview's seek count at the last tick.
    @ObservationIgnored private var lastSeek: Int?
    /// `radioSurface` is registered with the radio now.
    @ObservationIgnored private var surfaceShown = false

    init(gate: ExperimentGate, multiview: MultiviewController, timing: TimingController, radio: RadioController,
         companion: CompanionController, companionSettings: CompanionSettings) {
        self.gate = gate
        self.multiview = multiview
        self.timing = timing
        self.radio = radio
        self.companion = companion
        self.companionSettings = companionSettings
        state = gate.settings.tentState
        outerSeen = gate.settings.tentOuterSeen
        Self.current = self
    }

    /// Made in `AppModel.init`: "Two-audience tent" in Settings › Experiments, whose row says when
    /// the outer screen isn't offered.
    static func registered(gate: ExperimentGate, multiview: MultiviewController, timing: TimingController,
                           radio: RadioController, companion: CompanionController,
                           companionSettings: CompanionSettings) -> TentController {
        let tent = TentController(gate: gate, multiview: multiview, timing: timing, radio: radio,
                                  companion: companion, companionSettings: companionSettings)
        gate.register(.tent, note: { [weak tent] in tent?.note })
        return tent
    }

    // MARK: What it shows

    /// The switch (what the app delegate reads as a scene connects).
    var isEnabled: Bool {
        gate.isOn(.tent)
    }

    /// The posture as DuoCore takes it; unknown before the fold is handed over.
    var posture: Multiview.Posture {
        let posture = fold?.posture ?? .unknown
        return Multiview.Posture(rawValue: posture.rawValue) ?? .unknown
    }

    /// The switch on, book or laptop, and the outer screen connected.
    var active: Bool {
        TentPlan.isActive(switchOn: isEnabled, posture: posture, outerConnected: outerConnected)
    }

    /// The outer screen shows a page: active, with a multiview open (its main player, its
    /// timing). Black otherwise.
    var showing: Bool {
        active && multiview?.isPresented == true
    }

    /// The multiview's main feed's player (slot 0), observed through the multiview: it follows ⟳,
    /// a tap and a corner cut. Nil while it loads.
    var mainPlayer: AVPlayer? {
        guard let multiview, let first = multiview.slots.first, let id = first?.id else { return nil }
        return multiview.player(for: id)
    }

    /// The row's line once a multiview went by without the outer screen.
    var note: String? {
        outerSeen == false ? TentText.notOffered : nil
    }

    // MARK: The outer screen

    /// The tent's scene connected: the outer screen is offered, for good.
    func connected() {
        outerScenes += 1
        if !outerConnected { outerConnected = true }
        waitingSince = nil
        if outerSeen != true {
            outerSeen = true
            gate.settings.tentOuterSeen = true
        }
        gate.setNote(nil, for: .tent)
    }

    func disconnected() {
        outerScenes = max(outerScenes - 1, 0)
        if outerScenes == 0, outerConnected { outerConnected = false }
        updateSurface()
    }

    // MARK: The panel's steps

    /// The outer page up (Picture, Radio, Gap) or down; it stays put at either end.
    func step(page up: Bool) {
        guard isEnabled else { return }
        state = TentPlan.page(state, up: up)
        updateSurface()
    }

    /// The next or previous driver in race order at picture time, from the one shown.
    func step(driver forward: Bool) {
        guard isEnabled else { return }
        let order = order(at: timing.pictureTime)
        let favourite = favourite
        let from = TentState(page: state.page, driver: TentPlan.shownDriver(state, favourite: favourite, order: order))
        state = TentPlan.driver(from, forward: forward, order: order)
        let next = TentPlan.shownDriver(state, favourite: favourite, order: order)
        if shown != next { shown = next }
    }

    // MARK: The tick

    /// While the multiview shows with the switch on (its view's task): hands over the fold, then
    /// ticks until cancelled. The panel and the wait go with the multiview.
    func run(fold: FoldState) async {
        if self.fold !== fold { self.fold = fold }
        lastSeek = nil
        waitingSince = nil
        while !Task.isCancelled {
            tick(now: .now)
            do {
                try await Task.sleep(for: Self.tickInterval)
            } catch {
                break
            }
        }
        waitingSince = nil
        lastSeek = nil
        if panelShown { panelShown = false }
        if shown != nil { shown = nil }
        setSurface(false)
    }

    /// One tick at `now`.
    func tick(now: ContinuousClock.Instant) {
        updateSurface()
        guard isEnabled, let multiview else {
            waitingSince = nil
            if shown != nil { shown = nil }
            return
        }
        checkOffered(now: now, presented: multiview.isPresented)
        // A seek, scrub or jump: the driver read for the moment before goes now, before anything
        // else is read.
        let seek = multiview.seekGeneration
        if seek != lastSeek {
            if lastSeek != nil { generation &+= 1 }
            lastSeek = seek
            if shown != nil { shown = nil }
        }
        // Read only where it is seen: the outer screen or the panel.
        guard outerConnected || panelShown else {
            if shown != nil { shown = nil }
            return
        }
        let next = TentPlan.shownDriver(state, favourite: favourite, order: order(at: timing.pictureTime))
        if shown != next { shown = next }
    }

    /// The outer Radio page's surface: registered while it shows, dropped otherwise.
    private func updateSurface() {
        setSurface(showing && state.page == .radio)
    }

    private func setSurface(_ shown: Bool) {
        guard surfaceShown != shown else { return }
        surfaceShown = shown
        radio.setSurface(Self.radioSurface, shown: shown)
    }

    /// A multiview open in book or laptop, the outer screen never seen: after
    /// `notOfferedAfterSeconds` of it, it isn't offered. Any break starts the wait again.
    private func checkOffered(now: ContinuousClock.Instant, presented: Bool) {
        guard outerSeen == nil, presented, !outerConnected, posture == .book || posture == .laptop else {
            waitingSince = nil
            return
        }
        guard let since = waitingSince else {
            waitingSince = now
            return
        }
        guard now - since >= .seconds(TentPlan.notOfferedAfterSeconds) else { return }
        waitingSince = nil
        outerSeen = false
        gate.settings.tentOuterSeen = false
        gate.setNote(TentText.notOffered, for: .tent)
    }

    // MARK: Reading at picture time

    /// The race order at `t` (by racing number before there is a picture time); empty without a
    /// session.
    private func order(at t: UTCms?) -> [String] {
        guard let session = timing.loadedSession else { return [] }
        return ClosedPager.raceOrder(at: t ?? .min, session: session)
    }

    /// Your driver's racing number in this session, as the closed pager reads it.
    private var favourite: String? {
        guard let session = timing.loadedSession else { return nil }
        return timing.favouriteDriverName.flatMap { Tower.carNumber(forDriver: $0, in: session) }
    }
}
