import F1TV
import Foundation
import Library

/// The beta.6 choices (reminders, the Kitchen Board, the recap, the Dynamic Island, Driver of the
/// Day, the Atlas), kept between launches. Stored as JSON under keys that start with "between.".
/// As `CompanionSettings` does: each call is atomic for this instance, and a value that can't be
/// read (or isn't one of the allowed values) gives the starting value.
public final class BetweenRacesSettings: @unchecked Sendable {
    static let prefix = "between."
    static let remindersOnKey = prefix + "remindersOn"
    static let remindersMainOnlyKey = prefix + "remindersMainOnly"
    static let reminderLeadKey = prefix + "reminderLead"
    static let tvDelaySecondsKey = prefix + "tvDelaySeconds"
    static let tvDelayMeasuredKey = prefix + "tvDelayMeasured"
    static let keepScreenOnKey = prefix + "keepScreenOn"
    static let recapAfterFlagKey = prefix + "recapAfterFlag"
    static let recapShownIndexKey = prefix + "recapShownIndex"
    static let islandOnKey = prefix + "islandOn"
    static let islandAlertsKey = prefix + "islandAlerts"
    static let voteReminderKey = prefix + "voteReminder"
    static let voteAskedForKey = prefix + "voteAskedFor"
    static let voteSeenKey = prefix + "voteSeen"
    static let atlasCircuitKey = prefix + "atlasCircuit"
    static let atlasShowResultsKey = prefix + "atlasShowResults"
    static func recapShownKey(_ sessionKey: String) -> String { prefix + "recapShown." + sessionKey }

    /// How many sessions' "recap shown" marks are kept; the oldest go first.
    public static let recapShownKept = 50

    private let lock = NSLock()
    private let store: any KeyValueStore

    public init(store: any KeyValueStore) {
        self.store = store
    }

    // MARK: Calendar

    /// Session reminders. Off until switched on.
    public var remindersOn: Bool {
        get { bool(Self.remindersOnKey, default: false) }
        set { setBool(Self.remindersOnKey, newValue) }
    }

    /// Only qualifying, sprints and races. Off until switched on.
    public var remindersMainOnly: Bool {
        get { bool(Self.remindersMainOnlyKey, default: false) }
        set { setBool(Self.remindersMainOnlyKey, newValue) }
    }

    /// Minutes before the start: one of `ReminderPlan.leads`; anything else (set or stored) is 15.
    public var reminderLead: Int {
        get {
            lock.lock()
            defer { lock.unlock() }
            return Self.allowedLead(read(Int.self, Self.reminderLeadKey) ?? ReminderPlan.defaultLead)
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            write(Self.allowedLead(newValue), Self.reminderLeadKey)
        }
    }

    // MARK: Kitchen Board

    /// The "Match my TV" delay in seconds, once the viewer nudged it; nil until then. nil forgets it.
    public var tvDelaySeconds: Int? {
        get { optionalInt(Self.tvDelaySecondsKey) }
        set { setOptionalInt(Self.tvDelaySecondsKey, newValue) }
    }

    /// The delay the app read off a live video, when it did; nil until then. nil forgets it.
    public var tvDelayMeasured: Int? {
        get { optionalInt(Self.tvDelayMeasuredKey) }
        set { setOptionalInt(Self.tvDelayMeasuredKey, newValue) }
    }

    /// Keep the screen on while the board shows. On until switched off.
    public var keepScreenOn: Bool {
        get { bool(Self.keepScreenOnKey, default: true) }
        set { setBool(Self.keepScreenOnKey, newValue) }
    }

    // MARK: Recap

    /// "Recap after the flag". On until switched off.
    public var recapAfterFlag: Bool {
        get { bool(Self.recapAfterFlagKey, default: true) }
        set { setBool(Self.recapAfterFlagKey, newValue) }
    }

    /// Whether the recap was shown for this session (any text that names it, such as its path).
    public func recapShown(sessionKey: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return read(Bool.self, Self.recapShownKey(sessionKey)) ?? false
    }

    /// Marks the session's recap shown. Only the last 50 sessions are remembered: marking a 51st
    /// forgets the oldest.
    public func setRecapShown(sessionKey: String) {
        lock.lock()
        defer { lock.unlock() }
        var index = read([String].self, Self.recapShownIndexKey) ?? []
        index.removeAll { $0 == sessionKey }
        index.append(sessionKey)
        while index.count > Self.recapShownKept {
            store.set(nil, forKey: Self.recapShownKey(index.removeFirst()))
        }
        write(true, Self.recapShownKey(sessionKey))
        write(index, Self.recapShownIndexKey)
    }

    // MARK: Dynamic Island

    /// "Show on the Lock Screen and Dynamic Island". On until switched off.
    public var islandOn: Bool {
        get { bool(Self.islandOnKey, default: true) }
        set { setBool(Self.islandOnKey, newValue) }
    }

    /// "Alerts for red flags and safety cars". On until switched off.
    public var islandAlerts: Bool {
        get { bool(Self.islandAlertsKey, default: true) }
        set { setBool(Self.islandAlertsKey, newValue) }
    }

    // MARK: Driver of the Day

    /// The Driver of the Day reminder. On until switched off.
    public var voteReminder: Bool {
        get { bool(Self.voteReminderKey, default: true) }
        set { setBool(Self.voteReminderKey, newValue) }
    }

    /// The session (its F1 TV content id) the reminder was last shown for; nil until one was. nil forgets it.
    public var voteAskedFor: Int? {
        get { optionalInt(Self.voteAskedForKey) }
        set { setOptionalInt(Self.voteAskedForKey, newValue) }
    }

    /// Whether the viewer has seen the Driver of the Day note. Off until seen.
    public var voteSeen: Bool {
        get { bool(Self.voteSeenKey, default: false) }
        set { setBool(Self.voteSeenKey, newValue) }
    }

    // MARK: Archive Atlas

    /// The circuit the Atlas was last on; nil when none. nil forgets it.
    public var atlasCircuit: String? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return read(String.self, Self.atlasCircuitKey)
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            if let newValue {
                write(newValue, Self.atlasCircuitKey)
            } else {
                store.set(nil, forKey: Self.atlasCircuitKey)
            }
        }
    }

    /// Show race results in the Atlas. Off until switched on.
    public var atlasShowResults: Bool {
        get { bool(Self.atlasShowResultsKey, default: false) }
        set { setBool(Self.atlasShowResultsKey, newValue) }
    }

    // MARK: - Private

    private static func allowedLead(_ value: Int) -> Int {
        ReminderPlan.leads.contains(value) ? value : ReminderPlan.defaultLead
    }

    private func optionalInt(_ key: String) -> Int? {
        lock.lock()
        defer { lock.unlock() }
        return read(Int.self, key)
    }

    private func setOptionalInt(_ key: String, _ value: Int?) {
        lock.lock()
        defer { lock.unlock() }
        if let value { write(value, key) } else { store.set(nil, forKey: key) }
    }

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
