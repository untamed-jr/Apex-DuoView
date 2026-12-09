import F1TV
import Foundation
import Library
import LiveTiming
import Observation

/// "Up next" (build 33): what to watch next at the top of Race Weekend, each with its reason.
///
/// Wiring only. The order and the rules are DuoCore's `UpNext.picks`; this class gathers its
/// inputs and holds the picks.
///
/// - **Sources:** F1 TV's live now, its home page's featured items, last season's race replays (for
///   "Last year in {place}") and the archive's races, read together; the weekends from the
///   calendar (`CalendarService`): the latest, and the one under way, else the next. Each source
///   that fails is left empty (the calendar's are nil until it has been read), so a failure leaves
///   fewer picks or none, never an error. Last season's replays and the archive (two 100-result
///   searches that change rarely) are kept for the day once read with something in them.
/// - **Watched:** finished (`WatchHistory.isFinished`) and watched at all (`watchedMs > 0`) only
///   for the items the picks could use, read with the picks off the main actor.
/// - **Tiles that would read the same** are dropped after the first (`UpNext.distinctTiles`): a
///   video that isn't live shows only its reason and plain title.
/// - **Refreshes** come from Race Weekend only: its first showing, pull to refresh, a player
///   closing (with nothing left watched), and the calendar's weekends changing while the room is
///   there. Never two at once: a refresh asked for while one runs joins it, and one more run
///   follows it (however many asked meanwhile), so what the later asks saw is read; each caller
///   returns once the runs end.
@MainActor
@Observable
final class UpNextController {
    private(set) var picks: [UpNextPick] = []

    @ObservationIgnored private let catalogue: Catalogue
    @ObservationIgnored private let history: WatchHistory
    @ObservationIgnored private let recents: RecentsStore
    @ObservationIgnored private let calendar: CalendarService
    /// The runs in flight: a caller meanwhile waits for them rather than starting another.
    @ObservationIgnored private var running: Task<Void, Never>?
    /// A refresh was asked for while one ran: one more run follows it.
    @ObservationIgnored private var again = false
    /// Last season's race replays and the archive's races, for the day they were read.
    @ObservationIgnored private var daily: Daily?

    private struct Daily {
        var day: Date
        var lastYear: [CatalogItem]
        var archive: [CatalogItem]
    }

    init(catalogue: Catalogue, history: WatchHistory, recents: RecentsStore, calendar: CalendarService) {
        self.catalogue = catalogue
        self.history = history
        self.recents = recents
        self.calendar = calendar
    }

    /// Reads the sources (each failure left empty), then the picks off the main actor. While a run
    /// is in flight, it asks for one more after it and waits for both.
    func refresh() async {
        if let running {
            again = true
            await running.value
            return
        }
        // On the main actor: the last check of `again` and the release happen in one step, so an
        // ask after the runs end always starts a new one.
        let task = Task { [weak self] in
            guard let self else { return }
            repeat {
                self.again = false
                await self.load()
            } while self.again
            self.running = nil
        }
        running = task
        await task.value
    }

    /// One run: the sources, then the picks.
    private func load() async {
        let catalogue = catalogue
        let now = Date()
        let gregorian = CalendarService.gregorian
        let lastSeason = gregorian.component(.year, from: now) - 1
        let day = gregorian.startOfDay(for: now)
        let kept = daily?.day == day ? daily : nil
        async let liveRead = Self.items { try await catalogue.liveNow() }
        async let featuredRead = Self.items { try await catalogue.home().featured }
        async let lastYearRead = Self.items(kept: kept?.lastYear ?? []) {
            try await catalogue.raceReplays(season: lastSeason)
        }
        async let archiveRead = Self.items(kept: kept?.archive ?? []) { try await catalogue.archiveRaces() }
        let (live, featured, lastYear, archive) = await (liveRead, featuredRead, lastYearRead, archiveRead)
        daily = Daily(day: day, lastYear: lastYear, archive: archive)
        // The weekend under way, else the next to start: the focus weekend.
        let focus = calendar.underWay ?? calendar.next
        let latest = calendar.latest
        let sources = Sources(
            now: now, liveNow: live, featured: featured, latest: latest?.0, latestContent: latest?.1,
            next: focus?.0, nextContent: focus?.1, nextIsUnderWay: calendar.underWay != nil,
            lastYearRaces: lastYear, bookmarks: recents.all(), archive: archive, timeZone: .current)
        let made = await Self.picks(sources, history: history)
        if picks != made { picks = made }
    }

    /// One source's items: `kept` when it holds any, else read now; a failure (or a cancellation)
    /// is no items.
    nonisolated private static func items(
        kept: [CatalogItem] = [], _ read: @Sendable () async throws -> [CatalogItem]
    ) async -> [CatalogItem] {
        if !kept.isEmpty { return kept }
        return (try? await read()) ?? []
    }

    /// Everything `UpNextInput` takes but the watch history.
    private struct Sources: Sendable {
        var now: Date
        var liveNow: [CatalogItem]
        var featured: [CatalogItem]
        var latest: Meeting?
        var latestContent: WeekendContent?
        var next: Meeting?
        var nextContent: WeekendContent?
        var nextIsUnderWay: Bool
        var lastYearRaces: [CatalogItem]
        var bookmarks: [WatchBookmark]
        var archive: [CatalogItem]
        var timeZone: TimeZone
    }

    /// The watch history for the candidates only, then `UpNext.picks` without tiles that would
    /// read the same, off the main actor.
    @concurrent
    nonisolated private static func picks(_ s: Sources, history: WatchHistory) async -> [UpNextPick] {
        var candidates = Set<Int>()
        for list in [
            s.liveNow, s.featured, s.lastYearRaces, s.archive,
            s.latestContent?.sessions ?? [], s.latestContent?.videos ?? [],
            s.nextContent?.videos ?? [],
        ] {
            for item in list where item.contentId > 0 { candidates.insert(item.contentId) }
        }
        var finished = Set<Int>()
        var watched = Set<Int>()
        for id in candidates {
            if history.isFinished(id) { finished.insert(id) }
            if history.watchedMs(id) > 0 { watched.insert(id) }
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = s.timeZone
        let picks = UpNext.picks(
            UpNextInput(
                now: s.now, liveNow: s.liveNow, featured: s.featured, latest: s.latest,
                latestContent: s.latestContent, next: s.next, nextContent: s.nextContent,
                nextIsUnderWay: s.nextIsUnderWay, lastYearRaces: s.lastYearRaces, bookmarks: s.bookmarks,
                archive: s.archive, finished: finished, watched: watched, timeZone: s.timeZone))
        return UpNext.distinctTiles(picks, now: s.now, calendar: calendar)
    }
}
