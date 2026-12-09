import Foundation
import Testing

@testable import F1TV

private func nsDate(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

private func nsMeeting(_ key: String, _ start: String, _ end: String) -> Meeting {
    Meeting(key: key, round: 1, name: "GP \(key)", place: key, start: nsDate(start), end: nsDate(end))
}

private func nsWeekend(_ key: String, _ sessions: [(Int, String, String)]) -> (Meeting, WeekendContent) {
    let items = sessions.map { CatalogItem(contentId: $0.0, title: $0.1, start: nsDate($0.2)) }
    return (nsMeeting(key, "2026-11-20T00:00:00Z", "2026-11-22T23:59:59Z"), WeekendContent(sessions: items))
}

private var nsUTC: Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}

@Suite struct NextSessionsTests {
    let a = nsMeeting("a", "2026-03-06T00:00:00Z", "2026-03-08T23:59:59Z")
    let b = nsMeeting("b", "2026-03-13T00:00:00Z", "2026-03-15T23:59:59Z")
    let c = nsMeeting("c", "2026-03-27T00:00:00Z", "2026-03-29T23:59:59Z")

    @Test func pickLatestUnderWayNext() {
        // Out of order on purpose: the pick sorts by start.
        let meetings = [c, a, b]
        // Between a and b, a day and a half after a ended: a is over, nothing under way.
        var p = NextWeekends.pick(meetings, now: nsDate("2026-03-11T00:00:00Z"))
        #expect(p.latest?.key == "a")
        #expect(p.underWay == nil)
        #expect(p.next?.key == "b")
        // During b.
        p = NextWeekends.pick(meetings, now: nsDate("2026-03-14T12:00:00Z"))
        #expect(p.latest?.key == "b")
        #expect(p.underWay?.key == "b")
        #expect(p.next?.key == "c")
        // 23 h after b's end: still under way; 25 h: over.
        p = NextWeekends.pick(meetings, now: b.end.addingTimeInterval(23 * 3_600))
        #expect(p.underWay?.key == "b")
        p = NextWeekends.pick(meetings, now: b.end.addingTimeInterval(25 * 3_600))
        #expect(p.underWay == nil)
        // Exactly at a start: it has started.
        p = NextWeekends.pick(meetings, now: c.start)
        #expect(p.latest?.key == "c")
        #expect(p.underWay?.key == "c")
        #expect(p.next == nil)
        // Before the season, and with nothing.
        p = NextWeekends.pick(meetings, now: nsDate("2026-01-01T00:00:00Z"))
        #expect(p.latest == nil && p.underWay == nil && p.next?.key == "a")
        let none = NextWeekends.pick([], now: nsDate("2026-01-01T00:00:00Z"))
        #expect(none.latest == nil && none.underWay == nil && none.next == nil)
        #expect(NextWeekends.underWayTail == 86_400)
    }

