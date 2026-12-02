import CoreMotion
import Foundation
import LiveTiming
import Multiview
import Observation

/// EKB The Kitchen Board starts by itself: stand the phone half-open like a book on a table while a
/// session plays, and after 15 s still beta.6's board opens over the video; pick the phone up and
/// a board this opened closes. Made by `AppModel` (`registered`, in `BoardAutoMorePage.swift`).
/// The root's one `// EKB hook` calls `evaluate` whenever its inputs change (the switch, the fold's
/// posture, which player shows, the timing's status, whether a board shows and whether the app
/// is active) and hands over the root's fold.
///
/// - **Motion** (CoreMotion device motion at 10 Hz, one `CMMotionManager`, made on first use) runs
///   only while the switch is on, the app is active, a player's cover shows with a loaded session
///   and the posture is book. The moment any of that stops holding, motion stops and DuoCore's
///   `StandingDetector` starts again. With the switch off it is never started. With no device
///   motion available nothing happens, and no note says so. Device motion asks no permission;
///   nothing else is read and nothing is stored.
/// - The handler, on its own serial queue, copies gravity and the timestamp (seconds since boot:
///   monotonic, never wall time) and hops to the main actor. There a sample from an earlier run, or
///   one older than the last, is dropped, so the detector never sees time go back.
/// - **Stood up:** the board opens over the player that shows (`openBoardWithVideo(host:)`), only
///   while no board or lamp is up and the viewer didn't close one by hand during this standing.
///   It is remembered as opened here (`openedByMe`).
/// - **Picked up** (the detector's `.pickedUp`, or the posture leaving book): closes the board only
///   when this opened it and it still shows with that video. A board opened with the button is
///   never closed here.
/// - **Picked up through an interruption:** every stop starts the detector again, so it can't see
///   a pick-up until a new stand. The gravity at a real stand (`standRef`) is kept instead: while
///   a board this opened shows, or a hand close holds, a real reading of a later run more than
///   `StandingDetector.pickedUpDelta` from it on any axis is a pick-up.
/// - **Closed by hand:** `openedByMe` clears, and nothing opens again until the phone is picked up
///   (or the posture leaves book) and stood again. A board the standing controller closed itself
///   because the timing went (`timing.status == .idle`) holds nothing.
/// - **Pretend** (the More page, `pretend()`): the next time motion could run, still upright
///   samples (0, −1, 0) are fed in its place for 16 s (`pretendUntil`). An armed Pretend lapses
///   after 5 minutes (`pretendArmSeconds`, on uptime). When the 16 s are over, the detector starts
///   again on real motion.
@MainActor
@Observable
final class BoardAutoStartController {
    /// Motion at 10 Hz.
    static let sampleInterval: TimeInterval = 0.1
    /// "Pretend the phone is standing" feeds still samples this long: past the 15 s stand.
    static let pretendSeconds: TimeInterval = 16
    /// An armed Pretend that hasn't run lapses after this long (system uptime).
    static let pretendArmSeconds: TimeInterval = 300

    /// What the root's hook watches; `evaluate` runs on every change.
    struct Inputs: Equatable {
        enum Shown: Equatable { case none, player, multiview }
        var posture: Posture
        var shown: Shown
        /// Watched for the loaded session, which isn't observed itself.
        var timing: TimingStatus
        /// A board with a video shows (it opened or closed).
        var board: Bool
        /// The scene is active.
        var active: Bool
    }

    /// "Pretend the phone is standing" was asked for: the next time motion could run, still
    /// samples are fed in its place.
    private(set) var pretendArmed = false
    /// While still samples are fed: when they stop (system uptime, monotonic).
    private(set) var pretendUntil: TimeInterval?

    @ObservationIgnored let gate: ExperimentGate
    @ObservationIgnored private let standing: StandingController
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private let playback: PlayerController
    @ObservationIgnored private let multiview: MultiviewController
    /// The root's fold, handed over by `evaluate`.
    @ObservationIgnored private weak var fold: FoldState?

    @ObservationIgnored private var detector = StandingDetector()
    /// The app's one motion manager, made the first time motion starts.
    @ObservationIgnored private var manager: CMMotionManager?
    /// The handler's queue: one sample at a time, in order.
    @ObservationIgnored private let queue: OperationQueue = {
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        return queue
    }()
    /// Device motion updates are on.
    @ObservationIgnored private var motionRunning = false
    @ObservationIgnored private var pretendTask: Task<Void, Never>?
    /// Bumped by every start and stop: a sample from an earlier run is dropped.
    @ObservationIgnored private var run = 0
    /// The last sample's time in this run.
    @ObservationIgnored private var lastAt: TimeInterval?
    /// The last `evaluate` said motion may run.
    @ObservationIgnored private var canRun = false
    /// The board this opened, over this player; nil when this opened none that still shows.
    @ObservationIgnored private var openedOver: ObjectIdentifier?
    /// The viewer closed this standing's board by hand: nothing opens until the phone is picked up.
    @ObservationIgnored private var heldClosed = false
    /// The gravity at the last stand from real motion, and the run it came in: a later run's real
    /// reading this far from it is a pick-up the restarted detector can't see.
    @ObservationIgnored private var standRef: (sample: MotionSample, run: Int)?
    /// Lapses an armed Pretend that hasn't run.
    @ObservationIgnored private var armTask: Task<Void, Never>?

