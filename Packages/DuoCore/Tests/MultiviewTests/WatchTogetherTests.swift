import Foundation
import Testing

@testable import Multiview

@Suite struct WatchTogetherTests {
    @Test func theActivityCarriesTheContentIdAndTheMultiviewFlagOnly() throws {
        let data = try JSONEncoder().encode(WatchTogetherPlan(contentId: 1_000_009_876, multiview: true))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == ["contentId", "multiview"])
        #expect(object["contentId"] as? Int == 1_000_009_876)
        #expect(object["multiview"] as? Bool == true)
    }

    @Test func thePlanRoundTrips() throws {
        let plan = WatchTogetherPlan(contentId: 42, multiview: false)
        let back = try JSONDecoder().decode(WatchTogetherPlan.self, from: JSONEncoder().encode(plan))
        #expect(back == plan)
    }

    @Test func everyFeedAndModeOfAVideoIsOneItemPerKindOfClock() {
        let single = WatchTogetherPlan(contentId: 42, multiview: false)
        let multi = WatchTogetherPlan(contentId: 42, multiview: true)
        // Dated: the feed doesn't matter.
        #expect(single.itemIdentifier(dated: true, channelId: 1) == multi.itemIdentifier(dated: true, channelId: 2))
        #expect(single.itemIdentifier(dated: true, channelId: 1) != single.itemIdentifier(dated: false, channelId: 1))
        let other = WatchTogetherPlan(contentId: 43, multiview: false)
        #expect(single.itemIdentifier(dated: true, channelId: 1) != other.itemIdentifier(dated: true, channelId: 1))
        #expect(!single.itemIdentifier(dated: true, channelId: nil).contains("http"))
    }

    @Test func undatedFeedsAreOneItemOnlyOnTheSameFeed() {
        let plan = WatchTogetherPlan(contentId: 42, multiview: true)
        #expect(plan.itemIdentifier(dated: false, channelId: 7) == plan.itemIdentifier(dated: false, channelId: 7))
        #expect(plan.itemIdentifier(dated: false, channelId: 7) != plan.itemIdentifier(dated: false, channelId: 8))
    }

    // Two feeds of one session: the main feed's stream starts 15 minutes (900 s) before an onboard's.
    let start = Date(timeIntervalSince1970: 1_790_000_000)
    var mainReading: ClockReading { ClockReading(programDate: start.addingTimeInterval(1_000), playerSeconds: 1_000) }
    var onboardReading: ClockReading { ClockReading(programDate: start.addingTimeInterval(1_000), playerSeconds: 100) }

    @Test func theGroupsTimeIsTheProgramDateWhateverTheFeed() {
        let main = SharedClock.now(mainReading)
        let onboard = SharedClock.now(onboardReading)
        #expect(main == onboard)
        #expect(main == start.timeIntervalSince1970 + 1_000)
    }

    @Test func aSeekOnOneFeedLandsAtTheSameMomentOnAnother() throws {
        // The main feed seeks back 60 s: the onboard goes to its own seconds for that moment.
        let shared = try #require(SharedClock.sharedTime(atPlayerSeconds: 940, mainReading))
        #expect(SharedClock.playerSeconds(atShared: shared, onboardReading) == 40)
    }

    @Test func aStreamWithoutDatesSharesItsOwnSeconds() {
        let reading = ClockReading(programDate: nil, playerSeconds: 321)
        #expect(SharedClock.now(reading) == 321)
        #expect(SharedClock.sharedTime(atPlayerSeconds: 30, reading) == 30)
        #expect(SharedClock.playerSeconds(atShared: 30, reading) == 30)
    }

    @Test func anUnreadableClockGivesNothing() {
        let reading = ClockReading(programDate: start, playerSeconds: .nan)
        #expect(SharedClock.now(reading) == nil)
        #expect(SharedClock.playerSeconds(atShared: 5, reading) == nil)
        #expect(SharedClock.sharedTime(atPlayerSeconds: .infinity, mainReading) == nil)
    }

    @Test func driftIsCaughtUpOnlyWhenItLasts() {
        var watch = DriftWatch()
        var seeks: [Double?] = []
        for (local, group) in [(100.0, 103.0), (101, 104), (102, 105)] {
            seeks.append(watch.read(local: local, group: group))
        }
        #expect(seeks == [nil, nil, 105])
        // A read back in step starts the count again.
        seeks = []
        for (local, group) in [(100.0, 103.0), (104, 105), (100, 103), (100, 103), (100, 101.5)] {
            seeks.append(watch.read(local: local, group: group))
        }
        #expect(seeks == [nil, nil, nil, nil, nil])
    }

    @Test func accessNeedsTheAccountsOwnPlan() {
        #expect(!WatchTogetherAccess.allowed(signedIn: false, hasVideoPlan: true, hasMultiview: true, multiview: false))
        #expect(WatchTogetherAccess.allowed(signedIn: true, hasVideoPlan: true, hasMultiview: false, multiview: false))
        #expect(!WatchTogetherAccess.allowed(signedIn: true, hasVideoPlan: true, hasMultiview: false, multiview: true))
        #expect(WatchTogetherAccess.allowed(signedIn: true, hasVideoPlan: true, hasMultiview: true, multiview: true))
        #expect(
            !WatchTogetherAccess.allowed(signedIn: true, hasVideoPlan: false, hasMultiview: false, multiview: false))
    }

    @Test func offeredForASessionsReplayOnly() {
        #expect(WatchTogetherAccess.offered(isLive: false, isSession: true))
        #expect(!WatchTogetherAccess.offered(isLive: true, isSession: true))
        // Highlights, shows, press conferences.
        #expect(!WatchTogetherAccess.offered(isLive: false, isSession: false))
    }

    @Test func onlyTheAppsOwnSpeedsAreTaken() {
        #expect(WatchTogetherSync.allowedRate(1.5) == 1.5)
        #expect(WatchTogetherSync.allowedRate(8) == nil)
        #expect(WatchTogetherSync.allowedRate(0.01) == nil)
        #expect(WatchTogetherSync.allowedRate(.nan) == nil)
        let steps = WatchTogetherSync.steps(for: .play(item: item, at: 600, rate: 8), item: item, local: paused)
        #expect(steps == SharedSteps(play: true))
    }

    let item = "f1tv-content-42"
    let playing = LocalPlayback(position: 600, paused: false, rate: 1)
    let paused = LocalPlayback(position: 600, paused: true, rate: 1)

    @Test func anotherVideosCommandChangesNothing() {
        #expect(WatchTogetherSync.steps(for: .pause(item: "f1tv-content-7"), item: item, local: playing) == .none)
        #expect(WatchTogetherSync.steps(for: .seek(item: "", to: 10), item: item, local: playing) == .none)
    }

    @Test func playFromThePausedGroupTime() {
        let steps = WatchTogetherSync.steps(for: .play(item: item, at: 900, rate: 1), item: item, local: paused)
        #expect(steps == SharedSteps(seek: 900, play: true))
    }

    @Test func playCloseToHereOnlyPlays() {
        let steps = WatchTogetherSync.steps(for: .play(item: item, at: 600.6, rate: 1), item: item, local: paused)
        #expect(steps == SharedSteps(play: true))
    }

    @Test func playAtAnotherSpeedSetsIt() {
        let steps = WatchTogetherSync.steps(for: .play(item: item, at: 600, rate: 1.5), item: item, local: playing)
        #expect(steps == SharedSteps(rate: 1.5))
    }

    @Test func pausePausesOnce() {
        #expect(
            WatchTogetherSync.steps(for: .pause(item: item), item: item, local: playing) == SharedSteps(pause: true))
        #expect(WatchTogetherSync.steps(for: .pause(item: item), item: item, local: paused) == .none)
    }

    @Test func seekMovesOnlyWhenFarOff() {
        #expect(
            WatchTogetherSync.steps(for: .seek(item: item, to: 30), item: item, local: playing) == SharedSteps(seek: 30)
        )
        #expect(WatchTogetherSync.steps(for: .seek(item: item, to: 600.5), item: item, local: playing) == .none)
        #expect(
            WatchTogetherSync.steps(for: .seek(item: item, to: -3), item: item, local: playing) == SharedSteps(seek: 0))
    }

    @Test func aBadTimeIsIgnored() {
        #expect(WatchTogetherSync.steps(for: .seek(item: item, to: .nan), item: item, local: playing) == .none)
        let steps = WatchTogetherSync.steps(for: .play(item: item, at: .infinity, rate: 0), item: item, local: paused)
        #expect(steps == SharedSteps(play: true))
    }

    @Test func bufferingChangesNothing() {
        #expect(WatchTogetherSync.steps(for: .buffering(item: item), item: item, local: playing) == .none)
    }

    @Test func localChangesAreToldAsRates() {
        #expect(WatchTogetherSync.reportedRate(for: .play, paused: false, rate: 1.5) == 1.5)
        #expect(WatchTogetherSync.reportedRate(for: .pause, paused: true, rate: 1.5) == 0)
        #expect(WatchTogetherSync.reportedRate(for: .seek(30), paused: false, rate: 1) == nil)
        #expect(WatchTogetherSync.reportedRate(for: .rate(2), paused: false, rate: 2) == 2)
        #expect(WatchTogetherSync.reportedRate(for: .rate(2), paused: true, rate: 2) == nil)
    }

    @Test func words() {
        #expect(WatchTogetherText.watching(others: 0) == "Watching together")
        #expect(WatchTogetherText.watching(others: 1) == "Watching with 1 other")
        #expect(WatchTogetherText.watching(others: 3) == "Watching with 3 others")
        #expect(!WatchTogetherText.activityTitle.isEmpty)
    }
}
