import Foundation
import Library

/// The prediction cards, kept between launches. Stored as JSON under `predictions.card.<sessionKey>`
/// and `predictions.index` (the session keys, in the order first saved). As `CompanionSettings`
/// does: each call is atomic for this instance, and a value that can't be read gives nothing.
public final class PredictionStore: @unchecked Sendable {
    static let cardPrefix = "predictions.card."
    static let indexKey = "predictions.index"
    static func cardKey(_ sessionKey: String) -> String { cardPrefix + sessionKey }

    private let lock = NSLock()
    private let store: any KeyValueStore

    public init(store: any KeyValueStore) {
        self.store = store
    }

    public func card(sessionKey: String) -> PredictionCard? {
        lock.lock()
        defer { lock.unlock() }
        return readCard(sessionKey)
    }

    public func save(_ card: PredictionCard) {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? JSONEncoder().encode(card) else { return }
        store.set(data, forKey: Self.cardKey(card.sessionKey))
        var index = readIndex()
        if !index.contains(card.sessionKey) {
            index.append(card.sessionKey)
            if let list = try? JSONEncoder().encode(index) { store.set(list, forKey: Self.indexKey) }
        }
    }

    /// Every card that can be read, in the order first saved.
    public func all() -> [PredictionCard] {
        lock.lock()
        defer { lock.unlock() }
        return readIndex().compactMap(readCard)
    }

    /// "Clear my calls": every card and the index.
    public func clear() {
        lock.lock()
        defer { lock.unlock() }
        for key in readIndex() { store.set(nil, forKey: Self.cardKey(key)) }
        store.set(nil, forKey: Self.indexKey)
    }

    private func readIndex() -> [String] {
        guard let data = store.data(forKey: Self.indexKey) else { return [] }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }

    private func readCard(_ sessionKey: String) -> PredictionCard? {
        guard let data = store.data(forKey: Self.cardKey(sessionKey)) else { return nil }
        return try? JSONDecoder().decode(PredictionCard.self, from: data)
    }
}

/// The words of the Prediction Pad.
public enum PredictionText {
    public static let title = "Predictions"
    public static let yourCalls = "Your calls"
    public static let winner = "Winner"
    public static let podium = "Podium"
    public static let fastestLap = "Fastest lap"
    public static let safetyCar = "Safety car?"
    public static let nextToPit = "Next to pit"
    public static let safetyCarInTen = "Safety car in the next 10 laps?"
    public static let locksAtLightsOut = "Locks at lights out"
    public static let locked = "Locked"
    public static let replay = "Replay"
    public static let staysOnPhone = "Your calls stay on this iPhone."
    public static let clear = "Clear my calls"
    public static let out = "Out"
    public static let yes = "Yes"
    public static let no = "No"

    /// "{n} points"; "1 point".
    public static func points(_ n: Int) -> String { n == 1 ? "1 point" : "\(n) points" }

    /// "{CODE} finishes".
    public static func finishes(tla: String) -> String { "\(tla) finishes" }
}
