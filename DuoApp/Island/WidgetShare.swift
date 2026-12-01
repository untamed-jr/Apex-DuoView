import F1TV
import Foundation
import WidgetKit

/// The next sessions, shared with the widget through the App Group's defaults.
///
/// The App Group is read at runtime from the Info.plist key `DuoAppGroup` (set by the build, never
/// written down). Without one (no extension yet, or the key left empty) nothing is written or read.
///
/// Compiled into the app and into the widget extension, so it uses only Foundation, WidgetKit and
/// F1TV, never a type from the app target.
enum WidgetShare {
    /// The countdown widget's kind: the app reloads its timelines after each write.
    static let countdownKind = "CountdownWidget"

    /// The App Group from Info.plist's `DuoAppGroup`; nil when it is missing, empty, or an
    /// unexpanded build setting ("$(…)").
    static var suiteName: String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "DuoAppGroup") as? String,
              !value.isEmpty, !value.hasPrefix("$(")
        else { return nil }
        return value
    }

    /// Saves `snapshot` as JSON under `NextSessionsSnapshot.defaultsKey` in the App Group's
    /// defaults, then asks the countdown widget to reload. Does nothing without a suite. The same
    /// default coders are used both ways, so the dates read back as written.
    static func write(_ snapshot: NextSessionsSnapshot) {
        guard let suiteName, let defaults = UserDefaults(suiteName: suiteName),
              let data = try? JSONEncoder().encode(snapshot)
        else { return }
        defaults.set(data, forKey: NextSessionsSnapshot.defaultsKey)
        WidgetCenter.shared.reloadTimelines(ofKind: countdownKind)
    }

    /// The snapshot the app last saved; nil without a suite, or with nothing readable saved.
    static func read() -> NextSessionsSnapshot? {
        guard let suiteName, let defaults = UserDefaults(suiteName: suiteName),
              let data = defaults.data(forKey: NextSessionsSnapshot.defaultsKey)
        else { return nil }
        return try? JSONDecoder().decode(NextSessionsSnapshot.self, from: data)
    }
}
