import Foundation

/// Which showpiece layouts the picker must not offer right now.
public enum ShowpieceOptions {
    /// The ids to leave out of `LayoutEngine.usableOptionIDs`. The Prediction Pad is held back
    /// unless the session is a race and Predictions is on (and drawn); Strategy is held back
    /// until the app draws it. `strategyBuilt` and `predictionsBuilt` are the app's flags, which
    /// default to built so that the two-argument form is the plain rule.
    public static func hidden(isRace: Bool, predictionsOn: Bool,
                              strategyBuilt: Bool = true, predictionsBuilt: Bool = true) -> Set<String> {
        var ids = Set<String>()
        if !(isRace && predictionsOn && predictionsBuilt) { ids.insert("laptop.predictions") }
        if !strategyBuilt { ids.insert("flat.strategy") }
        return ids
    }
}
