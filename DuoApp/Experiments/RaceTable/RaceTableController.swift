import CoreGraphics
import Foundation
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
/// - With the switch off nothing here is asked: ⟳'s list and every tile are beta.6's.
@MainActor
@Observable
final class RaceTableController {
    /// The feed counts it is offered for.
    static let feedCounts = 2...4

    @ObservationIgnored let gate: ExperimentGate
    @ObservationIgnored let timing: TimingController
    @ObservationIgnored private(set) weak var multiview: MultiviewController?

    init(gate: ExperimentGate, timing: TimingController, multiview: MultiviewController) {
        self.gate = gate
        self.timing = timing
        self.multiview = multiview
        multiview.raceTable = self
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
