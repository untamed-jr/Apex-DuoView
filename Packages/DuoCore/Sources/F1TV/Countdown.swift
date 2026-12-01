import Foundation

public enum CountdownReading: Sendable, Equatable {
    case counting(text: String, lights: Int)
    case live
}

public enum Countdown {
    /// "Pretend the next session is in 6 minutes".
    public static let pretendLead: TimeInterval = 360

    /// `.live` at the start and after; else the text and lit lights for the time left (a part
    /// second counts as a whole one).
    public static func reading(to start: Date, now: Date) -> CountdownReading {
        let seconds = Int(start.timeIntervalSince(now).rounded(.up))
        if seconds <= 0 { return .live }
        return .counting(text: text(seconds: seconds), lights: lights(seconds: seconds))
    }

    /// A day or more: "2 d 4 h"; under a day: "4:12:09".
    public static func text(seconds: Int) -> String {
        let s = max(0, seconds)
        if s >= 86_400 { return "\(s / 86_400) d \(s % 86_400 / 3_600) h" }
        let two = { (n: Int) in n < 10 ? "0\(n)" : "\(n)" }
        return "\(s / 3_600):\(two(s % 3_600 / 60)):\(two(s % 60))"
    }

    /// None above 5:00 left, then one more each minute: all five for the last minute.
    public static func lights(seconds: Int) -> Int {
        guard seconds > 0, seconds <= 300 else { return 0 }
        return min(5, (300 - seconds) / 60 + 1)
    }
}

public enum LampText {
    public static let title = "Countdown Lamp"
    public static let lightsOutIn = "Lights out in"
    public static let liveNow = "Live now"
    public static let watch = "Watch"
    public static let noNextSeason = CalendarText.noNextSeason
    public static let openApp = "Open Apex DuoView to load the calendar"

    public static func next(_ session: String) -> String { "Next: \(session)" }

    /// "Race Sun 22 Nov", in `timeZone`.
    public static func race(_ date: Date, timeZone: TimeZone) -> String {
        let format: Date.FormatString = "\(weekday: .abbreviated) \(day: .defaultDigits) \(month: .abbreviated)"
        return "Race " + DateText.format(date, format, calendar: DateText.calendar(timeZone))
    }
}
