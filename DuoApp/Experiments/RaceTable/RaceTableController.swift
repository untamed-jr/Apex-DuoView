import CoreGraphics
import F1TV
import Foundation
import LiveTiming
import Multiview
import Observation

/// E12 Race Table: the phone open flat on a table between two people at its short ends. Slots 0
/// and 1 show, each in its own half of the screen, the left half turned a quarter turn clockwise
/// and the right one a quarter turn the other way, so each faces its viewer (DuoCore's
/// `LayoutEngine.raceTable`). Made by `AppModel`, which the multiview reaches through its own weak
/// `raceTable`.
///
/// - Offered as ⟳'s last layout in flat, with the switch on, two to four feeds and room for both
///   halves (`options`). Above four feeds only the wide layouts are offered. The choice is stored
///   as any layout choice is; `keeps` lets the multiview read it back. One that doesn't fit now
///   shows the posture's default, and one stored while the switch is off is never read back.
/// - Each half has a strip (`RaceTableHalfOverlay`): its car, read at picture time `t` only
///   ("{CODE} P{n} · {gap} to {CODE}", `RaceTableText.strip`, from `Tower.rows` and
///   `GapPair.reading` at `t`), else the feed's name; and two buttons:
///   - "Change car": that half's car becomes the next one in the running order at picture time
///     with an onboard in the session (never the other half's), put in place by Rivals'
///     per-screen tap-a-car rules (`RivalsSlots.step`: never in place of the other half's feed or
///     the feed with the sound) over the first four slots only, so it never puts a feed past them;
///     a feed added keeps the table for the new count, as a data layout keeps itself. (With nine
///     slots, a feed already past the fourth and an empty spot among the first four, filling that
///     spot makes five feeds, and the wide layouts take over, as with E25's data layouts.)
///   - "Sound here": the multiview's own move-sound path (`setAudio`).
/// - `run` ticks every `tickInterval` while the table shows (its overlay's task): a seek, scrub or
///   jump (`PlaybackHost.seekGeneration`) clears the strips first, then they are read again,
///   synchronously, at the new picture time, and kept only if no seek came between and that time
///   is not later than picture time.
/// - A car that can't take its half at once (a live feed whose PLAY hasn't answered, or a feed the
///   multiview didn't put in a slot) is tried again each tick, never thawing paused feeds, and
///   dropped after a seek, scrub or jump or picture time going back before the tap (`picks`), so
///   a car picked from the running order at a later moment never lands.
/// - The two cars are remembered (`ExperimentSettings.raceTablePair`) once a car is on its half,
///   and put back on the halves each time the table comes up, once the session's feeds are known.
/// - With the switch off nothing here is asked or runs: ⟳'s list and every tile are beta.6's.
@MainActor
@Observable
final class RaceTableController {
    /// The feed counts it is offered for.
    static let feedCounts = 2...4
    /// The strips' tick: a seek clears what was read before it within this.
    static let tickInterval: Duration = .milliseconds(250)

    /// Each half's strip, by slot, read at picture time; empty while the table isn't showing.
    private(set) var strips: [Int: RaceTableStrip] = [:]

    @ObservationIgnored let gate: ExperimentGate
    @ObservationIgnored let timing: TimingController
    @ObservationIgnored private(set) weak var multiview: MultiviewController?

    /// The slots of the halves' tiles while the table shows (`run`).
    @ObservationIgnored private var shown: (left: Int, right: Int)?
    /// Bumped by every `run`: a run that ends after the next one began leaves it alone.
    @ObservationIgnored private var runCount = 0
    /// The multiview's seek count at the last tick.
    @ObservationIgnored private var lastSeek: Int?
    /// The remembered pair still to be put on the halves (it waits for the session's feeds).
    @ObservationIgnored private var placesRemembered = false
    /// Cars on their way to a half (by side, 0 left): a live feed's PLAY hadn't answered, so it
    /// couldn't take the main spot yet, or its feed couldn't be put in a slot (no link, a
    /// refresh). Tried again each tick; a put waits while feeds are frozen (`place`).
    @ObservationIgnored private var pending: [Int: Int] = [:]
    /// A pending car "Change car" picked, by side: the multiview's seek count and the picture time
    /// at the tap (the running order it came from). Dropped once a seek, scrub or jump has come
    /// since, or picture time is earlier than it was, or gone: a car picked at a later moment never
    /// lands on a half. The remembered pair's cars have no stamp.
    @ObservationIgnored private var picks: [Int: (seek: Int, t: UTCms?)] = [:]

    init(gate: ExperimentGate, timing: TimingController, multiview: MultiviewController) {
        self.gate = gate
        self.timing = timing
        self.multiview = multiview
        multiview.raceTable = self
    }

