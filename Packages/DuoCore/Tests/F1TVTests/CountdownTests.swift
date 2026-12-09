import Foundation
import Testing

@testable import F1TV

@Suite struct CountdownTests {
    @Test func textScales() {
        #expect(Countdown.text(seconds: 2 * 86_400 + 4 * 3_600 + 10) == "2 d 4 h")
        #expect(Countdown.text(seconds: 15_129) == "4:12:09")
        #expect(Countdown.text(seconds: 300) == "0:05:00")
        #expect(Countdown.text(seconds: 86_399) == "23:59:59")
        #expect(Countdown.text(seconds: 86_400) == "1 d 0 h")
    }

    @Test func lightsOneAMinute() {
        let expected: [(Int, Int)] = [(301, 0), (300, 1), (241, 1), (240, 2), (180, 3), (120, 4), (60, 5), (1, 5)]
        for (seconds, lights) in expected {
            #expect(Countdown.lights(seconds: seconds) == lights, "\(seconds) s")
        }
        #expect(Countdown.lights(seconds: 0) == 0)
    }

    @Test func liveAtStart() {
        let start = Date(timeIntervalSince1970: 1_794_000_000)
        #expect(Countdown.reading(to: start, now: start) == .live)
        #expect(Countdown.reading(to: start, now: start.addingTimeInterval(5)) == .live)
    }

    @Test func readingCountsDown() {
        let start = Date(timeIntervalSince1970: 1_794_000_000)
        #expect(
            Countdown.reading(to: start, now: start.addingTimeInterval(-300)) == .counting(text: "0:05:00", lights: 1))
        #expect(
            Countdown.reading(to: start, now: start.addingTimeInterval(-Countdown.pretendLead))
                == .counting(text: "0:06:00", lights: 0))
        // A part second still counts as a whole one: the lamp is not live before the start.
        #expect(
            Countdown.reading(to: start, now: start.addingTimeInterval(-0.4)) == .counting(text: "0:00:01", lights: 5))
        #expect(Countdown.pretendLead == 360)
    }

    @Test func lampTexts() {
        #expect(LampText.next("Race") == "Next: Race")
        let race = ISO8601DateFormatter().date(from: "2026-11-22T17:00:00Z")!
        #expect(LampText.race(race, timeZone: TimeZone(identifier: "America/Sao_Paulo")!) == "Race Sun 22 Nov")
        #expect(LampText.title == "Countdown Lamp")
        #expect(LampText.lightsOutIn == "Lights out in")
        #expect(LampText.liveNow == "Live now")
        #expect(LampText.watch == "Watch")
        #expect(LampText.noNextSeason == "Next season's calendar isn't on F1 TV yet")
        #expect(LampText.noNextSeason == CalendarText.noNextSeason)
        #expect(LampText.openApp == "Open Apex DuoView to load the calendar")
    }
}
