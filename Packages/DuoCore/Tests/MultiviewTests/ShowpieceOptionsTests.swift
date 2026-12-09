import Testing

@testable import Multiview

@Suite struct ShowpieceOptionsTests {
    @Test func showpieceOptionsHidePredictions() {
        // The Prediction Pad shows only in a race with Predictions on (once built).
        #expect(
            ShowpieceOptions.hidden(isRace: true, predictionsOn: true, strategyBuilt: true, predictionsBuilt: true)
                .isEmpty)
        for (race, on) in [(true, false), (false, true), (false, false)] {
            #expect(
                ShowpieceOptions.hidden(isRace: race, predictionsOn: on, strategyBuilt: true, predictionsBuilt: true)
                    == ["laptop.predictions"], "race=\(race) on=\(on)")
        }
    }

    @Test func defaultsHideUnbuiltShowpieces() {
        // Fail closed: until the app says it draws them, both stay out of the picker.
        #expect(ShowpieceOptions.hidden(isRace: true, predictionsOn: true) == ["flat.strategy", "laptop.predictions"])
        #expect(
            ShowpieceOptions.hidden(isRace: false, predictionsOn: false) == ["flat.strategy", "laptop.predictions"])
    }

    @Test func unbuiltShowpiecesAreHidden() {
        #expect(
            ShowpieceOptions.hidden(isRace: true, predictionsOn: true, strategyBuilt: false, predictionsBuilt: true)
                == ["flat.strategy"])
        #expect(
            ShowpieceOptions.hidden(isRace: true, predictionsOn: true, strategyBuilt: true, predictionsBuilt: false)
                == ["laptop.predictions"])
    }
}
