import F1TV
import Foundation
import LiveTiming
import Multiview
import Observation

/// B8-DIR Auto director: while a race plays in the multiview, it finds battles in the timing at
/// picture time and offers one at a time in a chip at the top ("Battle for P4: NOR and PIA, 0.6 s.
/// Show onboards?"). It never switches by itself: a tap on the chip puts the pair's onboards in the
/// two least-recently-used tiles (`DirectorPlacement`); its ✕ rests that pair for 5 minutes. Made
/// by `AppModel` (`registered`); the multiview's top stack shows `DirectorChip`.
///
/// - Every 250 ms while the chip's layer shows (`watchPicture`): a seek, scrub or jump of the
///   multiview (`PlaybackHost.seekGeneration`) takes the offer away at once, before anything else
///   is read, and that tick and the next count as a seek (`DirectorCoach` forgets what it decided
///   at later picture times). Once a second otherwise: `BattleWatch.battles` at picture time, your
///   driver's first (Settings › Multiview › My driver), then `DirectorCoach.step` (one offer at a
///   time, at most one new offer a minute, none during the first lap or under a safety car, a VSC
///   or a red flag).
/// - Unavailable for a moment (a layout that places its own onboards opened and closed, Watch This
///   Corner running (`otherDirectorRuns`), an error, live catch-up, picture in picture, the chip's
///   layer gone): the offer goes, but the rests and the minute's spacing stay. They go with the multiview closing or another session.
/// - Offered only in a race, with the timing loaded, in a multiview that isn't in picture in
///   picture, has no error, and has no layout placing its own onboards (Mirror Lap, Rivals, Race
///   Engineer's console and the Logbook, as Watch This Corner); and only a pair whose onboards
///   both exist in the session and can be placed (not both on screen already).
/// - "Least recently used": each feed's last use is when it came into the slots, became the main
///   feed or took the sound, noted at every tick from the multiview opening; nothing is stored.
/// - The session is read for it while it watches (`setShowpieceReader("director")`), so a live
///   session keeps being rebuilt.
/// - Switched off: no tick, no chip, no offer.
@MainActor
@Observable
final class DirectorController {
    static let tickInterval: Duration = .milliseconds(250)
    /// Battles are read on every this many ticks (once a second).
    static let readEvery = 4
    /// Ticks after a changed seek count that still count as a seek (as the companion's).
    static let seekTicks = 2
    static let readerID = "director"
    /// The slots the offer may fill: the multiview's own four (a data layout's, too).
    static let usableSlots = MultiviewController.baseSlotCount

    /// The chip's line while an offer stands; nil otherwise.
    private(set) var line: String?
    /// True from a seek's clear until reading starts again: the views then remove without a fade,
    /// so nothing from before the seek stays readable past the tick that cleared it.
    private(set) var seekCleared = false

    @ObservationIgnored let gate: FeatureGate
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private weak var multiview: MultiviewController?
    @ObservationIgnored private var coach = DirectorCoach()
    @ObservationIgnored private var readers = 0
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var wake = 0
    @ObservationIgnored private var lastSeek: Int?
    @ObservationIgnored private var seekTicksLeft = 0
    @ObservationIgnored private var sessionPath: String?
    /// Another director is cutting the multiview (Watch This Corner, set by `AppModel`): no offer
    /// stands meanwhile, so the two never move the tiles at once. Read at every tick.
    @ObservationIgnored var otherDirectorRuns: @MainActor () -> Bool = { false }
    /// Each feed's last use, by channel id, and the slots, main feed and sound at the last tick.
    @ObservationIgnored private var lastUsed: [Int: Date] = [:]
    @ObservationIgnored private var seenIDs: Set<Int> = []
    @ObservationIgnored private var seenMain: Int?
    @ObservationIgnored private var seenAudio: Int?

    init(gate: FeatureGate, timing: TimingController, multiview: MultiviewController) {
        self.gate = gate
        self.timing = timing
        self.multiview = multiview
    }

    isolated deinit {
        tickTask?.cancel()
    }

    /// Made in `AppModel`: "Auto director" in Settings › New in beta 8.
    static func registered(gate: FeatureGate, timing: TimingController, multiview: MultiviewController)
        -> DirectorController
    {
        let director = DirectorController(gate: gate, timing: timing, multiview: multiview)
        gate.register(.director)
        gate.onChange(.director) { [weak director] on in director?.switched(on) }
        return director
    }

    private func switched(_ on: Bool) {
        if on {
            if readers > 0 { startTicking() }
        } else {
            stopTicking()
        }
    }

    // MARK: The chip's buttons

    /// The chip tapped: the pair's onboards go in the two least-recently-used tiles, and the
    /// pair rests for 5 minutes (it is on screen).
    func accept() {
        guard let offer = coach.offer, let multiview, let t = timing.pictureTime, let cars = Self.cars(offer.pair)
        else { return }
        let steps = DirectorPlacement.place(
            cars: cars, slots: multiview.slots, channels: multiview.channels,
            audioChannelId: multiview.audioChannelId, usable: Self.usableSlots, lastUsed: lastUsed)
        for step in steps { multiview.setFeed(step.channel, at: step.slot) }
        coach.accepted(at: t)
        publish(nil)
    }

    /// The chip's ✕: this pair isn't offered again for 5 minutes of picture time.
    func dismiss() {
        guard let t = timing.pictureTime else { return }
        coach.dismiss(at: t)
        publish(nil)
    }

