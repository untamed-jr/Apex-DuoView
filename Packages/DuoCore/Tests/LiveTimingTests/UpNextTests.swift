import Foundation
import Testing
import F1TV
import Library
@testable import LiveTiming

/// Synthetic catalogue items only (the F1 TV fixtures live in the other test bundle).
@Suite struct UpNextTests {
    static let zone = TimeZone(identifier: "America/Sao_Paulo")!
    static let now = Date(timeIntervalSince1970: 1_795_262_400) // 2026-11-21 12:00 UTC
    static func ago(_ seconds: TimeInterval) -> Date { now.addingTimeInterval(-seconds) }
    static let day: TimeInterval = 86_400

    static func item(_ id: Int, _ title: String = "", subtype: String = "REPLAY", genre: String = "", start: Date? = nil,
                     meeting: String = "", pageId: Int? = nil) -> CatalogItem {
        CatalogItem(contentId: id, title: title.isEmpty ? "Item \(id)" : title, subtype: subtype, genre: genre,
                    meeting: meeting, start: start, pageId: pageId)
    }

    static func meeting(_ name: String = "São Paulo Grand Prix", place: String = "São Paulo",
                        start: Date, end: Date) -> Meeting {
        Meeting(key: name, round: 20, name: name, place: place, start: start, end: end)
    }

    static func bookmark(_ id: Int, savedAgo: TimeInterval, live: Bool = false) -> WatchBookmark {
        WatchBookmark(contentId: id, title: "Saved \(id)", picturePath: nil, channelId: nil, positionMs: 60_000,
                      durationMs: 3_600_000, live: live, savedAt: ago(savedAgo))
    }

    static func input(liveNow: [CatalogItem] = [], featured: [CatalogItem] = [], latestContent: WeekendContent? = nil,
                      next: Meeting? = nil, nextContent: WeekendContent? = nil, underWay: Bool = false,
                      lastYear: [CatalogItem] = [], bookmarks: [WatchBookmark] = [], archive: [CatalogItem] = [],
                      finished: Set<Int> = [], watched: Set<Int> = [], now: Date = UpNextTests.now) -> UpNextInput {
        UpNextInput(now: now, liveNow: liveNow, featured: featured, latest: nil, latestContent: latestContent,
                    next: next, nextContent: nextContent, nextIsUnderWay: underWay, lastYearRaces: lastYear,
                    bookmarks: bookmarks, archive: archive, finished: finished, watched: watched, timeZone: zone)
    }

    static func ids(_ picks: [UpNextPick]) -> [Int] {
        picks.map {
            switch $0 {
            case .item(_, let i): return i.contentId
            case .resume(_, let b): return b.contentId
            case .weekend: return -1
            }
        }
    }

    /// A weekend 6 days off, so its schedule card is the only thing it adds without videos.
    static let comingSoon = meeting(start: now.addingTimeInterval(6 * day), end: now.addingTimeInterval(8 * day))

    // MARK: Live, featured

    @Test func liveFirstEvenIfFinished() {
        let live = Self.item(1, subtype: "LIVE")
        let picks = UpNext.picks(Self.input(liveNow: [live, Self.item(0, subtype: "LIVE")],
                                            featured: [Self.item(2), live], finished: [1, 2]))
        #expect(picks == [.item(reason: "Live now", live)])
        // Featured 2 is finished, so left out; the live item is not repeated as featured.
        let again = UpNext.picks(Self.input(liveNow: [live], featured: [live, Self.item(3)], finished: [1]))
        #expect(Self.ids(again) == [1, 3])
        #expect(again.map(\.reason) == ["Live now", "Featured on F1 TV"])
    }

    @Test func featuredInOrder() {
        let picks = UpNext.picks(Self.input(featured: [Self.item(5), Self.item(3), Self.item(4)]))
        #expect(Self.ids(picks) == [5, 3, 4])
        #expect(Set(picks.map(\.reason)) == ["Featured on F1 TV"])
    }

