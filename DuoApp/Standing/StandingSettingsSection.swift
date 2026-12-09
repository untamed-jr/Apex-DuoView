import LiveTiming
import SwiftUI

/// Settings › Kitchen Board: "Match my TV" (how far the board without a video runs behind live
/// timing, nudged on the board) with "Reset", and "Keep the screen on".
struct StandingSettingsSection: View {
    let standing: StandingController

    var body: some View {
        Section {
            LabeledContent(BoardText.matchMyTV, value: BoardText.behind(seconds: standing.delaySeconds))
            Button(BoardText.reset) {
                standing.resetDelay()
            }
            Toggle(
                BoardText.keepScreenOn,
                isOn: Binding(
                    get: { standing.keepScreenOn },
                    set: { standing.setKeepScreenOn($0) })
            )
            .tint(Theme.accent)
        } header: {
            Text(BoardText.title).sectionLabel()
        }
        // The measured delay may have moved since the board last opened.
        .onAppear { standing.reloadDelay() }
    }
}
