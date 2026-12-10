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
    /// feed of the video and every account (a stream's own URL is per account and per feed).
    public var itemIdentifier: String { "f1tv-content-\(contentId)" }
}

public enum WatchTogetherAccess {
    /// Whether this account can play its part: signed in, with video (the single player) or with
    /// multiview (F1 TV Premium) for a multiview.
    public static func allowed(signedIn: Bool, hasVideoPlan: Bool, hasMultiview: Bool, multiview: Bool) -> Bool {
        guard signedIn else { return false }
        return multiview ? hasMultiview : hasVideoPlan
    }

    /// **(Track B's call)** Replays only: a live session already plays at the same moment for
    /// everyone at the live edge, and a coordinated seek could pull a viewer behind it.
    public static func offered(isLive: Bool) -> Bool {
        !isLive
    }
}

/// A command from the group's playback coordinator for the multiview's main feed, as plain values.
public enum SharedCommand: Equatable, Sendable {
    /// Play at `rate` from `at` seconds on the main feed's timeline.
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

/// Where the multiview is when a command comes.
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

/// What the multiview does for one command: each nil or false is left alone.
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

/// A local change of the multiview, reported to the group.
public enum SharedPlaybackChange: Equatable, Sendable {
    case play
    case pause
    case seek(Double)
    case rate(Double)
}

public enum WatchTogetherSync {
    /// Closer than this to the group's time, the multiview isn't moved (its own sync keeps its
    /// tiles within about a second of the main feed).
    public static let tolerance: Double = 1.0

    /// The steps for a command: nothing for another video's command (the multiview shows another
    /// video, or none yet), else only what differs from `local`.
    public static func steps(for command: SharedCommand, item: String, local: LocalPlayback) -> SharedSteps {
        guard command.item == item else { return .none }
        switch command {
        case .play(_, let at, let rate):
            var steps = SharedSteps()
            if at.isFinite, abs(at - local.position) > tolerance { steps.seek = max(at, 0) }
            if rate.isFinite, rate > 0, abs(rate - local.rate) > 0.001 { steps.rate = rate }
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

    /// The together button's menu heading: who else is watching.
    public static func watching(others: Int) -> String {
        switch others {
        case ..<1: return "Watching together"
        case 1: return "Watching with 1 other"
        default: return "Watching with \(others) others"
        }
    }
}