    /// A board this opened shows.
    var openedByMe: Bool { openedOver != nil }

    init(gate: ExperimentGate, standing: StandingController, timing: TimingController,
         playback: PlayerController, multiview: MultiviewController) {
        self.gate = gate
        self.standing = standing
        self.timing = timing
        self.playback = playback
        self.multiview = multiview
    }

    isolated deinit {
        pretendTask?.cancel()
        armTask?.cancel()
        if motionRunning { manager?.stopDeviceMotionUpdates() }
    }

    // MARK: The hook

    /// The root's inputs now (read with the switch on only).
    func inputs(fold: FoldState, active: Bool) -> Inputs {
        let shown: Inputs.Shown = playback.isPresented ? .player : multiview.isPresented ? .multiview : .none
        return Inputs(posture: fold.posture, shown: shown, timing: timing.status,
                      board: standing.mode == .boardWithVideo, active: active)
    }

    /// Called on every change of the root's inputs; nil: the switch is off. Motion runs only while
    /// the switch is on, the app is active, a player shows a loaded session and the posture is
    /// book; otherwise it stops and the detector starts again. The posture leaving book is a
    /// pick-up.
    func evaluate(_ inputs: Inputs?, fold: FoldState) {
        self.fold = fold
        guard let inputs, gate.isOn(.boardAutoStart) else {
            switchedOff()
            return
        }
        noteBoardGone()
        if inputs.posture != .book { pickedUp() }
        canRun = inputs.active && inputs.posture == .book && conditionsHold
        if canRun { start() } else { stop() }
    }

    /// The switch on, a player's cover showing a loaded session, book: what motion needs besides
    /// the app being active.
    private var conditionsHold: Bool {
        gate.isOn(.boardAutoStart) && host != nil && timing.loadedSession != nil && fold?.posture == .book
    }

    /// The player whose cover shows, if any.
    private var host: (any BoardVideoHost)? {
        if playback.isPresented { return playback }
        if multiview.isPresented { return multiview }
        return nil
    }

    // MARK: Pretend

    /// Settings › Experiments › More: "Pretend the phone is standing". Nothing while the switch is
    /// off or a pretend is already asked for or running.
    func pretend() {
        guard gate.isOn(.boardAutoStart), !pretendArmed, pretendUntil == nil else { return }
        pretendArmed = true
        let until = ProcessInfo.processInfo.systemUptime + Self.pretendArmSeconds
        armTask = Task { [weak self] in
            // On uptime: a phone asleep meanwhile doesn't count, so wait again for what is left.
            while !Task.isCancelled {
                let left = until - ProcessInfo.processInfo.systemUptime
                guard left > 0 else { break }
                do {
                    try await Task.sleep(for: .milliseconds(Int((left * 1000).rounded(.up))))
                } catch {
                    return
                }
            }
            // Cancelled (used, or switched off) before its first wait: it has nothing to disarm,
            // and must not disarm a Pretend armed after it.
            guard !Task.isCancelled else { return }
            self?.disarm()
        }
        // Motion may run now (it can't while Settings shows): the still samples take its place.
        if canRun {
            stop()
            start()
        }
    }

    /// An armed Pretend lapses, or is used or switched off: the button is offered again.
    private func disarm() {
        armTask?.cancel()
        armTask = nil
        if pretendArmed { pretendArmed = false }
    }

    // MARK: Motion

    private func start() {
        guard !motionRunning, pretendTask == nil else { return }
        if pretendArmed {
            startPretend()
            return
        }
        let manager = manager ?? CMMotionManager()
        self.manager = manager
        guard manager.isDeviceMotionAvailable else { return }
        run &+= 1
        lastAt = nil
        motionRunning = true
        manager.deviceMotionUpdateInterval = Self.sampleInterval
        manager.startDeviceMotionUpdates(to: queue, withHandler: Self.handler(for: self, run: run))
    }

