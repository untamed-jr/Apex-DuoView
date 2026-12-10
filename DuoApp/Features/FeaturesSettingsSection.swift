import Multiview
import SwiftUI

/// Settings › New in beta 8, above Experiments: one switch per beta.8 feature in this build, each
/// with its one-line footer, its live note when it has one, and a "More" page for a feature that
/// has one. Nothing shows when no feature is in the build. Shared: it never names a feature.
struct FeaturesSettingsSection: View {
    let gate: FeatureGate

    var body: some View {
        if !gate.registered.isEmpty {
            Section {
                ForEach(gate.registered, id: \.self) { f in
                    row(f)
                }
            } header: {
                Text(FeatureText.title).sectionLabel()
            } footer: {
                Text(FeatureText.footer)
            }
        }
    }

    @ViewBuilder
    private func row(_ f: Feature) -> some View {
        let _ = gate.revision
        Toggle(isOn: Binding(get: { gate.isOn(f) }, set: { gate.setOn(f, $0) })) {
            VStack(alignment: .leading, spacing: 2) {
                Text(FeatureText.title(f))
                Text(FeatureText.footer(f))
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                if let live = gate.liveNote(f) {
                    Text(live)
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
        }
        .tint(Theme.accent)
        if let more = gate.more(f) {
            NavigationLink(FeatureText.more) {
                more()
            }
        }
    }
}