    @Test func finishedAndUpcomingLeftOut() {
        let future = Self.item(7, subtype: "LIVE_EVENT", start: Self.now.addingTimeInterval(3_600))
        let started = Self.item(8, subtype: "LIVE_EVENT", start: Self.ago(3_600))
        let picks = UpNext.picks(Self.input(
            featured: [Self.item(1), Self.item(2), future, started, Self.item(0), Self.item(9, pageId: 90)],
            finished: [2]))
        #expect(Self.ids(picks) == [1, 8])
    }

    // MARK: The latest weekend

    @Test func missedUnderTwoDaysElseCatchUp() {
        func picks(raceStartedAgo: TimeInterval) -> [UpNextPick] {
            let qualifying = Self.item(10, "Qualifying", subtype: "REPLAY", start: Self.ago(raceStartedAgo + Self.day))
            let race = Self.item(11, "Race", start: Self.ago(raceStartedAgo))
            let later = Self.item(12, "Sprint", subtype: "LIVE_EVENT", start: Self.now.addingTimeInterval(Self.day))
            return UpNext.picks(Self.input(latestContent: WeekendContent(sessions: [qualifying, race, later])))
        }
        let fresh = picks(raceStartedAgo: Self.day)
        #expect(Self.ids(fresh) == [11])
        #expect(fresh.map(\.reason) == ["In case you missed it"])
        let older = picks(raceStartedAgo: 3 * Self.day)
        #expect(Self.ids(older) == [11])
        #expect(older.map(\.reason) == ["Catch up"])
        // The window is two days, not a bit more.
        #expect(picks(raceStartedAgo: UpNext.missedWindow + 1).map(\.reason) == ["Catch up"])
        #expect(picks(raceStartedAgo: UpNext.missedWindow - 1).map(\.reason) == ["In case you missed it"])
    }

    @Test func latestSessionIsTheNewestStartedNotLiveOne() {
        let latest = Self.item(11, "Race", start: Self.ago(Self.day))
        let older = Self.item(10, "Qualifying", start: Self.ago(2 * Self.day))
        let oldest = Self.item(9, "Practice 3", start: Self.ago(3 * Self.day))
        // Started later than the race, but it is live now (and a future one is upcoming): neither is "latest".
        let live = Self.item(12, "Sprint", subtype: "LIVE", start: Self.ago(3_600))
        let upcoming = Self.item(13, "Warm-up", subtype: "LIVE_EVENT", start: Self.now.addingTimeInterval(3_600))
        // The newest first, in the middle and last of the array: the answer does not depend on the order.
        for sessions in [[latest, live, upcoming, older, oldest], [older, live, latest, oldest, upcoming],
                         [oldest, older, upcoming, live, latest]] {
            let picks = UpNext.picks(Self.input(latestContent: WeekendContent(sessions: sessions)))
            #expect(Self.ids(picks) == [11])
            #expect(picks.map(\.reason) == ["In case you missed it"])
        }
    }

    @Test func afterTheRaceRanked() {
        let race = Self.item(11, "Race", start: Self.ago(Self.day))
        let videos = [
            Self.item(21, "Race Highlights", subtype: "RACE HIGHLIGHTS", genre: "Highlights"),
            Self.item(22, "Post-Race Press Conference", subtype: "PRESS CONFERENCE", genre: "Press Conference"),
            Self.item(23, "Tech Talk", genre: "Tech Talk"),
            Self.item(24, "Post-Race Show", genre: "Post-Race Show"),
            Self.item(25, "Race in 30 minutes", genre: "Highlights"),
        ]
        let picks = UpNext.picks(Self.input(latestContent: WeekendContent(sessions: [race], videos: videos), watched: [11]))
        #expect(Self.ids(picks) == [24, 22, 21, 25])
        #expect(Set(picks.map(\.reason)) == ["After the race"])
    }

