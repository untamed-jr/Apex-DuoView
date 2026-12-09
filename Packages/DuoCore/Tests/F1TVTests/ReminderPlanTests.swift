import Foundation
import Testing

@testable import F1TV

private let remNow = Date(timeIntervalSince1970: 1_794_000_000)

private func remSession(_ id: Int, _ title: String, minutesAhead: Double, weekend: String = "Test Grand Prix")
    -> ReminderSession
{
    ReminderSession(
        contentId: id, title: title, weekend: weekend, weekendKey: "k1",
        start: remNow.addingTimeInterval(minutesAhead * 60))
}

private func remPlanned(_ id: Int) -> PlannedReminder {
    PlannedReminder(id: "reminder.\(id)", fireAt: remNow, title: "t", body: "b", weekendKey: "k", contentId: id)
}

private func remWeekend() throws -> WeekendContent {
    let url = Bundle.module.resourceURL!.appendingPathComponent("Fixtures/weekend-saopaulo.json")
    return Parsers.weekend(try JSONValue.parse(Data(contentsOf: url)), now: remNow)
}

@Suite struct ReminderPlanTests {
    @Test func mainOnlyRule() {
        for title in [
            "Race", "Sprint Qualifying", "Qualifying", "Sprint", "race", " Sprint Shootout ", "Sprint Race",
            "2026 São Paulo GP - Qualifying",
        ] {
            #expect(ReminderPlan.isMain(title), "\(title)")
        }
        // An exact match, not "contains": a show or a video about a session is not one.
        for title in [
            "Practice 1", "Pre-Race Show", "Post-Qualifying Show", "Race Highlights", "Sprint in 30",
            "Race Day", "", "2026 São Paulo GP - Pre-Race Show", "2026 São Paulo GP - Practice 1",
        ] {
            #expect(!ReminderPlan.isMain(title), "\(title)")
        }
    }

    /// F1 TV's shows ("Pre-Race Show", or "Show" in the genre) are never sessions: a word match,
    /// so "Showdown" is not one.
    @Test func showsByTitleOrGenre() {
        #expect(CatalogItem(contentId: 1, title: "Pre-Race Show").isShow)
        #expect(CatalogItem(contentId: 2, title: "Build-up", genre: "Post-Qualifying Show").isShow)
        #expect(CatalogItem(contentId: 3, title: "WEEKEND WARM-UP SHOW").isShow)
        #expect(!CatalogItem(contentId: 4, title: "Race", genre: "Race").isShow)
        #expect(!CatalogItem(contentId: 5, title: "Showdown in Brazil").isShow)
    }

    /// A show that F1 TV files with a session's package is still no session, and so no reminder:
    /// the rule is DuoCore's, not only the package. The reminders' own list checks it too.
    @Test func showWithASessionsPackageIsNoSession() throws {
        func tile(_ id: Int, _ title: String) -> String {
            #"{"metadata":{"contentId":\#(id),"contentType":"VIDEO","contentSubtype":"LIVE_EVENT","title":"\#(title)","genres":["\#(title)"],"emfAttributes":{"VideoType":"meetingSession","sessionStartDate":1794100000000}},"platformVariants":[{"technicalPackages":[{"packageName":"F1_Live"}]}]}"#
        }
        let text = #"{"resultObj":{"containers":[\#(tile(1, "Pre-Race Show")),\#(tile(2, "Race"))]}}"#
        let content = Parsers.weekend(try JSONValue.parse(Data(text.utf8)), now: remNow)
        #expect(content.sessions.map(\.contentId) == [2])
        #expect(content.videos.map(\.contentId) == [1])
        let meeting = Meeting(key: "k1", name: "Test Grand Prix", place: "", start: remNow, end: remNow)
        let start = remNow.addingTimeInterval(3_600)
        let mixed = WeekendContent(sessions: [
            CatalogItem(contentId: 1, title: "Pre-Race Show", start: start),
            CatalogItem(contentId: 2, title: "Race", start: start),
        ])
        #expect(ReminderPlan.sessions(underWay: (meeting, mixed), next: nil).map(\.contentId) == [2])
    }

    @Test func leadAndStillAhead() {
        let ahead20 = remSession(1, "Qualifying", minutesAhead: 20)
        let ahead10 = remSession(2, "Race", minutesAhead: 10)
        let plan = ReminderPlan.plan([ahead20, ahead10], on: true, mainOnly: false, leadMinutes: 15, now: remNow)
        #expect(plan.map(\.id) == ["reminder.1"])
        #expect(plan[0].fireAt == ahead20.start.addingTimeInterval(-15 * 60))
    }

