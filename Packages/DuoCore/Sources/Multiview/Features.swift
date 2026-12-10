import Foundation
import Library

/// The beta.8 features, built for v1.0. Unlike the beta.7 experiments, each is **on** until the
/// viewer turns it off: the switch is there so one that misbehaves in the test round can be turned
/// off without a new build. Each is removed by its recipe (`git log --grep '^<tag>[ :]'`).
public enum Feature: String, CaseIterable, Codable, Sendable {
    case telemetry, weather, director, watchTogether, tvAndDuo, subtitles, shortcuts, spoilerFocus,
        moments, watchAlerts

    /// The feature's tag in commits and hook comments ("B8-TEL").
    public var tag: String {
        switch self {
        case .telemetry: return "B8-TEL"
        case .weather: return "B8-WX"
        case .director: return "B8-DIR"
        case .watchTogether: return "B8-SP"
        case .tvAndDuo: return "B8-TV"
        case .subtitles: return "B8-SUB"
        case .shortcuts: return "B8-AI"
        case .spoilerFocus: return "B8-FOC"
        case .moments: return "B8-MOM"
        case .watchAlerts: return "B8-WCH"
        }
    }
}

/// The beta.8 switches, stored as JSON under "features.on.<name>" and "features.value.<key>". As
/// `ExperimentSettings` does, but a switch that is unset or unreadable reads **on**.
public final class FeatureSettings: @unchecked Sendable {
    static let onPrefix = "features.on."
    static let valuePrefix = "features.value."

    private let lock = NSLock()
    private let store: any KeyValueStore

    public init(store: any KeyValueStore) {
        self.store = store
    }

    /// On when unset or unreadable.
    public func isOn(_ f: Feature) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return read(Bool.self, Self.onPrefix + f.rawValue) ?? true
    }

    public func set(_ f: Feature, on: Bool) {
        lock.lock()
        defer { lock.unlock() }
        write(on, Self.onPrefix + f.rawValue)
    }

    /// A value a feature keeps; nil when unset or unreadable as `T`.
    public func value<T: Codable>(_ key: String, as type: T.Type) -> T? {
        lock.lock()
        defer { lock.unlock() }
        return read(T.self, Self.valuePrefix + key)
    }

    /// nil removes the value.
    public func setValue<T: Codable>(_ value: T?, forKey key: String) {
        lock.lock()
        defer { lock.unlock() }
        if let value { write(value, Self.valuePrefix + key) } else { store.set(nil, forKey: Self.valuePrefix + key) }
    }

    private func read<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        guard let data = store.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func write<T: Encodable>(_ value: T, _ key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        store.set(data, forKey: key)
    }
}

/// The words of the "New in beta 8" section in Settings.
public enum FeatureText {
    public static let title = "New in beta 8"
    public static let footer = "New features are on. Turn one off here if it gets in the way."
    public static let more = "More"

    public static func title(_ f: Feature) -> String {
        switch f {
        case .telemetry: return "Car telemetry"
        case .weather: return "Weather"
        case .director: return "Auto director"
        case .watchTogether: return "Watch together"
        case .tvAndDuo: return "TV and Duo"
        case .subtitles: return "Subtitles in multiview"
        case .shortcuts: return "Siri and Shortcuts"
        case .spoilerFocus: return "Spoiler-safe Focus"
        case .moments: return "My moments"
        case .watchAlerts: return "Apple Watch flags"
        }
    }

    public static func footer(_ f: Feature) -> String {
        switch f {
        case .telemetry:
            return "Speed, gear, throttle and brake under an onboard, in step with the picture."
        case .weather:
            return "Track and air temperature, wind and rain, with a note when rain starts."
        case .director:
            return "Offers to show a close battle when two cars are within a second. You tap to accept."
        case .watchTogether:
            return "Watch a replay in step with friends on FaceTime, each with their own F1 TV."
        case .tvAndDuo:
            return "The main feed on your TV with AirPlay; the Duo keeps the map, timing and other feeds."
        case .subtitles:
            return "F1 TV's subtitles on the main feed of a multiview, where F1 TV has them."
        case .shortcuts:
            return "Ask Siri, use Shortcuts or the Action button to open a feed or a multiview."
        case .spoilerFocus:
            return "A Focus filter that keeps this app's alerts and the Island quiet while you watch a replay."
        case .moments:
            return "Mark a moment while you watch, then jump back to it later."
        case .watchAlerts:
            return "A tap on your wrist for flags and the safety car, timed to the picture."
        }
    }
}
