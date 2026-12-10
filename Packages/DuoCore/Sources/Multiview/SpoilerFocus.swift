import Foundation
import LiveTiming

/// B8-FOC Spoiler-safe Focus: while a Focus with the app's "Watching a replay" filter (and its
/// "Hold spoilers" on) is on, the app keeps quiet about anything that could be ahead of a delayed
/// replay. The rules, as plain values; the filter itself and the wiring are the app's.
public enum SpoilerFocus {
    /// What a notification of the app carries, for the Focus's notification filter.
    public enum NotificationKind: Sendable, CaseIterable {
        /// A session reminder: a session's name and start, nothing from it.
        case reminder
        /// Anything that could name a session's outcome (none today; the filter guards the rule).
        case outcome
    }

    /// `UNNotificationContent.filterCriteria` for each kind. Every notification carries one: what
    /// the system does with a notification without criteria under a filter is not documented.
    public static func criteria(_ kind: NotificationKind) -> String {
        switch kind {
        case .reminder: return "plain"
        case .outcome: return "outcome"
        }
    }

    /// The criteria a Focus that holds spoilers lets through (its predicate is `SELF IN` these):
    /// everything but a possible outcome.
    public static let allowedWhileHolding: [String] = [criteria(.reminder)]

    /// Whether the app holds spoilers now: the filter's "Hold spoilers" in a Focus that is on, and
    /// the feature's switch on.
    public static func holding(filterOn: Bool, switchOn: Bool) -> Bool {
        filterOn && switchOn
    }

    /// The Island and the Lock Screen while holding: the session's name and the picture's lap only.
    /// No flag, car, position or gap (the ring is drawn grey, from `quiet`); `paused` stays, so a
    /// paused picture still reads "Paused".
    public static func quiet(_ state: FlagRingState) -> FlagRingState {
        var quiet = FlagRingState(
            ring: .green, ringLabel: nil, flagWord: "", number: "", tla: "", isYou: false, position: nil,
            lap: state.lap, totalLaps: state.totalLaps, session: state.session, ahead: nil, behind: nil,
            paused: state.paused)
        quiet.quiet = true
        return quiet
    }
}

/// The words of the Spoiler-safe Focus: the filter (as Settings › Focus shows it) and the app's own
/// Settings page.
public enum SpoilerFocusText {
    public static let filterTitle = "Watching a replay"
    public static let parameter = "Hold spoilers"
    public static let held = "Spoilers held"
    public static let notHeld = "Spoilers not held"
    /// Settings › New in beta 8's row, while a Focus holds spoilers.
    public static let onNow = "On now: a Focus is holding spoilers."
    public static let moreTitle = "Spoiler-safe Focus"
    public static let howTitle = "Add the filter to a Focus"
    public static let steps = [
        "Open the iPhone's Settings and tap Focus.",
        "Pick the Focus you turn on to watch (or tap + to make one).",
        "Under Focus Filters, tap Add Filter, then Apex DuoView.",
        "Choose Watching a replay, turn on Hold spoilers, and tap Add.",
    ]
    public static let whatTitle = "While that Focus is on"
    public static let what = [
        "Apex DuoView's alerts that could name a result are held.",
        "The Driver of the Day note doesn't come up.",
        "The Dynamic Island and the Lock Screen show only the session's name and the lap.",
    ]
    public static let othersTitle = "Other apps"
    public static let others =
        "Apex DuoView can't silence other apps. In the same Focus, add F1's own apps (and any news or sports app) to the apps it silences."
}
