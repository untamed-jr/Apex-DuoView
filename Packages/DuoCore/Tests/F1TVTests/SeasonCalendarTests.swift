import Foundation
import Testing

@testable import F1TV

private func calDate(_ iso: String) -> Date {
    ISO8601DateFormatter().date(from: iso)!
}

private func calFixture(_ name: String) throws -> JSONValue {
    let url = Bundle.module.resourceURL!.appendingPathComponent("Fixtures/\(name).json")
    return try JSONValue.parse(Data(contentsOf: url))
}

private func calMeetings() throws -> [Meeting] {
    Parsers.calendar(try calFixture("calendar-2026"))
}

private func calZone(_ id: String) -> TimeZone { TimeZone(identifier: id)! }

/// The fixture's weekends: two tests (Feb), Australia, China, Japan (Mar), Miami (May).
@Suite struct SeasonCalendarTests {
    @Test func monthsFromFixture() throws {
        let meetings = try calMeetings()
        let cal = SeasonCalendar.build(
            meetings, now: calDate("2026-03-20T12:00:00Z"), timeZone: calZone("UTC"), current: true)
        #expect(cal.months.map(\.title) == ["February", "March", "May"])
        #expect(cal.months.map { $0.meetings.count } == [2, 3, 1])
        // Every meeting is in exactly one month, in calendar order.
        #expect(cal.months.flatMap(\.meetings).map(\.key) == meetings.map(\.key))
    }

    @Test func upcomingFromMidSeason() throws {
        let cal = SeasonCalendar.build(
            try calMeetings(), now: calDate("2026-03-20T12:00:00Z"), timeZone: calZone("UTC"), current: true)
        #expect(cal.upcoming.map(\.key) == ["1281", "1284"])
        #expect(cal.focusKey == "1281")
    }

    @Test func underWayIsFocus() throws {
        let meetings = try calMeetings()
        let china = try #require(meetings.first { $0.key == "1280" })
        func focus(_ now: Date) -> String? {
            SeasonCalendar.build(meetings, now: now, timeZone: calZone("UTC"), current: true).focusKey
        }
        #expect(focus(china.start.addingTimeInterval(3_600)) == "1280")
        #expect(focus(china.end.addingTimeInterval(23 * 3_600)) == "1280")
        #expect(focus(china.end.addingTimeInterval(25 * 3_600)) == "1281")
        // Still listed under Upcoming while under way, gone after.
        let during = SeasonCalendar.build(
            meetings, now: china.end.addingTimeInterval(23 * 3_600), timeZone: calZone("UTC"), current: true)
        #expect(during.upcoming.first?.key == "1280")
        let after = SeasonCalendar.build(
            meetings, now: china.end.addingTimeInterval(25 * 3_600), timeZone: calZone("UTC"), current: true)
        #expect(after.upcoming.first?.key == "1281")
    }

    @Test func nothingUpcomingAfterLastWeekend() throws {
        let meetings = try calMeetings()
        let last = try #require(meetings.map(\.end).max())
        let cal = SeasonCalendar.build(
            meetings, now: last.addingTimeInterval(2 * 86_400), timeZone: calZone("UTC"), current: true)
        #expect(cal.upcoming.isEmpty)
        #expect(cal.focusKey == nil)
        #expect(!cal.months.isEmpty)
    }

    @Test func pastSeasonHasNoUpcoming() throws {
        let cal = SeasonCalendar.build(
            try calMeetings(), now: calDate("2026-01-01T00:00:00Z"), timeZone: calZone("UTC"), current: false)
        #expect(cal.upcoming.isEmpty)
        #expect(cal.focusKey == nil)
        #expect(cal.months.count == 3)
    }

    @Test func dayFollowsTimeZone() {
        let session = calDate("2026-11-22T06:00:00Z")
        #expect(CalendarText.when(session, timeZone: calZone("America/Los_Angeles")) == "Sat 21 Nov · 10:00 PM")
        #expect(CalendarText.when(session, timeZone: calZone("Europe/London")) == "Sun 22 Nov · 6:00 AM")
    }

    /// A meeting's dates are date-only UTC values: its month is that date's, whatever the zone.
    @Test func monthIsTheMeetingsDate() {
        let miami = Meeting(
            key: "m", round: 6, name: "Miami Grand Prix", place: "Miami",
            start: calDate("2026-05-01T00:00:00Z"), end: calDate("2026-05-03T23:59:59Z"))
        for zone in ["America/Los_Angeles", "Asia/Tokyo", "Europe/London"] {
            let cal = SeasonCalendar.build(
                [miami], now: calDate("2026-01-01T00:00:00Z"), timeZone: calZone(zone), current: true)
            #expect(cal.months.map(\.title) == ["May"], "zone \(zone)")
        }
    }

    @Test func zoneLine() {
        let november = calDate("2026-11-22T12:00:00Z")
        #expect(CalendarText.zoneLine(calZone("Europe/London"), at: november) == "Times in your time zone (GMT)")
    }

    @Test func zoneLineFollowsSummerTime() {
        let london = calZone("Europe/London")
        // Summer time reads "BST" on Apple's platforms and "GMT+1" on Linux; never "GMT".
        let summer = ["Times in your time zone (BST)", "Times in your time zone (GMT+1)"]
        #expect(summer.contains(CalendarText.zoneLine(london, at: calDate("2026-07-15T12:00:00Z"))))
        // The abbreviation is read at the date: the clocks go back on 25 Oct 2026.
        #expect(summer.contains(CalendarText.zoneLine(london, at: calDate("2026-10-24T12:00:00Z"))))
        #expect(CalendarText.zoneLine(london, at: calDate("2026-10-26T12:00:00Z")) == "Times in your time zone (GMT)")
    }

    /// A meeting's dates are date-only UTC values, shown as F1 published them: the same day in
    /// every zone and with any calendar on the phone (the Archive showed a weekend a day early
    /// west of UTC). The Calendar's rows, the Archive's and Up next's card all use this text.
    @Test func meetingDayIsTheUTCDate() {
        let start = calDate("2026-11-20T00:00:00Z")
        #expect(CalendarText.day(start) == "Nov 20")
        #expect(CalendarText.day(calDate("2026-05-01T00:00:00Z")) == "May 1")
        let saoPaulo = Meeting(
            key: "sp", round: 21, name: "São Paulo Grand Prix", place: "São Paulo",
            start: start, end: calDate("2026-11-22T00:00:00Z"))
        #expect(CalendarText.meetingLine(saoPaulo) == "Round 21 · São Paulo · Nov 20")
        // No round (testing) and no place: only what is known.
        let testing = Meeting(key: "t", name: "Pre-Season Testing", place: "", start: start, end: start)
        #expect(CalendarText.meetingLine(testing) == "Nov 20")
    }

    @Test func texts() {
        #expect(CalendarText.title == "Calendar")
        #expect(CalendarText.upcoming == "Upcoming")
        #expect(CalendarText.yourTime == "Your time")
        #expect(CalendarText.noNextSeason == "Next season's calendar isn't on F1 TV yet")
    }

    /// The session list's time and the tile subtitle share one builder but keep their own layouts.
    @Test func layoutsStayDistinct() {
        let date = calDate("2026-11-22T22:00:00Z")
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = calZone("UTC")
        #expect(CatalogItem.sessionTime(date, calendar: cal) == "Sun, Nov 22 · 10:00 PM")
        #expect(CalendarText.when(date, timeZone: calZone("UTC")) == "Sun 22 Nov · 10:00 PM")
    }
}
