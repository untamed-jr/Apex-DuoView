import Foundation

// Apple Watch flags (B8-WCH): what the phone sends the watch app, and what the watch makes of it.
// Foundation only, so the watchOS app links this module (`Library`) and nothing else.

/// A moment the phone sends to the watch when the picture reaches it.
public enum WatchFlag: String, Codable, Sendable, CaseIterable {
    case yellow, doubleYellow, safetyCar, vsc, red
    /// The track is clear again after one of the flags above.
    case green
    case chequered
    /// Your driver's pit stop and fastest lap: each has its own switch on the watch.
    case pit, fastestLap

    /// One of your driver's moments (a switch on the watch), not a flag for the whole track.
    public var isYourDriver: Bool { self == .pit || self == .fastestLap }

    /// The haptic the watch plays: a different one for each.
    public var haptic: WatchHaptic {
        switch self {
        case .yellow: return .click
        case .doubleYellow: return .directionUp
        case .safetyCar: return .notification
        case .vsc: return .retry
        case .red: return .failure
        case .green: return .success
        case .chequered: return .stop
        case .pit: return .start
        case .fastestLap: return .navigationGenericManeuver
        }
    }

    /// The colour the watch fills its screen with.
    public var colour: WatchColour {
        switch self {
        case .yellow, .doubleYellow, .safetyCar, .vsc: return .yellow
        case .red: return .red
        case .green: return .green
        case .chequered: return .chequered
        case .pit: return .white
        case .fastestLap: return .purple
        }
    }
}

/// A haptic by name. The watch app plays WatchKit's haptic of the same name.
public enum WatchHaptic: String, Sendable, CaseIterable {
    case click, directionUp, notification, retry, failure, success, stop, start, navigationGenericManeuver
}

/// The screen's colour behind a flag (the text is black on all but red and chequered).
public enum WatchColour: String, Sendable {
    case yellow, red, green, chequered, white, purple
}

/// What plays on the phone, at picture time.
public struct WatchStatus: Codable, Sendable, Equatable {
    /// The event ("Las Vegas Grand Prix"); nil when nothing plays.
    public var event: String?
    /// The session ("Race"); nil when nothing plays.
    public var session: String?
    /// The picture's lap, in a race only.
    public var lap: Int?
    public var totalLaps: Int?
    /// The picture moves.
    public var playing: Bool
    /// When the phone sent it (its clock), stamped as it goes; the phone sends it again every
    /// `refreshSeconds` while a session is in hand.
    public var sentAt: Date?

    /// How often the phone sends the status again while a session is in hand.
    public static let refreshSeconds: TimeInterval = 30
    /// A status older than this is from a phone app that stopped without saying so: the watch
    /// shows nothing playing.
    public static let staleSeconds: TimeInterval = 75

    public init(
        event: String?, session: String?, lap: Int? = nil, totalLaps: Int? = nil, playing: Bool, sentAt: Date? = nil
    ) {
        self.event = event
        self.session = session
        self.lap = lap
        self.totalLaps = totalLaps
        self.playing = playing
        self.sentAt = sentAt
    }

    /// Nothing plays.
    public static let none = WatchStatus(event: nil, session: nil, playing: false)

    /// What to show at `now`: this, or nothing playing once it is `staleSeconds` old (either way
    /// of the clock, as the two clocks can differ). Unstamped is never stale.
    public func shown(at now: Date) -> WatchStatus {
        guard session != nil, let sentAt, abs(now.timeIntervalSince(sentAt)) >= Self.staleSeconds else { return self }
        return .none
    }
}

/// Which stretch of the picture a message belongs to: `run` is the phone app's launch, `count`
/// goes up on every seek and every new session. The watch drops a message from an older stretch,
/// and a newer one clears the flag it shows.
public struct WatchEpoch: Codable, Sendable, Equatable {
    public var run: String
    public var count: Int

    public init(run: String, count: Int) {
        self.run = run
        self.count = count
    }
}

/// One message from the phone to the watch: as immediate message data, and the latest status as
/// the application context (`WatchMessage.contextKey`).
public struct WatchMessage: Codable, Sendable, Equatable {
    /// A message with another version is dropped.
    public static let currentVersion = 1
    /// The application context's key; its value is `encoded()`.
    public static let contextKey = "duo.watch"

    public enum Body: Codable, Sendable, Equatable {
        /// The picture reached a flag, on `lap` (races only). `driver` is your driver's three
        /// letters for a pit stop or a fastest lap.
        case flag(WatchFlag, lap: Int?, driver: String?)
        /// What plays now.
        case status(WatchStatus)
    }

    public var version: Int
    public var epoch: WatchEpoch
    public var body: Body

    public init(epoch: WatchEpoch, body: Body) {
        version = Self.currentVersion
        self.epoch = epoch
        self.body = body
    }

    /// JSON, for `sendMessageData` and the application context.
    public func encoded() -> Data {
        (try? JSONEncoder().encode(self)) ?? Data()
    }

    /// Nil for anything that isn't a message of this version.
    public static func decode(_ data: Data) -> WatchMessage? {
        guard let message = try? JSONDecoder().decode(WatchMessage.self, from: data),
            message.version == currentVersion
        else { return nil }
        return message
    }

    /// The message in an application context, if it holds one.
    public static func decode(context: [String: Any]) -> WatchMessage? {
        (context[contextKey] as? Data).flatMap(decode)
    }
}

/// A flag on the watch's screen.
public struct WatchShownFlag: Sendable, Equatable {
    public var flag: WatchFlag
    public var lap: Int?
    public var driver: String?
    /// When it goes (the watch's monotonic clock, in seconds).
    public var until: TimeInterval
}

