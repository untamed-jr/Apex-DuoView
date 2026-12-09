import F1TV
import Foundation
import LiveTiming
import Multiview
import Observation

/// E26 Watch This Corner: the viewer picks a corner, and the multiview's main tile cuts to the
/// onboard of each car as it reaches it. Made by `AppModel` (`registered`); the multiview's
/// controls show its button while `available`, its picker sheet and its chip.
///
/// - `start` remembers the corner for the circuit (`ExperimentSettings.setCorner`), keeps the slot
///   order, and ticks at 5 Hz (`CornerWatch.tickHz`). Each tick, at picture time `t`:
///   - a seek, scrub or jump of the multiview (`PlaybackHost.seekGeneration`'s convention): the
///     series, the director and the line go at once, before anything else is read, and no cut
///     comes until the series are built again for the new `t`;
///   - each onboard's `DistanceSeries` is extended off the main actor to the data's reach at `t`
///     (`extended`), and adopted only if the count is unchanged and `t` is not later than
///     picture time then;
///   - `CornerWatch.approaches` at `t`, then `CornerDirector.step` with the onboards that can be
///     cut to (`MultiviewController.canCornerCut`, the cut's own rule); a car is cut to with
///     `MultiviewController.cornerCut` and the line reads "{CODE} into Turn {n}{letter}".
///   - Before the first cut, and after every reset, the line is "Waiting for a car at Turn …".
///     When the director lets the shown car go with no other to show, that car stays on the main
///     tile and the line stays.
/// - Picture time stepping back by up to 1 s without a seek (the main feed changing at a cut,
///   level with the old one only within the multiview's sync) is waited out: nothing is read until
///   picture time is back where the series were built for. Further back starts again.
/// - `stop` (the chip's Stop, leaving the multiview, the switch going off, another session, the
///   corner no longer available, or a layout that places its own onboards: Mirror Lap, Rivals,
///   Race Engineer, the Logbook)
///   ends the cuts, then puts the slots back in the order they had (`cornerRestore`) unless
///   something else changed them meanwhile (a swap, the feeds editor).
/// - With the switch off nothing here runs: no button, no tick.
@MainActor
@Observable
final class CornerController {
    /// The director's tick (`CornerWatch.tickHz`): a seek clears what was read within it.
    static let tickInterval: Duration = .seconds(1 / CornerWatch.tickHz)
    /// Picture time stepping back by at most this, without a seek, is waited out; further back
    /// starts the reading again.
    static let stepBackWaitMs: Int64 = 1_000

    /// The corner being watched; nil while not running.
    private(set) var corner: Corner?
    /// The chip's first line: "HAM into Turn 3", or "Waiting for a car at Turn 3"; nil while not
    /// running.
    private(set) var line: String?
    /// The corner picker's sheet is up.
    var picking = false

    @ObservationIgnored let gate: ExperimentGate
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private weak var multiview: MultiviewController?

    /// The slots' channel ids at the start, put back by `stop`.
    @ObservationIgnored private var savedOrder: [Int?]?
    /// The slots' channel ids as the start or the last cut left them.
    @ObservationIgnored private var expected: [Int?]?
    /// Nothing but the cuts has moved the slots since the start.
    @ObservationIgnored private var ownOrder = true
    /// The session the cuts run in (`TimingSessionInfo.path`).
    @ObservationIgnored private var sessionPath: String?
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    /// The multiview's seek count at the last tick.
    @ObservationIgnored private var lastSeek: Int?
    @ObservationIgnored private var director = CornerDirector()

    /// The lap, and the map values it was made from.
    @ObservationIgnored private var lap: (source: GeometrySource, geometry: LapGeometry)?
    /// Each onboard's series, by racing number, extended to the data's reach at `builtFor`.
    @ObservationIgnored private var series: [String: DistanceSeries] = [:]
    @ObservationIgnored private var builtFor: UTCms?
    @ObservationIgnored private var buildTask: Task<Void, Never>?
    /// Bumped by every build and every reset: a build that answers late is dropped.
    @ObservationIgnored private var buildCount = 0

    private struct GeometrySource: Equatable {
        var outline: [TrackPoint]
        var startIndex: Int
        var forward: Bool
    }

    init(gate: ExperimentGate, timing: TimingController, multiview: MultiviewController) {
        self.gate = gate
        self.timing = timing
        self.multiview = multiview
    }

    isolated deinit {
        tickTask?.cancel()
        buildTask?.cancel()
    }

    /// Made in `AppModel`: "Watch This Corner" in Settings › Experiments, whose row says what the
    /// cuts need (`settingsNote`).
    static func registered(gate: ExperimentGate, timing: TimingController,
                           multiview: MultiviewController) -> CornerController {
        let corner = CornerController(gate: gate, timing: timing, multiview: multiview)
        gate.register(.watchThisCorner, note: { [weak corner] in corner?.settingsNote })
        return corner
    }

    // MARK: What it offers

