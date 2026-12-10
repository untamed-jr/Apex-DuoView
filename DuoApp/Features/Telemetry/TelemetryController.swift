import Foundation
import LiveTiming
import Multiview
import Observation

/// B8-TEL Car telemetry: the strips under the onboards showing (the multiview's onboard tiles, the
/// single player's onboard), one per car, at picture time. Made by `AppModel` (`registered`); the
/// tiles and the single player show `TelemetryTileStrip` and `TelemetryPlayerStrip`.
///
/// - The cars are the onboards the attached player reports to the timing (`setCardFeeds`, the
///   same as the driver cards), a hidden card's included: while the switch is on, the timing
///   downloads (or, live, keeps) their car data even with every card hidden
///   (`TimingController.setTelemetryReading`). The car data follows Settings' "Speed readouts on
///   mobile data" as the cards' does: off on an expensive connection, there is none, and no strip.
/// - Every 250 ms while a strip's view shows (`read`): each car's strip at picture time
///   (`Telemetry.strip`: its latest sample at or before it, hidden when that is over 2 s old).
/// - A seek, scrub or jump (`PlaybackHost.seekGeneration`): every strip goes at the first tick
///   that sees it, before anything is read, so nothing from before the seek stays over 250 ms;
///   nothing is read for one more tick (`seekTicks`, as the companion's), while the picture clock
///   may still read the moment before.
///   Nothing shows while the timing hides itself (`timingHidden`). Nothing is stored.
/// - Switched off: no tick, no strips, and the timing reads car data only for the cards that
///   show, as in beta.7.
@MainActor
@Observable
final class TelemetryController {
    static let tickInterval: Duration = .milliseconds(250)
    /// Ticks after a seek with no strips: the picture clock can lag the seek by a tick.
    static let seekTicks = 2

    /// The strips at picture time, by racing number; a car with none shows nothing.
    private(set) var strips: [String: TelemetryStrip] = [:]

    @ObservationIgnored let gate: FeatureGate
    @ObservationIgnored private let timing: TimingController
    /// The strip views showing now: the tick runs while there is one.
    @ObservationIgnored private var readers = 0
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    /// The attached player's seek count at the last tick.
    @ObservationIgnored private var lastSeek: Int?
    @ObservationIgnored private var seekTicksLeft = 0
    /// Channel 45 was seen moving this session (as the console's light): it stays "Aero".
    @ObservationIgnored private var aeroSeen = false
    @ObservationIgnored private var sessionPath: String?

    init(gate: FeatureGate, timing: TimingController) {
        self.gate = gate
        self.timing = timing
    }

    isolated deinit {
        tickTask?.cancel()
    }

    /// Made in `AppModel`: "Car telemetry" in Settings › New in beta 8.
    static func registered(gate: FeatureGate, timing: TimingController) -> TelemetryController {
        let telemetry = TelemetryController(gate: gate, timing: timing)
        gate.register(.telemetry)
        timing.setTelemetryReading(gate.isOn(.telemetry))
        gate.onChange(.telemetry) { [weak telemetry] on in telemetry?.switched(on) }
        return telemetry
    }

    private func switched(_ on: Bool) {
        timing.setTelemetryReading(on)
        if on, readers > 0 {
            startTicking()
        } else if !on {
            stopTicking()
        }
    }

    /// A strip's view, for as long as it shows (its `.task`): the tick runs while one does.
    func read() async {
        readers += 1
        startTicking()
        while !Task.isCancelled {
            do {
                try await Task.sleep(for: .seconds(3600))
            } catch {
                break
            }
        }
        readers -= 1
        if readers == 0 { stopTicking() }
    }

    private func startTicking() {
        guard tickTask == nil, gate.isOn(.telemetry) else { return }
        lastSeek = nil
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                do {
                    try await Task.sleep(for: TelemetryController.tickInterval)
                } catch {
                    return
                }
            }
        }
    }

    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
        lastSeek = nil
        seekTicksLeft = 0
        clear()
    }

    private func clear() {
        if !strips.isEmpty { strips = [:] }
    }

    // MARK: The tick

    private func tick() {
        guard gate.isOn(.telemetry), !timing.timingHidden, let session = timing.loadedSession,
            let t = timing.pictureTime
        else {
            clear()
            return
        }
        // A seek, scrub or jump: what was read for the moment before goes now; reading starts
        // again once the picture clock has caught up.
        let generation = timing.hostSeekGeneration
        if generation != lastSeek {
            lastSeek = generation
            seekTicksLeft = Self.seekTicks
        }
        if seekTicksLeft > 0 {
            seekTicksLeft -= 1
            clear()
            return
        }
        if session.info.path != sessionPath {
            sessionPath = session.info.path
            aeroSeen = false
        }
        var next: [String: TelemetryStrip] = [:]
        for car in Set(timing.telemetryFeeds.values) {
            let samples = timing.telemetrySamples(car, around: t)
            var meaning = Channel45Meaning.of(year: session.info.year, samples: [car: samples])
            if meaning == .activeAero { aeroSeen = true }
            if aeroSeen, meaning == .absent { meaning = .activeAero }
            if let strip = Telemetry.strip(at: t, samples: samples, channel45: meaning) { next[car] = strip }
        }
        if strips != next { strips = next }
    }
}
