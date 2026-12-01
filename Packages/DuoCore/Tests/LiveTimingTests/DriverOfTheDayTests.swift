import Foundation
import Testing
@testable import LiveTiming

@Suite struct DriverOfTheDayTests {
    static let flag: UTCms = 1_794_160_000_000

    /// Offered or not, for a live Grand Prix with the setting on unless said otherwise.
    static func offer(isLive: Bool = true, grandPrix: Bool = true, lap: Int? = 70, total: Int? = 71,
                      flagAt: UTCms? = nil, picture: UTCms = DriverOfTheDayTests.flag, settingOn: Bool = true,
                      noteOpen: Bool = false, askedFor: Int? = nil, contentId: Int = 1234) -> Bool {
        DriverOfTheDay.shouldOffer(isLive: isLive, isGrandPrix: grandPrix, lap: lap, totalLaps: total, flagAt: flagAt,
                                   pictureTime: picture, now: Date(timeIntervalSince1970: 1_794_160_000),
                                   settingOn: settingOn, noteOpen: noteOpen, askedFor: askedFor, contentId: contentId)
    }

    static func info(name: String, type: String) -> TimingSessionInfo {
        TimingSessionInfo(key: 1, name: name, type: type, path: "", start: nil, gmtOffsetSeconds: 0,
                          circuitKey: nil, meetingName: "", year: 2026)
    }

    @Test func sixLapsToGo() {
        #expect(Self.offer(lap: 66, total: 71))
        #expect(!Self.offer(lap: 65, total: 71))
        #expect(Self.offer(lap: 71, total: 71))
        #expect(!Self.offer(lap: 1, total: 71))
        #expect(!Self.offer(lap: nil, total: 71))
        #expect(!Self.offer(lap: 66, total: nil))
        #expect(DriverOfTheDay.lapsToGo == 6)
    }

    @Test func notSprintNotReplayNotOff() {
        #expect(Self.offer())
        #expect(!Self.offer(grandPrix: false))
        #expect(!Self.offer(isLive: false))
        #expect(!Self.offer(settingOn: false))
        #expect(DriverOfTheDay.isGrandPrix(Self.info(name: "Race", type: "Race")))
        #expect(!DriverOfTheDay.isGrandPrix(Self.info(name: "Sprint", type: "Race")))
        #expect(!DriverOfTheDay.isGrandPrix(Self.info(name: "Qualifying", type: "Qualifying")))
        #expect(!DriverOfTheDay.isGrandPrix(Self.info(name: "Practice 1", type: "Practice")))
    }

    @Test func afterFlagWithinFifteen() {
        let flag = Self.flag
        #expect(Self.offer(flagAt: flag, picture: flag + 14 * 60_000))
        #expect(Self.offer(flagAt: flag, picture: flag + 15 * 60_000))
        #expect(!Self.offer(flagAt: flag, picture: flag + 16 * 60_000))
        #expect(Self.offer(flagAt: flag, picture: flag))
        #expect(DriverOfTheDay.openAfterFlag == 900)
        // The lap counter stays on the last lap, so the window, not the laps, closes the offer.
        #expect(!Self.offer(lap: 71, total: 71, flagAt: flag, picture: flag + 16 * 60_000))
    }

    @Test func flagWindowKeepsEveryGuard() {
        let flag = Self.flag, inWindow = flag + 60_000
        #expect(Self.offer(flagAt: flag, picture: inWindow))
        #expect(!Self.offer(isLive: false, flagAt: flag, picture: inWindow))
        #expect(!Self.offer(grandPrix: false, flagAt: flag, picture: inWindow))
        #expect(!Self.offer(flagAt: flag, picture: inWindow, settingOn: false))
        #expect(!Self.offer(flagAt: flag, picture: inWindow, noteOpen: true))
        #expect(!Self.offer(flagAt: flag, picture: inWindow, askedFor: 1234, contentId: 1234))
        // The window does not need the lap counter.
        #expect(Self.offer(lap: nil, total: nil, flagAt: flag, picture: inWindow))
        #expect(Self.offer(lap: 3, total: 71, flagAt: flag, picture: inWindow))
    }

    @Test func flagNotReachedInPicture() {
        let flag = Self.flag
        // The flag is ahead of the picture: it counts as no flag, so the laps decide.
        #expect(!Self.offer(lap: 60, total: 71, flagAt: flag, picture: flag - 60_000))
        #expect(Self.offer(lap: 67, total: 71, flagAt: flag, picture: flag - 60_000))
        #expect(!Self.offer(lap: 60, total: 71, flagAt: flag, picture: flag - 20 * 60_000))
    }

    @Test func voteOncePerRace() {
        #expect(!Self.offer(askedFor: 1234, contentId: 1234))
        #expect(Self.offer(askedFor: 1233, contentId: 1234))
        #expect(Self.offer(askedFor: nil, contentId: 1234))
    }

    @Test func notWhileOpen() {
        #expect(!Self.offer(noteOpen: true))
        #expect(!Self.offer(flagAt: Self.flag, picture: Self.flag + 60_000, noteOpen: true))
    }

    @Test func voteTexts() {
        #expect(VoteText.note == "Driver of the Day — vote on F1's site")
        #expect(VoteText.title == "Driver of the Day")
        #expect(VoteText.subtitle == "Vote on F1's site")
        #expect(VoteText.vote == "Vote")
        #expect(VoteText.notNow == "Not now")
        #expect(VoteText.dontAskAgain == "Don't ask again")
        #expect(VoteText.setting == "Driver of the Day reminder")
        #expect(DriverOfTheDay.url.absoluteString == "https://www.formula1.com/en/page/vote")
    }
}
