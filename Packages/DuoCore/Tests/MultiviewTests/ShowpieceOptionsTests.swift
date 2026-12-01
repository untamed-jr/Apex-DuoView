import Testing
@testable import Multiview

@Suite struct ShowpieceOptionsTests {
    @Test func showpieceOptionsHidePredictions() {
        // The Prediction Pad shows only in a race with Predictions on.
        #expect(ShowpieceOptions.hidden(isRace: true, predictionsOn: true).isEmpty)
        #expect(ShowpieceOptions.hidden(isRace: true, predictionsOn: false) == ["laptop.predictions"])
        #expect(ShowpieceOptions.hidden(isRace: false, predictionsOn: true) == ["laptop.predictions"])
        #expect(ShowpieceOptions.hidden(isRace: false, predictionsOn: false) == ["laptop.predictions"])
    }

    @Test func unbuiltShowpiecesAreHidden() {
        // The app's flags: a layout nothing draws yet stays out of the picker.
        let all = ShowpieceOptions.hidden(isRace: true, predictionsOn: true, strategyBuilt: false, predictionsBuilt: false)
        #expect(all == ["flat.strategy", "laptop.predictions"])
        #expect(ShowpieceOptions.hidden(isRace: true, predictionsOn: true, strategyBuilt: false) == ["flat.strategy"])
        #expect(ShowpieceOptions.hidden(isRace: true, predictionsOn: true, predictionsBuilt: false) == ["laptop.predictions"])
        #expect(ShowpieceOptions.hidden(isRace: false, predictionsOn: false, strategyBuilt: true, predictionsBuilt: true)
                == ["laptop.predictions"])
    }
}