    @Test func afterQualifyingWording() {
        let quali = Self.item(11, "Qualifying", start: Self.ago(Self.day))
        let race = Self.item(12, "Race", subtype: "LIVE_EVENT", start: Self.now.addingTimeInterval(Self.day))
        let videos = [Self.item(21, "Qualifying Highlights", genre: "Highlights"), Self.item(22, "Post-Qualifying Show")]
        let picks = UpNext.picks(Self.input(latestContent: WeekendContent(sessions: [quali, race], videos: videos), watched: [11]))
        #expect(Self.ids(picks) == [22, 21])
        #expect(Set(picks.map(\.reason)) == ["After qualifying"])
    }

    // MARK: The next weekend

    @Test func buildUpOnlyWithinSevenDays() {
        let videos = [Self.item(31, "Build-up Show"), Self.item(32, "Previewing the race")]
        func picks(daysAway: Double) -> [UpNextPick] {
            let next = Self.meeting(start: Self.now.addingTimeInterval(daysAway * Self.day),
                                    end: Self.now.addingTimeInterval((daysAway + 2) * Self.day))
            return UpNext.picks(Self.input(next: next, nextContent: WeekendContent(videos: videos)))
        }
        let near = picks(daysAway: 6)
        #expect(Self.ids(near) == [31, 32, -1])
        #expect(near.map(\.reason).prefix(2) == ["Before the São Paulo Grand Prix", "Before the São Paulo Grand Prix"])
        let far = picks(daysAway: 8)
        #expect(Self.ids(far) == [-1])
        // The week is a strict limit.
        #expect(Self.ids(picks(daysAway: 7)) == [-1])
    }

    /// While the weekend runs, "Before the…" leaves out what came after one of its sessions: a
    /// video dated at or after the first session that has started, or one that says it is about a
    /// session ("Post-…", highlights, "… in 30") in its title or kind. Before the weekend, all.
    @Test func buildUpLeavesOutVideosFromAfterASession() {
        let quali = Self.item(51, "Qualifying", start: Self.ago(4 * 3_600))
        let race = Self.item(52, "Race", subtype: "LIVE_EVENT", start: Self.now.addingTimeInterval(Self.day))
        let videos = [
            Self.item(31, "Build-up Show", start: Self.ago(Self.day)),
            Self.item(32, "Post-Qualifying Show", start: Self.ago(3 * 3_600)),
            Self.item(33, "Qualifying Highlights"),
            Self.item(34, "Drivers' Press Conference"),
            Self.item(35, "Team Principals", genre: "Post-Qualifying Show"),
            Self.item(36, "Qualifying in 30"),
            Self.item(37, "Paddock Pass", start: Self.ago(2 * 3_600)),
        ]
        let content = WeekendContent(sessions: [quali, race], videos: videos)
        let running = Self.meeting(start: Self.ago(Self.day), end: Self.now.addingTimeInterval(2 * Self.day))
        let underWay = UpNext.picks(Self.input(next: running, nextContent: content, underWay: true))
        #expect(Self.ids(underWay) == [31, 34, -1])
        #expect(underWay.first?.reason == "Before the São Paulo Grand Prix")
        // Under way with no session started yet (the Thursday): only the words leave one out.
        let thursday = WeekendContent(sessions: [race], videos: videos)
        let early = UpNext.picks(Self.input(next: running, nextContent: thursday, underWay: true))
        #expect(Self.ids(early) == [31, 34, 37, -1])
        // Not under way: the weekend's videos are all build-up, as before (the cap keeps the card).
        let before = UpNext.picks(Self.input(next: Self.comingSoon, nextContent: content, underWay: false))
        #expect(Self.ids(before) == [31, 32, 33, 34, 35, 36, -1])
    }