    /// Made in `AppModel.init`: "Race Table" in Settings › Experiments.
    static func registered(gate: ExperimentGate, timing: TimingController,
                           multiview: MultiviewController) -> RaceTableController {
        let table = RaceTableController(gate: gate, timing: timing, multiview: multiview)
        gate.register(.raceTable)
        return table
    }

    // MARK: Where it is offered

    /// ⟳'s extra option: `[LayoutEngine.raceTableID]` with the switch on, the phone flat (the
    /// app's posture, as DuoCore takes it), two to four feeds, and both halves fitting `screen`
    /// (the layout area, with `foldFrame` in its own space); else none.
    func options(posture: Posture, feedCount: Int, screen: CGSize, foldFrame: CGRect?) -> [String] {
        guard allows(posture: Self.corePosture(posture), feedCount: feedCount),
              LayoutEngine.raceTable(screen: screen, foldFrame: foldFrame) != nil else { return [] }
        return [LayoutEngine.raceTableID]
    }

    /// The same, for the multiview's layout area (`input`, which must be laid out flat) and the
    /// fold as the app reports it (`FoldState.foldFrame`, full-screen; usually none in flat).
    func options(posture: Posture, feedCount: Int, input: MultiviewLayoutInput, foldFrame: CGRect?) -> [String] {
        guard input.posture == .flat else { return [] }
        return options(posture: posture, feedCount: feedCount, screen: input.screen,
                       foldFrame: RaceTableHalves.fold(foldFrame, input: input))
    }

    /// The multiview's remembered choice (`saved`) is the Race Table and may show: the switch on,
    /// flat, two to four feeds. Whether it fits is the view's to say; a choice that doesn't shows
    /// the default.
    func keeps(_ saved: String?, posture: Multiview.Posture, feedCount: Int) -> Bool {
        saved == LayoutEngine.raceTableID && allows(posture: posture, feedCount: feedCount)
    }

    /// The halves and tiles to draw for the shown tiles' slots (`slots`, in tile order), in
    /// full-screen coordinates; nil when the Race Table isn't offered here (`options`).
    func table(posture: Posture, input: MultiviewLayoutInput, foldFrame: CGRect?, slots: [Int]) -> RaceTableHalves? {
        guard !options(posture: posture, feedCount: slots.count, input: input, foldFrame: foldFrame).isEmpty else {
            return nil
        }
        return RaceTableHalves(input: input, foldFrame: RaceTableHalves.fold(foldFrame, input: input), slots: slots)
    }

    private func allows(posture: Multiview.Posture, feedCount: Int) -> Bool {
        gate.isOn(.raceTable) && posture == .flat && Self.feedCounts.contains(feedCount)
    }

    /// The app's posture as DuoCore's (the same cases).
    static func corePosture(_ posture: Posture) -> Multiview.Posture {
        Multiview.Posture(rawValue: posture.rawValue) ?? .unknown
    }

    // MARK: The strips

    /// A half's strip: its car at picture time ("HAM P4 · 1.2 to NOR"), else the feed's name
    /// (before a tick has read it, too).
    func strip(slot: Int) -> String {
        strips[slot]?.text ?? Self.feedName(multiview?.slots, slot)
    }

    /// The team colour beside the strip ("RRGGBB", or "").
    func teamColour(slot: Int) -> String {
        strips[slot]?.teamColour ?? Self.channel(multiview?.slots, slot)?.teamColorHex ?? ""
    }

    /// The half's feed has the sound.
    func hasSound(slot: Int) -> Bool {
        guard let multiview, let id = Self.channel(multiview.slots, slot)?.id else { return false }
        return multiview.audioChannelId == id
    }

    // MARK: The buttons

    /// "Change car": the half showing `slot` gets the next car in the running order at picture
    /// time that has an onboard in the session, never the other half's car.
    func changeCar(slot: Int) {
        guard gate.isOn(.raceTable), let multiview, multiview.isPresented, let shown else { return }
        let side = slot == shown.left ? 0 : 1
        let other = multiview.onboardNumber(inSlot: side == 0 ? shown.right : shown.left)
        let onboards = multiview.channels.filter { $0.isOnboard && $0.id != nil }.compactMap(\.racingNumber)
        let order = timing.loadedSession.map { ClosedPager.raceOrder(at: timing.pictureTime ?? .min, session: $0) } ?? []
        guard let car = Self.nextCar(after: multiview.onboardNumber(inSlot: slot), other: other,
                                     onboards: onboards, order: order) else { return }
        pending[side] = nil
        picks[side] = nil
        // The viewer's pick stands: the remembered pair isn't put back over it.
        placesRemembered = false
        switch place(car, side: side, keeping: other.flatMap { Int($0) }) {
        case .placed:
            remember(car, side: side, other: other)
        case .notYet:
            pending[side] = car
            picks[side] = (seek: multiview.seekGeneration, t: timing.pictureTime)
        case .refused:
            break
        }
    }

