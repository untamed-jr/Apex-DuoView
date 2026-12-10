import Foundation

/// B8-SP Watch together: SharePlay on a FaceTime call. Each person plays from their own F1 TV
/// account; what the group shares is the video (`WatchTogetherPlan`) and the playback state
/// (time, rate, play and pause), never an account, token, URL, feed choice or anything from the
/// timing.
///
/// What the activity carries: the F1 TV content id and whether it is watched in the multiview.
/// Nothing else is encoded (a test checks the JSON's keys).
public struct WatchTogetherPlan: Codable, Equatable, Hashable, Sendable {
    public var contentId: Int
    public var multiview: Bool

    public init(contentId: Int, multiview: Bool) {
        self.contentId = contentId
        self.multiview = multiview
    }

    /// The item every participant's playback coordinator names the video by: the same for every
    /// feed of the video and every account (a stream's own URL is per account and per feed). The
    /// group's time is the picture's program date where the stream has one (`dated`), else the
    /// feed's own seconds, which only the same feed shares (`channelId`): a participant on another
    /// kind of clock, or on another undated feed, stays out of step rather than at another moment.
    public func itemIdentifier(dated: Bool, channelId: Int?) -> String {
        if dated { return "f1tv-content-\(contentId)-date" }
        return "f1tv-content-\(contentId)-seconds-\(channelId.map(String.init) ?? "none")"
    }
}

/// One reading of a player's clock: the picture's program date (when the stream carries one) and
/// the player's own seconds at the same instant.
public struct ClockReading: Equatable, Sendable {
    public var programDate: Date?
    public var playerSeconds: Double

    public init(programDate: Date?, playerSeconds: Double) {
        self.programDate = programDate
        self.playerSeconds = playerSeconds
    }
}

/// The group's clock. Every feed of an F1 TV session shows the same moment at the same program
/// date (the multiview lines its tiles up by it, tap-a-car seeks by it), but each feed's own
/// seconds count from its own start. So the time the group shares is the program date, in seconds
/// since 1970, whatever feed each person has; a stream without dates shares its own seconds.
public enum SharedClock {
    /// The group's time for a place on this player's timeline (`playerSeconds`), from a reading.
    public static func sharedTime(atPlayerSeconds seconds: Double, _ reading: ClockReading) -> Double? {
        guard seconds.isFinite else { return nil }
        guard let date = reading.programDate else { return seconds }
        guard reading.playerSeconds.isFinite else { return nil }
        return date.timeIntervalSince1970 + (seconds - reading.playerSeconds)
    }

    /// The group's time now.
    public static func now(_ reading: ClockReading) -> Double? {
        sharedTime(atPlayerSeconds: reading.playerSeconds, reading)
    }

    /// The place on this player's timeline for a group time.
    public static func playerSeconds(atShared time: Double, _ reading: ClockReading) -> Double? {
        guard time.isFinite else { return nil }
        guard let date = reading.programDate else { return time }
        guard reading.playerSeconds.isFinite else { return nil }
        return reading.playerSeconds + (time - date.timeIntervalSince1970)
    }
}

/// Between commands, a player that has fallen behind or run ahead of the group (a stall, a slow
/// start) is moved back to the group's time: only when it stays more than `tolerance` off for
/// `reads` reads in a row, so a moment's buffering isn't chased.
public struct DriftWatch: Equatable, Sendable {
    public static let tolerance: Double = 2
    public static let reads = 3

    private var count = 0

    public init() {}

    /// One read while playing: the group's time to seek to, or nil.
    public mutating func read(local: Double, group: Double) -> Double? {
        guard local.isFinite, group.isFinite, abs(local - group) > Self.tolerance else {
            count = 0
            return nil
        }
        count += 1
        guard count >= Self.reads else { return nil }
        count = 0
        return group
    }

    public mutating func reset() {
        count = 0
    }
}

public enum WatchTogetherAccess {
    /// Whether this account can play its part: signed in, with video (the single player) or with
    /// multiview (F1 TV Premium) for a multiview.
    public static func allowed(signedIn: Bool, hasVideoPlan: Bool, hasMultiview: Bool, multiview: Bool) -> Bool {
        guard signedIn else { return false }
        return multiview ? hasMultiview : hasVideoPlan
    }

    /// **(Track B's call)** A timed session's replay only (`TimingRef.isSession`, not live): a live
    /// session already plays at the same moment for everyone at the live edge, and a coordinated
    /// seek could pull a viewer behind it; highlights, shows and press conferences can carry the
    /// result, and a joiner accepts without seeing what is shared (FaceTime shows a fixed title).
    /// The receiving side checks the same before opening or following anything.
    public static func offered(isLive: Bool, isSession: Bool) -> Bool {
        !isLive && isSession
    }
}