    @Test func lastYearMatchedByMeeting() {
        let other = Self.item(40, "2025 Monaco Grand Prix", meeting: "Monaco Grand Prix")
        let first = Self.item(41, "2025 São Paulo Grand Prix", meeting: "São Paulo Grand Prix")
        let second = Self.item(42, "2024 São Paulo Grand Prix", meeting: "São Paulo Grand Prix")
        let picks = UpNext.picks(Self.input(next: Self.comingSoon, lastYear: [other, first, second]))
        #expect(Self.ids(picks) == [41, -1])
        #expect(picks[0].reason == "Last year in São Paulo")
        // Nothing matches: nothing added.
        #expect(Self.ids(UpNext.picks(Self.input(next: Self.comingSoon, lastYear: [other]))) == [-1])
    }

    @Test func scheduleCardUnderWayAndBefore() {
        let next = Self.meeting(start: Self.now.addingTimeInterval(-21 * 3_600), // Nov 20 15:00 UTC
                                end: Self.now.addingTimeInterval(27 * 3_600))    // Nov 22 15:00 UTC
        let quali = Self.item(51, "Qualifying", subtype: "LIVE_EVENT", start: Self.ago(4 * 3_600))
        let race = Self.item(52, "Race", subtype: "LIVE_EVENT", start: Self.now.addingTimeInterval(29 * 3_600)) // Nov 22 17:00 UTC
        let content = WeekendContent(sessions: [quali, race])

        let underWay = UpNext.picks(Self.input(next: next, nextContent: content, underWay: true))
        #expect(underWay == [.weekend(reason: "Next: Race · Sun, Nov 22 · 2:00 PM", next)])

        let before = UpNext.picks(Self.input(next: next, nextContent: content, underWay: false))
        #expect(before == [.weekend(reason: "Next race weekend · Nov 20 to Nov 22", next)])

        // Under way with nothing left to start falls back to the weekend's dates.
        let done = UpNext.picks(Self.input(next: next, nextContent: WeekendContent(sessions: [quali]), underWay: true))
        #expect(done.map(\.reason) == ["Next race weekend · Nov 20 to Nov 22"])
    }

    @Test func meetingDatesAreUTCNotThePhonesZone() {
        // 20 to 22 Nov at UTC midnight; in Sao Paulo (UTC-3) those instants are the evenings before.
        let next = Self.meeting(start: Date(timeIntervalSince1970: 1_795_132_800),  // 2026-11-20 00:00 UTC
                                end: Date(timeIntervalSince1970: 1_795_305_600))    // 2026-11-22 00:00 UTC
        let picks = UpNext.picks(Self.input(next: next, underWay: false))
        #expect(Self.zone.secondsFromGMT(for: next.start) == -10_800)
        #expect(picks.map(\.reason) == ["Next race weekend · Nov 20 to Nov 22"])
    }

    @Test func upNextWithoutNextWeekend() {
        let picks = UpNext.picks(Self.input(
            featured: [Self.item(1)],
            nextContent: WeekendContent(videos: [Self.item(31, "Build-up Show")]), underWay: true,
            lastYear: [Self.item(41, meeting: "São Paulo Grand Prix")]))
        #expect(Self.ids(picks) == [1])
        #expect(!picks.contains { if case .weekend = $0 { return true } else { return false } })
    }

    // MARK: Resume, archive, cap

    @Test func resumeUnderThreeDays() {
        func picks(_ bookmarks: [WatchBookmark], featured: [CatalogItem] = []) -> [UpNextPick] {
            UpNext.picks(Self.input(featured: featured, bookmarks: bookmarks))
        }
        let recent = picks([Self.bookmark(60, savedAgo: 2 * Self.day)])
        #expect(recent == [.resume(reason: "Pick up where you left off", Self.bookmark(60, savedAgo: 2 * Self.day))])
        #expect(picks([Self.bookmark(60, savedAgo: 4 * Self.day)]).isEmpty)
        // A live bookmark is skipped for the next one; a title already picked is not repeated.
        let skipping = picks([Self.bookmark(61, savedAgo: 3_600, live: true), Self.bookmark(62, savedAgo: 7_200)])
        #expect(Self.ids(skipping) == [62])
        let used = picks([Self.bookmark(1, savedAgo: 3_600), Self.bookmark(63, savedAgo: 7_200)], featured: [Self.item(1)])
        #expect(Self.ids(used) == [1, 63])
    }