    // MARK: Watching

    /// The chip's layer, for as long as the multiview shows it (its `.task`): the tick runs while
    /// one does.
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
        guard tickTask == nil, gate.isOn(.director) else { return }
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                do {
                    try await Task.sleep(for: DirectorController.tickInterval)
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
        if multiview?.isPresented == true {
            pause()
        } else {
            forget()
            forgetUse()
        }
    }

    /// The offer goes; the coach's rests and the minute's spacing stay.
    private func pause() {
        coach.withdraw()
        lastSeek = nil
        seekTicksLeft = 0
        wake = 0
        publish(nil)
    }

    /// Everything goes: the multiview closed, or another session.
    private func forget() {
        sessionPath = nil
        coach.reset()
        lastSeek = nil
        seekTicksLeft = 0
        wake = 0
        publish(nil)
    }

    // MARK: The tick

    /// Offers can stand: the switch on, a race in a multiview with its timing, no picture in
    /// picture or error, no layout that places its own onboards, and no Watch This Corner running.
    private var available: Bool {
        guard gate.isOn(.director), let multiview, multiview.isPresented, !multiview.isInPictureInPicture,
            multiview.errorText == nil, timing.hasTiming, !timing.timingHidden,
            timing.loadedSession?.info.isRace == true
        else { return false }
        return !multiview.mirrorShown && !multiview.rivalsShown && multiview.mirrorHold == nil
            && !multiview.onboardOnTop && !otherDirectorRuns()
    }

    private func tick() {
        guard tickTask != nil else { return }
        noteUse()
        guard available, let session = timing.loadedSession, let multiview else {
            timing.setShowpieceReader(Self.readerID, reading: false)
            if multiview?.isPresented == true { pause() } else { forget() }
            return
        }
        // Read again each tick: the timing forgets its readers when it detaches.
        timing.setShowpieceReader(Self.readerID, reading: true)
        if session.info.path != sessionPath {
            forget()
            sessionPath = session.info.path
        }
        // A seek, scrub or jump: the offer goes now, even while the clock has no time.
        let generation = multiview.seekGeneration
        if let lastSeek, lastSeek != generation {
            seekTicksLeft = Self.seekTicks
            if !seekCleared { seekCleared = true }
            coach.withdraw()
            publish(nil)
        }
        lastSeek = generation
        guard let t = timing.pictureTime else { return }
        if seekTicksLeft > 0 {
            seekTicksLeft -= 1
            coach.step(at: t, motion: .seek, battles: [], quiet: true) { _ in false }
            publish(nil)
            wake = 0
            return
        }
        if seekCleared { seekCleared = false }
        wake &+= 1
        guard wake % Self.readEvery == 1 else { return }
        let favourite = timing.favouriteDriverName.flatMap { Tower.carNumber(forDriver: $0, in: session) }
        let battles = BattleWatch.ranked(BattleWatch.battles(at: t, session: session), favourite: favourite)
        let quiet = BattleWatch.quiet(at: t, session: session)
        let slots = multiview.slots
        let channels = multiview.channels
        let audio = multiview.audioChannelId
        let used = lastUsed
        let offer = coach.step(at: t, motion: .play, battles: battles, quiet: quiet) { pair in
            guard let cars = Self.cars(pair) else { return false }
            return DirectorPlacement.offerable(
                cars: cars, slots: slots, channels: channels, audioChannelId: audio, usable: Self.usableSlots,
                lastUsed: used)
        }
        publish(offer, drivers: session.drivers)
    }

    private func publish(_ offer: BattleCandidate?, drivers: [String: DriverInfo] = [:]) {
        let next = offer.map { offer in
            DirectorText.offer(
                position: offer.position, front: Self.code(offer.pair.front, drivers),
                back: Self.code(offer.pair.back, drivers), gapMs: offer.gapMs)
        }
        if line != next { line = next }
    }

    /// The car's three-letter code, or its number.
    private static func code(_ number: String, _ drivers: [String: DriverInfo]) -> String {
        let tla = drivers[number]?.tla ?? ""
        return tla.isEmpty ? number : tla
    }

    /// The pair's racing numbers as the feeds' (whole numbers); nil otherwise.
    private static func cars(_ pair: BattlePair) -> [Int]? {
        guard let front = Int(pair.front), let back = Int(pair.back) else { return nil }
        return [front, back]
    }

    // MARK: Least recently used

    /// Notes each feed's use since the last tick: new to the slots, made the main feed, or given
    /// the sound. Forgotten when the multiview closes.
    private func noteUse() {
        guard let multiview, multiview.isPresented else {
            forgetUse()
            return
        }
        let now = Date()
        let ids = multiview.slots.map { $0?.id }
        let present = Set(ids.compactMap { $0 })
        for id in present where !seenIDs.contains(id) { lastUsed[id] = now }
        if let main = ids.first ?? nil, main != seenMain { lastUsed[main] = now }
        if let audio = multiview.audioChannelId, audio != seenAudio { lastUsed[audio] = now }
        seenIDs = present
        seenMain = ids.first ?? nil
        seenAudio = multiview.audioChannelId
        lastUsed = lastUsed.filter { present.contains($0.key) }
    }

    private func forgetUse() {
        lastUsed = [:]
        seenIDs = []
        seenMain = nil
        seenAudio = nil
    }
}