    /// The button shows: the switch on, an open multiview with its timing loaded, a circuit map
    /// with its start/finish line and at least one numbered corner, at least two onboards in the
    /// slots, and no layout that places its own onboards (Mirror Lap, Rivals, Race Engineer's
    /// console and the Logbook, which keep their own onboard on top).
    var available: Bool {
        guard hasWhatCutsNeed, let multiview else { return false }
        return !multiview.mirrorShown && !multiview.rivalsShown && multiview.mirrorHold == nil && !multiview.onboardOnTop
    }

    /// The switch on, an open multiview with its timing loaded, the circuit map with its
    /// start/finish line and numbered corners, and at least two onboards in the slots: all but
    /// the layouts that place their own onboards.
    private var hasWhatCutsNeed: Bool {
        guard gate.isOn(.watchThisCorner), timing.hasTiming, let multiview, multiview.isPresented,
              let map = timing.map, map.startIndex != nil, map.geometry.outline.count >= 4,
              !map.corners.isEmpty else { return false }
        return Self.onboards(in: multiview.slots).count >= 2
    }

    /// Settings' row line. Settings never opens over a multiview, so with none open (on or off)
    /// it says what the cuts need (`CornerText.needs`). With one open without the map or the
    /// onboards the cuts need, the spec's "not available for this session" line. None while only a
    /// layout that places its own onboards hides the button: the line would give the wrong reason.
    var settingsNote: String? {
        guard multiview?.isPresented == true else { return CornerText.needs }
        guard gate.isOn(.watchThisCorner), !hasWhatCutsNeed else { return nil }
        return CornerText.notAvailable
    }

    /// The circuit's corners for the picker: the default first (the one remembered for this
    /// circuit, else Turn 1), then the rest by number and letter.
    var choices: [Corner] {
        guard let map = timing.map else { return [] }
        let circuit = Self.circuit(map)
        let all = CornerWatch.corners(circuit)
        guard let first = CornerWatch.defaultCorner(circuit, remembered: remembered) else { return all }
        return [first] + all.filter { $0 != first }
    }

    private var remembered: CornerChoice? {
        timing.circuitKeyForSettings.flatMap { gate.settings.corner(circuitKey: $0) }
    }

    /// The map as DuoCore's corner rules take it: its outline and numbered corners.
    static func circuit(_ map: TrackMap) -> Circuit {
        Circuit(outline: map.geometry.outline, corners: map.corners, marshalSectors: [], rotationDegrees: 0)
    }

    /// The onboards in the slots: channel id by racing number (as the series key it). An onboard
    /// without a racing number is left out.
    static func onboards(in slots: [Channel?]) -> [String: Int] {
        var out: [String: Int] = [:]
        for case let channel? in slots where channel.isOnboard {
            guard let number = channel.racingNumber, let id = channel.id else { continue }
            out[String(number)] = id
        }
        return out
    }

    // MARK: Running

    /// Watches `c` (remembered for this circuit). From the start, the slot order is kept for Stop;
    /// another corner while running keeps it and starts the director again.
    func start(_ c: Corner) {
        guard available, let multiview else { return }
        if let key = timing.circuitKeyForSettings { gate.settings.setCorner(CornerChoice(c), circuitKey: key) }
        guard corner == nil else {
            corner = c
            restartDirector()
            return
        }
        let order = multiview.slots.map { $0?.id }
        savedOrder = order
        expected = order
        ownOrder = true
        sessionPath = timing.loadedSession?.info.path
        lastSeek = multiview.seekGeneration
        corner = c
        restart()
        tickTask?.cancel()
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
        tick()
    }

    /// Ends the cuts, then puts the slots back in the order they had at the start, unless
    /// something other than a cut moved them since.
    func stop() {
        guard corner != nil else { return }
        tickTask?.cancel()
        tickTask = nil
        let order = savedOrder
        let own = ownOrder && multiview.map { $0.slots.map { $0?.id } == expected } == true
        corner = nil
        line = nil
        picking = false
        savedOrder = nil
        expected = nil
        sessionPath = nil
        lastSeek = nil
        forgetReading()
        lap = nil
        if own, let order, let multiview { multiview.cornerRestore(order) }
    }

    /// A seek, a long step back, a new lap: the series and the director start again, and the line
    /// waits for the next cut (it names a car read at the old picture time). The tile stays.
    private func restart() {
        forgetReading()
        restartDirector()
    }

    private func restartDirector() {
        director = CornerDirector()
        guard let corner else { return }
        let waiting = CornerText.waiting(CornerChoice(corner))
        if line != waiting { line = waiting }
    }

    private func forgetReading() {
        buildTask?.cancel()
        buildTask = nil
        buildCount &+= 1
        series = [:]
        builtFor = nil
        director = CornerDirector()
    }

    // MARK: The tick