    /// The pair is remembered only once the car is on its half: a car refused, or dropped on its
    /// way, isn't put back the next time the table comes up.
    private func remember(_ car: Int, side: Int, other: String?) {
        gate.settings.raceTablePair = side == 0 ? [String(car), other ?? ""] : [other ?? "", String(car)]
    }

    /// A stamped pick no longer holds at seek count `seek` and picture time `now`: a seek came
    /// since, or picture time is earlier than at the tap, or gone.
    static func stale(_ pick: (seek: Int, t: UTCms?), seek: Int, now: UTCms?) -> Bool {
        guard pick.seek == seek else { return true }
        guard let t = pick.t else { return false }
        guard let now else { return true }
        return t > now
    }

    /// "Sound here": the sound moves to the half's feed (the multiview's own path; it refuses a
    /// feed that stopped).
    func soundHere(slot: Int) {
        guard gate.isOn(.raceTable), let multiview, let id = Self.channel(multiview.slots, slot)?.id else { return }
        multiview.setAudio(channelId: id)
    }

    /// The car after `current` in `order` (the running order; cars it doesn't name follow, by
    /// number) among `onboards` (the session's onboards' racing numbers), skipping `other`,
    /// wrapping. The first such car when `current` isn't among them; nil when there is none, or
    /// only `current` itself.
    static func nextCar(after current: String?, other: String?, onboards: [Int], order: [String]) -> Int? {
        let have = Set(onboards.map(String.init))
        let rest = have.subtracting(order).compactMap { Int($0) }.sorted().map(String.init)
        let cars = (order + rest).filter { have.contains($0) && $0 != other }
        guard let next = ClosedPager.driver(after: current, forward: true, order: cars), next != current else {
            return nil
        }
        return Int(next)
    }

    // MARK: Placing a car

    private enum Outcome {
        case placed, notYet, refused
    }

    /// `racingNumber`'s onboard onto `side` (0 left, 1 right) by Rivals' steps over the first four
    /// slots; `keeping` (the other half's car) never makes way.
    /// - The right half shows the second filled slot. With slot 1 empty (a hole the feeds editor
    ///   left), its feed is stepped as if it were in slot 1, and moved there first (no PLAY, the
    ///   count unchanged) only when the step does something: the car then takes that feed's place
    ///   rather than being added.
    /// - `setFeed` brings frozen feeds back before its link check, so a step that puts a feed in a
    ///   slot is never tried again (`retry`, the tick) while feeds are frozen: the car waits, and
    ///   the tick never thaws them through a put. A retried swap, or the hole move, still brings
    ///   them back once, through `moveFeed`, when it succeeds.
    /// - A feed `setFeed` didn't put in its slot (no link for that onboard, a refresh) moves no
    ///   other feed in its place; the car waits.
    private func place(_ racingNumber: Int, side: Int, keeping: Int?, retry: Bool = false) -> Outcome {
        guard let multiview else { return .refused }
        let before = multiview.effectiveFeedCount
        var slots = Array(multiview.slots.prefix(MultiviewController.baseSlotCount))
        let hole = side == 1 ? rightHalfOutsideSlot1() : nil
        if let hole {
            if slots.indices.contains(hole) { slots.swapAt(1, hole) } else { slots[1] = multiview.slots[hole] }
        }
        let step = RivalsSlots.step(
            racingNumber: racingNumber, side: side, slots: slots,
            channels: multiview.channels, audioChannelId: multiview.audioChannelId, keeping: keeping)
        switch step {
        case .none:
            return .placed
        case .refused:
            return .refused
        case .put where retry && multiview.othersFrozen:
            return .notYet
        case .swap, .put:
            break
        }
        if let hole {
            multiview.moveFeed(from: hole, to: 1)
            guard multiview.slots[1] != nil else { return .notYet }
        }
        switch step {
        case .swap(let from):
            multiview.moveFeed(from: from, to: side)
        case .put(let slot, let channel):
            multiview.setFeed(channel, at: slot)
            guard multiview.slots[slot]?.id == channel.id else { return .notYet }
            if slot != side { multiview.moveFeed(from: slot, to: side) }
        case .none, .refused:
            break
        }
        keepTable(fromCount: before)
        return multiview.onboardNumber(inSlot: side) == String(racingNumber) ? .placed : .notYet
    }

