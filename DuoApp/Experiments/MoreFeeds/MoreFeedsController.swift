import Multiview
import Observation

/// E25 More feeds: with Settings › Experiments › "More than four feeds" on, a multiview opened
/// afterwards has up to nine slots (`LayoutEngine.wideMaxFeeds`). Made by `AppModel`, which hands
/// it to the multiview (`MultiviewController.moreFeeds`); the multiview reads `slotCount` once, as
/// it opens, so a switch flipped meanwhile counts from the next one.
@MainActor
@Observable
final class MoreFeedsController {
    @ObservationIgnored let gate: ExperimentGate

    init(gate: ExperimentGate) {
        self.gate = gate
    }

    /// The slots a multiview opened now has: nine with the switch on, else four.
    var slotCount: Int {
        gate.isOn(.moreFeeds) ? LayoutEngine.wideMaxFeeds : MultiviewController.baseSlotCount
    }
}
