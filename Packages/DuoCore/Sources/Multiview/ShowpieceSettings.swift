import Foundation
import Library
import LiveTiming

/// The beta.5 choices (Mirror Lap, Then and Now, Lights Out marks, predictions), kept between
/// launches. Stored as JSON under keys that start with "showpieces.", with `CompanionSettings`'
/// rules: each call is atomic for this instance, and a value that can't be read (or isn't one of
/// the allowed values) gives the starting value.
public final class ShowpieceSettings: @unchecked Sendable {
    static let prefix = "showpieces."
    static let mirrorGapOnHingeKey = prefix + "mirrorGapOnHinge"
    static let mirrorModeKey = prefix + "mirrorMode"
    static let mirrorPairKey = prefix + "mirrorPair"
    static let mirrorLapsKey = prefix + "mirrorLaps"
    static let mirrorHintShownKey = prefix + "mirrorHintShown"
    static let predictionsKey = prefix + "predictions"
    static let marksIndexKey = prefix + "lightsOutIndex"
    static func classicPickKey(_ circuitId: String) -> String { prefix + "classicPick." + circuitId }
    static func lightsOutKey(_ contentId: Int) -> String { prefix + "lightsOut." + String(contentId) }

    private let lock = NSLock()
    private let store: any KeyValueStore

    public init(store: any KeyValueStore) {
        self.store = store
    }

    /// Mirror Lap's gap shown on the hinge strip. On until switched off.
    public var mirrorGapOnHinge: Bool {
        get { bool(Self.mirrorGapOnHingeKey, default: true) }
        set { setBool(Self.mirrorGapOnHingeKey, newValue) }
    }

    /// Racing until chosen.
    public var mirrorMode: MirrorMode {
        get {
            lock.lock()
            defer { lock.unlock() }
            return read(MirrorMode.self, Self.mirrorModeKey) ?? .racing
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            write(newValue, Self.mirrorModeKey)
        }
    }

    /// The two racing numbers Mirror Lap compares; nil when none were chosen, or when what is stored
    /// is not two different numbers. Setting anything but two different numbers forgets the stored
    /// pair. nil forgets it.
    public var mirrorPair: [String]? {
        get {
            lock.lock()
            defer { lock.unlock() }
            guard let pair = read([String].self, Self.mirrorPairKey), Self.validPair(pair) else { return nil }
            return pair
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            if let newValue, Self.validPair(newValue) {
                write(newValue, Self.mirrorPairKey)
            } else {
                store.set(nil, forKey: Self.mirrorPairKey)
            }
        }
    }

    /// The two laps lap against lap compares; nil when none were chosen, or when what is stored is
    /// not exactly two. Setting any other count forgets the stored laps. nil forgets them.
    public var mirrorLaps: [LapPick]? {
        get {
            lock.lock()
            defer { lock.unlock() }
            guard let laps = read([LapPick].self, Self.mirrorLapsKey), laps.count == 2 else { return nil }
            return laps
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            if let newValue, newValue.count == 2 {
                write(newValue, Self.mirrorLapsKey)
            } else {
                store.set(nil, forKey: Self.mirrorLapsKey)
            }
        }
    }

    /// Whether the hint about Mirror Lap was shown. Off until shown.
    public var mirrorHintShown: Bool {
        get { bool(Self.mirrorHintShownKey, default: false) }
        set { setBool(Self.mirrorHintShownKey, newValue) }
    }

    /// Predictions. On until switched off.
    public var predictions: Bool {
        get { bool(Self.predictionsKey, default: true) }
        set { setBool(Self.predictionsKey, newValue) }
    }

    /// The classic race chosen for Then and Now at this circuit; nil when none (or an empty id).
    public func classicPick(circuitId: String) -> String? {
        lock.lock()
        defer { lock.unlock() }
        guard let id = read(String.self, Self.classicPickKey(circuitId)), !id.isEmpty else { return nil }
        return id
    }

    /// nil (or an empty id) forgets the pick.
    public func setClassicPick(_ raceId: String?, circuitId: String) {
        lock.lock()
        defer { lock.unlock() }
        if let raceId, !raceId.isEmpty {
            write(raceId, Self.classicPickKey(circuitId))
        } else {
            store.set(nil, forKey: Self.classicPickKey(circuitId))
        }
    }

    /// Where lights out is in this video, in player seconds (0 or more); nil when not marked.
    public func lightsOutMark(contentId: Int) -> Double? {
        lock.lock()
        defer { lock.unlock() }
        guard let seconds = read(Double.self, Self.lightsOutKey(contentId)), Self.validMark(seconds) else { return nil }
        return seconds
    }

    /// nil, or a value that is negative or not a number, forgets the mark.
    public func setLightsOutMark(_ seconds: Double?, contentId: Int) {
        lock.lock()
        defer { lock.unlock() }
        var ids = Set(read([Int].self, Self.marksIndexKey) ?? [])
        if let seconds, Self.validMark(seconds) {
            write(seconds, Self.lightsOutKey(contentId))
            ids.insert(contentId)
        } else {
            store.set(nil, forKey: Self.lightsOutKey(contentId))
            ids.remove(contentId)
        }
        if ids.isEmpty { store.set(nil, forKey: Self.marksIndexKey) } else { write(ids.sorted(), Self.marksIndexKey) }
    }

    /// Forgets every mark.
    public func forgetLightsOutMarks() {
        lock.lock()
        defer { lock.unlock() }
        for id in read([Int].self, Self.marksIndexKey) ?? [] { store.set(nil, forKey: Self.lightsOutKey(id)) }
        store.set(nil, forKey: Self.marksIndexKey)
    }

    // MARK: - Private

    private static func validPair(_ pair: [String]) -> Bool {
        pair.count == 2 && pair[0] != pair[1] && pair.allSatisfy { !$0.isEmpty }
    }

    private static func validMark(_ seconds: Double) -> Bool { seconds.isFinite && seconds >= 0 }

    private func bool(_ key: String, default value: Bool) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return read(Bool.self, key) ?? value
    }

    private func setBool(_ key: String, _ value: Bool) {
        lock.lock()
        defer { lock.unlock() }
        write(value, key)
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
