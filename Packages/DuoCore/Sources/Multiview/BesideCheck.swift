import F1TV
import Foundation

/// Whether F1 TV refused to play two races at once. Then and Now plays a second video beside the
/// session; if either video stops in the first 30 s, the account is taken to refuse two at once.
/// The player reports only a failed or ended item, or a stall longer than `stallSeconds` (judged
/// by when it began): initial buffering and short stalls are not a refusal. The second video's
/// PLAY failing is a refusal only when F1 TV itself answered no (`secondFailed(error:)`): a DRM
/// answer, the network, a server error or being signed out is not. Times are seconds on any one
/// clock.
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

    /// The second video's PLAY threw `error`. Only F1 TV's own answer counts: a refusal
    /// (`.refused`) or another client error (`.server` below 500). The network, a server error
    /// (5xx), being signed out, an answer that couldn't be read, a DRM answer (`.protectedContent`),
    /// a cancellation and anything that isn't an `F1TVError` (a `URLError`) are not a refusal and
    /// are ignored. True when refused.
    @discardableResult
    public mutating func secondFailed(error: Error) -> Bool {
        guard let error = error as? F1TVError else { return refused }
        switch error {
        case .refused:
            return secondFailed()
        case .server(let status, _) where status < 500:
            return secondFailed()
        default:
            return refused
        }
    }

    /// Either video failed or ended at `now`. True (refused) within `watchSeconds` of the start.
    @discardableResult
    public mutating func stopped(at now: TimeInterval) -> Bool {
        if now - startedAt <= Self.watchSeconds { refused = true }
        return refused
    }

    /// Either video has been stalled for `seconds`, reported at `now`. A stall of `stallSeconds` or
    /// less is ignored; a longer one counts as a stop at the moment it began (`now - seconds`), so a
    /// stall that began within the 30 s is a refusal even when it is reported after them. True when
    /// refused.
    @discardableResult
    public mutating func stalled(for seconds: TimeInterval, at now: TimeInterval) -> Bool {
        guard seconds > Self.stallSeconds else { return refused }
        return stopped(at: now - seconds)
    }
}
