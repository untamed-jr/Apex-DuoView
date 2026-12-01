import AVFoundation
import Foundation
import UIKit

/// Then and Now's second player: the classic race, a clear HLS replay from `PlayCoordinator.playBeside`,
/// played beside the session's own player. It owns its picture (`surface`, a player layer), so
/// the same layer shows whether the pane is a layout region or a sheet.
///
/// It reports to `ThenAndNowController` (and so to `BesideCheck`) only what can mean F1 TV refused
/// two videos at once (F8):
/// - `onStop`: the item failed, or ended; once;
/// - `stalledSeconds(now:)`: how long it has been stalled. Only after it played (initial
///   buffering, and the buffering after a seek, are not stalls) and only while it should play.
///
/// The stream URL is never logged or shown.
@MainActor
final class ClassicPlayer {
    let player: AVPlayer
    /// The picture, kept here so it survives the pane moving between a region and a sheet.
    let surface: PlayerSurfaceView
    /// The item failed or ended. Called once, never after `stop()`.
    var onStop: (@MainActor () -> Void)?

    /// It should be playing (not paused here).
    private(set) var wantsPlay = true
    private let item: AVPlayerItem
    /// It played since the start or the last seek: a wait after that is a stall.
    private var hasPlayed = false
    /// When the running stall began (system uptime); nil while not stalled.
    private var stallStart: TimeInterval?
    private var stopped = false
    private var statusObservation: NSKeyValueObservation?
    private var timeControlObservation: NSKeyValueObservation?
    private var tokens: [NSObjectProtocol] = []

    init(url: URL) {
        let item = AVPlayerItem(url: url)
        self.item = item
        player = AVPlayer(playerItem: item)
        // Silent until the controller hands it the sound.
        player.isMuted = true
        // The classic stays on the phone: AirPlay is the session's player's.
        player.allowsExternalPlayback = false
        let view = PlayerSurfaceView()
        view.backgroundColor = .black
        // Touches go to the pane's controls above.
        view.isUserInteractionEnabled = false
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        surface = view
        observe()
        player.play()
    }

    isolated deinit {
        removeObservers()
    }

    /// Where the classic is, in its own seconds (0 until known).
    var seconds: Double {
        let now = player.currentTime()
        return now.isNumeric ? max(now.seconds, 0) : 0
    }

    /// The video's length in seconds; nil until known.
    var duration: Double? {
        let length = item.duration
        guard length.isNumeric, !length.isIndefinite, length.seconds > 0 else { return nil }
        return length.seconds
    }

    func seek(toSeconds seconds: Double) {
        guard !stopped, seconds.isFinite else { return }
        var target = max(seconds, 0)
        if let duration { target = min(target, duration) }
        // The buffering a seek brings is not a stall.
        hasPlayed = false
        stallStart = nil
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600),
                    toleranceBefore: CMTime(value: 1, timescale: 2),
                    toleranceAfter: CMTime(value: 1, timescale: 2))
    }

    func setMuted(_ muted: Bool) {
        if player.isMuted != muted { player.isMuted = muted }
    }

    /// Plays at normal speed.
    func play() {
        guard !stopped else { return }
        wantsPlay = true
        player.play()
    }

    func pause() {
        guard !stopped else { return }
        wantsPlay = false
        stallStart = nil
        player.pause()
    }

    /// Stops for good: no more reports, the picture goes.
    func stop() {
        guard !stopped else { return }
        stopped = true
        onStop = nil
        removeObservers()
        player.pause()
        player.replaceCurrentItem(with: nil)
        surface.playerLayer.player = nil
    }

    /// How long the classic has been stalled at `now` (system uptime), in seconds; nil while it
    /// isn't. Initial buffering and a seek's buffering don't count, nor a pause.
    func stalledSeconds(now: TimeInterval) -> Double? {
        guard !stopped, wantsPlay, let stallStart else { return nil }
        return max(now - stallStart, 0)
    }

    // MARK: Observing

    private func observe() {
        // The callbacks may arrive on any thread: they carry nothing, hop to the main actor, and
        // read the player there.
        statusObservation = item.observe(\.status, options: [.new]) { @Sendable [weak self] _, _ in
            Task { @MainActor [weak self] in self?.statusChanged() }
        }
        timeControlObservation = player.observe(\.timeControlStatus, options: [.new]) { @Sendable [weak self] _, _ in
            Task { @MainActor [weak self] in self?.timeControlChanged() }
        }
        let center = NotificationCenter.default
        tokens.append(center.addObserver(
            forName: AVPlayerItem.failedToPlayToEndTimeNotification, object: item, queue: .main
        ) { @Sendable [weak self] _ in
            Task { @MainActor [weak self] in self?.report() }
        })
        tokens.append(center.addObserver(
            forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main
        ) { @Sendable [weak self] _ in
            Task { @MainActor [weak self] in self?.report() }
        })
    }

    private func removeObservers() {
        statusObservation?.invalidate()
        statusObservation = nil
        timeControlObservation?.invalidate()
        timeControlObservation = nil
        for token in tokens { NotificationCenter.default.removeObserver(token) }
        tokens = []
    }

    private func statusChanged() {
        guard !stopped, item.status == .failed else { return }
        report()
    }

    private func timeControlChanged() {
        guard !stopped else { return }
        switch player.timeControlStatus {
        case .playing:
            hasPlayed = true
            stallStart = nil
        case .waitingToPlayAtSpecifiedRate:
            if hasPlayed, wantsPlay, stallStart == nil { stallStart = ProcessInfo.processInfo.systemUptime }
        case .paused:
            stallStart = nil
        @unknown default:
            stallStart = nil
        }
    }

    /// A failed or ended item, once.
    private func report() {
        guard !stopped, let onStop else { return }
        self.onStop = nil
        onStop()
    }
}
