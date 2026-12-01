import Combine
import F1TV
import Foundation
import SwiftUI

/// Race Weekend › Calendar. This season: "Upcoming" first (the page opens on it), the weekend under
/// way or next marked with its sessions in your time, then the season by month. From 2018 a past
/// season is its months; before 2018, its videos as `SeasonView` shows them. Half-open like a book
/// or flat, the months are on the left screen and the marked weekend's sessions on the right.
/// Meeting dates are date-only values, shown in UTC (F9); session times are in the phone's zone,
/// re-read when it changes and when the app comes to the front. The bell opens the reminders.
struct CalendarView: View {
    let context: RoomContext
    /// The weekend to mark (a tapped reminder's); nil marks the one under way or next.
    let focus: String?

    @Environment(FoldState.self) private var fold
    @Environment(\.scenePhase) private var scenePhase
    @State private var season: Int
    @State private var load: LoadState<[Meeting]> = .loading
    @State private var attempt = 0
    @State private var zone = TimeZone.current
    @State private var now = Date()
    @State private var showReminders = false
    /// The sessions of a marked weekend the calendar service doesn't hold.
    @State private var extraSessions: [String: WeekendContent] = [:]
    /// The page has been scrolled to Upcoming once for this season.
    @State private var scrolled = false

    private let thisYear: Int

    private static let firstSeason = 1981
    private static let firstSeasonWithWeekends = 2018
    private static let upcomingID = "upcoming"
    /// Each side of the fold needs this much room for the two-screen layout.
    private static let minimumPaneWidth: CGFloat = 280

    init(context: RoomContext, focus: String?) {
        self.context = context
        self.focus = focus
        let year = CalendarService.gregorian.component(.year, from: Date())
        thisYear = year
        _season = State(initialValue: year)
    }

    private var service: CalendarService { context.model.calendar }

