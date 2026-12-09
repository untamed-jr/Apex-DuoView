import LiveTiming
import SwiftUI

/// Settings › Dynamic Island: "Show on the Lock Screen and Dynamic Island" (off ends the activity
/// at once) and "Alerts for red flags and safety cars", with the footer. Shown only when the app
/// carries the widget extension (`IslandController.available`).
struct IslandSettingsSection: View {
    let island: IslandController

    var body: some View {
        Section {
            Toggle(
                IslandText.settingShow,
                isOn: Binding(
                    get: { island.islandOn },
                    set: { island.setIslandOn($0) })
            )
            .tint(Theme.accent)
            Toggle(
                IslandText.settingAlerts,
                isOn: Binding(
                    get: { island.alertsOn },
                    set: { island.setAlertsOn($0) })
            )
            .tint(Theme.accent)
        } header: {
            Text(IslandText.title).sectionLabel()
        } footer: {
            Text(IslandText.footer)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}
