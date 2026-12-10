import Foundation
import LiveTiming
import Multiview
import Observation

/// B8-WX Weather: the multiview's Weather panel (air and track temperature, humidity, wind, rain,
/// with trend arrows from the last 10 minutes of picture time) and the rain note "Rain at the
/// track", on the open and the closed phone and over the single player. Made by `AppModel`
/// (`registered`); the multiview's top bar shows `WeatherButton`, its overlay the panel
/// (`WeatherPanelLayer`), and both players' top stacks `RainNoteLayer`.
///
/// - Every 250 ms while a player shows a `RainNoteLayer` (`watchPicture`), at picture time `t`:
///   - a seek, scrub or jump of the attached player (`PlaybackHost.seekGeneration`): the note
///     and the panel's reading go at once, before anything else is read, and that tick and the
///     next count as a seek (the clock may still read the old time);
///   - `RainWatch.step`: the rain start the picture just reached in normal play, if any, brings
///     the note (and, with Settings › Haptics on, the yellow flag's two soft taps); the note goes
///     12 s of picture time after the reading, at a step back before it, or when tapped away;
///   - with the panel open, `WeatherSeries.at(t)`: nothing after `t` is read.
/// - The session is read for it while it watches (`setShowpieceReader("weather")`), so a live
///   session keeps being rebuilt. Nothing is stored; the panel's place is saved as the other
///   floating panels' (`TimingSettings.setPanelFrame`, "weather").
/// - Switched off: no tick, no note, no button, no panel.
@MainActor
@Observable
final class WeatherController {
    static let tickInterval: Duration = .milliseconds(250)
    /// Ticks after a changed seek count that still count as a seek (as the companion's).
    static let seekTicks = 2
    static let readerID = "weather"

    /// The Weather panel is open (the top bar's "Weather").
    private(set) var panelShown = false
    /// The weather at picture time, while the panel is open; nil before the first reading.
    private(set) var reading: WeatherReading?
    /// The rain note shows: the reading's time of the rain start it is for.
    private(set) var rainNote: UTCms?
    /// True from a seek's clear until reading starts again: the views then remove without a fade,
    /// so nothing from before the seek stays readable past the tick that cleared it.
    private(set) var seekCleared = false

    @ObservationIgnored let gate: FeatureGate
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private let companion: CompanionSettings
    @ObservationIgnored private let haptics: HapticsPlayer
    @ObservationIgnored private var readers = 0
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var watch = RainWatch()
    @ObservationIgnored private var lastSeek: Int?
    @ObservationIgnored private var seekTicksLeft = 0
    @ObservationIgnored private var sessionPath: String?

    init(gate: FeatureGate, timing: TimingController, companion: CompanionSettings, haptics: HapticsPlayer) {
        self.gate = gate
        self.timing = timing
        self.companion = companion
        self.haptics = haptics
    }

    isolated deinit {
        tickTask?.cancel()
    }

    /// Made in `AppModel`: "Weather" in Settings › New in beta 8.
    static func registered(
        gate: FeatureGate, timing: TimingController, companion: CompanionSettings, haptics: HapticsPlayer
    ) -> WeatherController {
        let weather = WeatherController(gate: gate, timing: timing, companion: companion, haptics: haptics)
        gate.register(.weather)
        gate.onChange(.weather) { [weak weather] on in weather?.switched(on) }
        return weather
    }

    private func switched(_ on: Bool) {
        if on {
            if readers > 0 { startTicking() }
        } else {
            stopTicking()
            if panelShown { panelShown = false }
        }
    }

    // MARK: The panel and the note

    func togglePanel() {
        panelShown.toggle()
        if !panelShown, reading != nil { reading = nil }
        if panelShown { tick() }
    }

    func hidePanel() {
        guard panelShown else { return }
        panelShown = false
        if reading != nil { reading = nil }
    }

    /// The note tapped away.
    func dismissNote() {
        if rainNote != nil { rainNote = nil }
    }

    // MARK: Watching

    /// A player's note layer, for as long as it shows (its `.task`): the tick runs while one does.
    func watchPicture() async {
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
        guard tickTask == nil, gate.isOn(.weather) else { return }
        forgetPicture()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                do {
                    try await Task.sleep(for: WeatherController.tickInterval)
                } catch {
                    return
                }
            }
        }
    }

    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
        timing.setShowpieceReader(Self.readerID, reading: false)
        forgetPicture()
    }

    /// The note, the reading and the watch's baseline go: nothing read for one moment stays for
    /// another.
    private func forgetPicture() {
        watch = RainWatch()
        lastSeek = nil
        seekTicksLeft = 0
        if rainNote != nil { rainNote = nil }
        if reading != nil { reading = nil }
    }

    // MARK: The tick

    private func tick() {
        guard tickTask != nil, gate.isOn(.weather) else { return }
        // Read again each tick: the timing forgets its readers when it detaches.
        timing.setShowpieceReader(Self.readerID, reading: true)
        guard let session = timing.loadedSession, timing.attachedToPlayer, !timing.timingHidden else {
            forgetPicture()
            sessionPath = nil
            return
        }
        if session.info.path != sessionPath {
            sessionPath = session.info.path
            forgetPicture()
        }
        // A seek, scrub or jump: what was read for the moment before goes now.
        let generation = timing.hostSeekGeneration
        if let lastSeek, lastSeek != generation {
            seekTicksLeft = Self.seekTicks
            if !seekCleared { seekCleared = true }
            if rainNote != nil { rainNote = nil }
            if reading != nil { reading = nil }
        }
        lastSeek = generation
        guard let t = timing.pictureTime else { return }
        let motion: PictureMotion = seekTicksLeft > 0 ? .seek : .play
        if seekTicksLeft > 0 { seekTicksLeft -= 1 }
        if motion == .play, seekCleared { seekCleared = false }
        let series = session.header.conditions
        if let start = watch.step(to: t, motion: motion, series: series) {
            rainNote = start
            if companion.haptics { haptics.play(.yellow) }
        }
        if let start = rainNote, !RainWatch.noteShows(start: start, at: t) { rainNote = nil }
        let next = panelShown && motion == .play ? series.at(t) : nil
        if reading != next { reading = next }
    }
}