    /// The right half's slot when it isn't slot 1 because slot 1 is empty; nil otherwise.
    private func rightHalfOutsideSlot1() -> Int? {
        guard let multiview, let right = shown?.right, right != 1, multiview.slots.indices.contains(1),
              multiview.slots[1] == nil, multiview.slots.indices.contains(right), multiview.slots[right] != nil
        else { return nil }
        return right
    }

    /// A feed added (or taken) by a placement: the Race Table stays for the new count, stored
    /// through ⟳'s own setter (as the hinge dial stores its stops), as a data layout keeps itself.
    private func keepTable(fromCount before: Int) {
        guard let multiview else { return }
        let after = multiview.effectiveFeedCount
        guard after != before, Self.feedCounts.contains(after) else { return }
        let hasTiming = timing.hasTiming
        let current = multiview.layoutOption(for: .flat, feedCount: after, hasTiming: hasTiming)
        guard current != LayoutEngine.raceTableID else { return }
        multiview.cycleLayout(posture: .flat, feedCount: after, hasTiming: hasTiming,
                              usable: [current, LayoutEngine.raceTableID])
    }

    /// The remembered pair onto the halves, left first; a car with no onboard in this session is
    /// left out.
    private func placeRemembered() {
        guard let pair = gate.settings.raceTablePair, pair.count == 2 else { return }
        for (side, car, other) in [(0, pair[0], pair[1]), (1, pair[1], pair[0])] {
            guard let number = Int(car) else { continue }
            if place(number, side: side, keeping: Int(other)) == .notYet { pending[side] = number }
        }
    }

    // MARK: The tick

    /// While the table shows (its overlay's task, `left` and `right` the halves' slots): ticks
    /// until cancelled, then lets the strips go.
    func run(left: Int, right: Int) async {
        runCount &+= 1
        let run = runCount
        shown = (left, right)
        lastSeek = nil
        pending = [:]
        picks = [:]
        placesRemembered = true
        while !Task.isCancelled {
            tick()
            do {
                try await Task.sleep(for: Self.tickInterval)
            } catch {
                break
            }
        }
        guard runCount == run else { return }
        shown = nil
        lastSeek = nil
        pending = [:]
        picks = [:]
        placesRemembered = false
        if !strips.isEmpty { strips = [:] }
    }

    /// One tick: a seek first, then the cars on their way, then the strips at picture time.
    func tick() {
        guard gate.isOn(.raceTable), let multiview, let shown else {
            if !strips.isEmpty { strips = [:] }
            return
        }
        // A seek, scrub or jump: what was read for the moment before goes now, before anything else.
        let seek = multiview.seekGeneration
        if seek != lastSeek {
            lastSeek = seek
            if !strips.isEmpty { strips = [:] }
        }
        if placesRemembered, multiview.isPresented, !multiview.channels.isEmpty {
            placesRemembered = false
            placeRemembered()
        }
        for (side, car) in pending.sorted(by: { $0.key < $1.key }) {
            // A pick from before a seek, or from a later moment than picture time now: dropped.
            if let pick = picks[side], Self.stale(pick, seek: seek, now: timing.pictureTime) {
                pending[side] = nil
                picks[side] = nil
                continue
            }
            let other = multiview.onboardNumber(inSlot: side == 0 ? shown.right : shown.left)
            let outcome = place(car, side: side, keeping: other.flatMap { Int($0) }, retry: true)
            guard outcome != .notYet else { continue }
            pending[side] = nil
            if picks.removeValue(forKey: side) != nil, outcome == .placed { remember(car, side: side, other: other) }
        }
        let t = timing.pictureTime
        let built = Self.strips(slots: multiview.slots, left: shown.left, right: shown.right, at: t,
                                session: timing.loadedSession)
        adopt(built, seek: seek, t: t)
    }

    /// Strips read for `t` under seek count `seek`: kept only if no seek came since and `t` is not
    /// later than picture time now.
    private func adopt(_ built: [Int: RaceTableStrip], seek: Int, t: UTCms?) {
        guard seek == multiview?.seekGeneration else { return }
        if let t {
            guard let now = timing.pictureTime, t <= now else { return }
        }
        if strips != built { strips = built }
    }

    // MARK: Reading at picture time

