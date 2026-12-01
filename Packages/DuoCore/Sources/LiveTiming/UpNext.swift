import Foundation
import F1TV
import Library

/// Everything "Up next" reads, already fetched: no calls here.
public struct UpNextInput: Sendable {
    public var now: Date
    public var liveNow: [CatalogItem]
    public var featured: [CatalogItem]
    public var latest: Meeting?
    public var latestContent: WeekendContent?
    public var next: Meeting?
    public var nextContent: WeekendContent?
    public var nextIsUnderWay: Bool
    public var lastYearRaces: [CatalogItem]
    public var bookmarks: [WatchBookmark]
    public var archive: [CatalogItem]
    public var finished: Set<Int>
    public var watched: Set<Int>
    public var timeZone: TimeZone

    public init(now: Date, liveNow: [CatalogItem], featured: [CatalogItem], latest: Meeting?,
                latestContent: WeekendContent?, next: Meeting?, nextContent: WeekendContent?,
                nextIsUnderWay: Bool, lastYearRaces: [CatalogItem], bookmarks: [WatchBookmark],
                archive: [CatalogItem], finished: Set<Int>, watched: Set<Int>, timeZone: TimeZone) {
        self.now = now
        self.liveNow = liveNow
        self.featured = featured
        self.latest = latest
        self.latestContent = latestContent
        self.next = next
        self.nextContent = nextContent
        self.nextIsUnderWay = nextIsUnderWay
        self.lastYearRaces = lastYearRaces
        self.bookmarks = bookmarks
        self.archive = archive
        self.finished = finished
        self.watched = watched
        self.timeZone = timeZone
    }
}

public enum UpNextPick: Sendable, Equatable {
    case item(reason: String, CatalogItem)
    case weekend(reason: String, Meeting)
    case resume(reason: String, WatchBookmark)

    public var reason: String {
        switch self {
        case .item(let reason, _), .weekend(let reason, _), .resume(let reason, _): return reason
        }
    }
}

/// The "Up next" row's picks, in order (Android's `suggestions`).
public enum UpNext {
    public static let maxPicks = 7
    /// A session this recent is "In case you missed it"; older, "Catch up".
    public static let missedWindow: TimeInterval = 172_800
    /// The next weekend's build-up shows only this close to its start.
    public static let buildUpWindow: TimeInterval = 604_800
    /// A saved place this recent is offered again.
    public static let resumeWindow: TimeInterval = 259_200

