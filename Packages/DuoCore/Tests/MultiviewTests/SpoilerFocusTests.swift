import Foundation
import LiveTiming
import Testing

@testable import Multiview

@Suite struct SpoilerFocusTests {
    static let full = FlagRingState(
        ring: .red, ringLabel: "SC", flagWord: "RED FLAG", number: "44", tla: "HAM", isYou: true, position: 3,
        lap: 23, totalLaps: 71, session: "Race", ahead: "+1.234 to VER", behind: "+0.800 to NOR", paused: true)

    @Test func quietKeepsOnlyTheSessionTheLapAndPaused() {
        let q = SpoilerFocus.quiet(Self.full)
        #expect(q.quiet == true)
        #expect(q.session == "Race")
        #expect(q.lap == 23 && q.totalLaps == 71)
        #expect(q.paused)
        #expect(q.flagWord.isEmpty && q.ringLabel == nil)
        #expect(q.number.isEmpty && q.tla.isEmpty && !q.isYou)
        #expect(q.position == nil && q.ahead == nil && q.behind == nil)
        // The compact Island then reads the lap, never a position.
        #expect(IslandText.compactTrailing(q) == "L23/71")
    }

    @Test func goingQuietIsAPushAndSoIsComingBack() {
        let q = SpoilerFocus.quiet(Self.full)
        #expect(q.key != Self.full.key)
        #expect(SpoilerFocus.quiet(q) == q)
    }

    @Test func aStateFromBeforeTheFieldReadsNotQuiet() throws {
        let data = try JSONEncoder().encode(Self.full)
        #expect(!String(decoding: data, as: UTF8.self).contains("quiet"))
        let back = try JSONDecoder().decode(FlagRingState.self, from: data)
        #expect(back.quiet == nil && back == Self.full)
        let q = try JSONDecoder().decode(FlagRingState.self, from: JSONEncoder().encode(SpoilerFocus.quiet(Self.full)))
        #expect(q.quiet == true)
    }

    @Test func holdingNeedsTheFilterAndTheSwitch() {
        #expect(SpoilerFocus.holding(filterOn: true, switchOn: true))
        #expect(!SpoilerFocus.holding(filterOn: true, switchOn: false))
        #expect(!SpoilerFocus.holding(filterOn: false, switchOn: true))
    }

    @Test func remindersPassAndOutcomesAreHeld() {
        let reminder = SpoilerFocus.criteria(.reminder)
        let outcome = SpoilerFocus.criteria(.outcome)
        #expect(reminder != outcome)
        #expect(SpoilerFocus.allowedWhileHolding.contains(reminder))
        #expect(!SpoilerFocus.allowedWhileHolding.contains(outcome))
        #expect(Set(SpoilerFocus.NotificationKind.allCases.map(SpoilerFocus.criteria)).count == 2)
    }
}
