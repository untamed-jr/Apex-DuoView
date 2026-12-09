import Foundation

public struct ReminderSession: Sendable, Equatable {
    public var contentId: Int
    public var title: String
    public var weekend: String
    public var weekendKey: String
    public var start: Date

    public init(contentId: Int, title: String, weekend: String, weekendKey: String, start: Date) {
        self.contentId = contentId
        self.title = title
        self.weekend = weekend
        self.weekendKey = weekendKey
        self.start = start
    }
}

public struct PlannedReminder: Sendable, Equatable {
    public var id: String
    public var fireAt: Date
    public var title: String
    public var body: String
    public var weekendKey: String
    public var contentId: Int

    public init(id: String, fireAt: Date, title: String, body: String, weekendKey: String, contentId: Int) {
        self.id = id
        self.fireAt = fireAt
        self.title = title
        self.body = body
        self.weekendKey = weekendKey
        self.contentId = contentId
    }
}

public enum ReminderPlan {
    public static let leads = [5, 15, 30, 60]
    public static let defaultLead = 15
    public static let prefix = "reminder."
    public static let testID = "reminder.test"
    public static let testDelay: TimeInterval = 60

    /// The sessions "Only qualifying, sprints and races" keeps, as F1 TV titles them.
    static let mainTitles = ["Race", "Qualifying", "Sprint", "Sprint Race", "Sprint Qualifying", "Sprint Shootout"]

    /// "Main" sessions: the title, or its part after F1 TV's last " - " (a full title, "2026 São
    /// Paulo GP - Qualifying", when F1 TV gives no short one), is one of `mainTitles`, in any case,
    /// with nothing else in it (an exact match: "Pre-Race Show" or "Race Highlights" is not a race).
    public static func isMain(_ title: String) -> Bool {
        var text = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if let dash = text.range(of: " - ", options: .backwards) {
            text = text[dash.upperBound...].trimmingCharacters(in: .whitespaces)
        }
        return mainTitles.contains { text.caseInsensitiveCompare($0) == .orderedSame }
    }

    /// The sessions of the weekend under way, then of the next one, that have a start; a content
    /// ID seen twice is kept once. A show is never one (`CatalogItem.isShow`), wherever it came from.
    public static func sessions(underWay: (Meeting, WeekendContent)?, next: (Meeting, WeekendContent)?)
        -> [ReminderSession]
    {
        var seen = Set<Int>()
        var out: [ReminderSession] = []
        for (meeting, content) in [underWay, next].compactMap({ $0 }) {
            for item in content.sessions where !item.isShow {
                guard let start = item.start, seen.insert(item.contentId).inserted else { continue }
                out.append(
                    ReminderSession(
                        contentId: item.contentId, title: item.title, weekend: meeting.name,
                        weekendKey: meeting.key, start: start))
            }
        }
        return out
    }

    /// What to schedule: nothing when off; else each session (main ones only if asked) whose
    /// `start − lead` is still ahead, fired at that time.
    public static func plan(_ sessions: [ReminderSession], on: Bool, mainOnly: Bool, leadMinutes: Int, now: Date)
        -> [PlannedReminder]
    {
        guard on else { return [] }
        return
            sessions
            .filter { !mainOnly || isMain($0.title) }
            .map { s in
                PlannedReminder(
                    id: prefix + String(s.contentId),
                    fireAt: s.start.addingTimeInterval(-Double(leadMinutes) * 60),
                    title: ReminderText.title(session: s.title, leadMinutes: leadMinutes),
                    body: s.weekend, weekendKey: s.weekendKey, contentId: s.contentId)
            }
            .filter { $0.fireAt > now }
            .sorted { $0.fireAt < $1.fireAt }
    }

    /// Pending ids that are ours (`reminder.`), no longer planned, and not the test reminder.
    public static func toRemove(pending: [String], planned: [PlannedReminder]) -> [String] {
        let keep = Set(planned.map(\.id))
        return pending.filter { $0.hasPrefix(prefix) && $0 != testID && !keep.contains($0) }
    }

    /// The made-up session "Test session" of "Apex DuoView", starting `now + 60 + lead × 60`,
    /// so its reminder fires at `now + 60`.
    public static func test(now: Date, leadMinutes: Int) -> PlannedReminder {
        let start = now.addingTimeInterval(testDelay + Double(leadMinutes) * 60)
        return PlannedReminder(
            id: testID, fireAt: start.addingTimeInterval(-Double(leadMinutes) * 60),
            title: ReminderText.title(session: ReminderText.testSession, leadMinutes: leadMinutes),
            body: ReminderText.testWeekend, weekendKey: "", contentId: 0)
    }
}

public enum ReminderText {
    public static let sessionReminders = "Session reminders"
    public static let mainOnly = "Only qualifying, sprints and races"
    public static let howEarly = "How early"
    public static let notificationsOff = "Notifications are off for Apex DuoView — turn them on in Settings"
    public static let footer = "Reminders follow F1 TV's schedule when you last opened the app."
    public static let testSession = "Test session"
    public static let testWeekend = "Apex DuoView"

    public static func title(session: String, leadMinutes: Int) -> String {
        "\(session) starts in \(minutes(leadMinutes))"
    }

    /// "15 minutes".
    public static func minutes(_ n: Int) -> String { n == 1 ? "1 minute" : "\(n) minutes" }
}
