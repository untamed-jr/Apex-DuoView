import F1TV
import Foundation
import Multiview
import Observation
import UserNotifications

/// Session reminders: local notifications only, scheduled on the phone (no push service, no
/// server). `sync` replaces what is scheduled with what `ReminderPlan` asks for, each time the
/// calendar is refreshed and each time a reminder setting changes. Tapping a reminder calls
/// `onOpen` with its weekend and session. It is the notification centre's delegate, set at launch.
@MainActor
@Observable
final class ReminderService: NSObject, UNUserNotificationCenterDelegate {
    /// iOS's notification permission as last read; nil until read. `.denied` shows
    /// `ReminderText.notificationsOff`.
    private(set) var status: UNAuthorizationStatus?
    /// A reminder was tapped: its weekend's key ("" for the test reminder) and its session's
    /// content ID (0 for the test reminder).
    @ObservationIgnored var onOpen: (@MainActor (_ weekendKey: String, _ contentId: Int) -> Void)?

    @ObservationIgnored private let settings: BetweenRacesSettings
    /// The last sync asked for: each one waits for the one before, so an earlier sync's adds never
    /// land after a later one's removals.
    @ObservationIgnored private var syncing: Task<Void, Never>?

    init(settings: BetweenRacesSettings) {
        self.settings = settings
        super.init()
    }

    // MARK: Permission

    /// Reads iOS's notification permission (never asks) and keeps it in `status`.
    @discardableResult
    func authorization() async -> UNAuthorizationStatus {
        let read = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        status = read
        return read
    }

    /// Turning reminders on: asks iOS's permission now if it was never asked (never at launch).
    /// True when notifications are allowed.
    func turnOn() async -> Bool {
        if await authorization() == .notDetermined {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        }
        return Self.allows(await authorization())
    }

    private static func allows(_ status: UNAuthorizationStatus) -> Bool {
        switch status {
        case .authorized, .provisional, .ephemeral: true
        default: false
        }
    }

    // MARK: Scheduling

    /// Replaces the scheduled reminders with the plan for the weekend under way and the next one,
    /// with the settings as they are when it runs. Reminders off, or notifications not allowed,
    /// plan nothing, so every `reminder.` request goes (the test reminder stays). With reminders on
    /// and the calendar never read, it changes nothing (what is scheduled stays until a refresh).
    func sync(_ calendar: CalendarService, now: Date) async {
        let previous = syncing
        let task = Task {
            await previous?.value
            await self.apply(calendar, now: now)
        }
        syncing = task
        await task.value
    }

    private func apply(_ calendar: CalendarService, now: Date) async {
        // Read every time, so `status` (and the "Notifications are off" line) stays current.
        let allowed = Self.allows(await authorization())
        let on = settings.remindersOn && allowed
        guard !on || calendar.loadedOnce else { return }
        // The plan is sorted by firing time: the soonest 60 stay under iOS's 64 pending requests,
        // with room for the test reminder. Later ones come in with later refreshes.
        let planned = Array(
            ReminderPlan.plan(
                ReminderPlan.sessions(underWay: calendar.underWay, next: calendar.next),
                on: on, mainOnly: settings.remindersMainOnly, leadMinutes: settings.reminderLead, now: now
            )
            .prefix(Self.mostPending))
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier)
        let gone = ReminderPlan.toRemove(pending: pending, planned: planned)
        if !gone.isEmpty { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: gone) }
        // The same identifier replaces a session's earlier request, so a moved session moves.
        for reminder in planned {
            do {
                try await UNUserNotificationCenter.current().add(Self.request(reminder))
            } catch {
                // Dropped on purpose: one reminder that iOS refuses must not stop the others, and
                // the next refresh (the app coming to the front) asks again.
            }
        }
    }

    /// The most reminders scheduled at once.
    private static let mostPending = 60

    /// Settings › Debug: a made-up session's reminder, through the same path, firing a minute from
    /// `now`. It never asks for permission: without it, nothing is scheduled (and `status` says why).
    func scheduleTest(now: Date) async {
        guard Self.allows(await authorization()) else { return }
        let reminder = ReminderPlan.test(now: now, leadMinutes: settings.reminderLead)
        do {
            try await UNUserNotificationCenter.current().add(Self.request(reminder))
        } catch {
            // Dropped on purpose: a Debug check, and no reminder arriving is the answer.
        }
    }

    nonisolated private static func request(_ reminder: PlannedReminder) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default
        content.userInfo = ["weekendKey": reminder.weekendKey, "contentId": reminder.contentId]
        content.filterCriteria = SpoilerFocus.criteria(.reminder) // B8-FOC hook
        let calendar = CalendarService.gregorian
        var when = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: reminder.fireAt)
        // The components are Gregorian: without their calendar, a phone set to the Japanese or
        // Buddhist calendar would read the year in its own era and never fire.
        when.calendar = calendar
        when.timeZone = calendar.timeZone
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
        return UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger)
    }

    // MARK: UNUserNotificationCenterDelegate

    /// A reminder was tapped: its weekend and session, copied out as plain values, go to `onOpen`.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        let info = response.notification.request.content.userInfo
        guard let weekendKey = info["weekendKey"] as? String, let contentId = info["contentId"] as? Int else { return }
        await opened(weekendKey: weekendKey, contentId: contentId)
    }

    /// A reminder that comes while the app is in front still shows, with its sound.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    private func opened(weekendKey: String, contentId: Int) {
        onOpen?(weekendKey, contentId)
    }
}