    @Test func archiveRotatesDaily() {
        let archive = [Self.item(70), Self.item(71), Self.item(72)]
        func pick(day: Int) -> Int? {
            let at = Date(timeIntervalSince1970: Double(day) * 86_400 + 40_000)
            return Self.ids(UpNext.picks(Self.input(archive: archive, now: at))).first
        }
        for day in 20_000...20_005 {
            #expect(pick(day: day) == archive[day % 3].contentId)
        }
        #expect(pick(day: 20_000) != pick(day: 20_001))
        // Finished races are not offered.
        let picks = UpNext.picks(Self.input(archive: archive, finished: [70, 71, 72]))
        #expect(picks.isEmpty)
        #expect(UpNext.picks(Self.input(archive: archive)).first?.reason == "From the archive")
    }

    @Test func capKeepsScheduleCard() {
        let nine = (1...9).map { Self.item($0) }
        let capped = UpNext.picks(Self.input(featured: nine, next: Self.comingSoon))
        #expect(capped.count == 7)
        #expect(Self.ids(capped) == [1, 2, 3, 4, 5, 6, -1])

        // A card inside the first seven stays where it is and later picks are cut.
        let five = (1...5).map { Self.item($0) }
        let later = UpNext.picks(Self.input(featured: five, next: Self.comingSoon,
                                            bookmarks: [Self.bookmark(60, savedAgo: 3_600)],
                                            archive: [Self.item(70), Self.item(71)]))
        #expect(later.count == 7)
        #expect(Self.ids(later).prefix(7) == [1, 2, 3, 4, 5, -1, 60])
    }

    @Test func upNextTexts() {
        #expect(UpNextText.title == "Up next")
        #expect(UpNextText.liveNow == "Live now")
        #expect(UpNextText.featured == "Featured on F1 TV")
        #expect(UpNextText.missed == "In case you missed it")
        #expect(UpNextText.catchUp == "Catch up")
        #expect(UpNextText.resume == "Pick up where you left off")
        #expect(UpNextText.archive == "From the archive")
        #expect(UpNextText.after("qualifying") == "After qualifying")
        #expect(UpNextText.afterThe("race") == "After the race")
        #expect(UpNextText.before("Monaco Grand Prix") == "Before the Monaco Grand Prix")
        #expect(UpNextText.lastYear("Monte Carlo") == "Last year in Monte Carlo")
        #expect(UpNextText.nextSession(title: "Race", when: "Sun, Nov 22 · 2:00 PM") == "Next: Race · Sun, Nov 22 · 2:00 PM")
        #expect(UpNextText.nextWeekend(from: "Nov 20", to: "Nov 22") == "Next race weekend · Nov 20 to Nov 22")
        #expect(UpNext.maxPicks == 7)
        #expect(UpNext.missedWindow == 172_800 && UpNext.buildUpWindow == 604_800 && UpNext.resumeWindow == 259_200)
    }

    // MARK: Plain tiles

    static func ref(_ title: String, key: String? = "11412", year: Int = 2026,
                    meeting: String = "São Paulo Grand Prix") -> TimingRef {
        TimingRef(year: year, meetingKey: "1299", sessionKey: key, meetingName: meeting, title: title)
    }

    static var zoneCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    static func plain(_ item: CatalogItem) -> String {
        UpNextText.plainTitle(item, now: now, calendar: zoneCalendar)
    }

