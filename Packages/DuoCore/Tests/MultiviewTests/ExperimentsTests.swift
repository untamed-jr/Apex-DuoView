import Foundation
import Library
import Testing

@testable import Multiview

@Suite struct ExperimentsTests {
    @Test func allOffByDefault() {
        let s = ExperimentSettings(store: MemoryStore())
        for e in Experiment.allCases { #expect(!s.isOn(e)) }
        #expect(Experiment.allCases.count == 7)
    }

    @Test func roundTrip() {
        let mem = MemoryStore()
        let s = ExperimentSettings(store: mem)
        s.set(.tent, on: true)
        #expect(s.isOn(.tent))
        #expect(!s.isOn(.raceTable))
        #expect(ExperimentSettings(store: mem).isOn(.tent))
        #expect(mem.data(forKey: "experiments.on.tent") != nil)
        s.set(.tent, on: false)
        #expect(!s.isOn(.tent))
    }

    @Test func corruptSwitchReadsOff() {
        let mem = MemoryStore()
        mem.set(Data("not json".utf8), forKey: "experiments.on.moreFeeds")
        let s = ExperimentSettings(store: mem)
        #expect(!s.isOn(.moreFeeds))
        s.set(.moreFeeds, on: true)
        #expect(s.isOn(.moreFeeds))
    }

    @Test func valuesRoundTripAndRemove() {
        let mem = MemoryStore()
        let s = ExperimentSettings(store: mem)
        #expect(s.value("corner", as: Int.self) == nil)
        s.setValue(7, forKey: "corner")
        s.setValue(["a", "b"], forKey: "names")
        #expect(s.value("corner", as: Int.self) == 7)
        #expect(s.value("names", as: [String].self) == ["a", "b"])
        #expect(s.value("corner", as: String.self) == nil)
        #expect(mem.data(forKey: "experiments.value.corner") != nil)
        s.setValue(nil as Int?, forKey: "corner")
        #expect(s.value("corner", as: Int.self) == nil)
        #expect(mem.data(forKey: "experiments.value.corner") == nil)
        mem.set(Data("{{".utf8), forKey: "experiments.value.names")
        #expect(s.value("names", as: [String].self) == nil)
    }

    @Test func tagsAreUnique() {
        let tags = Experiment.allCases.map(\.tag)
        #expect(Set(tags).count == tags.count)
        #expect(tags == ["E24", "E25", "E26", "E27", "E28", "E12", "EKB"])
    }

    @Test func experimentTexts() {
        #expect(ExperimentText.title == "Experiments")
        #expect(
            ExperimentText.footer
                == "Experiments are off until you turn them on. Each is tried on the Duo, then kept or dropped.")
        #expect(ExperimentText.more == "More")
        let titles = [
            "Hinge dial", "More than four feeds", "Watch This Corner", "Voice questions",
            "Two-audience tent", "Race Table", "Kitchen Board starts by itself",
        ]
        let footers = [
            "Open the phone wider for more picture, close it for more data. Book and laptop, with timing.",
            "Up to nine feeds in a multiview. Heavy on battery and heat; drops back to four when the phone is warm.",
            "The main picture cuts to each car's onboard as it reaches the corner you pick.",
            "Hold Ask and say a question about the race. Heard and answered on this iPhone; nothing is sent anywhere.",
            "Open on a table, the outer screen shows the race to the person opposite.",
            "Flat on a table between two people: each half turns to face its viewer.",
            "Stand the phone half-open on a table during a session. Pick it up to close the board.",
        ]
        #expect(Experiment.allCases.map { ExperimentText.title($0) } == titles)
        #expect(Experiment.allCases.map { ExperimentText.footer($0) } == footers)
    }
}
