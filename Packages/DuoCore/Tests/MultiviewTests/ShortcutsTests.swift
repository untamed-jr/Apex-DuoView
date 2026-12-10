import F1TV
import Foundation
import LiveTiming
import Testing

@testable import Multiview

@Suite struct ShortcutsTests {
    static func driver(_ number: String, _ first: String, _ last: String, _ tla: String) -> DriverInfo {
        DriverInfo(number: number, tla: tla, firstName: first, lastName: last, teamName: "", teamColour: "")
    }

    static let grid = ShortcutPlan.drivers([
        "44": driver("44", "Lewis", "Hamilton", "HAM"),
        "1": driver("1", "Max", "Verstappen", "VER"),
        "16": driver("16", "Charles", "Leclerc", "LEC"),
        "": driver("", "No", "Number", "NON"),
    ])

    @Test func driversAreByRacingNumberWithNothingElse() {
        #expect(Self.grid.map(\.number) == ["1", "16", "44"])
        #expect(Self.grid[2].name == "Lewis Hamilton")
        #expect(ShortcutDriver(number: "9", firstName: "", lastName: "", tla: "").name == "Car 9")
        #expect(ShortcutDriver(number: "9", firstName: "", lastName: "", tla: "ABC").name == "ABC")
    }

    @Test func aNameMatchesByLastNameCodeNumberOrItsStart() {
        #expect(ShortcutPlan.match("hamilton", in: Self.grid).map(\.number) == ["44"])
        #expect(ShortcutPlan.match("VER", in: Self.grid).map(\.number) == ["1"])
        #expect(ShortcutPlan.match("16", in: Self.grid).map(\.number) == ["16"])
        // An exact number wins over the numbers it starts.
        #expect(ShortcutPlan.match("1", in: Self.grid).map(\.number) == ["1"])
        #expect(ShortcutPlan.match("4", in: Self.grid).map(\.number) == ["44"])
        #expect(ShortcutPlan.match("Lecl", in: Self.grid).map(\.number) == ["16"])
        #expect(ShortcutPlan.match("Lewis Hamilton", in: Self.grid).map(\.number) == ["44"])
        #expect(ShortcutPlan.match("  ", in: Self.grid).isEmpty)
        let accented = ShortcutPlan.drivers(["11": Self.driver("11", "Sergio", "Pérez", "PER")])
        #expect(ShortcutPlan.match("perez", in: accented).count == 1)
    }

    static let now = Date(timeIntervalSince1970: 2_000_000_000)

    static func item(_ id: Int, live: Bool = false, startOffset: TimeInterval?, session: Bool = true) -> CatalogItem {
        CatalogItem(
            contentId: id, subtype: live ? "LIVE" : "REPLAY", contentType: "VIDEO",
            start: startOffset.map { now.addingTimeInterval($0) },
            timingRef: session
                ? TimingRef(
                    year: 2026, meetingKey: "1", sessionKey: "2", meetingName: "Test",
                    title: "2026 Test Grand Prix") : nil)
    }

    @Test func aLiveSessionComesFirst() {
        let show = Self.item(1, live: true, startOffset: -60, session: false)
        let race = Self.item(2, live: true, startOffset: -60)
        let replay = Self.item(3, startOffset: -3_600)
        #expect(race.timingRef?.isSession == true)
        #expect(ShortcutPlan.session(liveNow: [show, race], sessions: [replay], now: Self.now)?.contentId == 2)
        #expect(ShortcutPlan.session(liveNow: [show], sessions: [replay], now: Self.now)?.contentId == 1)
    }

    @Test func elseTheLatestSessionToHaveStarted() {
        let older = Self.item(1, startOffset: -86_400)
        let latest = Self.item(2, startOffset: -3_600)
        let toCome = Self.item(3, startOffset: 3_600)
        let unknown = Self.item(4, startOffset: nil)
        let pick = ShortcutPlan.session(liveNow: [], sessions: [older, toCome, latest, unknown], now: Self.now)
        #expect(pick?.contentId == 2)
        #expect(ShortcutPlan.session(liveNow: [], sessions: [toCome], now: Self.now) == nil)
    }

    @Test func multiviewNeedsTwoFeedsAndTheAccount() {
        #expect(ShortcutPlan.usesMultiview(channelCount: 2, accountHasMultiview: true))
        #expect(!ShortcutPlan.usesMultiview(channelCount: 1, accountHasMultiview: true))
        #expect(!ShortcutPlan.usesMultiview(channelCount: 5, accountHasMultiview: false))
    }

    @Test func feedsAreFoundByDefaultAndByRacingNumber() {
        let main = Channel(id: 1, isDefault: true, title: "Main")
        let ham = Channel(id: 2, isOnboard: true, racingNumber: 44, driverLastName: "Hamilton")
        let noId = Channel(id: nil, isOnboard: true, racingNumber: 1, driverLastName: "Verstappen")
        #expect(ShortcutPlan.mainFeed([ham, main])?.id == 1)
        #expect(ShortcutPlan.mainFeed([ham])?.id == 2)
        #expect(ShortcutPlan.onboard("44", in: [main, ham])?.id == 2)
        #expect(ShortcutPlan.onboard("1", in: [main, ham, noId]) == nil)
        #expect(ShortcutPlan.onboard("x", in: [ham]) == nil)
    }

    @Test func noWordNamesAResult() {
        let words = [
            ShortcutText.openingMultiview, ShortcutText.openingFeed, ShortcutText.noSession, ShortcutText.signIn,
            ShortcutText.openingOnboard, ShortcutText.noOnboard, ShortcutText.openingBoard,
            ShortcutText.onboardShowing, ShortcutText.playerBusy, ShortcutText.couldNotPlace,
            ShortcutText.boardInPictureInPicture, ShortcutText.calendarBehindVideo,
            ShortcutText.openingLamp, ShortcutText.openingCalendar, ShortcutText.marked, ShortcutText.nothingPlaying,
            ShortcutText.cannotMark, ShortcutText.momentsFull, ShortcutText.momentsOff, ShortcutText.off,
        ]
        for w in words {
            for banned in ["win", "P1", "lead", "position", "fastest", "podium"] {
                #expect(!w.localizedCaseInsensitiveContains(banned), "\(w) contains \(banned)")
            }
        }
    }
}
