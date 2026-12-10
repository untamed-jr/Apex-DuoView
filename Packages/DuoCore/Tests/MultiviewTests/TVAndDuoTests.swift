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

    @Test func words() {
        #expect(TVText.accessibility(feed: "F1 Live") == "F1 Live, on your TV")
        #expect(TVText.accessibility(feed: "") == "On your TV")
    }
}
