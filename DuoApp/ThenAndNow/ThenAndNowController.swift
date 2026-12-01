import Foundation
import LiveTiming

/// The race history bundled with the app (`RaceHistory.json`, F1DB's subset, CC BY 4.0). It is a
/// file in the app, never fetched.
enum RaceHistoryLoad {
    /// The bundled index; nil when the resource is missing or can't be read (Then and Now's button
    /// then stays hidden). Never a crash or an alert. Reads and decodes the whole file: call it off
    /// the main actor.
    static func bundled() -> RaceHistory? {
        RaceHistory.load(contentsOf: Bundle.main.url(forResource: RaceHistory.resourceName,
                                                     withExtension: RaceHistory.resourceExtension))
    }
}