    var body: some View {
        content
            .themedBackground()
            .navigationTitle(CalendarText.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { seasonPicker }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showReminders = true
                    } label: {
                        Image(systemName: "bell")
                    }
                    .accessibilityLabel(ReminderText.sessionReminders)
                }
            }
            .sheet(isPresented: $showReminders) {
                RemindersSheet(model: context.model) { showReminders = false }
            }
            .task(id: LoadKey(season: season, attempt: attempt)) { await loadSeason() }
            .task(id: page?.focus?.key) { await loadExtraSessions() }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange).receive(on: DispatchQueue.main)) { _ in
                readClock()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { readClock() }
            }
    }

    // MARK: Season

    private struct LoadKey: Hashable {
        var season: Int
        var attempt: Int
    }

    private var seasonPicker: some View {
        Picker("Season", selection: Binding(
            get: { season },
            set: { year in
                guard year != season else { return }
                season = year
                load = .loading
                scrolled = false
            })
        ) {
            ForEach(Array((Self.firstSeason...max(thisYear, Self.firstSeason)).reversed()), id: \.self) { year in
                Text(String(year)).tag(year)
            }
        }
        .pickerStyle(.menu)
    }

    /// Opening the Calendar refreshes this season (and the reminders with it); a past season is
    /// read once and kept.
    private func loadSeason() async {
        let year = season
        if year == thisYear { await service.refresh() }
        guard year >= Self.firstSeasonWithWeekends else { return }
        let service = service
        guard let result = await LoadState.run(keeping: load, { try await service.loadSeason(year) }),
              year == season else { return }
        load = result
    }

    private func retry() {
        load = .loading
        attempt += 1
    }

    /// The meetings on show: this season's as the service last read them, else what was loaded.
    private var state: LoadState<[Meeting]> {
        if season == thisYear, let held = service.meetings[season] { return .loaded(held) }
        return load
    }

    // MARK: The page

    private struct Page {
        var months: [CalendarMonth]
        var upcoming: [Meeting]
        /// The marked weekend (this season only).
        var focus: Meeting?
        var current: Bool
    }

    private var page: Page? {
        guard season >= Self.firstSeasonWithWeekends, let meetings = state.value else { return nil }
        return makePage(meetings)
    }

    private func makePage(_ meetings: [Meeting]) -> Page {
        let current = season == thisYear
        let built = SeasonCalendar.build(meetings, now: now, timeZone: zone, current: current)
        guard current else { return Page(months: built.months, upcoming: [], focus: nil, current: false) }
        var upcoming = built.upcoming
        var focusKey = built.focusKey
        // After this season's last weekend, with next season's calendar on F1 TV: its weekends
        // are the ones to come (as the lamp and the reminders see it).
        if upcoming.isEmpty, let later = service.meetings[season + 1], !later.isEmpty {
            let next = SeasonCalendar.build(later, now: now, timeZone: zone, current: true)
            upcoming = next.upcoming
            focusKey = next.focusKey
        }
        let known = meetings + service.meetings.values.flatMap { $0 }
        let marked = focus.flatMap { key in known.first { $0.key == key } }
            ?? focusKey.flatMap { key in known.first { $0.key == key } }
        return Page(months: built.months, upcoming: upcoming, focus: marked, current: true)
    }

    @ViewBuilder
    private var content: some View {
        if season < Self.firstSeasonWithWeekends {
            SeasonContent(season: season, context: context)
                .id(season)
        } else {
            LoadStateView(state: state, retry: retry) { meetings in
                let page = makePage(meetings)
                GeometryReader { proxy in
                    if let split = split(proxy.frame(in: .global)), let marked = page.focus {
                        HStack(spacing: 0) {
                            list(page, sessionsInline: false)
                                .frame(width: split.left)
                            Color.clear
                                .frame(width: split.gap)
                            sessionsPane(marked)
                                .frame(width: split.right)
                        }
                    } else {
                        list(page, sessionsInline: true)
                    }
                }
            }
        }
    }

    // MARK: Two screens

    private struct Split {
        var left: CGFloat
        var gap: CGFloat
        var right: CGFloat
    }

    /// Book or flat with an upright fold that leaves room on both sides: the widths to its left,
    /// of the fold, and to its right, in this view's frame (`frame` and the fold are both in
    /// full-screen coordinates).
    private func split(_ frame: CGRect) -> Split? {
        guard fold.posture == .book || fold.posture == .flat, let foldFrame = fold.foldFrame,
              foldFrame.height > foldFrame.width else { return nil }
        let left = foldFrame.minX - frame.minX
        let right = frame.maxX - foldFrame.maxX
        guard left >= Self.minimumPaneWidth, right >= Self.minimumPaneWidth else { return nil }
        return Split(left: left, gap: foldFrame.width, right: right)
    }

    private func sessionsPane(_ meeting: Meeting) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                yourTime
                NavigationLink(value: Route.weekend(meeting)) {
                    CalendarMeetingRow(meeting: meeting, marked: true)
                }
                .buttonStyle(.plain)
                sessionList(meeting)
            }
            .padding()
        }
    }

    // MARK: The list

    private func list(_ page: Page, sessionsInline: Bool) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if page.current {
                        if sessionsInline { yourTime }
                        upcomingSection(page, sessionsInline: sessionsInline)
                            .id(Self.upcomingID)
                    }
                    ForEach(Array(page.months.enumerated()), id: \.offset) { _, month in
                        monthSection(month, marked: page.focus?.key)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical)
            }
            .refreshable {
                extraSessions = [:]
                readClock()
                await service.refresh()
            }
            .onAppear { scrollToUpcoming(proxy, page: page) }
        }
    }

    /// Once per season shown: to the tapped reminder's weekend in Upcoming, else to Upcoming.
    private func scrollToUpcoming(_ proxy: ScrollViewProxy, page: Page) {
        guard !scrolled, page.current else { return }
        scrolled = true
        if let focus, page.upcoming.contains(where: { $0.key == focus }) {
            proxy.scrollTo(Self.upcomingID + "." + focus, anchor: .top)
        } else {
            proxy.scrollTo(Self.upcomingID, anchor: .top)
        }
    }

    private var yourTime: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(CalendarText.yourTime)
                .sectionLabel()
                .accessibilityAddTraits(.isHeader)
            Text(CalendarText.zoneLine(zone, at: now))
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private func upcomingSection(_ page: Page, sessionsInline: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(CalendarText.upcoming)
                .sectionLabel()
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 4)
            if page.upcoming.isEmpty {
                Text(CalendarText.noNextSeason)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.vertical, 12)
            }
            ForEach(page.upcoming) { meeting in
                let marked = meeting.key == page.focus?.key
                VStack(alignment: .leading, spacing: 8) {
                    NavigationLink(value: Route.weekend(meeting)) {
                        CalendarMeetingRow(meeting: meeting, marked: marked)
                    }
                    .buttonStyle(.plain)
                    if marked && sessionsInline {
                        sessionList(meeting)
                            .padding(.bottom, 12)
                    }
                }
                .id(Self.upcomingID + "." + meeting.key)
                Divider().overlay(Theme.hairline)
            }
        }
    }

    private func monthSection(_ month: CalendarMonth, marked: String?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(month.title)
                .sectionLabel()
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 4)
            ForEach(month.meetings) { meeting in
                NavigationLink(value: Route.weekend(meeting)) {
                    CalendarMeetingRow(meeting: meeting, marked: meeting.key == marked)
                }
                .buttonStyle(.plain)
                Divider().overlay(Theme.hairline)
            }
        }
    }

    // MARK: The marked weekend's sessions

    /// "Fri 21 Nov · 9:30 PM  Practice 1", in your time.
    @ViewBuilder
    private func sessionList(_ meeting: Meeting) -> some View {
        if let content = sessions(of: meeting.key) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(content.sessions) { item in
                    if let start = item.start {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(CalendarText.when(start, timeZone: zone))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(Theme.textSecondary)
                            Text(item.title)
                                .rowTitle(.subheadline)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .padding(.leading, 15)
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The weekend's sessions: the service's (under way, next or latest), else read for this page.
    private func sessions(of key: String) -> WeekendContent? {
        for pair in [service.underWay, service.next, service.latest] {
            if let pair, pair.0.key == key { return pair.1 }
        }
        return extraSessions[key]
    }

    /// A marked weekend the service doesn't hold (a reminder's weekend since passed) is read here;
    /// if it can't be, it shows no sessions.
    private func loadExtraSessions() async {
        guard let meeting = page?.focus, sessions(of: meeting.key) == nil else { return }
        let catalogue = context.model.catalogue
        let read = (try? await catalogue.weekend(meeting)) ?? WeekendContent()
        guard !Task.isCancelled else { return }
        extraSessions[meeting.key] = read
    }

    // MARK: Time zone

    /// The phone's zone and the time, read again (the zone may have changed).
    private func readClock() {
        NSTimeZone.resetSystemTimeZone()
        zone = .current
        now = Date()
    }
}

/// A weekend in the Calendar: name, round, place and date (a date-only value, shown in UTC so it
/// is the same day everywhere). The marked weekend has a red bar.
private struct CalendarMeetingRow: View {
    let meeting: Meeting
    let marked: Bool

    var body: some View {
        HStack(spacing: 12) {
            Capsule()
                .fill(marked ? Theme.accent : Color.clear)
                .frame(width: 3)
            VStack(alignment: .leading, spacing: 2) {
                Text(meeting.name).rowTitle()
                Text(detail).font(.caption).monospacedDigit().foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Theme.textTertiary)
        }
        .padding(.vertical, 12)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(marked ? .isSelected : [])
    }

    private var detail: String {
        var style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        style.timeZone = .gmt
        let round = meeting.round.map { "Round \($0) · " } ?? ""
        return "\(round)\(meeting.place.isEmpty ? "" : meeting.place + " · ")\(meeting.start.formatted(style))"
    }
}
