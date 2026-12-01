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
///   fewer picks or none, never an error.
/// - **Watched:** finished (`WatchHistory.isFinished`) and watched at all (`watchedMs > 0`) only for
///   the items the picks could use, read with the picks off the main actor.
/// - **Refreshes** come from Race Weekend (its first showing, pull to refresh, a player closing)
///   and after each calendar refresh. A newer refresh, or a cancelled one, drops the older one's
///   picks.
@MainActor
@Observable
final class UpNextController {
    private(set) var picks: [UpNextPick] = []

    @ObservationIgnored private let catalogue: Catalogue
    @ObservationIgnored private let history: WatchHistory
    @ObservationIgnored private let recents: RecentsStore
    @ObservationIgnored private let calendar: CalendarService
    /// Bumped by every refresh: an older one's picks are dropped.
    @ObservationIgnored private var generation = 0

    init(catalogue: Catalogue, history: WatchHistory, recents: RecentsStore, calendar: CalendarService) {
        self.catalogue = catalogue
        self.history = history
        self.recents = recents
        self.calendar = calendar
    }

    /// Reads the sources (each failure left empty), then the picks off the main actor.
    func refresh() async {
        generation &+= 1
        let mine = generation
        let catalogue = catalogue
        let now = Date()
        let lastSeason = CalendarService.gregorian.component(.year, from: now) - 1
        async let liveRead = Self.items { try await catalogue.liveNow() }
        async let featuredRead = Self.items { try await catalogue.home().featured }
        async let lastYearRead = Self.items { try await catalogue.raceReplays(season: lastSeason) }
        async let archiveRead = Self.items { try await catalogue.archiveRaces() }
        let (live, featured, lastYear, archive) = await (liveRead, featuredRead, lastYearRead, archiveRead)
        guard !Task.isCancelled, mine == generation else { return }
        // The weekend under way, else the next to start: the focus weekend.
        let focus = calendar.underWay ?? calendar.next
        let latest = calendar.latest
        let sources = Sources(
            now: now, liveNow: live, featured: featured, latest: latest?.0, latestContent: latest?.1,
            next: focus?.0, nextContent: focus?.1, nextIsUnderWay: calendar.underWay != nil,
            lastYearRaces: lastYear, bookmarks: recents.all(), archive: archive, timeZone: .current)
        let made = await Self.picks(sources, history: history)
        guard !Task.isCancelled, mine == generation else { return }
        if picks != made { picks = made }
    }

    /// One source's items; a failure (or a cancellation) is no items.
    nonisolated private static func items(
        _ read: @Sendable () async throws -> [CatalogItem]
    ) async -> [CatalogItem] {
        (try? await read()) ?? []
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

    /// The watch history for the candidates only, then `UpNext.picks`, off the main actor.
    @concurrent
    nonisolated private static func picks(_ s: Sources, history: WatchHistory) async -> [UpNextPick] {
        var candidates = Set<Int>()
        for list in [s.liveNow, s.featured, s.lastYearRaces, s.archive,
                     s.latestContent?.sessions ?? [], s.latestContent?.videos ?? [],
                     s.nextContent?.videos ?? []] {
            for item in list where item.contentId > 0 { candidates.insert(item.contentId) }
        }
        var finished = Set<Int>()
        var watched = Set<Int>()
        for id in candidates {
            if history.isFinished(id) { finished.insert(id) }
            if history.watchedMs(id) > 0 { watched.insert(id) }
        }
        return UpNext.picks(UpNextInput(
            now: s.now, liveNow: s.liveNow, featured: s.featured, latest: s.latest,
            latestContent: s.latestContent, next: s.next, nextContent: s.nextContent,
            nextIsUnderWay: s.nextIsUnderWay, lastYearRaces: s.lastYearRaces, bookmarks: s.bookmarks,
            archive: s.archive, finished: finished, watched: watched, timeZone: s.timeZone))
    }
}