/// A command from the group's playback coordinator, as plain values, in the group's time
/// (`SharedClock`).
public enum SharedCommand: Equatable, Sendable {
    /// Play at `rate` from `at` (the group's time).
    case play(item: String, at: Double, rate: Double)
    case pause(item: String)
    case seek(item: String, to: Double)
    /// The group waits for this participant to be ready: nothing to change.
    case buffering(item: String)

    public var item: String {
        switch self {
        case .play(let item, _, _), .pause(let item), .seek(let item, _), .buffering(let item): return item
        }
    }
}

/// Where the player or the multiview is when a command comes, in the group's time.
public struct LocalPlayback: Equatable, Sendable {
    public var position: Double
    public var paused: Bool
    public var rate: Double

    public init(position: Double, paused: Bool, rate: Double) {
        self.position = position
        self.paused = paused
        self.rate = rate
    }
}

/// What the player or the multiview does for one command (a seek in the group's time): each nil
/// or false is left alone.
public struct SharedSteps: Equatable, Sendable {
    public var seek: Double?
    public var rate: Double?
    public var play = false
    public var pause = false

    public init(seek: Double? = nil, rate: Double? = nil, play: Bool = false, pause: Bool = false) {
        self.seek = seek
        self.rate = rate
        self.play = play
        self.pause = pause
    }

    public static let none = SharedSteps()
}

/// A local change of the player or the multiview, reported to the group (a seek in the player's
/// own seconds).
public enum SharedPlaybackChange: Equatable, Sendable {
    case play
    case pause
    case seek(Double)
    case rate(Double)
}

public enum WatchTogetherSync {
    /// Closer than this to the group's time, nothing is moved (the multiview's own sync keeps its
    /// tiles within about a second of the main feed).
    public static let tolerance: Double = 1.0

    /// The steps for a command: nothing for another item's command (another video, or the other
    /// kind of clock), else only what differs from `local`.
    public static func steps(for command: SharedCommand, item: String, local: LocalPlayback) -> SharedSteps {
        guard command.item == item else { return .none }
        switch command {
        case .play(_, let at, let rate):
            var steps = SharedSteps()
            if at.isFinite, abs(at - local.position) > tolerance { steps.seek = max(at, 0) }
            if let speed = allowedRate(rate), abs(speed - local.rate) > 0.001 { steps.rate = speed }
            steps.play = local.paused
            return steps
        case .pause:
            return SharedSteps(pause: !local.paused)
        case .seek(_, let to):
            guard to.isFinite, abs(to - local.position) > tolerance else { return .none }
            return SharedSteps(seek: max(to, 0))
        case .buffering:
            return .none
        }
    }

    /// One of the speeds the app offers (`SyncPolicy.speeds`), else nil: a peer's other rate is
    /// ignored.
    public static func allowedRate(_ rate: Double) -> Double? {
        guard rate.isFinite else { return nil }
        return SyncPolicy.speeds.first { abs($0 - rate) < 0.001 }
    }

    /// The rate to tell the group for a local change; nil for a seek, or a speed change while
    /// paused (the group hears it with the next play).
    public static func reportedRate(for change: SharedPlaybackChange, paused: Bool, rate: Double) -> Double? {
        switch change {
        case .play: return rate
        case .pause: return 0
        case .seek: return nil
        case .rate(let newRate): return paused ? nil : newRate
        }
    }
}

/// The words of Watch together.
public enum WatchTogetherText {
    /// The button in the player and the multiview, while on a FaceTime call.
    public static let button = "Watch together"
    /// The button while watching together.
    public static let together = "Together"
    public static let stop = "Stop watching together"
    /// What FaceTime shows for the activity: no session name, so nothing about the race leaves.
    public static let activityTitle = "F1 TV, watched together"
    /// A participant whose account can't play the shared video.
    public static let needsPremium = "This needs your own F1 TV Premium"
    /// What was shared isn't a session's replay (highlights, a show, a live session): not opened.
    public static let notAReplay = "Watch together only plays a session's replay"
    /// The shared video couldn't be found or loaded.
    public static let couldNotOpen = "Couldn't open what your friends are watching"

    /// The together button's menu heading: who else is watching.
    public static func watching(others: Int) -> String {
        switch others {
        case ..<1: return "Watching together"
        case 1: return "Watching with 1 other"
        default: return "Watching with \(others) others"
        }
    }
}
