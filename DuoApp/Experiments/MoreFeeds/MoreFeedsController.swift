import Foundation
import Multiview
import Observation

/// E25 More feeds: with Settings › Experiments › "More than four feeds" on, a multiview opened
/// afterwards has up to nine slots (`LayoutEngine.wideMaxFeeds`). Made by `AppModel`, which hands
/// it to the multiview (`MultiviewController.moreFeeds`); the multiview reads `slotCount` once, as
/// it opens, so a switch flipped meanwhile counts from the next one.
/// - Feeds 5 to 9 ask for a smaller picture on a small tile (`resolution`).
@MainActor
@Observable
final class MoreFeedsController {
    @ObservationIgnored let gate: ExperimentGate
    /// Each tile's width in points, by channel id, as its tile reports it (0: hidden).
    @ObservationIgnored private var tileWidths: [Int: Double] = [:]

    init(gate: ExperimentGate) {
        self.gate = gate
    }

    /// The slots a multiview opened now has: nine with the switch on, else four.
    var slotCount: Int {
        gate.isOn(.moreFeeds) ? LayoutEngine.wideMaxFeeds : MultiviewController.baseSlotCount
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
