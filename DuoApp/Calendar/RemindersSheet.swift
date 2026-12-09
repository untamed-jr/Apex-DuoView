import F1TV
import Foundation
import Multiview
import SwiftUI
import UserNotifications

/// The Calendar's bell: the reminder settings and the footer.
struct RemindersSheet: View {
    let model: AppModel
    let onDone: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ReminderControls(model: model)
                } footer: {
                    Text(ReminderText.footer)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.surface)
            }
            .scrollContentBackground(.hidden)
            .themedBackground()
            .navigationTitle(ReminderText.sessionReminders)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDone)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// "Session reminders", "Only qualifying, sprints and races" and "How early", shared by the bell's
/// sheet and Settings › Calendar (preflight F25). Every change re-plans the reminders at once
/// (F11). Turning reminders on asks iOS's permission then; if it is refused the switch goes back
/// off and "Notifications are off…" shows. `BetweenRacesSettings` isn't observed, so the controls
/// keep their own copy.
struct ReminderControls: View {
    let model: AppModel

    @State private var on: Bool
    @State private var mainOnly: Bool
    @State private var lead: Int

    init(model: AppModel) {
        self.model = model
        _on = State(initialValue: model.between.remindersOn)
        _mainOnly = State(initialValue: model.between.remindersMainOnly)
        _lead = State(initialValue: model.between.reminderLead)
    }

    var body: some View {
        Group {
            Toggle(ReminderText.sessionReminders, isOn: Binding(get: { on }, set: { switchReminders($0) }))
                .tint(Theme.accent)
                // The permission as it is now (it may have changed in iOS Settings), for the line.
                .task { await model.reminders.authorization() }
            if model.reminders.status == .denied {
                Text(ReminderText.notificationsOff)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            Toggle(
                ReminderText.mainOnly,
                isOn: Binding(
                    get: { mainOnly },
                    set: { value in
                        mainOnly = value
                        model.between.remindersMainOnly = value
                        resync()
                    })
            )
            .tint(Theme.accent)
            Picker(
                ReminderText.howEarly,
                selection: Binding(
                    get: { lead },
                    set: { minutes in
                        lead = minutes
                        model.between.reminderLead = minutes
                        resync()
                    })
            ) {
                ForEach(ReminderPlan.leads, id: \.self) { minutes in
                    Text(ReminderText.minutes(minutes)).tag(minutes)
                }
            }
        }
    }

    /// On: the switch shows on while iOS asks, and goes back off if notifications aren't allowed.
    /// Off: every reminder goes at once.
    private func switchReminders(_ value: Bool) {
        on = value
        guard value else {
            model.between.remindersOn = false
            resync()
            return
        }
        Task {
            let allowed = await model.reminders.turnOn()
            on = allowed
            model.between.remindersOn = allowed
            await sync()
        }
    }

    private func resync() {
        Task { await sync() }
    }

    private func sync() async {
        await model.reminders.sync(model.calendar, now: Date())
        // Never read yet (no connection when the app came to the front): reading it now plans them.
        if !model.calendar.loadedOnce { await model.calendar.refresh() }
    }
}
