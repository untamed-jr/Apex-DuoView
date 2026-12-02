import Multiview
import SwiftUI

// EKB The Kitchen Board starts by itself: its More page, and its registration (which builds the
// page). Kept apart from `BoardAutoStartController`, which has no SwiftUI.

/// Settings › Experiments › "Kitchen Board starts by itself" › More: "Pretend the phone is
/// standing" (the simulator has no device motion). The next time a session plays in book, still
/// upright samples take the place of motion for 16 s, so the board opens after 15. Nothing while
/// the switch is off, or once asked for until it has run or lapsed (after 5 minutes).
struct BoardAutoMorePage: View {
    let controller: BoardAutoStartController

    var body: some View {
        let waiting = controller.pretendArmed || controller.pretendUntil != nil
        List {
            Section {
                Button(BoardAutoText.pretendStanding) { controller.pretend() }
                    .disabled(!controller.gate.isOn(.boardAutoStart) || waiting)
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .themedBackground()
        .navigationTitle(ExperimentText.title(.boardAutoStart))
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension BoardAutoStartController {
    /// Made in `AppModel`: "Kitchen Board starts by itself" in Settings › Experiments, with its More
    /// page. Turning it on asks nothing: device motion needs no permission.
    static func registered(gate: ExperimentGate, standing: StandingController, timing: TimingController,
                           playback: PlayerController, multiview: MultiviewController) -> BoardAutoStartController {
        let controller = BoardAutoStartController(gate: gate, standing: standing, timing: timing,
                                                  playback: playback, multiview: multiview)
        gate.register(.boardAutoStart, more: { [weak controller] in
            guard let controller else { return AnyView(EmptyView()) }
            return AnyView(BoardAutoMorePage(controller: controller))
        })
        return controller
    }
}
