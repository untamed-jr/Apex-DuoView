import Foundation
import Library
import Testing

@testable import Multiview

@Suite struct FeaturesTests {
    @Test func everyFeatureStartsOn() {
        let settings = FeatureSettings(store: MemoryStore())
        for f in Feature.allCases { #expect(settings.isOn(f)) }
    }

    @Test func aSwitchTurnedOffStaysOff() {
        let store = MemoryStore()
        FeatureSettings(store: store).set(.weather, on: false)
        let settings = FeatureSettings(store: store)
        #expect(!settings.isOn(.weather))
        #expect(settings.isOn(.telemetry))
    }

    @Test func anUnreadableSwitchReadsOn() {
        let store = MemoryStore()
        store.set(Data("not json".utf8), forKey: "features.on.moments")
        #expect(FeatureSettings(store: store).isOn(.moments))
    }

    @Test func tagsAndWordsAreDistinct() {
        #expect(Set(Feature.allCases.map(\.tag)).count == Feature.allCases.count)
        #expect(Set(Feature.allCases.map(FeatureText.title)).count == Feature.allCases.count)
        for f in Feature.allCases { #expect(!FeatureText.footer(f).isEmpty) }
    }
}