    /// A video's page shows plainly, as Up next's tiles do, for a race or session of this season
    /// that isn't live and that the viewer hasn't finished; anything else as F1 TV gives it.
    @Test func pageShowsPlainForThisSeasonsUnfinishedSessions() {
        func session(year: Int = 2026, subtype: String = "REPLAY") -> CatalogItem {
            CatalogItem(contentId: 1, title: "\(year) São Paulo Grand Prix", subtype: subtype, genre: "Race", year: year,
                        meeting: "São Paulo Grand Prix", timingRef: Self.ref("\(year) São Paulo Grand Prix", year: year))
        }
        #expect(UpNextText.showsPlain(session(), season: 2026, finished: false))
        let fp2 = CatalogItem(contentId: 2, title: "2026 São Paulo GP - Practice 2", genre: "Practice", year: 2026,
                              timingRef: Self.ref("2026 São Paulo GP - Practice 2"))
        #expect(UpNextText.showsPlain(fp2, season: 2026, finished: false))
        // Finished, live, or another season: as before.
        #expect(!UpNextText.showsPlain(session(), season: 2026, finished: true))
        #expect(!UpNextText.showsPlain(session(subtype: "LIVE"), season: 2026, finished: false))
        #expect(!UpNextText.showsPlain(session(year: 2025), season: 2026, finished: false))
        // Not a session (highlights carry the race's key, a show has no session title), or no
        // timing reference at all (a bookmark's page): as before.
        let highlights = CatalogItem(contentId: 3, title: "NOR wins in Brazil", genre: "Race Highlights", year: 2026,
                                     timingRef: Self.ref("NOR wins in Brazil"))
        #expect(!UpNextText.showsPlain(highlights, season: 2026, finished: false))
        #expect(!UpNextText.showsPlain(CatalogItem(contentId: 4, title: "Saved"), season: 2026, finished: false))
    }

    @Test func plainTitleNamesSessionAndWeekend() {
        // A session: its own name, never F1 TV's title.
        let fp2 = CatalogItem(contentId: 1, title: "2026 São Paulo GP - Practice 2", genre: "Practice", year: 2026,
                              meeting: "São Paulo Grand Prix", timingRef: Self.ref("2026 São Paulo GP - Practice 2"))
        #expect(Self.plain(fp2) == "Practice 2 · 2026 São Paulo Grand Prix")
        let fp3 = CatalogItem(contentId: 2, title: "2026 São Paulo GP - Practice 3", genre: "Practice", year: 2026,
                              meeting: "São Paulo Grand Prix", timingRef: Self.ref("2026 São Paulo GP - Practice 3"))
        #expect(Self.plain(fp3) == "Practice 3 · 2026 São Paulo Grand Prix")
        let race = CatalogItem(contentId: 3, title: "2025 São Paulo Grand Prix", genre: "Race", year: 2025,
                               meeting: "São Paulo Grand Prix",
                               timingRef: Self.ref("2025 São Paulo Grand Prix", year: 2025))
        #expect(Self.plain(race) == "Race · 2025 São Paulo Grand Prix")
        // A video about a session (it carries the race's own key): F1 TV's kind, not its title.
        let highlights = CatalogItem(contentId: 4, title: "NOR wins in Brazil", genre: "Race Highlights", year: 2026,
                                     meeting: "São Paulo Grand Prix", timingRef: Self.ref("NOR wins in Brazil"))
        #expect(Self.plain(highlights) == "Race Highlights · 2026 São Paulo Grand Prix")
        // The weekend from the timing reference when the tile has none.
        let noMeeting = CatalogItem(contentId: 5, title: "Winner's interview", genre: "Post-Race Show",
                                    timingRef: Self.ref("Winner's interview", key: nil))
        #expect(Self.plain(noMeeting) == "Post-Race Show · 2026 São Paulo Grand Prix")
        // No weekend: the kind alone (no bare year).
        #expect(Self.plain(CatalogItem(contentId: 6, title: "Winner", genre: "Drivers", year: 2026)) == "Drivers")
        // Nothing to go on: F1 TV's kind in words, never the title.
        #expect(Self.plain(CatalogItem(contentId: 7, title: "Winner", subtype: "PRESS_CONFERENCE")) == "Press conference")
    }

