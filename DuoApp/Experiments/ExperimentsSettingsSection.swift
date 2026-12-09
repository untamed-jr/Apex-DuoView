import Multiview
import SwiftUI

/// Settings › Experiments, above Debug: one switch per experiment in this build (registered with
/// the gate), each with its one-line footer and, when there are any, its notes (why a turn-on was
/// refused; why it does nothing now, computed as the row is drawn), and a "More" page for an
/// experiment that has one. The
/// section's footer says they are all off until turned on. Nothing shows when no experiment is in
/// the build. Shared: it never names an experiment.
struct ExperimentsSettingsSection: View {
    let gate: ExperimentGate

    var body: some View {
        if !gate.registered.isEmpty {
            Section {
                ForEach(gate.registered, id: \.self) { e in
                    row(e)
                }
            } header: {
                Text(ExperimentText.title).sectionLabel()
            } footer: {
                Text(ExperimentText.footer)
            }
        }
    }

    /// The switch reads the gate itself (no copy kept here), so a refused turn-on shows off again.
    /// The row reads `revision` too: a refusal that gives the same line again still redraws it.
    @ViewBuilder
    private func row(_ e: Experiment) -> some View {
        let _ = gate.revision
        Toggle(
            isOn: Binding(
                get: { gate.isOn(e) },
                set: { wantsOn in
                    Task { await gate.setOn(e, wantsOn) }
                })
        ) {
            VStack(alignment: .leading, spacing: 2) {
                Text(ExperimentText.title(e))
                Text(ExperimentText.footer(e))
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                let stored = gate.notes[e]
                if let stored {
                    Text(stored)
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary)
                }
                // Computed as the row is drawn: right whenever Settings opens.
                if let live = gate.liveNote(e), live != stored {
                    Text(live)
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
        }
        .tint(Theme.accent)
        if let more = gate.more(e) {
            NavigationLink(ExperimentText.more) {
                more()
            }
        }
    }
}