    private func tick() {
        guard corner != nil else { return }
        guard let multiview, available, timing.loadedSession?.info.path == sessionPath else {
            stop()
            return
        }
        // A seek, scrub or jump: what was read for the moment before goes now, before anything else.
        let generation = multiview.seekGeneration
        if generation != lastSeek {
            lastSeek = generation
            restart()
            return
        }
        // Something other than a cut moved the slots (a swap, the editor): Stop leaves them.
        let ids = multiview.slots.map { $0?.id }
        if ids != expected {
            ownOrder = false
            expected = ids
        }
        guard buildTask == nil, let t = timing.pictureTime, let session = timing.loadedSession,
              let geometry = lapGeometry() else { return }
        if let builtFor, t <= builtFor {
            // Paused (nothing new), or a step back: waited out, or started again when long.
            if builtFor - t > Self.stepBackWaitMs { restart() }
            return
        }
        let cars = Self.onboards(in: multiview.slots).keys.sorted()
        let kept = series
        buildCount &+= 1
        let count = buildCount
        buildTask = Task { [weak self] in
            let built = await Task.detached(priority: .userInitiated) {
                Self.extended(kept, cars: cars, session: session, lap: geometry, at: t)
            }.value
            self?.adopt(built, at: t, session: session, generation: generation, count: count)
        }
    }

    /// The series built for `t` come in: kept only if nothing reset meanwhile, the seek count is
    /// the one they were built under, and `t` isn't later than picture time now. Then the
    /// director steps at `t`.
    private func adopt(_ built: [String: DistanceSeries], at t: UTCms, session: LoadedSession,
                       generation: Int, count: Int) {
        guard count == buildCount else { return }
        buildTask = nil
        guard let corner, let multiview, let geometry = lap?.geometry, multiview.seekGeneration == generation,
              generation == lastSeek, let now = timing.pictureTime, t <= now else { return }
        series = built
        builtFor = t
        // Something other than a cut moved the slots while this was built (a swap by hand, the
        // editor): Stop leaves them, as the tick would have found.
        let ids = multiview.slots.map { $0?.id }
        if ids != expected {
            ownOrder = false
            expected = ids
        }
        let onboards = Self.onboards(in: multiview.slots)
        let cuttable = Set(onboards.filter { multiview.canCornerCut(toChannel: $0.value) }.keys)
        let approaches = CornerWatch.approaches(
            at: t, corner: CornerWatch.fraction(of: corner, lap: geometry), lap: geometry, series: built,
            session: session)
        guard let car = director.step(at: t, approaches: approaches, onboards: cuttable),
              let id = onboards[car] else { return }
        multiview.cornerCut(toChannel: id)
        guard multiview.slots[0]?.id == id else {
            // Refused after all (a refresh, an error): the director tries again from scratch.
            director = CornerDirector()
            return
        }
        expected = multiview.slots.map { $0?.id }
        let code = session.drivers[car]?.tla ?? ""
        line = CornerText.into(tla: code.isEmpty ? car : code, corner: CornerChoice(corner))
    }

    /// The lap from the timing's map (its outline, start/finish line and direction), as Mirror Lap
    /// makes it; made again when any of them changes (a live map gaining its line), which starts
    /// the reading again.
    private func lapGeometry() -> LapGeometry? {
        guard let map = timing.map, let start = map.startIndex else { return nil }
        let source = GeometrySource(outline: map.geometry.outline, startIndex: start, forward: map.forward)
        if let lap, lap.source == source { return lap.geometry }
        guard let made = LapGeometry(outline: source.outline, startIndex: start, forward: source.forward) else {
            lap = nil
            return nil
        }
        if lap != nil { restart() }
        lap = (source: source, geometry: made)
        return made
    }

    // MARK: The series

    // A copy of the per-car build and extend in `MirrorLapController.buildSeries`, bounded at `t`.
    /// Each car's series extended to the data's reach at `t`: up to its first position sample after
    /// `t`, the one `distance(at: t)` interpolates towards (at most `CarTrack.maxGapMs` on), and
    /// no further. Off the main actor. A car not in `kept` is built from the start.
    nonisolated static func extended(_ kept: [String: DistanceSeries], cars: [String], session: LoadedSession,
                                     lap: LapGeometry, at t: UTCms) -> [String: DistanceSeries] {
        var out: [String: DistanceSeries] = [:]
        for car in cars {
            guard let track = session.positions.cars[car] else { continue }
            let upTo = reach(track.times, at: t)
            if var one = kept[car] {
                one.extend(car: car, session: session, lap: lap, upTo: upTo)
                out[car] = one
            } else {
                out[car] = DistanceSeries.build(car: car, session: session, lap: lap, upTo: upTo)
            }
        }
        return out
    }

    /// The first sample time after `t` when it is at most `CarTrack.maxGapMs` on, else `t`.
    nonisolated static func reach(_ times: [UTCms], at t: UTCms) -> UTCms {
        var lo = 0
        var hi = times.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if times[mid] <= t { lo = mid + 1 } else { hi = mid }
        }
        guard lo < times.count, times[lo] - t <= CarTrack.maxGapMs else { return t }
        return times[lo]
    }
}
