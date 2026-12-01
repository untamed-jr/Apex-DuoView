import Foundation
import F1TV

/// When to offer F1's Driver of the Day vote. The vote itself is F1's own page.
public enum DriverOfTheDay {
    /// The offer opens with this many laps to go, the lap in progress counting.
    public static let lapsToGo = 6
    /// ...and stays open this long after the chequered flag.
    public static let openAfterFlag: TimeInterval = 900
    public static let url = URL(string: "https://www.formula1.com/en/page/vote")!

    /// A Grand Prix: not a sprint, practice or qualifying.
    public static func isGrandPrix(_ info: TimingSessionInfo) -> Bool {
        info.isRace && info.name.trimmingCharacters(in: .whitespaces).caseInsensitiveCompare("Race") == .orderedSame
    }

    /// Reads only its arguments. `now` is unused (the picture clock decides); it is kept for the signature.
    ///`flagAt` counts once `pictureTime >= flagAt`; from then on the offer
    /// follows the flag's window, not the laps (the lap counter stays on the last lap).
    public static func shouldOffer(isLive: Bool, isGrandPrix: Bool, lap: Int?, totalLaps: Int?, flagAt: UTCms?,
                                   pictureTime: UTCms, now: Date, settingOn: Bool, noteOpen: Bool,
                                   askedFor: Int?, contentId: Int) -> Bool {
        guard isLive, isGrandPrix, settingOn, !noteOpen, askedFor != contentId else { return false }
        if let flagAt, pictureTime >= flagAt {
            return Double(pictureTime - flagAt) <= openAfterFlag * 1000
        }
        guard let lap, let totalLaps, totalLaps > 0 else { return false }
        return totalLaps - lap + 1 <= lapsToGo
    }
}

/// Every word of the vote's note, sheet and setting.
public enum VoteText {
    public static let note = "Driver of the Day — vote on F1's site"
    public static let title = "Driver of the Day"
    public static let subtitle = "Vote on F1's site"
    public static let vote = "Vote"
    public static let notNow = "Not now"
    public static let dontAskAgain = "Don't ask again"
    public static let setting = "Driver of the Day reminder"
}
