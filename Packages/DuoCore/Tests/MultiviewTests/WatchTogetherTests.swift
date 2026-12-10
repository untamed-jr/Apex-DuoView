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

    @Test func everyFeedAndModeOfAVideoIsOneItem() {
        let single = WatchTogetherPlan(contentId: 42, multiview: false)
        let multi = WatchTogetherPlan(contentId: 42, multiview: true)
        #expect(single.itemIdentifier == multi.itemIdentifier)
        #expect(single.itemIdentifier != WatchTogetherPlan(contentId: 43, multiview: false).itemIdentifier)
        #expect(!single.itemIdentifier.contains("http"))
    }

    @Test func accessNeedsTheAccountsOwnPlan() {
        #expect(!WatchTogetherAccess.allowed(signedIn: false, hasVideoPlan: true, hasMultiview: true, multiview: false))
        #expect(WatchTogetherAccess.allowed(signedIn: true, hasVideoPlan: true, hasMultiview: false, multiview: false))
        #expect(!WatchTogetherAccess.allowed(signedIn: true, hasVideoPlan: true, hasMultiview: false, multiview: true))
        #expect(WatchTogetherAccess.allowed(signedIn: true, hasVideoPlan: true, hasMultiview: true, multiview: true))
        #expect(
            !WatchTogetherAccess.allowed(signedIn: true, hasVideoPlan: false, hasMultiview: false, multiview: false))
    }

    @Test func offeredForReplaysOnly() {
        #expect(WatchTogetherAccess.offered(isLive: false))
        #expect(!WatchTogetherAccess.offered(isLive: true))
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