    /// Both halves' strips at `t` (picture time), by slot. Each names its own car and the gap to
    /// the other half's car, from timing at or before `t` only; anything short of that (no
    /// picture time, no timing, a feed that isn't an onboard, no position, no gap that is a time
    /// or F1's own words) is the feed's name.
    static func strips(slots: [Channel?], left: Int, right: Int, at t: UTCms?,
                       session: LoadedSession?) -> [Int: RaceTableStrip] {
        var rows: [String: TowerRow]?
        if let t, let session {
            rows = Dictionary(Tower.rows(at: t, session: session, favourite: nil).map { ($0.number, $0) },
                              uniquingKeysWith: { a, _ in a })
        }
        var out: [Int: RaceTableStrip] = [:]
        for (slot, other) in [(left, right), (right, left)] {
            out[slot] = strip(channel(slots, slot), other: channel(slots, other), at: t, session: session, rows: rows)
        }
        return out
    }

    private static func strip(_ channel: Channel?, other: Channel?, at t: UTCms?, session: LoadedSession?,
                              rows: [String: TowerRow]?) -> RaceTableStrip {
        let name = channel?.displayTitle ?? ""
        let car = onboard(channel)
        let row = car.flatMap { rows?[$0] }
        let colour = row.map(\.teamColour).flatMap { $0.isEmpty ? nil : $0 } ?? channel?.teamColorHex ?? ""
        let fallback = RaceTableStrip(text: name, teamColour: colour)
        guard let t, let session, let car, let row, let position = row.position, let otherCar = onboard(other),
              let otherRow = rows?[otherCar] else { return fallback }
        let gap: String
        switch GapPair.reading(car, otherCar, at: t, session: session) {
        case .gap(let ms, _, _, _, _): gap = CompanionModels.seconds(ms)
        case .lapped(let text, _, _): gap = text
        case .inPit, .out, .beforeFirstLap, .notRace, .sameCar: return fallback
        }
        let text = RaceTableText.strip(tla: row.tla, position: position, gap: gap, otherTla: otherRow.tla)
        return RaceTableStrip(text: text, teamColour: colour)
    }

    /// An onboard's racing number, as timing names the car.
    private static func onboard(_ channel: Channel?) -> String? {
        guard let channel, channel.isOnboard, let number = channel.racingNumber else { return nil }
        return String(number)
    }

    private static func channel(_ slots: [Channel?]?, _ slot: Int) -> Channel? {
        guard let slots, slots.indices.contains(slot) else { return nil }
        return slots[slot]
    }

    private static func feedName(_ slots: [Channel?]?, _ slot: Int) -> String {
        channel(slots, slot)?.displayTitle ?? ""
    }
}

/// What a half's strip shows.
struct RaceTableStrip: Equatable {
    var text: String
    /// "RRGGBB", or "".
    var teamColour: String
}

/// The Race Table as the multiview draws it, in full-screen coordinates: the two halves
/// (`TableHalf`, each with its upright tile and strip), one frame per shown tile (tiles 0 and 1
/// the halves' tiles, the rest hidden under tile 0), and the slots of the halves' tiles.
struct RaceTableHalves {
    var left: TableHalf
    var right: TableHalf
    var frames: [TileFrame]
    var leftSlot: Int
    var rightSlot: Int

    /// From the layout area (`input`) and the fold in its own space; nil for fewer than two
    /// tiles or no Race Table here.
    init?(input: MultiviewLayoutInput, foldFrame: CGRect?, slots: [Int]) {
        guard slots.count >= 2, let t = LayoutEngine.raceTable(screen: input.screen, foldFrame: foldFrame) else {
            return nil
        }
        let frames = LayoutEngine.raceTableFrames(screen: input.screen, foldFrame: foldFrame, feedCount: slots.count)
        guard frames.count == slots.count else { return nil }
        func placed(_ half: TableHalf) -> TableHalf {
            var half = half
            half.screenRect = input.onScreen(half.screenRect)
            return half
        }
        left = placed(t.left)
        right = placed(t.right)
        self.frames = frames.map { TileFrame(rect: input.onScreen($0.rect), visible: $0.visible) }
        leftSlot = slots[0]
        rightSlot = slots[1]
    }

    /// The app's fold (full-screen) in the layout area's own space, clipped to it, and kept only
    /// standing up (a fold across the width can't split the table); a line with no thickness (the
    /// simulated fold) is widened to 1 pt.
    static func fold(_ frame: CGRect?, input: MultiviewLayoutInput) -> CGRect? {
        MultiviewLayout.usableFold(frame?.offsetBy(dx: -input.origin.x, dy: -input.origin.y),
                                   screen: input.screen, tall: true)
    }

    /// A turned tile's upright rect: `rect` (its footprint on the screen) with its width and
    /// height swapped, about the same centre. Turned a quarter, it covers `rect` exactly.
    static func upright(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.midX - rect.height / 2, y: rect.midY - rect.width / 2, width: rect.height, height: rect.width)
    }
}