    public static func picks(_ input: UpNextInput) -> [UpNextPick] {
        let now = input.now
        var picks: [UpNextPick] = []
        var used = Set<Int>()

        func fresh(_ i: CatalogItem) -> Bool {
            !i.isUpcoming(now: now) && !input.finished.contains(i.contentId) && i.pageId == nil && i.contentId > 0
        }
        func add(_ reason: String, _ i: CatalogItem) {
            guard fresh(i), !used.contains(i.contentId) else { return }
            picks.append(.item(reason: reason, i))
            used.insert(i.contentId)
        }

        // 1. Live now, even when finished.
        for i in input.liveNow where i.contentId > 0 && !used.contains(i.contentId) {
            picks.append(.item(reason: UpNextText.liveNow, i))
            used.insert(i.contentId)
        }

        // 2. Featured, in order.
        for i in input.featured { add(UpNextText.featured, i) }

        // 3. The latest session, or what follows it once watched.
        if let content = input.latestContent {
            let candidates = content.sessions.filter { !$0.isUpcoming(now: now) && !$0.isLive }
            var latest: CatalogItem?
            for c in candidates where latest == nil || (c.start ?? .distantPast) > (latest?.start ?? .distantPast) {
                latest = c
            }
            if let session = latest {
                if !input.watched.contains(session.contentId) {
                    let recent = session.start.map { now.timeIntervalSince($0) < missedWindow } ?? false
                    add(recent ? UpNextText.missed : UpNextText.catchUp, session)
                } else {
                    let stage = session.title.lowercased()
                    func rank(_ v: CatalogItem) -> Int? {
                        let text = "\(v.title) \(v.genre)".lowercased()
                        if text.contains("post-\(stage)") { return text.contains("show") ? 0 : 1 }
                        if text.contains("\(stage) in 30") || text.contains("\(stage) highlights") { return 2 }
                        return nil
                    }
                    let reason = stage.contains("qualifying") ? UpNextText.after(stage) : UpNextText.afterThe(stage)
                    var ranked: [(rank: Int, n: Int, v: CatalogItem)] = []
                    for (n, v) in content.videos.enumerated() {
                        if let r = rank(v) { ranked.append((r, n, v)) }
                    }
                    ranked.sort { ($0.rank, $0.n) < ($1.rank, $1.n) }
                    for r in ranked { add(reason, r.v) }
                }
            }
        }

        // 4. The next weekend's build-up, within a week of its start.
        if let next = input.next, next.start.timeIntervalSince(now) < buildUpWindow {
            for v in input.nextContent?.videos ?? [] { add(UpNextText.before(next.name), v) }
            if let last = input.lastYearRaces.first(where: { $0.meeting == next.name }) {
                add(UpNextText.lastYear(next.place), last)
            }
        }

        // 5. The schedule card, never dropped by the cap.
        var cardIndex: Int?
        if let next = input.next {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = input.timeZone
            var coming: CatalogItem?
            if input.nextIsUnderWay {
                coming = input.nextContent?.sessions.first(where: { ($0.start ?? .distantPast) > now })
            }
            let reason: String
            if let s = coming {
                reason = UpNextText.nextSession(title: s.title, when: s.subtitle(now: now, calendar: calendar))
            } else {
                reason = UpNextText.nextWeekend(from: dayText(next.start), to: dayText(next.end))
            }
            cardIndex = picks.count
            picks.append(.weekend(reason: reason, next))
        }

        // 6. Pick up where you left off.
        if let b = input.bookmarks.first(where: { !$0.live && now.timeIntervalSince($0.savedAt) < resumeWindow && !used.contains($0.contentId) }) {
            picks.append(.resume(reason: UpNextText.resume, b))
            used.insert(b.contentId)
        }

        // 7. One from the archive, a new one each day.
        let archive = input.archive.filter(fresh)
        if !archive.isEmpty {
            add(UpNextText.archive, archive[Int(now.timeIntervalSince1970 / 86_400) % archive.count])
        }

        // Cap: the schedule card stays.
        if let card = cardIndex, card >= maxPicks {
            return Array(picks.prefix(maxPicks - 1)) + [picks[card]]
        }
        return Array(picks.prefix(maxPicks))
    }

    /// "Nov 20": a meeting's date-only start or end is a UTC date, shown as F1 published it.
    private static func dayText(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        let utc = TimeZone(identifier: "UTC")!
        calendar.timeZone = utc
        let style = Date.VerbatimFormatStyle(
            format: "\(month: .abbreviated) \(day: .defaultDigits)",
            locale: Locale(identifier: "en_US_POSIX"),
            timeZone: utc,
            calendar: calendar)
        return date.formatted(style)
    }
}

/// Every word the "Up next" row shows.
public enum UpNextText {
    public static let title = "Up next"
    public static let liveNow = "Live now"
    public static let featured = "Featured on F1 TV"
    public static let missed = "In case you missed it"
    public static let catchUp = "Catch up"
    public static let resume = "Pick up where you left off"
    public static let archive = "From the archive"

    /// "After qualifying".
    public static func after(_ stage: String) -> String { "After \(stage)" }
    /// "After the race".
    public static func afterThe(_ stage: String) -> String { "After the \(stage)" }
    public static func before(_ weekend: String) -> String { "Before the \(weekend)" }
    public static func lastYear(_ place: String) -> String { "Last year in \(place)" }
    public static func nextSession(title: String, when: String) -> String { "Next: \(title) · \(when)" }
    public static func nextWeekend(from: String, to: String) -> String { "Next race weekend · \(from) to \(to)" }
}
