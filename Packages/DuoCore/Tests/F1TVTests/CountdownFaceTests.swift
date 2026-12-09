import Foundation
import Testing

@testable import F1TV

private func cfDate(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

@Suite struct CountdownFaceTests {
    let quali = NextSession(
        contentId: 1, title: "Qualifying", weekend: "GP a", weekendKey: "a",
        start: cfDate("2026-11-21T14:00:00Z"), raceStart: cfDate("2026-11-22T17:00:00Z"))
    let race = NextSession(
        contentId: 2, title: "Race", weekend: "GP a", weekendKey: "a",
        start: cfDate("2026-11-22T17:00:00Z"), raceStart: cfDate("2026-11-22T17:00:00Z"))
    var snapshot: NextSessionsSnapshot {
        NextSessionsSnapshot(savedAt: cfDate("2026-11-18T12:00:00Z"), sessions: [quali, race])
    }

    @Test func nilSnapshotOpensTheApp() {
        #expect(CountdownFace.face(snapshot: nil, at: cfDate("2026-11-20T08:00:00Z")) == .openApp)
        #expect(CountdownFace.openApp.session == nil)
    }

    @Test func emptySnapshotIsBetweenSeasons() {
        let empty = NextSessionsSnapshot(savedAt: cfDate("2026-11-18T12:00:00Z"), sessions: [])
        #expect(CountdownFace.face(snapshot: empty, at: cfDate("2026-11-20T08:00:00Z")) == .noNextSeason)
        #expect(CountdownFace.noNextSeason.session == nil)
    }

    @Test func everySessionOverOpensTheApp() {
        // The race's "Live now" window has ended and nothing newer was saved.
        let after = race.start.addingTimeInterval(NextSessionsSnapshot.liveWindow)
        #expect(CountdownFace.face(snapshot: snapshot, at: after) == .openApp)
        #expect(CountdownFace.face(snapshot: snapshot, at: cfDate("2026-12-01T00:00:00Z")) == .openApp)
    }

    @Test func dateUntilTheLeadThenTimer() {
        let lead = quali.start.addingTimeInterval(-NextSessionsSnapshot.timerLead)
        // One second earlier than the lead: the day and time.
        #expect(CountdownFace.face(snapshot: snapshot, at: lead.addingTimeInterval(-1)) == .date(quali))
        #expect(CountdownFace.face(snapshot: snapshot, at: cfDate("2026-11-19T08:00:00Z")) == .date(quali))
        // Exactly the lead, and up to a second before the start: the timer.
        #expect(CountdownFace.face(snapshot: snapshot, at: lead) == .timer(quali))
        #expect(CountdownFace.face(snapshot: snapshot, at: quali.start.addingTimeInterval(-1)) == .timer(quali))
        #expect(CountdownFace.timer(quali).session == quali)
    }

    @Test func liveFromTheStartThroughTheWindow() {
        #expect(CountdownFace.face(snapshot: snapshot, at: quali.start) == .live(quali))
        let lastSecond = quali.start.addingTimeInterval(NextSessionsSnapshot.liveWindow - 1)
        #expect(CountdownFace.face(snapshot: snapshot, at: lastSecond) == .live(quali))
        #expect(CountdownFace.live(quali).session == quali)
    }

    @Test func afterTheWindowTheNextSession() {
        let windowEnd = quali.start.addingTimeInterval(NextSessionsSnapshot.liveWindow)
        // The race is 25 h after qualifying's window ends: its date, then its timer.
        #expect(CountdownFace.face(snapshot: snapshot, at: windowEnd) == .date(race))
        #expect(
            CountdownFace.face(snapshot: snapshot, at: race.start.addingTimeInterval(-NextSessionsSnapshot.timerLead))
                == .timer(race))
        #expect(CountdownFace.face(snapshot: snapshot, at: race.start) == .live(race))
    }

    @Test func entryDatesUseTheLead() {
        #expect(NextSessionsSnapshot.timerLead == 86_400)
        let entries = snapshot.entryDates(now: cfDate("2026-11-19T08:00:00Z"))
        #expect(entries.contains(quali.start.addingTimeInterval(-NextSessionsSnapshot.timerLead)))
        #expect(entries.contains(race.start.addingTimeInterval(-NextSessionsSnapshot.timerLead)))
        // Each entry's face: the day-before entries switch to the timer, the starts to live, the
        // end of qualifying's window to the race's date (25 h ahead), the race's to `openApp`.
        let faces = entries.map { CountdownFace.face(snapshot: snapshot, at: $0) }
        #expect(faces == [.date(quali), .timer(quali), .live(quali), .date(race), .timer(race), .live(race), .openApp])
    }
}
