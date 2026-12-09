import LiveTiming
import SwiftUI

/// Settings › Track map: the timing offset with "Reset to −7 s", "Show the whole race" (off by
/// default: no data ahead of the picture; on, the Scrub Deck shows the whole race and the
/// multiview timeline every flag period), and "Speed readouts on mobile data" (on by default).
/// The values live in `TimingSettings`, through the timing controller so an open map follows at
/// once. While a session is attached (picture in picture), Settings › Strategy follows: "Pit loss"
/// in use for its circuit, with "Reset".
struct TimingSettingsSection: View {
    let timing: TimingController

    var body: some View {
        Section {
            Stepper(
                "Timing offset " + OffsetText.text(timing.offsetMs),
                onIncrement: { timing.nudge(1) },
                onDecrement: { timing.nudge(-1) })
            Button("Reset to \u{2212}7 s") {
                timing.resetOffset()
            }
            .disabled(timing.offsetMs == PictureClock.defaultOffsetMs)
            Toggle(
                "Show the whole race",
                isOn: Binding(
                    get: { timing.showWholeRace },
                    set: { timing.setShowWholeRace($0) })
            )
            .tint(Theme.accent)
            Toggle(
                "Speed readouts on mobile data",
                isOn: Binding(
                    get: { timing.speedOnMobileData },
                    set: { timing.setSpeedOnMobileData($0) })
            )
            .tint(Theme.accent)
        } header: {
            Text("Track map").sectionLabel()
        } footer: {
            Text(
                "Timing follows the picture: the stream's own clock less 7 s, as F1 stamps its video "
                    + "about 7 s after its timing. If the cars on the map run ahead of the video or behind "
                    + "it, move the offset here or with the map's \u{2212}1 s and +1 s. The Scrub Deck's lap "
                    + "chart and events, and the safety car and red flag periods on the timeline, show only "
                    + "as far as you've watched. Show the whole race (for rewatching) to see all of them.")
        }
        // Only with a session attached: the pit loss belongs to its circuit.
        if timing.circuitKeyForSettings != nil {
            StrategyPitLossSection(timing: timing)
        }
    }
}

/// Settings › Strategy: "Pit loss", the value the Strategy Lab uses now ("Pit loss 21.8 s (this
/// race, 6 stops)", "(Interlagos, stored)", "(typical)"), and "Reset", which forgets this circuit's
/// stored value. The value is read off the main actor (it measures this session's stops so far),
/// and again after Reset: the stored value isn't observed.
private struct StrategyPitLossSection: View {
    let timing: TimingController

    /// The line once read; "Pit loss" alone until then.
    @State private var line: String?
    /// A value is stored for this circuit: Reset has something to forget.
    @State private var canReset = false
    /// Bumped by Reset, which reads the line again.
    @State private var resets = 0

    /// What the line is read again for.
    private struct ReadKey: Equatable {
        var resets: Int
        var hasTiming: Bool
    }

    var body: some View {
        Section {
            Text(line ?? "Pit loss")
                .font(.body.monospacedDigit())
                // Read again after Reset, and once the session's timing is in (the section may
                // show before it loads).
                .task(id: ReadKey(resets: resets, hasTiming: timing.hasTiming)) { await read() }
            Button("Reset") {
                timing.resetPitLoss()
                resets += 1
            }
            .disabled(!canReset)
        } header: {
            Text(StrategyText.title).sectionLabel()
        }
    }

    private func read() async {
        let stored = timing.storedPitLossForStrategy
        // Any value stored for the circuit, this session's own too (the Lab never reads that one).
        canReset = timing.hasStoredPitLoss
        guard let session = timing.loadedSession else { return }
        // Up to the picture: never a stop it hasn't reached.
        let t = timing.pictureTime ?? .min
        let loss = await Task.detached(priority: .userInitiated) {
            Strategy.pitLoss(at: t, session: session, storedMs: stored)
        }.value
        guard !Task.isCancelled else { return }
        line = StrategyText.pitLoss(loss, circuit: session.info.circuitShortName)
    }
}
