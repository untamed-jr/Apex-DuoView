import Testing

@testable import Multiview

@Suite struct MultiviewSubtitlesTests {
    let english = SubtitleTrack(index: 0, languageTag: "en", displayName: "English")
    let forced = SubtitleTrack(index: 1, languageTag: "en", displayName: "English (Forced)", forcedOnly: true)
    let unnamed = SubtitleTrack(index: 2, languageTag: nil, displayName: "")
    let dutch = SubtitleTrack(index: 3, languageTag: "nl", displayName: "Nederlands")

    @Test func theMenuLeavesOutForcedTracksAndNamesUnnamedOnes() {
        let menu = SubtitleChoice.menu([english, forced, unnamed, dutch])
        #expect(menu.map(\.id) == [0, 2, 3])
        #expect(menu.map(\.name) == ["English", "Subtitles 3", "Nederlands"])
    }

    @Test func aFeedWithoutSubtitlesHasNoMenu() {
        #expect(SubtitleChoice.menu([]).isEmpty)
        #expect(SubtitleChoice.menu([forced]).isEmpty)
    }

    @Test func nothingChosenKeepsTheItemsDefault() {
        #expect(SubtitleChoice.action(wanted: nil, tracks: [english, dutch], canBeOff: true) == .keep)
    }

    @Test func offStaysOffWhereTheGroupAllowsIt() {
        #expect(SubtitleChoice.action(wanted: "", tracks: [english], canBeOff: true) == .off)
        #expect(SubtitleChoice.action(wanted: "", tracks: [english], canBeOff: false) == .keep)
    }

    @Test func aLanguageFollowsToTheNewMainFeedsMatchingTrack() {
        let other = [
            SubtitleTrack(index: 4, languageTag: "nl", displayName: "Dutch"),
            SubtitleTrack(index: 5, languageTag: "en", displayName: "English"),
        ]
        #expect(SubtitleChoice.action(wanted: "en", tracks: other, canBeOff: true) == .track(5))
    }

    @Test func aLanguageTheNewFeedLacksKeepsItsDefault() {
        #expect(SubtitleChoice.action(wanted: "de", tracks: [english, dutch], canBeOff: true) == .keep)
    }

    @Test func aForcedTrackIsNeverTheMatch() {
        #expect(SubtitleChoice.action(wanted: "en", tracks: [forced], canBeOff: true) == .keep)
    }

    @Test func aTrackWithoutALanguageIsRememberedByItsName() {
        let named = SubtitleTrack(index: 0, languageTag: nil, displayName: "CC")
        var memory = SubtitleMemory()
        memory.showing(7)
        memory.chose(named)
        #expect(memory.wanted == "CC")
        #expect(SubtitleChoice.action(wanted: memory.wanted, tracks: [named], canBeOff: true) == .track(0))
    }

    @Test func theChoiceIsKeptForTheVideoAndForgottenForAnother() {
        var memory = SubtitleMemory()
        memory.showing(7)
        memory.chose(dutch)
        memory.showing(7)
        #expect(memory.wanted == "nl")
        memory.chose(nil)
        #expect(memory.wanted == "")
        memory.showing(8)
        #expect(memory.wanted == nil)
        #expect(memory.contentId == 8)
        memory.chose(english)
        memory.showing(nil)
        #expect(memory.wanted == nil)
    }

    @Test func theTickIsOnlyForAMenuTrack() {
        let menu = SubtitleChoice.menu([english, forced])
        #expect(SubtitleChoice.selected(0, in: menu) == 0)
        #expect(SubtitleChoice.selected(1, in: menu) == nil)
        #expect(SubtitleChoice.selected(nil, in: menu) == nil)
    }

    @Test func words() {
        #expect(SubtitlesText.heading(feed: "F1 Live") == "Subtitles on F1 Live")
        #expect(SubtitlesText.heading(feed: "") == "Subtitles")
        #expect(SubtitlesText.accessibility(chosen: nil) == "Subtitles, off")
        #expect(SubtitlesText.accessibility(chosen: "English") == "Subtitles, English")
    }
}