    @Test func everyLeadIsUsed() {
        for lead in ReminderPlan.leads {
            let ahead = Double(lead)
            let sessions = [
                remSession(1, "Race", minutesAhead: ahead + 1),
                remSession(2, "Race", minutesAhead: ahead - 1),
                remSession(3, "Qualifying", minutesAhead: ahead + 100),
            ]
            let plan = ReminderPlan.plan(sessions, on: true, mainOnly: false, leadMinutes: lead, now: remNow)
            #expect(plan.map(\.id) == ["reminder.1", "reminder.3"], "lead \(lead)")
            for p in plan {
                let start = sessions.first { $0.contentId == p.contentId }!.start
                #expect(p.fireAt == start.addingTimeInterval(-Double(lead) * 60), "lead \(lead)")
            }
            #expect(plan[0].title == "Race starts in \(lead) minutes")
        }
    }

    @Test func pastAndBoundaryAreDropped() {
        // fireAt == now: dropped (must be strictly ahead).
        let atNow = remSession(1, "Race", minutesAhead: 15)
        #expect(ReminderPlan.plan([atNow], on: true, mainOnly: false, leadMinutes: 15, now: remNow).isEmpty)
        // One second later it is kept.
        #expect(
            ReminderPlan.plan([atNow], on: true, mainOnly: false, leadMinutes: 15, now: remNow.addingTimeInterval(-1))
                .count == 1)
        // A start already in the past.
        let past = remSession(2, "Race", minutesAhead: -30)
        #expect(ReminderPlan.plan([past], on: true, mainOnly: false, leadMinutes: 15, now: remNow).isEmpty)
    }

    @Test func mainOnlyFiltersThePlan() {
        let all = [remSession(1, "Practice 1", minutesAhead: 60), remSession(2, "Race", minutesAhead: 90)]
        #expect(
            ReminderPlan.plan(all, on: true, mainOnly: true, leadMinutes: 15, now: remNow).map(\.id) == ["reminder.2"])
        #expect(ReminderPlan.plan(all, on: true, mainOnly: false, leadMinutes: 15, now: remNow).count == 2)
    }

    @Test func offPlansNothing() {
        let all = [remSession(1, "Race", minutesAhead: 60)]
        #expect(ReminderPlan.plan(all, on: false, mainOnly: false, leadMinutes: 15, now: remNow).isEmpty)
    }

    @Test func scopeIsUnderWayAndNext() throws {
        let content = try remWeekend()
        #expect(content.sessions.count == 4)
        let underWay = Meeting(key: "a", name: "Under Way GP", place: "A", start: remNow, end: remNow)
        let next = Meeting(key: "b", name: "Next GP", place: "B", start: remNow, end: remNow)
        // Both weekends hold the same sessions: each one is listed once, under the first weekend.
        let both = ReminderPlan.sessions(underWay: (underWay, content), next: (next, content))
        #expect(both.map(\.contentId) == content.sessions.map(\.contentId))
        #expect(both.allSatisfy { $0.weekendKey == "a" && $0.weekend == "Under Way GP" })
        // Only the next weekend: its own.
        let onlyNext = ReminderPlan.sessions(underWay: nil, next: (next, content))
        #expect(onlyNext.count == 4)
        #expect(onlyNext.allSatisfy { $0.weekendKey == "b" })
    }

    @Test func sessionsWithoutAStartAreSkipped() {
        let content = WeekendContent(sessions: [
            CatalogItem(contentId: 1, title: "Race", start: nil),
            CatalogItem(contentId: 2, title: "Qualifying", start: remNow),
        ])
        let meeting = Meeting(key: "a", name: "GP", place: "A", start: remNow, end: remNow)
        #expect(ReminderPlan.sessions(underWay: nil, next: (meeting, content)).map(\.contentId) == [2])
    }

    @Test func titleFollowsLead() {
        let plan = ReminderPlan.plan(
            [remSession(1, "Qualifying", minutesAhead: 120, weekend: "São Paulo Grand Prix")],
            on: true, mainOnly: false, leadMinutes: 30, now: remNow)
        #expect(plan[0].title == "Qualifying starts in 30 minutes")
        #expect(plan[0].body == "São Paulo Grand Prix")
        #expect(plan[0].weekendKey == "k1")
        #expect(plan[0].contentId == 1)
    }

    @Test func movedSessionKeepsIdentifier() {
        let before = ReminderPlan.plan(
            [remSession(7, "Race", minutesAhead: 100)], on: true, mainOnly: false, leadMinutes: 15, now: remNow)
        let after = ReminderPlan.plan(
            [remSession(7, "Race", minutesAhead: 160)], on: true, mainOnly: false, leadMinutes: 15, now: remNow)
        #expect(before[0].id == after[0].id)
        #expect(before[0].fireAt != after[0].fireAt)
        #expect(after[0].fireAt == remNow.addingTimeInterval(145 * 60))
    }

    @Test func vanishedSessionRemoved() {
        #expect(
            ReminderPlan.toRemove(pending: ["reminder.1", "reminder.2", "other"], planned: [remPlanned(1)]) == [
                "reminder.2"
            ])
    }

    @Test func offRemovesAll() {
        #expect(
            ReminderPlan.toRemove(pending: ["reminder.1", "reminder.2", "other"], planned: []) == [
                "reminder.1", "reminder.2",
            ])
    }

    @Test func testReminderSurvivesRefresh() {
        #expect(ReminderPlan.toRemove(pending: ["reminder.test", "reminder.3"], planned: []) == ["reminder.3"])
        #expect(ReminderPlan.toRemove(pending: ["reminder.test"], planned: []).isEmpty)
    }

    @Test func testReminderFiresInAMinute() {
        let t = ReminderPlan.test(now: remNow, leadMinutes: 15)
        #expect(t.fireAt == remNow.addingTimeInterval(60))
        #expect(t.title == "Test session starts in 15 minutes")
        #expect(t.body == "Apex DuoView")
        #expect(t.id == "reminder.test")
        #expect(t.weekendKey == "")
        #expect(t.contentId == 0)
        // Whatever the lead, it still fires in a minute.
        #expect(ReminderPlan.test(now: remNow, leadMinutes: 60).fireAt == remNow.addingTimeInterval(60))
    }

    /// F1 TV's live shows are `meetingSession`s too: the fixture's Pre-Qualifying Show, Post-Qualifying
    /// Show, Pre-Race Show and Post-Race Show. Their `F1_Live_Shows` package keeps them out of a
    /// weekend's sessions, and so out of the reminders. (Their titles pass today's `isMain`, a
    /// "contains" match, so it can't be what keeps them out; that isn't asserted here, so a
    /// stricter `isMain` later doesn't break this test.)
    @Test func showsNeverReachTheReminderSessions() throws {
        let content = try remWeekend()
        let shows: Set = [1_000_010_426, 1_000_010_427, 1_000_010_429, 1_000_010_430]
        // The parser read the shows (as the weekend's videos), so leaving them out means something.
        #expect(shows.isSubset(of: Set(content.videos.map(\.contentId))))
        let meeting = Meeting(key: "k1", name: "São Paulo Grand Prix", place: "", start: remNow, end: remNow)
        let ids = Set(ReminderPlan.sessions(underWay: (meeting, content), next: nil).map(\.contentId))
        #expect(!ids.isEmpty)
        #expect(ids.isDisjoint(with: shows))
    }

    @Test func planEmptyBetweenSeasons() {
        let sessions = ReminderPlan.sessions(underWay: nil, next: nil)
        #expect(sessions.isEmpty)
        #expect(ReminderPlan.plan(sessions, on: true, mainOnly: false, leadMinutes: 15, now: remNow).isEmpty)
    }

    @Test func reminderTexts() {
        #expect(ReminderText.sessionReminders == "Session reminders")
        #expect(ReminderText.mainOnly == "Only qualifying, sprints and races")
        #expect(ReminderText.howEarly == "How early")
        #expect(ReminderText.notificationsOff == "Notifications are off for Apex DuoView — turn them on in Settings")
        #expect(ReminderText.footer == "Reminders follow F1 TV's schedule when you last opened the app.")
        #expect(ReminderText.testSession == "Test session")
        #expect(ReminderText.testWeekend == "Apex DuoView")
        #expect(ReminderText.minutes(15) == "15 minutes")
        #expect(ReminderText.title(session: "Race", leadMinutes: 5) == "Race starts in 5 minutes")
        #expect(ReminderPlan.leads == [5, 15, 30, 60])
        #expect(ReminderPlan.defaultLead == 15)
        #expect(ReminderPlan.prefix == "reminder.")
        #expect(ReminderPlan.testID == "reminder.test")
        #expect(ReminderPlan.testDelay == 60)
    }
}