/// The watch's screen as a value: the status, and the flag shown for 5 seconds. The watch app
/// feeds it each message and asks it what shows.
public struct WatchScreen: Sendable, Equatable {
    /// How long a flag fills the screen.
    public static let flagSeconds: TimeInterval = 5

    public private(set) var status: WatchStatus = .none
    private var shown: WatchShownFlag?
    private var epoch: WatchEpoch?

    public init() {}

    /// Takes one message at `now` (seconds, monotonic). Returns the haptic to play, if any.
    /// A message from an older stretch of the same run is dropped; a newer stretch (a seek, a new
    /// session, the phone app launched again) clears the flag first. Nothing playing clears it
    /// too. Your driver's pit stop and fastest lap show only with their switch on.
    @discardableResult
    public mutating func receive(_ message: WatchMessage, now: TimeInterval, options: WatchOptions.Values)
        -> WatchHaptic?
    {
        if let current = epoch, current.run == message.epoch.run, message.epoch.count < current.count { return nil }
        if epoch != message.epoch {
            epoch = message.epoch
            shown = nil
        }
        switch message.body {
        case .status(let status):
            self.status = status
            if status.session == nil { shown = nil }
            return nil
        case .flag(let flag, let lap, let driver):
            if flag == .pit, !options.pit { return nil }
            if flag == .fastestLap, !options.fastestLap { return nil }
            shown = WatchShownFlag(flag: flag, lap: lap, driver: driver, until: now + Self.flagSeconds)
            return flag.haptic
        }
    }

    /// The flag on screen at `now`; nil once its 5 seconds are over.
    public func flag(at now: TimeInterval) -> WatchShownFlag? {
        guard let shown, now < shown.until, now >= shown.until - Self.flagSeconds else { return nil }
        return shown
    }

    /// Forgets a flag whose time is over.
    public mutating func expire(now: TimeInterval) {
        if flag(at: now) == nil { shown = nil }
    }
}

/// The watch's two switches: your driver's pit stops and fastest laps. On until turned off.
public final class WatchOptions: @unchecked Sendable {
    public struct Values: Sendable, Equatable {
        public var pit: Bool
        public var fastestLap: Bool

        public init(pit: Bool, fastestLap: Bool) {
            self.pit = pit
            self.fastestLap = fastestLap
        }
    }

    static let pitKey = "watch.pit"
    static let fastestLapKey = "watch.fastestLap"

    private let store: any KeyValueStore

    public init(store: any KeyValueStore) {
        self.store = store
    }

    public var values: Values { Values(pit: pit, fastestLap: fastestLap) }

    public var pit: Bool {
        get { read(Self.pitKey) }
        set { write(newValue, Self.pitKey) }
    }

    public var fastestLap: Bool {
        get { read(Self.fastestLapKey) }
        set { write(newValue, Self.fastestLapKey) }
    }

    /// On when unset or unreadable.
    private func read(_ key: String) -> Bool {
        store.data(forKey: key).flatMap { try? JSONDecoder().decode(Bool.self, from: $0) } ?? true
    }

    private func write(_ value: Bool, _ key: String) {
        store.set(try? JSONEncoder().encode(value), forKey: key)
    }
}

/// The watch app's words, and the phone's notes in Settings › New in beta 8.
public enum WatchText {
    // MARK: The watch

    public static let appName = "Apex DuoView"
    public static let nothingPlaying = "Nothing playing"
    public static let nothingPlayingHint =
        "Play a session on your iPhone. Flags show here when the picture reaches them."
    public static let paused = "Paused"
    public static let yourDriver = "Your driver"
    public static let pitSwitch = "Pit stops"
    public static let fastestLapSwitch = "Fastest laps"
    public static let yourDriverFooter = "Choose your driver on your iPhone: Settings › Multiview › My driver."

    /// "Lap 23/57", or "Lap 23" without a total.
    public static func lap(_ n: Int, total: Int?) -> String {
        total.map { "Lap \(n)/\($0)" } ?? "Lap \(n)"
    }

    /// The big word on the screen.
    public static func word(_ flag: WatchFlag) -> String {
        switch flag {
        case .yellow: return "YELLOW"
        case .doubleYellow: return "DOUBLE YELLOW"
        case .safetyCar: return "SAFETY CAR"
        case .vsc: return "VSC"
        case .red: return "RED FLAG"
        case .green: return "GREEN"
        case .chequered: return "CHEQUERED"
        case .pit: return "PIT STOP"
        case .fastestLap: return "FASTEST LAP"
        }
    }

    /// The line under it.
    public static func line(_ flag: WatchFlag) -> String {
        switch flag {
        case .yellow: return "Yellow flag"
        case .doubleYellow: return "Double yellow flag"
        case .safetyCar: return "Safety car"
        case .vsc: return "Virtual safety car"
        case .red: return "Red flag"
        case .green: return "Track clear"
        case .chequered: return "Chequered flag"
        case .pit: return "Your driver pits"
        case .fastestLap: return "Your driver's fastest lap"
        }
    }

    // MARK: The phone (Settings › New in beta 8)

    /// The build has no watch app in it: only a build made with `--watch` does.
    public static let notInBuild =
        "This build has no watch app. Install watchOS 27 in Xcode › Settings › Components, then build with scripts/install-on-duo.sh --watch."
    public static let notPaired = "No Apple Watch is paired with this iPhone."
    public static let notInstalled = "Install Apex DuoView on your watch from the Watch app on this iPhone."
    public static let openOnWatch = "Keep Apex DuoView open on your watch while you watch: flags reach it only then."
}
