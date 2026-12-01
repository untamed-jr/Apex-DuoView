import Foundation

/// Which showpiece layouts the picker must not offer right now.
public enum ShowpieceOptions {
    /// The ids to leave out of `LayoutEngine.usableOptionIDs`. The Prediction Pad is held back
    /// unless the session is a race and Predictions is on (and drawn); Strategy is held back
    /// until the app draws it. `strategyBuilt` and `predictionsBuilt` are the app's flags; they
    /// default to false (fail closed) and Tasks 9 and 11 flip them once something draws the layout.
    public static func hidden(isRace: Bool, predictionsOn: Bool,
                              strategyBuilt: Bool = false, predictionsBuilt: Bool = false) -> Set<String> {
        var ids = Set<String>()
        if !(isRace && predictionsOn && predictionsBuilt) { ids.insert("laptop.predictions") }
        if !strategyBuilt { ids.insert("flat.strategy") }
        return ids
    }
}
