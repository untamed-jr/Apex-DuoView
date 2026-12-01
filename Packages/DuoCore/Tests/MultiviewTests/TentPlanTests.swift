import Testing
import Foundation
import Library
@testable import Multiview

@Suite struct TentPlanTests {
    @Test func activeOnlyBookOrLaptop() {
        for posture in Posture.allCases {
            let expected = posture == .book || posture == .laptop
            #expect(TentPlan.isActive(switchOn: true, posture: posture, outerConnected: true) == expected, "\(posture)")
        }
    }

    @Test func tentInactiveFlatAndClosed() {
        #expect(!TentPlan.isActive(switchOn: true, posture: .flat, outerConnected: true))
        #expect(!TentPlan.isActive(switchOn: true, posture: .closed, outerConnected: true))
        #expect(!TentPlan.isActive(switchOn: true, posture: .unknown, outerConnected: true))
        #expect(!TentPlan.isActive(switchOn: false, posture: .laptop, outerConnected: true))
    }

    @Test func inactiveWithoutOuter() {
        #expect(!TentPlan.isActive(switchOn: true, posture: .book, outerConnected: false))
        #expect(!TentPlan.isActive(switchOn: true, posture: .laptop, outerConnected: false))
    }

    @Test func pageStepsStopAtEnds() {
        var s = TentState(page: .picture, driver: "44")
        #expect(TentPlan.page(s, up: false) == s)
        s = TentPlan.page(s, up: true)
        #expect(s == TentState(page: .radio, driver: "44"))
        s = TentPlan.page(s, up: true)
        #expect(s.page == .gap)
        #expect(TentPlan.page(s, up: true) == s)
        #expect(TentPlan.page(s, up: false).page == .radio)
    }

    @Test func driverWraps() {
        let order = ["1", "44", "81"]
        var s = TentState.start
        s = TentPlan.driver(s, forward: true, order: order)
        #expect(s.driver == "1")
        s = TentPlan.driver(s, forward: false, order: order)
        #expect(s.driver == "81")
        s = TentPlan.driver(s, forward: true, order: order)
        #expect(s.driver == "1")
        s = TentPlan.driver(s, forward: true, order: order)
        #expect(s.driver == "44")
        // The page is kept; an empty order changes nothing.
        s.page = .gap
        #expect(TentPlan.driver(s, forward: true, order: []) == s)
        #expect(TentPlan.driver(s, forward: true, order: order).page == .gap)
        // A driver no longer in the order: forward gives the first, back the last.
        let gone = TentState(page: .picture, driver: "99")
        #expect(TentPlan.driver(gone, forward: true, order: order).driver == "1")
        #expect(TentPlan.driver(gone, forward: false, order: order).driver == "81")
    }

    @Test func shownDriverFallsBackToFavouriteThenLeader() {
        let order = ["1", "44", "81"]
        #expect(TentPlan.shownDriver(TentState(page: .picture, driver: "81"), favourite: "44", order: order) == "81")
        #expect(TentPlan.shownDriver(.start, favourite: "44", order: order) == "44")
        #expect(TentPlan.shownDriver(.start, favourite: nil, order: order) == "1")
        #expect(TentPlan.shownDriver(.start, favourite: "99", order: order) == "1")
        #expect(TentPlan.shownDriver(TentState(page: .picture, driver: "99"), favourite: "44", order: order) == "44")
        #expect(TentPlan.shownDriver(.start, favourite: "44", order: []) == nil)
    }

    @Test func stateRoundTrip() {
        let mem = MemoryStore()
        let s = ExperimentSettings(store: mem)
        #expect(s.tentState == .start)
        s.tentState = TentState(page: .radio, driver: "44")
        #expect(ExperimentSettings(store: mem).tentState == TentState(page: .radio, driver: "44"))
        #expect(mem.data(forKey: "experiments.value.tent.state") != nil)
        mem.set(Data("nope".utf8), forKey: "experiments.value.tent.state")
        #expect(s.tentState == .start)
    }

    @Test func outerSeenRoundTrip() {
        let mem = MemoryStore()
        let s = ExperimentSettings(store: mem)
        #expect(s.tentOuterSeen == nil)
        s.tentOuterSeen = false
        #expect(ExperimentSettings(store: mem).tentOuterSeen == false)
        s.tentOuterSeen = true
        #expect(s.tentOuterSeen == true)
        s.tentOuterSeen = nil
        #expect(s.tentOuterSeen == nil)
        #expect(mem.data(forKey: "experiments.value.tent.outerSeen") == nil)
    }

    @Test func tentTexts() {
        #expect(TentText.outerScreen == "Outer screen")
        #expect(TentText.picture == "Picture")
        #expect(TentText.radio == "Radio")
        #expect(TentText.gap == "Gap")
        #expect(TentText.tent == "Tent")
        #expect(TentText.driver == "Driver")
        #expect(TentText.notOffered == "The outer screen isn't offered to apps while the phone is open")
        #expect(ClosedPage.allCases.map(TentText.page) == ["Picture", "Radio", "Gap"])
        #expect(TentPlan.notOfferedAfterSeconds == 60.0)
    }
}
