import F1TV
import SwiftUI

/// Settings › Calendar: the bell sheet's three reminder settings (the same `ReminderControls`) and
/// its footer.
struct CalendarSettingsSection: View {
    let model: AppModel

    var body: some View {
        Section {
            ReminderControls(model: model)
        } header: {
            Text(CalendarText.title).sectionLabel()
        } footer: {
            Text(ReminderText.footer)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}
