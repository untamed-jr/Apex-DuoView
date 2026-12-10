import AVFoundation
import Multiview
import Observation

/// B8-TV TV and Duo: with an AirPlay route, the multiview's main feed plays on the TV and the Duo
/// keeps the other tiles, the map, the timing and the radio. Made by `AppModel` (`registered`) and
/// held by the multiview (`MultiviewController.tv`), whose `applyRole` lets only the main feed's
/// player go to the TV (`TVRoute.allowsExternal`) while the switch is on.
///
/// - While a multiview is open, it reads the main feed's player four times a second
///   (`isExternalPlaybackActive`, as `PlayerTransport` reads the single player's): `onTV` drives the
///   main tile's "On your TV" note and the AirPlay chip's lit icon.
/// - When the TV takes a main feed that isn't the one heard, the sound moves to it once
///   (`TVHandover`), so the TV plays the main feed's sound; the other tiles stay muted as today.
/// - While the main feed is on the TV and AirPlay passes no program date, the timing's clock takes
///   one kept from the feed's last dated reading (`clock`, `TVDateKeeper`), so the tower, the radio
///   and the Island stay with the TV's picture.
/// - Switched off: every feed's player may go to the TV again, as in beta 7 (AVPlayer's default),
///   and nothing here runs.
@MainActor
@Observable
final class TVAndDuoController {
    static let tickInterval: Duration = .milliseconds(250)

    /// The multiview's main feed plays on the TV.
    private(set) var onTV = false

    @ObservationIgnored let gate: FeatureGate
    @ObservationIgnored private weak var multiview: MultiviewController?
    @ObservationIgnored private var handover = TVHandover()
    @ObservationIgnored private var dates = TVDateKeeper()
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    /// Bumped by every observation pass, so a stale one's `onChange` does nothing.
    @ObservationIgnored private var watchToken = 0

    private init(gate: FeatureGate, multiview: MultiviewController) {
        self.gate = gate
        self.multiview = multiview
    }

    /// Registers the feature and returns its controller, watching the multiview open and close
    /// while on.
    static func registered(gate: FeatureGate, multiview: MultiviewController) -> TVAndDuoController {
        let tv = TVAndDuoController(gate: gate, multiview: multiview)
        gate.register(.tvAndDuo)
        gate.onChange(.tvAndDuo) { [weak tv] on in tv?.switched(on: on) }
        if gate.isOn(.tvAndDuo) { tv.watchPresented() }
        return tv
    }

    isolated deinit {
        tickTask?.cancel()
    }

    /// Whether a feed's player may play on the TV (the multiview's `applyRole` asks while on).
    func allowsExternal(channelId: Int) -> Bool {
        TVRoute.allowsExternal(channelId: channelId, main: multiview?.slots.first.flatMap { $0?.id })
    }

    /// The main feed's clock for the timing (the multiview's `timingClock` asks while on): its date
    /// as read, or, while its player plays on the TV (`external`, read there and then) and AirPlay
    /// passes no date, one kept from its last dated reading (`TVDateKeeper`).
    func clock(date: Date?, seconds: Double, channelId: Int, stream: ObjectIdentifier, content: Int?, external: Bool)
        -> (programDate: Date?, playerSeconds: Double)
    {
        let filled = dates.date(
            read: date, playerSeconds: seconds, channelId: channelId, stream: stream, content: content,
            onTV: external)
        return (programDate: filled, playerSeconds: seconds)
    }

    private func switched(on: Bool) {
        if on {
            applyToPlayers()
            watchPresented()
        } else {
            watchToken &+= 1
            stopTicking()
            // Beta 7: every feed may go to the TV (AVPlayer's default).
            for id in channelIds { multiview?.player(for: id)?.allowsExternalPlayback = true }
        }
    }

    /// Ticks while a multiview is open (observed), until the switch goes off.
    private func watchPresented() {
        guard gate.isOn(.tvAndDuo), let multiview else { return }
        watchToken &+= 1
        let token = watchToken
        let presented = withObservationTracking {
            multiview.isPresented
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.watchToken == token else { return }
                self.watchPresented()
            }
        }
        if presented { startTicking() } else { stopTicking() }
    }

    private func startTicking() {
        guard tickTask == nil else { return }
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                try? await Task.sleep(for: Self.tickInterval)
            }
        }
    }

    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
        handover.reset()
        dates.reset()
        if onTV { onTV = false }
    }

    private func tick() {
        guard gate.isOn(.tvAndDuo), let multiview, multiview.isPresented else { return }
        let main = multiview.slots.first.flatMap { $0?.id }
        let external = main.flatMap { multiview.player(for: $0) }?.isExternalPlaybackActive ?? false
        if handover.read(main: main, onTV: external, audio: multiview.audioChannelId), let main {
            multiview.setAudio(channelId: main)
        }
        if onTV != handover.onTV { onTV = handover.onTV }
        // Every tile's dated reading, so the feed a swap sends to the TV has its offset already.
        for id in channelIds {
            guard let player = multiview.player(for: id), let item = player.currentItem else { continue }
            let now = item.currentTime()
            dates.note(
                read: item.currentDate(), playerSeconds: now.isNumeric ? now.seconds : .nan, channelId: id,
                stream: ObjectIdentifier(item))
        }
    }

    /// The switch came on with a multiview open: only its main feed may go to the TV from now.
    private func applyToPlayers() {
        for id in channelIds { multiview?.player(for: id)?.allowsExternalPlayback = allowsExternal(channelId: id) }
    }

    private var channelIds: [Int] {
        multiview?.slots.compactMap { $0?.id } ?? []
    }
}
