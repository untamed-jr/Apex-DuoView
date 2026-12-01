import ActivityKit
import LiveTiming

/// The Island Flag Ring's Live Activity: its fixed part, the title, and its changing part, the
/// `FlagRingState` that DuoCore works out at picture time.
///
/// Compiled into the app and into the widget extension (which holds the views), so it uses only
/// ActivityKit and LiveTiming, never a type from the app target.
struct FlagRingAttributes: ActivityAttributes {
    typealias ContentState = FlagRingState

    /// The weekend the session belongs to ("São Paulo Grand Prix"), from the session's own data.
    var title: String
}