    /// A plain block's symbol comes from F1 TV's subtype and genre only, never a title. The pairs
    /// are the ones F1 TV's own pages carry (the F1TV fixtures).
    @Test func plainKindFollowsTheKindOfVideo() {
        func kind(_ subtype: String, _ genre: String, title: String = "Item") -> PlainPictureKind {
            UpNextText.plainKind(CatalogItem(contentId: 1, title: title, subtype: subtype, genre: genre))
        }
        // Sessions: a replay whose genre is a session's.
        #expect(kind("REPLAY", "Race") == .session)
        #expect(kind("REPLAY", "Practice") == .session)
        #expect(kind("REPLAY", "Qualifying") == .session)
        #expect(kind("REPLAY", "Sprint Qualifying") == .session)
        // Shows, analysis and press conferences, by subtype, or a replay of a "… Show" genre.
        #expect(kind("REPLAY", "Post-Race Show") == .talk)
        #expect(kind("REPLAY", "Pre-Qualifying Show") == .talk)
        #expect(kind("ANALYSIS", "Jolyon Palmer's Analysis") == .talk)
        #expect(kind("ANALYSIS", "Tech Talk") == .talk)
        #expect(kind("SHOW", "The Cooldown Room") == .talk)
        #expect(kind("EPISODIC_SHOW", "Off The Grid") == .talk)
        #expect(kind("PRESS CONFERENCE", "Race") == .talk)
        #expect(kind("PRESS_CONFERENCE", "") == .talk)
        // Highlights, even of a session, and anything else: a video.
        #expect(kind("HIGHLIGHTS", "Practice") == .video)
        #expect(kind("RACE HIGHLIGHTS", "Race Highlights") == .video)
        #expect(kind("EXTENDED HIGHLIGHTS", "Race In 30") == .video)
        #expect(kind("FEATURE", "Radio Rewind") == .video)
        #expect(kind("DOCUMENTARIES", "On The Limit") == .video)
        // The title never decides, nor does a timing reference's title.
        #expect(kind("HIGHLIGHTS", "Race Highlights", title: "Show-stopping win: the post-race show") == .video)
        #expect(kind("", "", title: "Jolyon Palmer's Analysis") == .video)
        let highlights = CatalogItem(contentId: 2, title: "NOR wins in Brazil", subtype: "HIGHLIGHTS",
                                     genre: "Race Highlights", year: 2026,
                                     timingRef: Self.ref("2026 São Paulo Grand Prix"))
        #expect(UpNextText.plainKind(highlights) == .video)
    }

    @Test func distinctTilesDropsSameReadingVideos() {
        func video(_ id: Int, live: Bool = false) -> CatalogItem {
            CatalogItem(contentId: id, title: "Conference \(id)", subtype: live ? "LIVE" : "REPLAY",
                        genre: "Press Conference", year: 2026, meeting: "São Paulo Grand Prix")
        }
        let picks: [UpNextPick] = [
            .item(reason: "Live now", video(1, live: true)), .item(reason: "Live now", video(2, live: true)),
            .item(reason: "After the race", video(3)), .item(reason: "After the race", video(4)),
            .item(reason: "Featured on F1 TV", video(5)),
            .weekend(reason: "Next race weekend · Nov 27 to Nov 29", Self.comingSoon),
            .resume(reason: "Pick up where you left off", Self.bookmark(60, savedAgo: 3_600)),
        ]
        let kept = UpNext.distinctTiles(picks, now: Self.now, calendar: Self.zoneCalendar)
        // Live videos show their own titles, and another reason reads differently: both kept. The
        // second "After the race" conference would read as the first: dropped.
        #expect(Self.ids(kept) == [1, 2, 3, 5, -1, 60])
    }
}