    /// The motion handler: nonisolated, it copies gravity and the timestamp, then hops to the main
    /// actor.
    private nonisolated static func handler(for controller: BoardAutoStartController,
                                            run: Int) -> CMDeviceMotionHandler {
        { @Sendable [weak controller] motion, _ in
            guard let motion else { return }
            let sample = MotionSample(at: motion.timestamp, x: motion.gravity.x, y: motion.gravity.y,
                                      z: motion.gravity.z)
            Task { @MainActor [weak controller] in
                controller?.receive(sample, run: run, real: true)
            }
        }
    }

    private func startPretend() {
        disarm()
        run &+= 1
        lastAt = nil
        let mine = run
        let until = ProcessInfo.processInfo.systemUptime + Self.pretendSeconds
        pretendUntil = until
        pretendTask = Task { [weak self] in
            while !Task.isCancelled {
                let now = ProcessInfo.processInfo.systemUptime
                guard now < until else { break }
                self?.receive(MotionSample(at: now, x: 0, y: -1, z: 0), run: mine, real: false)
                do {
                    try await Task.sleep(for: .milliseconds(Int(Self.sampleInterval * 1000)))
                } catch {
                    return
                }
            }
            self?.pretendEnded(run: mine)
        }
    }

    /// The 16 s are over: the detector starts again on real motion, if motion may still run.
    private func pretendEnded(run mine: Int) {
        guard run == mine, pretendTask != nil else { return }
        stop()
        if canRun, conditionsHold { start() }
    }

    /// Motion (or the still samples) off, and the detector started again. A board this opened stays
    /// remembered: a real reading far from the stand's gravity (`standRef`), a pick-up after the next
    /// standing, or the posture leaving book, still closes it.
    private func stop() {
        if motionRunning {
            manager?.stopDeviceMotionUpdates()
            motionRunning = false
        }
        if let pretendTask {
            pretendTask.cancel()
            self.pretendTask = nil
        }
        if pretendUntil != nil { pretendUntil = nil }
        run &+= 1
        lastAt = nil
        detector.reset()
    }

    private func switchedOff() {
        canRun = false
        stop()
        disarm()
        // A board this opened stays up, as one opened with the button.
        openedOver = nil
        heldClosed = false
        standRef = nil
    }

    // MARK: Samples

    /// One sample, on the main actor (`real`: from device motion, not Pretend): dropped when from
    /// an earlier run or older than the last; motion stops when its conditions no longer hold (the
    /// loaded session gone).
    private func receive(_ sample: MotionSample, run mine: Int, real: Bool) {
        guard mine == run, motionRunning || pretendTask != nil else { return }
        if let lastAt, sample.at < lastAt { return }
        lastAt = sample.at
        guard conditionsHold else {
            canRun = false
            stop()
            return
        }
        noteBoardGone()
        // A pick-up the restarted detector can't see: a later run's real reading far from the stand.
        if real, let ref = standRef, ref.run != run, openedOver != nil || heldClosed,
           Self.moved(sample, from: ref.sample) {
            pickedUp()
        }
        // The app's posture as DuoCore's (the same cases).
        let posture = fold?.posture ?? .unknown
        let corePosture = Multiview.Posture(rawValue: posture.rawValue) ?? .unknown
        switch detector.step(posture: corePosture, hingeAngle: fold?.hingeAngle, sample: sample) {
        case .stoodUp?:
            // Only a real stand is kept: Pretend's gravity isn't where the phone is.
            standRef = real ? (sample, run) : nil
            stoodUp()
        case .pickedUp?: pickedUp()
        case nil: break
        }
    }

    private func stoodUp() {
        guard standing.mode == .off, !heldClosed, let host else { return }
        standing.openBoardWithVideo(host: host)
        if standing.covers(ObjectIdentifier(host)) { openedOver = ObjectIdentifier(host) }
    }

    /// Picked up: a board this opened closes if it still shows with its video; the hold of a hand
    /// close is over.
    private func pickedUp() {
        heldClosed = false
        standRef = nil
        guard let over = openedOver else { return }
        openedOver = nil
        if standing.covers(over) { standing.close() }
    }

    /// The board this opened is gone. Closed while its player still shows: by hand (its Close), so
    /// nothing opens again until a pick-up. The detector keeps its stand, so its pick-up still comes.
    /// The standing controller closes it itself when the timing goes (`.idle`): no hold then.
    private func noteBoardGone() {
        guard let over = openedOver, !standing.covers(over) else { return }
        openedOver = nil
        if timing.status != .idle, host.map({ ObjectIdentifier($0) }) == over { heldClosed = true }
    }

    /// Any component more than `StandingDetector.pickedUpDelta` from the stand's.
    private static func moved(_ s: MotionSample, from ref: MotionSample) -> Bool {
        abs(s.x - ref.x) > StandingDetector.pickedUpDelta || abs(s.y - ref.y) > StandingDetector.pickedUpDelta
            || abs(s.z - ref.z) > StandingDetector.pickedUpDelta
    }
}
