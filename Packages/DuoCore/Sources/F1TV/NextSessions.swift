import Foundation

public enum NextWeekends {
    /// A weekend counts as under way until a day after its `end`.
    public static let underWayTail: TimeInterval = 86_400

    /// From `meetings` sorted by start: the latest to have started, the one under way
    /// (`start <= now < end + underWayTail`) and the next to start.
    public static func pick(_ meetings: [Meeting], now: Date) -> (latest: Meeting?, underWay: Meeting?, next: Meeting?)
    {
        let sorted = meetings.sorted { $0.start < $1.start }
        return (
            latest: sorted.last { $0.start <= now },
            underWay: sorted.last { $0.start <= now && now < $0.end.addingTimeInterval(underWayTail) },
            next: sorted.first { $0.start > now }
        )
    }

    /// The seasons to ask F1 TV for: this year's first; next year's too once this year's has
    /// nothing upcoming (`thisYearHasUpcoming` false); last year's too when this year's calendar is
    /// empty (the latest weekend may still be last year's, as in January).
    public static func seasonsToAsk(now: Date, calendar: Calendar, thisYearHasUpcoming: Bool?, thisYearIsEmpty: Bool)
        -> [Int]
    {
        let year = calendar.component(.year, from: now)
        var seasons = thisYearHasUpcoming == false ? [year, year + 1] : [year]
        if thisYearIsEmpty { seasons.insert(year - 1, at: 0) }
        return seasons
    }
}

/// One session the widget and the lamp can count to.
public struct NextSession: Codable, Sendable, Hashable {
    public var contentId: Int
    public var title: String
    public var weekend: String
    public var weekendKey: String
    public var start: Date
    /// The start of that weekend's "Race", when it has one.
    public var raceStart: Date?

    public init(contentId: Int, title: String, weekend: String, weekendKey: String, start: Date, raceStart: Date? = nil)
    {
        self.contentId = contentId
        self.title = title
        self.weekend = weekend
        self.weekendKey = weekendKey
        self.start = start
        self.raceStart = raceStart
    }
}

/// The sessions still to come, saved by the app for the widget and the lamp.
public struct NextSessionsSnapshot: Codable, Sendable, Equatable {
    public static let defaultsKey = "nextSessions"
    /// A session is "Live now" for this long after its start.
    public static let liveWindow: TimeInterval = 7_200
    /// The countdown shows the system's timer from this long before a start (the timeline's
    /// day-before entry); earlier, the session's day and time.
    public static let timerLead: TimeInterval = 86_400
    /// A session stays in the snapshot until this long after its start.
    private static let keepFor: TimeInterval = 3 * 3_600

    public var savedAt: Date
    public var sessions: [NextSession]

    public init(savedAt: Date, sessions: [NextSession]) {
        self.savedAt = savedAt
        self.sessions = sessions
    }

    /// Every session starting after `now − 3 h`, by start; `raceStart` is the start of the
    /// weekend's session titled "Race" (exactly, in any case).
    public static func make(weekends: [(Meeting, WeekendContent)], now: Date) -> NextSessionsSnapshot {
        var out: [NextSession] = []
        for (meeting, content) in weekends {
            let race = content.sessions.first { $0.title.caseInsensitiveCompare("Race") == .orderedSame }?.start
            for item in content.sessions {
                guard let start = item.start, start > now.addingTimeInterval(-keepFor) else { continue }
                out.append(
                    NextSession(
                        contentId: item.contentId, title: item.title, weekend: meeting.name,
                        weekendKey: meeting.key, start: start, raceStart: race))
            }
        }
        return NextSessionsSnapshot(savedAt: now, sessions: out.sorted { $0.start < $1.start })
    }

    /// The first session still to start, or one under way (`start <= now < start + 2 h`, shown as
    /// "Live now"); nil when none.
    public func next(after now: Date) -> NextSession? {
        sessions.first { $0.start > now || now < $0.start.addingTimeInterval(Self.liveWindow) }
    }

    /// When a widget's timeline needs an entry after `now`: `now` itself, then for each session
    /// still ahead, `timerLead` (a day) before its start, its start, and the end of its "Live now"
    /// window (so the entry after a session is not stuck on it). Sorted, once each.
    public func entryDates(now: Date) -> [Date] {
        var dates: Set<Date> = [now]
        for s in sessions {
            for d in [
                s.start.addingTimeInterval(-Self.timerLead), s.start, s.start.addingTimeInterval(Self.liveWindow),
            ] where d > now {
                dates.insert(d)
            }
        }
        return dates.sorted()
    }

    /// When a widget should ask for a new timeline: after its last entry; nil when it has none
    /// beyond `now`.
    public func policyDate(now: Date) -> Date? {
        entryDates(now: now).last.flatMap { $0 > now ? $0 : nil }
    }
}