    @Test func seasonsToAskAtYearTurn() {
        let now = nsDate("2026-12-31T23:00:00Z")
        #expect(
            NextWeekends.seasonsToAsk(now: now, calendar: nsUTC, thisYearHasUpcoming: nil, thisYearIsEmpty: false) == [
                2026
            ])
        #expect(
            NextWeekends.seasonsToAsk(now: now, calendar: nsUTC, thisYearHasUpcoming: false, thisYearIsEmpty: false)
                == [2026, 2027])
        #expect(
            NextWeekends.seasonsToAsk(now: now, calendar: nsUTC, thisYearHasUpcoming: true, thisYearIsEmpty: false) == [
                2026
            ])
    }

    @Test func seasonsToAskInJanuaryWhenEmpty() {
        let january = nsDate("2027-01-05T10:00:00Z")
        // This year's calendar is empty: last year's carries the latest weekend.
        #expect(
            NextWeekends.seasonsToAsk(now: january, calendar: nsUTC, thisYearHasUpcoming: nil, thisYearIsEmpty: true)
                == [2026, 2027])
        // Empty and with nothing upcoming: last, this and next year's.
        #expect(
            NextWeekends.seasonsToAsk(now: january, calendar: nsUTC, thisYearHasUpcoming: false, thisYearIsEmpty: true)
                == [2026, 2027, 2028])
        // Not empty: last year's is not asked for.
        #expect(
            NextWeekends.seasonsToAsk(now: january, calendar: nsUTC, thisYearHasUpcoming: true, thisYearIsEmpty: false)
                == [2027])
    }

    @Test func seasonYearFollowsTheCalendarsZone() {
        // 2026-12-31T23:00Z is already 2027 in Tokyo.
        var tokyo = Calendar(identifier: .gregorian)
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        #expect(
            NextWeekends.seasonsToAsk(
                now: nsDate("2026-12-31T23:00:00Z"), calendar: tokyo, thisYearHasUpcoming: nil, thisYearIsEmpty: false)
                == [2027])
    }

    @Test func snapshotRoundTrip() throws {
        let weekend = nsWeekend(
            "a",
            [
                (1, "Practice 1", "2026-11-20T17:30:00Z"),
                (2, "Sprint", "2026-11-21T14:00:00Z"),
                (3, "Race", "2026-11-22T17:00:00Z"),
            ])
        let now = nsDate("2026-11-19T12:00:00Z")
        let snapshot = NextSessionsSnapshot.make(weekends: [weekend], now: now)
        #expect(snapshot.savedAt == now)
        #expect(snapshot.sessions.map(\.contentId) == [1, 2, 3])
        let race = nsDate("2026-11-22T17:00:00Z")
        // Every session of the weekend carries the Race's start, never the Sprint's.
        #expect(snapshot.sessions.allSatisfy { $0.raceStart == race })
        #expect(snapshot.sessions[0].weekend == "GP a")
        #expect(snapshot.sessions[0].weekendKey == "a")
        let data = try JSONEncoder().encode(snapshot)
        #expect(try JSONDecoder().decode(NextSessionsSnapshot.self, from: data) == snapshot)
        #expect(NextSessionsSnapshot.defaultsKey == "nextSessions")
    }

    @Test func raceStartIsNilWithoutARace() {
        let weekend = nsWeekend(
            "a", [(1, "Practice 1", "2026-11-20T17:30:00Z"), (2, "Sprint", "2026-11-21T14:00:00Z")])
        let snapshot = NextSessionsSnapshot.make(weekends: [weekend], now: nsDate("2026-11-19T12:00:00Z"))
        #expect(snapshot.sessions.allSatisfy { $0.raceStart == nil })
        // "Race" exactly: a "Post-Race Show" is not the Race.
        let show = nsWeekend("a", [(1, "Post-Race Show", "2026-11-22T19:00:00Z"), (2, "race", "2026-11-22T17:00:00Z")])
        let s2 = NextSessionsSnapshot.make(weekends: [show], now: nsDate("2026-11-19T12:00:00Z"))
        #expect(s2.sessions.allSatisfy { $0.raceStart == nsDate("2026-11-22T17:00:00Z") })
    }

    @Test func snapshotKeepsThreeHoursAndSorts() {
        let w1 = nsWeekend("a", [(1, "Race", "2026-11-22T17:00:00Z")])
        let w2 = nsWeekend("b", [(2, "Practice 1", "2026-11-20T17:30:00Z"), (3, "Qualifying", "2026-11-22T10:00:00Z")])
        // At 12:59 Qualifying (10:00) began 2 h 59 min ago: kept. At 13:00 it is exactly 3 h: dropped.
        let kept = NextSessionsSnapshot.make(weekends: [w1, w2], now: nsDate("2026-11-22T12:59:00Z"))
        #expect(kept.sessions.map(\.contentId) == [3, 1])
        let dropped = NextSessionsSnapshot.make(weekends: [w1, w2], now: nsDate("2026-11-22T13:00:00Z"))
        #expect(dropped.sessions.map(\.contentId) == [1])
    }

    @Test func snapshotWithNoSessionGivesNil() {
        let empty = NextSessionsSnapshot.make(weekends: [], now: nsDate("2026-11-19T12:00:00Z"))
        #expect(empty.sessions.isEmpty)
        #expect(empty.next(after: nsDate("2026-11-19T12:00:00Z")) == nil)
        // Every session is over.
        let weekend = nsWeekend("a", [(1, "Race", "2026-11-22T17:00:00Z")])
        let snapshot = NextSessionsSnapshot.make(weekends: [weekend], now: nsDate("2026-11-22T12:00:00Z"))
        #expect(snapshot.next(after: nsDate("2026-11-22T19:30:00Z")) == nil)
    }

    @Test func snapshotKeepsSessionUnderWay() {
        let weekend = nsWeekend("a", [(1, "Qualifying", "2026-11-21T14:00:00Z"), (2, "Race", "2026-11-22T17:00:00Z")])
        let snapshot = NextSessionsSnapshot.make(weekends: [weekend], now: nsDate("2026-11-21T12:00:00Z"))
        let start = nsDate("2026-11-21T14:00:00Z")
        #expect(snapshot.next(after: start.addingTimeInterval(-60))?.contentId == 1)
        #expect(snapshot.next(after: start)?.contentId == 1)
        #expect(snapshot.next(after: start.addingTimeInterval(3_600))?.contentId == 1)
        #expect(snapshot.next(after: start.addingTimeInterval(7_200))?.contentId == 2)
        #expect(snapshot.next(after: start.addingTimeInterval(7_201))?.contentId == 2)
    }

    // The widget's timeline reads these.

    private func timelineSnapshot() -> NextSessionsSnapshot {
        let weekend = nsWeekend("a", [(1, "Qualifying", "2026-11-21T14:00:00Z"), (2, "Race", "2026-11-22T17:00:00Z")])
        return NextSessionsSnapshot.make(weekends: [weekend], now: nsDate("2026-11-21T12:00:00Z"))
    }

    @Test func entriesAreNowDayBeforeAndStart() {
        let now = nsDate("2026-11-20T08:00:00Z")
        let entries = timelineSnapshot().entryDates(now: now)
        // Now, each start less 24 h, each start, and the end of each "Live now" window.
        #expect(
            entries == [
                now,
                nsDate("2026-11-20T14:00:00Z"), // Qualifying start - 24 h
                nsDate("2026-11-21T14:00:00Z"), // Qualifying
                nsDate("2026-11-21T16:00:00Z"), // Qualifying + 2 h
                nsDate("2026-11-21T17:00:00Z"), // Race start - 24 h
                nsDate("2026-11-22T17:00:00Z"), // Race
                nsDate("2026-11-22T19:00:00Z"), // Race + 2 h
            ])
    }

    @Test func noEntriesBeforeNow() {
        let now = nsDate("2026-11-21T15:00:00Z")
        let entries = timelineSnapshot().entryDates(now: now)
        #expect(entries.first == now)
        #expect(entries.allSatisfy { $0 >= now })
        #expect(Set(entries).count == entries.count)
        #expect(entries == entries.sorted())
        // Qualifying's start - 24 h and start are past; its live window ends later.
        #expect(!entries.contains(nsDate("2026-11-20T14:00:00Z")))
        #expect(entries.contains(nsDate("2026-11-21T16:00:00Z")))
    }

    @Test func afterLastStartPolicyDate() {
        let snapshot = timelineSnapshot()
        // The timeline asks for a new one only once everything it lists has passed.
        #expect(snapshot.policyDate(now: nsDate("2026-11-20T08:00:00Z")) == nsDate("2026-11-22T19:00:00Z"))
        #expect(snapshot.policyDate(now: nsDate("2026-11-22T19:00:00Z")) == nil)
        #expect(
            NextSessionsSnapshot(savedAt: .distantPast, sessions: []).policyDate(now: nsDate("2026-11-20T08:00:00Z"))
                == nil)
        #expect(NextSessionsSnapshot.liveWindow == 7_200)
    }
}
