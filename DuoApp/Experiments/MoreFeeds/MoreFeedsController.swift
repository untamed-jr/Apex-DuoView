import Foundation
import Multiview
import Observation

/// E25 More feeds: with Settings › Experiments › "More than four feeds" on, a multiview opened
/// afterwards has up to nine slots (`LayoutEngine.wideMaxFeeds`). Made by `AppModel`, which hands
/// it to the multiview (`MultiviewController.moreFeeds`); the multiview reads `slotCount` once, as
/// it opens, so a switch flipped meanwhile counts from the next one.
/// - The heat guard: while a multiview opened with more than four slots is open (`start` to
///   `stop`), DuoCore's `WideFeedGuard` reads iOS's thermal state when it changes and every 10 s.
///   From "serious" on it allows four feeds: the filled slots after the fourth stop showing
///   pictures (`MultiviewController.freezeExtra`) and `warm` is true (`HeatNote`), until the phone
///   has been "fair" or "nominal" for 2 minutes. The 10 s step also re-applies the hold, so
///   nothing the viewer does in between brings those feeds back. The guard's reading lasts the
///   app's run, so reopening a multiview never skips the wait.
/// - Feeds 5 to 9 ask for a smaller picture on a small tile (`resolution`).
/// - With the switch off nothing here runs: no timer, no observer (a multiview opens with four).
@MainActor
@Observable
final class MoreFeedsController {
    /// How often the guard steps, whatever the thermal notifications do (its 2-minute wait needs it).
    static let stepInterval: Duration = .seconds(10)
    /// Settings' "Pretend the phone is warm": this long.
    static let pretendSeconds: TimeInterval = 180

    @ObservationIgnored let gate: ExperimentGate
    /// The guard allows four feeds: the open multiview shows four pictures.
    private(set) var warm = false
    /// Debug: until then the guard reads "serious" whatever iOS says (the simulator never warms).
    var pretendWarmUntil: Date?

    /// The multiview the guard holds slots in, while it runs.
    @ObservationIgnored private weak var multiview: MultiviewController?
    /// The phone's heat, kept for the app's run: closing and reopening a multiview never skips the
    /// 2-minute wait.
    @ObservationIgnored private var heatGuard = WideFeedGuard()
    @ObservationIgnored private var stepTask: Task<Void, Never>?
    @ObservationIgnored private var thermalToken: NSObjectProtocol?
    /// Each tile's width in points, by channel id, as its tile reports it (0: hidden). Kept across
    /// multiviews: a tile reopened at the same size doesn't report again.
    @ObservationIgnored private var tileWidths: [Int: Double] = [:]

    init(gate: ExperimentGate) {
        self.gate = gate
    }

    /// The slots a multiview opened now has: nine with the switch on, else four.
    var slotCount: Int {
        gate.isOn(.moreFeeds) ? LayoutEngine.wideMaxFeeds : MultiviewController.baseSlotCount
    }

    // MARK: The heat guard

    /// A multiview opened with more than four slots: the guard runs for it (its heat reading goes on
    /// from the last multiview's).
    func start(_ multiview: MultiviewController) {
        stop()
        self.multiview = multiview
        // Delivered on the main queue.
        thermalToken = NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main
        ) { @Sendable [weak self] _ in
            MainActor.assumeIsolated { self?.step() }
        }
        stepTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: Self.stepInterval)
                } catch {
                    return
                }
                guard let self else { return }
                self.step()
            }
        }
        step()
    }

    /// The multiview closed (or opens another session): the guard stops. The multiview lets go
    /// of its own hold.
    func stop() {
        stepTask?.cancel()
        stepTask = nil
        if let thermalToken { NotificationCenter.default.removeObserver(thermalToken) }
        thermalToken = nil
        multiview = nil
        if warm { warm = false }
    }

    /// Settings › Experiments › More: "Pretend the phone is warm" for 3 minutes, at once.
    func pretendWarm() {
        pretendWarmUntil = Date().addingTimeInterval(Self.pretendSeconds)
        step()
    }

    /// One reading: the guard's allowance, held against the multiview's own slot count (so a
    /// switch turned off meanwhile changes nothing until it closes).
    private func step() {
        guard let multiview else { return }
        if let until = pretendWarmUntil, Date() >= until { pretendWarmUntil = nil }
        let heat = pretendWarmUntil != nil ? DeviceHeat.serious : Self.heat(ProcessInfo.processInfo.thermalState)
        let allowed = heatGuard.step(heat: heat, now: ProcessInfo.processInfo.systemUptime)
        let from = allowed < multiview.slotCount ? allowed : nil
        if warm != (from != nil) { warm = from != nil }
        multiview.freezeExtra(from: from)
    }

    /// iOS's thermal state as the guard reads it. A state iOS adds later counts as warm.
    static func heat(_ state: ProcessInfo.ThermalState) -> DeviceHeat {
        switch state {
        case .nominal: return .nominal
        case .fair: return .fair
        case .serious: return .serious
        case .critical: return .critical
        @unknown default: return .serious
        }
    }

    // MARK: Picture size

    /// A tile's width in points (0 while the layout hides it), before the multiview sets its size.
    func noteTile(width: Double, for channelId: Int) {
        tileWidths[channelId] = width
    }

    /// The most a feed on a tile this wide asks for: 640 × 360 under 320 pt, else no cap (nil).
    func maxResolution(tileWidth: Double) -> CGSize? {
        WideFeedGuard.maxResolution(tileWidth: tileWidth).map { CGSize(width: $0.width, height: $0.height) }
    }

    /// The picture size a non-main feed asks for (`current`: its tile's own cap), capped by
    /// `maxResolution` for feeds 5 to 9 (slot 4 and up). A tile not yet measured counts as small.
    func resolution(_ current: CGSize, slot: Int, channelId: Int) -> CGSize {
        guard slot >= MultiviewController.baseSlotCount,
              let cap = maxResolution(tileWidth: tileWidths[channelId] ?? 0) else { return current }
        // `.zero` asks for no cap at all.
        guard current.width > 0, current.height > 0 else { return cap }
        return CGSize(width: min(current.width, cap.width), height: min(current.height, cap.height))
    }
}

/// E25 More feeds: ⟳'s options and the tiles above four feeds, from DuoCore's wide layouts. The
/// multiview asks only when it opened with more than four slots and shows more than four feeds.
enum MoreFeedsLayout {
    /// The remembered wide layout when it is one of the posture's, else its first.
    static func option(saved: String?, posture: Multiview.Posture, feedCount: Int) -> String {
        let all = options(posture: posture, feedCount: feedCount)
        if let saved, all.contains(saved) { return saved }
        return all[0]
    }

    /// The posture's wide layouts, default first.
    static func options(posture: Multiview.Posture, feedCount: Int) -> [String] {
        LayoutEngine.wideOptionIDs(posture: posture, feedCount: feedCount)
    }

    /// The wide layouts that fit this layout area: ⟳ cycles through these.
    static func usable(input: MultiviewLayoutInput, feedCount: Int) -> [String] {
        LayoutEngine.wideUsableOptionIDs(screen: input.screen, foldFrame: input.foldFrame, posture: input.posture,
                                         feedCount: feedCount)
    }

    /// One frame per feed, in the layout area's own space (feeds past nine hidden under the main one).
    static func frames(input: MultiviewLayoutInput, feedCount: Int, optionID: String) -> [TileFrame] {
        LayoutEngine.wideFrames(screen: input.screen, foldFrame: input.foldFrame, posture: input.posture,
                                feedCount: feedCount, optionID: optionID)
    }
}
