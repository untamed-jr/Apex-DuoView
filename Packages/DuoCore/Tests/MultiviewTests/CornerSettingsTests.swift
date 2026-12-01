import Testing
import Foundation
import Library
import LiveTiming
@testable import Multiview

@Suite struct CornerSettingsTests {
    @Test func cornerRememberedPerCircuit() {
        let mem = MemoryStore()
        let s = ExperimentSettings(store: mem)
        #expect(s.corner(circuitKey: 14) == nil)
        s.setCorner(CornerChoice(number: 6, letter: "A"), circuitKey: 14)
        s.setCorner(CornerChoice(number: 3, letter: ""), circuitKey: 22)
        #expect(s.corner(circuitKey: 14) == CornerChoice(number: 6, letter: "A"))
        #expect(s.corner(circuitKey: 22) == CornerChoice(number: 3, letter: ""))
        #expect(ExperimentSettings(store: mem).corner(circuitKey: 14) == CornerChoice(number: 6, letter: "A"))
        #expect(mem.data(forKey: "experiments.value.corner.14") != nil)
    }

    @Test func nilRemovesIt() {
        let mem = MemoryStore()
        let s = ExperimentSettings(store: mem)
        s.setCorner(CornerChoice(number: 1, letter: ""), circuitKey: 14)
        s.setCorner(nil, circuitKey: 14)
        #expect(s.corner(circuitKey: 14) == nil)
        #expect(mem.data(forKey: "experiments.value.corner.14") == nil)
    }

    @Test func unreadableValueIsNil() {
        let mem = MemoryStore()
        mem.set(Data("nope".utf8), forKey: "experiments.value.corner.14")
        #expect(ExperimentSettings(store: mem).corner(circuitKey: 14) == nil)
    }
}
