import F1TV
import Foundation
import LiveTiming

/// B8-AI Siri and Shortcuts: a driver Siri can be asked for ("Watch Hamilton's onboard"), from the
/// driver list of the last session whose timing loaded. Only who drives which car: never a
/// position, a time or anything else from the session.
public struct ShortcutDriver: Codable, Sendable, Hashable, Identifiable {
    /// The racing number, "44".
    public var number: String
    public var firstName: String
    public var lastName: String
    /// "HAM".
    public var tla: String

    public var id: String { number }

    public init(number: String, firstName: String, lastName: String, tla: String) {
        self.number = number
        self.firstName = firstName
        self.lastName = lastName
        self.tla = tla
    }

    /// "Lewis Hamilton", else the last name, else the code, else "Car 44".
    public var name: String {
        let full = [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
        if !full.isEmpty { return full }
        return tla.isEmpty ? "Car \(number)" : tla
    }
}

/// What the shortcuts do, as plain values.
public enum ShortcutPlan {
    /// The session's drivers, by racing number (numbers that aren't numbers last).
    public static func drivers(_ drivers: [String: DriverInfo]) -> [ShortcutDriver] {
        drivers.values
            .filter { !$0.number.isEmpty }
            .map { ShortcutDriver(number: $0.number, firstName: $0.firstName, lastName: $0.lastName, tla: $0.tla) }
            .sorted { a, b in
                switch (Int(a.number), Int(b.number)) {
                case let (x?, y?): return x != y ? x < y : a.number < b.number
                case (.some, nil): return true
                case (nil, .some): return false
                case (nil, nil): return a.number < b.number
                }
            }
    }

    /// The drivers a spoken or typed name matches: the full name, the last name, the code or the
    /// number, ignoring case and accents; a name's start matches too ("Ham"), unless something
    /// matches exactly ("1" is car 1, not also 16).
    public static func match(_ text: String, in drivers: [ShortcutDriver]) -> [ShortcutDriver] {
        let query = fold(text)
        guard !query.isEmpty else { return [] }
        let exact = drivers.filter { d in
            [d.name, d.lastName, d.firstName, d.tla, d.number].map(fold).contains(query)
        }
        if !exact.isEmpty { return exact }
        return drivers.filter { d in
            [d.name, d.lastName, d.firstName, d.tla, d.number].map(fold).contains { word in
                !word.isEmpty && (word == query || word.hasPrefix(query))
            }
        }
    }

    private static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The session "Open the multiview" opens: the first live session (one F1 TV files as a
    /// session, else the first live item), else the latest one to have started of `sessions`
    /// (the weekend under way and the latest weekend's), never one still to come.
    public static func session(liveNow: [CatalogItem], sessions: [CatalogItem], now: Date) -> CatalogItem? {
        let live = liveNow.filter(\.isLive)
        if let item = live.first(where: { $0.timingRef?.isSession == true }) ?? live.first { return item }
        return
            sessions
            .filter { item in item.start.map { $0 <= now } ?? false }
            .max { ($0.start ?? .distantPast) < ($1.start ?? .distantPast) }
    }

    /// The multiview opens for a session with two feeds or more on an account that has it; else
    /// the session's main feed plays.
    public static func usesMultiview(channelCount: Int, accountHasMultiview: Bool) -> Bool {
        channelCount >= 2 && accountHasMultiview
    }

    /// The main feed: the default one, else the first.
    public static func mainFeed(_ channels: [Channel]) -> Channel? {
        channels.first(where: \.isDefault) ?? channels.first
    }

    /// The driver's onboard among a session's feeds.
    public static func onboard(_ number: String, in channels: [Channel]) -> Channel? {
        guard let n = Int(number) else { return nil }
        return channels.first { $0.isOnboard && $0.racingNumber == n && $0.id != nil }
    }
}

/// The words Siri says or Shortcuts shows after an intent. None names a session's title (F1 TV's
/// title can carry a result), a position, a time or anything past the picture.
public enum ShortcutText {
    public static let openingMultiview = "Opening the multiview."
    public static let openingFeed = "Opening the session."
    public static let noSession = "There's no session to open yet."
    public static let signIn = "Open Apex DuoView and sign in to F1 TV first."
    public static let openingOnboard = "Opening the onboard."
    public static let noOnboard = "That driver has no onboard in this session."
    public static let onboardShowing = "That onboard is already on screen."
    public static let playerBusy = "The video can't change feeds right now. Try again in a moment."
    public static let couldNotPlace = "Couldn't put that onboard on screen. Change a feed with Feeds."
    public static let openingBoard = "Opening the Kitchen Board."
    public static let boardInPictureInPicture =
        "Bring the video back from picture in picture to open the Kitchen Board."
    public static let openingLamp = "Nothing is live. Opening the Countdown Lamp."
    public static let openingCalendar = "Opening the calendar."
    public static let calendarBehindVideo = "The calendar is open behind the video. Close the video to see it."
    public static let marked = "Moment marked."
    public static let nothingPlaying = "Nothing is playing. Mark a moment while you watch."
    public static let cannotMark = "Nothing to mark yet. Try again once the picture plays."
    public static let momentsFull = "This session has 100 moments. Delete one in the app first."
    public static let momentsOff = "My moments is off in Apex DuoView's Settings."
    public static let off = "Siri and Shortcuts are off in Apex DuoView's Settings, under New in beta 8."
}
