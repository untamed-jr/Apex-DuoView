import F1TV
import Foundation

/// Whether F1 TV refused to play two races at once. Then and Now plays a second video beside the
/// session; if either video stops in the first 30 s, the account is taken to refuse two at once.
/// The player reports only a failed or ended item, or a stall longer than `stallSeconds`: initial
/// buffering and short stalls are not a refusal. A classic that F1 TV answers with
/// DRM (`PlayCoordinator.playBeside` throws `.protectedContent`) is not a refusal either: the
/// caller never reports it here. Times are seconds on any one clock.
public struct BesideCheck: Sendable {
    /// A stop within this many seconds of the start is a refusal.
    public static let watchSeconds: TimeInterval = 30
    /// A stall must last more than this to count as a stop.
    public static let stallSeconds: TimeInterval = 8

    public let startedAt: TimeInterval
    public private(set) var refused = false

    public init(startedAt: TimeInterval) {
        self.startedAt = startedAt
    }

    /// The second video failed to start: a refusal.
    @discardableResult
    public mutating func secondFailed() -> Bool {
        refused = true
        return true
    }

    /// The second video's PLAY threw `error`. A DRM answer (`.protectedContent`) is not a refusal
    /// and is ignored; so is a cancellation. Any other failure is a refusal.
    @discardableResult
    public mutating func secondFailed(error: Error) -> Bool {
        if error is CancellationError { return refused }
        if let error = error as? F1TVError, error == .protectedContent { return refused }
        return secondFailed()
    }

    /// Either video failed or ended at `now`. True (refused) within `watchSeconds` of the start.
    @discardableResult
    public mutating func stopped(at now: TimeInterval) -> Bool {
        if now - startedAt <= Self.watchSeconds { refused = true }
        return refused
    }

    /// Either video has been stalled for `seconds`, reported at `now`. A stall of `stallSeconds` or
    /// less is ignored; a longer one counts as a stop. True when refused.
    @discardableResult
    public mutating func stalled(for seconds: TimeInterval, at now: TimeInterval) -> Bool {
        guard seconds > Self.stallSeconds else { return refused }
        return stopped(at: now)
    }
}
