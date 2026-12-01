import Foundation

/// A month of the season's calendar: its full English name and its weekends, in calendar order.
public struct CalendarMonth: Sendable, Equatable {
    public var title: String
    public var meetings: [Meeting]

    public init(title: String, meetings: [Meeting]) {
        self.title = title
        self.meetings = meetings
    }
}

/// The season by month, the weekends still to come, and the one to open on.
public struct SeasonCalendar: Sendable, Equatable {
    public var months: [CalendarMonth]
    /// The weekends not yet over (until `end` + 1 day), in start order; empty for a past season.
    public var upcoming: [Meeting]
    /// The weekend under way, else the next to start (nil when none, or for a past season).
    public var focusKey: String?

    public init(months: [CalendarMonth], upcoming: [Meeting], focusKey: String?) {
        self.months = months
        self.upcoming = upcoming
        self.focusKey = focusKey
    }

    /// A meeting's dates are date-only values (midnight UTC), not instants, so its month is read
    /// in UTC whatever the phone's zone is: Miami's May 1 to 3 is "May" in Los Angeles too.
    /// Sessions keep the phone's zone (`CalendarText.when`). `timeZone` is therefore not used for
    /// the months; it stays in the signature for callers that pass the phone's zone.
    /// Note: a weekend counts as under way from its `start` at 00:00 UTC, which is Thursday
    /// evening in the Americas.
    public static func build(_ meetings: [Meeting], now: Date, timeZone: TimeZone, current: Bool) -> SeasonCalendar {
        let utc = DateText.calendar(TimeZone(identifier: "UTC")!)
        var months: [CalendarMonth] = []
        var monthIndex: [Int: Int] = [:]
        for meeting in meetings {
            let parts = utc.dateComponents([.year, .month], from: meeting.start)
            let id = (parts.year ?? 0) * 12 + (parts.month ?? 0)
            if let at = monthIndex[id] {
                months[at].meetings.append(meeting)
            } else {
                monthIndex[id] = months.count
                months.append(CalendarMonth(
                    title: DateText.format(meeting.start, "\(month: .wide)", calendar: utc), meetings: [meeting]))
            }
        }
        guard current else { return SeasonCalendar(months: months, upcoming: [], focusKey: nil) }
        let upcoming = meetings.filter { now < $0.end.addingTimeInterval(NextWeekends.underWayTail) }
            .sorted { $0.start < $1.start }
        let picked = NextWeekends.pick(meetings, now: now)
        return SeasonCalendar(months: months, upcoming: upcoming, focusKey: (picked.underWay ?? picked.next)?.key)
    }
}

public enum CalendarText {
    public static let title = "Calendar"
    public static let upcoming = "Upcoming"
    public static let yourTime = "Your time"
    public static let noNextSeason = "Next season's calendar isn't on F1 TV yet"

    /// "Fri 21 Nov · 9:30 PM", in `timeZone`.
    public static func when(_ date: Date, timeZone: TimeZone) -> String {
        let format: Date.FormatString =
            "\(weekday: .abbreviated) \(day: .defaultDigits) \(month: .abbreviated) · \(hour: .defaultDigits(clock: .twelveHour, hourCycle: .oneBased)):\(minute: .twoDigits) \(dayPeriod: .standard(.abbreviated))"
        return DateText.format(date, format, calendar: DateText.calendar(timeZone))
    }

    /// "Times in your time zone (GMT)": the zone's short name at `date`, else its identifier.
    public static func zoneLine(_ timeZone: TimeZone, at date: Date) -> String {
        "Times in your time zone (\(timeZone.abbreviation(for: date) ?? timeZone.identifier))"
    }
}
