import Foundation
import Testing

@testable import Multiview

@Suite struct TVAndDuoTests {
    @Test func onlyTheMainFeedMayGoToTheTV() {
        #expect(TVRoute.allowsExternal(channelId: 3, main: 3))
        #expect(!TVRoute.allowsExternal(channelId: 4, main: 3))
        #expect(!TVRoute.allowsExternal(channelId: 4, main: nil))
    }

    @Test func theSoundMovesToTheMainFeedWhenTheTVTakesIt() {
        var tv = TVHandover()
        let moved1 = tv.read(main: 1, onTV: false, audio: 2)
        #expect(!moved1)
        let moved2 = tv.read(main: 1, onTV: true, audio: 2)
        #expect(moved2)
        #expect(tv.onTV)
    }

    @Test func noMoveWhenTheMainFeedAlreadyHasTheSound() {
        var tv = TVHandover()
        let moved3 = tv.read(main: 1, onTV: true, audio: 1)
        #expect(!moved3)
    }

    @Test func onceAHandoverTheViewersChoiceStays() {
        var tv = TVHandover()
        let moved4 = tv.read(main: 1, onTV: true, audio: 2)
        #expect(moved4)
        // The viewer moved the sound to tile 2 afterwards: no second move.
        let moved5 = tv.read(main: 1, onTV: true, audio: 2)
        #expect(!moved5)
    }

    @Test func aSwapSendsTheNewMainFeedAndItsSound() {
        var tv = TVHandover()
        let moved6 = tv.read(main: 1, onTV: true, audio: 1)
        #expect(!moved6)
        let moved7 = tv.read(main: 5, onTV: true, audio: 1)
        #expect(moved7)
        #expect(tv.main == 5)
    }

    @Test func theRouteGoingAwayEndsTheHandover() {
        var tv = TVHandover()
        _ = tv.read(main: 1, onTV: true, audio: 1)
        let moved8 = tv.read(main: 1, onTV: false, audio: 1)
        #expect(!moved8)
        #expect(!tv.onTV)
        // Back on the TV later: a handover again.
        let moved9 = tv.read(main: 1, onTV: true, audio: 3)
        #expect(moved9)
    }

    @Test func noMainFeedIsNeverOnTheTV() {
        var tv = TVHandover()
        let moved10 = tv.read(main: nil, onTV: true, audio: nil)
        #expect(!moved10)
        #expect(!tv.onTV)
    }

    @Test func resetForgetsEverything() {
        var tv = TVHandover()
        _ = tv.read(main: 1, onTV: true, audio: 1)
        tv.reset()
        #expect(tv == TVHandover())
    }

    @Test func aDatedReadingIsKeptAsItIs() {
        var keeper = TVDateKeeper()
        let date = Date(timeIntervalSince1970: 1_000)
        let kept = keeper.date(read: date, playerSeconds: 40, channelId: 1, content: 9, onTV: true)
        #expect(kept == date)
    }

    @Test func onTheTVAnUndatedReadingTakesTheFeedsLastOffset() {
        var keeper = TVDateKeeper()
        _ = keeper.date(
            read: Date(timeIntervalSince1970: 1_000), playerSeconds: 40, channelId: 1, content: 9, onTV: false)
        // 960 + 100: the picture's own time, not an estimate.
        let filled = keeper.date(read: nil, playerSeconds: 100, channelId: 1, content: 9, onTV: true)
        #expect(filled == Date(timeIntervalSince1970: 1_060))
    }

    @Test func offTheTVOrWithoutAnOffsetNoDateIsMadeUp() {
        var keeper = TVDateKeeper()
        _ = keeper.date(
            read: Date(timeIntervalSince1970: 1_000), playerSeconds: 40, channelId: 1, content: 9, onTV: false)
        let offTV = keeper.date(read: nil, playerSeconds: 100, channelId: 1, content: 9, onTV: false)
        let otherFeed = keeper.date(read: nil, playerSeconds: 100, channelId: 2, content: 9, onTV: true)
        let noTime = keeper.date(read: nil, playerSeconds: .nan, channelId: 1, content: 9, onTV: true)
        #expect(offTV == nil)
        #expect(otherFeed == nil)
        #expect(noTime == nil)
    }

    @Test func aTileNotedBeforeTheSwapHasItsOffsetOnTheTV() {
        var keeper = TVDateKeeper()
        _ = keeper.date(
            read: Date(timeIntervalSince1970: 1_000), playerSeconds: 40, channelId: 1, content: 9, onTV: false)
        keeper.note(read: Date(timeIntervalSince1970: 2_000), playerSeconds: 50, channelId: 2)
        keeper.note(read: nil, playerSeconds: 60, channelId: 3)
        let swapped = keeper.date(read: nil, playerSeconds: 80, channelId: 2, content: 9, onTV: true)
        let neverDated = keeper.date(read: nil, playerSeconds: 80, channelId: 3, content: 9, onTV: true)
        #expect(swapped == Date(timeIntervalSince1970: 2_030))
        #expect(neverDated == nil)
    }

    @Test func aNewStreamOfTheSameFeedDoesNotTakeTheOldOffset() {
        final class Stream {}
        let old = Stream()
        let new = Stream()
        var keeper = TVDateKeeper()
        keeper.note(
            read: Date(timeIntervalSince1970: 1_000), playerSeconds: 40, channelId: 1, stream: ObjectIdentifier(old))
        let refreshed = keeper.date(
            read: nil, playerSeconds: 5, channelId: 1, stream: ObjectIdentifier(new), content: nil, onTV: true)
        let same = keeper.date(
            read: nil, playerSeconds: 50, channelId: 1, stream: ObjectIdentifier(old), content: nil, onTV: true)
        #expect(refreshed == nil)
        #expect(same == Date(timeIntervalSince1970: 1_010))
    }

    @Test func anotherVideoForgetsTheOffsets() {
        var keeper = TVDateKeeper()
        _ = keeper.date(
            read: Date(timeIntervalSince1970: 1_000), playerSeconds: 40, channelId: 1, content: 9, onTV: true)
        let next = keeper.date(read: nil, playerSeconds: 100, channelId: 1, content: 10, onTV: true)
        #expect(next == nil)
        keeper.reset()
        #expect(keeper == TVDateKeeper())
    }

    @Test func words() {
        #expect(TVText.accessibility(feed: "F1 Live") == "F1 Live, on your TV")
        #expect(TVText.accessibility(feed: "") == "On your TV")
    }
}
