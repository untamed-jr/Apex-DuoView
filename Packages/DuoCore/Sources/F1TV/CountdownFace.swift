import Foundation

/// What the countdown widget shows at one moment, from the next sessions the app saved.
public enum CountdownFace: Sendable, Equatable {
    /// Nothing saved, or a saved list whose sessions are all over: "Open Apex DuoView to load the
    /// calendar" (only the app can load the calendar again).
    case openApp
    /// Saved, and empty: "Next season's calendar isn't on F1 TV yet".
    case noNextSeason
    /// More than `NextSessionsSnapshot.timerLead` before the start: the session's day and time.
    case date(NextSession)
    /// `timerLead` or less before the start: the system's own countdown to it.
    case timer(NextSession)
    /// From the start, for `NextSessionsSnapshot.liveWindow`: "Live now".
    case live(NextSession)

    /// The face at `now`. The session is `snapshot.next(after: now)`: the first still to start, or
    /// one under way. With none, `noNextSeason` for an empty list, else `openApp`.
    public static func face(snapshot: NextSessionsSnapshot?, at now: Date) -> CountdownFace {
        guard let snapshot else { return .openApp }
        guard let next = snapshot.next(after: now) else {
            return snapshot.sessions.isEmpty ? .noNextSeason : .openApp
        }
        let since = now.timeIntervalSince(next.start)
        if since < 0 {
            return -since > NextSessionsSnapshot.timerLead ? .date(next) : .timer(next)
        }
        if since < NextSessionsSnapshot.liveWindow { return .live(next) }
        // `next(after:)` gives a started session only inside its "Live now" window.
        return .openApp
    }

    /// The session it counts to; nil for the two messages.
    public var session: NextSession? {
        switch self {
        case .openApp, .noNextSeason: nil
        case .date(let s), .timer(let s), .live(let s): s
        }
    }
}
