import F1TV
import Foundation
import Observation

/// The weekends that matter between races: the one under way, the next and the latest, each with
/// its sessions, read from F1 TV's calendar when the app comes to the front and when the Calendar
/// opens. The reminders and (later) the widget hang their work on `onRefresh(_:)`.
@MainActor
@Observable
final class CalendarService {
    /// Each season's weekends, by year, as far as they have been read.
    private(set) var meetings: [Int: [Meeting]] = [:]
    /// The weekend under way (from its start until a day after its end), with its sessions.
    private(set) var underWay: (Meeting, WeekendContent)?
    /// The next weekend to start, with its sessions.
    private(set) var next: (Meeting, WeekendContent)?
    /// The latest weekend to have started, with its sessions.
    private(set) var latest: (Meeting, WeekendContent)?
    /// The sessions still to come, for the widget and the lamp.
    private(set) var snapshot: NextSessionsSnapshot?
    /// Whether a refresh has ever succeeded.
    private(set) var loadedOnce = false
    /// Called in order after each successful refresh.
    @ObservationIgnored private(set) var refreshHandlers: [@MainActor () -> Void] = []

    @ObservationIgnored private let catalogue: Catalogue
    /// The refresh in flight: a second caller waits for it rather than starting another.
    @ObservationIgnored private var inFlight: Task<Void, Never>?
    /// When the last successful refresh finished.
    @ObservationIgnored private var lastSuccess: Date?

    /// A refresh this soon after a successful one is skipped (the launch's and the activation's
    /// at a cold start), unless forced.
    static let freshFor: TimeInterval = 30

    init(catalogue: Catalogue) {
        self.catalogue = catalogue
    }

    /// Adds work to run after each successful refresh (the reminders, the widget).
    func onRefresh(_ handler: @escaping @MainActor () -> Void) {
        refreshHandlers.append(handler)
    }

    /// The seasons `NextWeekends.seasonsToAsk` names, then the weekend under way, the next and the
    /// latest with their sessions, then the snapshot, then the handlers. A failed refresh keeps
    /// what it had and calls no handler. Within `freshFor` of a successful one it does nothing,
    /// unless `force` (pull to refresh, "Try again"); a refresh in flight is joined either way.
    func refresh(force: Bool = false) async {
        if let inFlight {
            await inFlight.value
            return
        }
        if !force, let lastSuccess, Date().timeIntervalSince(lastSuccess) < Self.freshFor { return }
        let task = Task { await self.load() }
        inFlight = task
        await task.value
        inFlight = nil
    }

    /// A season's weekends: the ones already read, else read now and kept. nil when they can't be read.
    func season(_ year: Int) async -> [Meeting]? {
        try? await loadSeason(year)
    }

    /// As `season(_:)`, but throws why a season couldn't be read (for a screen's "Try again").
    func loadSeason(_ year: Int) async throws -> [Meeting] {
        if let held = meetings[year] { return held }
        let read = try await catalogue.calendar(season: year)
        meetings[year] = read
        return read
    }

    /// The Gregorian calendar in the phone's zone: the season's year is a Gregorian one, whatever
    /// calendar the phone shows.
    nonisolated static var gregorian: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    private func load() async {
        let now = Date()
        let calendar = Self.gregorian
        let year = calendar.component(.year, from: now)
        do {
            var read: [Int: [Meeting]] = [:]
            let thisYear = try await catalogue.calendar(season: year)
            read[year] = thisYear
            let seasons = NextWeekends.seasonsToAsk(
                now: now, calendar: calendar,
                thisYearHasUpcoming: NextWeekends.pick(thisYear, now: now).next != nil,
                thisYearIsEmpty: thisYear.isEmpty)
            for season in seasons where read[season] == nil {
                read[season] = try await catalogue.calendar(season: season)
            }
            let picked = NextWeekends.pick(seasons.flatMap { read[$0] ?? [] }, now: now)
            var contents: [String: WeekendContent] = [:]
            for meeting in [picked.underWay, picked.next, picked.latest].compactMap({ $0 })
            where contents[meeting.key] == nil {
                contents[meeting.key] = try await catalogue.weekend(meeting)
            }
            func paired(_ meeting: Meeting?) -> (Meeting, WeekendContent)? {
                guard let meeting, let content = contents[meeting.key] else { return nil }
                return (meeting, content)
            }
            for (season, list) in read { meetings[season] = list }
            underWay = paired(picked.underWay)
            next = paired(picked.next)
            latest = paired(picked.latest)
            snapshot = NextSessionsSnapshot.make(weekends: [underWay, next].compactMap { $0 }, now: now)
            loadedOnce = true
            lastSuccess = Date()
        } catch {
            // A failed refresh (or one cancelled) keeps what it had.
            return
        }
        for handler in refreshHandlers { handler() }
    }
}
