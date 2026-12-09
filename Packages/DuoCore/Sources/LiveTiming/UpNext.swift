import F1TV
import Foundation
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

    public init(
        now: Date, liveNow: [CatalogItem], featured: [CatalogItem], latest: Meeting?,
        latestContent: WeekendContent?, next: Meeting?, nextContent: WeekendContent?,
        nextIsUnderWay: Bool, lastYearRaces: [CatalogItem], bookmarks: [WatchBookmark],
        archive: [CatalogItem], finished: Set<Int>, watched: Set<Int>, timeZone: TimeZone
    ) {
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

        // 4. The next weekend's build-up, within a week of its start. While it runs, nothing from
        // after one of its sessions is "before" it.
        if let next = input.next, next.start.timeIntervalSince(now) < buildUpWindow {
            let sessions = input.nextContent?.sessions ?? []
            for v in input.nextContent?.videos ?? []
            where !input.nextIsUnderWay || !afterASession(v, sessions: sessions, now: now) {
                add(UpNextText.before(next.name), v)
            }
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
        if let b = input.bookmarks.first(where: {
            !$0.live && now.timeIntervalSince($0.savedAt) < resumeWindow && !used.contains($0.contentId)
        }) {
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

    /// A weekend's video from after one of its sessions: dated at or after the first of `sessions`
    /// to have started, or saying it is about a session in its title or kind ("Post-Qualifying
    /// Show", "Race Highlights", "Qualifying in 30").
    static func afterASession(_ video: CatalogItem, sessions: [CatalogItem], now: Date) -> Bool {
        let started = sessions.compactMap(\.start).filter { $0 <= now }.min()
        if let started, let start = video.start, start >= started { return true }
        let text = "\(video.title) \(video.genre)".lowercased()
        return text.contains("post-") || text.contains("highlights") || text.contains(" in 30")
    }

    /// The picks as their tiles read, with a pick dropped when its tile would read the same as an
    /// earlier one's: a video that isn't live shows only its reason and `UpNextText.plainTitle`,
    /// so two of them can match (two press conferences after the race). A live video, the schedule
    /// card and a saved place are never dropped this way. `calendar` is `plainTitle`'s.
    public static func distinctTiles(_ picks: [UpNextPick], now: Date, calendar: Calendar) -> [UpNextPick] {
        var seen = Set<String>()
        return picks.filter { pick in
            guard case .item(let reason, let item) = pick, !item.isLive else { return true }
            return seen.insert(reason + "\n" + UpNextText.plainTitle(item, now: now, calendar: calendar)).inserted
        }
    }

    /// "Nov 20": a meeting's date-only start or end, as the Calendar and the Archive show it.
    private static func dayText(_ date: Date) -> String {
        CalendarText.day(date)
    }
}

/// The kind of video a plain block stands for (`UpNextText.plainKind`, from F1 TV's subtype and
/// genre only); the app picks its symbol.
public enum PlainPictureKind: Sendable, Equatable, CaseIterable {
    /// Practice, qualifying, a sprint or the race.
    case session
    /// A show, analysis, an interview or a press conference.
    case talk
    /// Any other video: highlights, "Race in 30", a documentary.
    case video
    /// Up next's card for a race weekend, once the weekend has started.
    case weekend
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

    /// Whether a video's page shows it as Up next's tiles do (`plainTitle`, no picture): a race or
    /// session (`TimingRef.isSession`) of `season` that isn't live, which the viewer hasn't
    /// finished. Up next's rule (every pick that isn't live is plain; it never picks a finished
    /// one), for a page reached from anywhere. A live video, one watched to the end, another
    /// season's, or anything that isn't a session shows as F1 TV gives it.
    public static func showsPlain(_ item: CatalogItem, season: Int, finished: Bool) -> Bool {
        guard !item.isLive, !finished, let ref = item.timingRef, ref.isSession else { return false }
        return (item.year ?? ref.year) == season
    }

    /// The small line on a plain block, where a tile's or a page's picture is left out on purpose.
    public static let pictureHidden = "Picture hidden \u{00B7} no spoilers"
    /// Said once, on Up next's heading, when one of its tiles shows a plain block.
    public static let picturesHiddenSpoken = "Pictures are hidden to avoid spoilers"
    /// Said on a page's plain block.
    public static let pictureHiddenSpoken = "Picture hidden to avoid spoilers"

    /// What a plain block shows instead of a video's picture: the kind of video, from F1 TV's two
    /// kind fields only, its content subtype and its genre (a fixed list of categories such as
    /// "Race", "Practice", "Post-Race Show", "Race In 30"). Never from its title, its timing
    /// reference's title, its picture, or anything after its time, so a title that names a result
    /// can't change the symbol.
    /// - `.talk`: the subtype is analysis, a press conference, a show or an episodic show; or a
    ///   replay whose genre has the word "Show" ("Post-Race Show", "Pre-Qualifying Show").
    /// - `.session`: a replay (or scheduled or live event) whose genre is a session's: Race, Full
    ///   Race, Practice, Qualifying, Sprint, Sprint Race, Sprint Qualifying, Sprint Shootout.
    /// - `.video`: anything else (highlights, "Race In 30", features, documentaries).
    public static func plainKind(_ item: CatalogItem) -> PlainPictureKind {
        let subtype = item.subtype.uppercased().replacingOccurrences(of: "_", with: " ")
            .trimmingCharacters(in: .whitespaces)
        let genre = item.genre.trimmingCharacters(in: .whitespaces).lowercased()
        if ["ANALYSIS", "PRESS CONFERENCE", "SHOW", "EPISODIC SHOW", "INTERVIEW"].contains(subtype) {
            return .talk
        }
        guard ["REPLAY", "LIVE EVENT", "LIVE"].contains(subtype) else { return .video }
        if genre.split(whereSeparator: { !$0.isLetter }).contains("show") { return .talk }
        if sessionGenres.contains(genre) { return .session }
        return .video
    }

    /// F1 TV's genres for a session itself, lowercased.
    private static let sessionGenres: Set<String> = [
        "race", "full race", "practice", "qualifying", "sprint", "sprint race", "sprint qualifying",
        "sprint shootout",
    ]

    /// A video's tile title that can't name a result, for any pick that isn't live: F1 TV's own
    /// title or picture can carry a winner's name or a podium. The session's name for a session
    /// (`TimingRef.sessionName`: "Practice 2", "Race"), else F1 TV's kind of video (its genre:
    /// "Post-Race Show"), then the weekend with its season ("2026 São Paulo Grand Prix"), joined
    /// by " · ". Without either, F1 TV's kind in words (`CatalogItem.subtitle`, in `calendar`).
    public static func plainTitle(_ item: CatalogItem, now: Date, calendar: Calendar) -> String {
        let name = item.timingRef?.sessionName ?? item.genre.trimmingCharacters(in: .whitespaces)
        var weekend = item.meeting.trimmingCharacters(in: .whitespaces)
        if weekend.isEmpty, let ref = item.timingRef { weekend = ref.meetingName.trimmingCharacters(in: .whitespaces) }
        if !weekend.isEmpty, let year = item.year ?? item.timingRef?.year { weekend = "\(year) \(weekend)" }
        let parts = [name, weekend].filter { !$0.isEmpty }
        if parts.isEmpty { return item.subtitle(now: now, calendar: calendar) }
        return parts.joined(separator: " · ")
    }
}
