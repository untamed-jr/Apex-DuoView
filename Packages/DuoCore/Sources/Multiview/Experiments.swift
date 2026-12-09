import Foundation
import Library

/// The beta.7 experiments, each tried on the Duo and then kept or dropped. Every one is off until
/// the viewer switches it on.
public enum Experiment: String, CaseIterable, Codable, Sendable {
    case hingeDial, moreFeeds, watchThisCorner, voiceQuestions, tent, raceTable, boardAutoStart

    /// The experiment's number in the plan ("E24"); the Kitchen Board's is "EKB".
    public var tag: String {
        switch self {
        case .hingeDial: return "E24"
        case .moreFeeds: return "E25"
        case .watchThisCorner: return "E26"
        case .voiceQuestions: return "E27"
        case .tent: return "E28"
        case .raceTable: return "E12"
        case .boardAutoStart: return "EKB"
        }
    }
}

/// The switchboard: which experiments are on, and the values an experiment keeps. Stored as JSON
/// under "experiments.on.<name>" and "experiments.value.<key>". As `CompanionSettings` does: each
/// call is atomic for this instance, and a value that can't be read gives the starting value
/// (off, or nil).
public final class ExperimentSettings: @unchecked Sendable {
    static let onPrefix = "experiments.on."
    static let valuePrefix = "experiments.value."

    private let lock = NSLock()
    private let store: any KeyValueStore

    public init(store: any KeyValueStore) {
        self.store = store
    }

    /// Off when unset or unreadable.
    public func isOn(_ e: Experiment) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return read(Bool.self, Self.onPrefix + e.rawValue) ?? false
    }

    public func set(_ e: Experiment, on: Bool) {
        lock.lock()
        defer { lock.unlock() }
        write(on, Self.onPrefix + e.rawValue)
    }

    /// A value an experiment keeps; nil when unset or unreadable as `T`.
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

/// The words of the Experiments section in Settings.
public enum ExperimentText {
    public static let title = "Experiments"
    public static let footer =
        "Experiments are off until you turn them on. Each is tried on the Duo, then kept or dropped."
    public static let more = "More"

    public static func title(_ e: Experiment) -> String {
        switch e {
        case .hingeDial: return "Hinge dial"
        case .moreFeeds: return "More than four feeds"
        case .watchThisCorner: return "Watch This Corner"
        case .voiceQuestions: return "Voice questions"
        case .tent: return "Two-audience tent"
        case .raceTable: return "Race Table"
        case .boardAutoStart: return "Kitchen Board starts by itself"
        }
    }

    public static func footer(_ e: Experiment) -> String {
        switch e {
        case .hingeDial:
            return "Open the phone wider for more picture, close it for more data. Book and laptop, with timing."
        case .moreFeeds:
            return
                "Up to nine feeds in a multiview. Heavy on battery and heat; drops back to four when the phone is warm."
        case .watchThisCorner:
            return "The main picture cuts to each car's onboard as it reaches the corner you pick."
        case .voiceQuestions:
            return
                "Hold Ask and say a question about the race. Heard and answered on this iPhone; nothing is sent anywhere."
        case .tent:
            return "Open on a table, the outer screen shows the race to the person opposite."
        case .raceTable:
            return "Flat on a table between two people: each half turns to face its viewer."
        case .boardAutoStart:
            return "Stand the phone half-open on a table during a session. Pick it up to close the board."
        }
    }
}
