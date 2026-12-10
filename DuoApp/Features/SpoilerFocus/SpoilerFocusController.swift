import AppIntents
import Foundation
import Library
import Multiview
import Observation
import SwiftUI

/// B8-FOC Spoiler-safe Focus: whether a Focus with the app's "Watching a replay" filter (its "Hold
/// spoilers" on) is on, for the places that keep quiet while it is (`SpoilerFocus.holding`):
///
/// - the Island and the Lock Screen show only the session's name and the lap
///   (`SpoilerFocus.quiet`), with no alert (`IslandController`'s hook lines);
/// - the Driver of the Day note isn't offered (`VoteController`'s hook line);
/// - the app's notifications carry `filterCriteria` (`ReminderService`'s hook line) and the
///   filter's `appContext` lets only those that can't carry a result through.
///
/// The system tells the app through the filter's `perform()` (on as the Focus starts, again with
/// "Hold spoilers" off as it ends); at launch the filter's `current` is read. Made by `AppModel`
/// (`registered`), with the explanation on its "More" page in Settings › New in beta 8. With the
/// switch off nothing is held, as in beta 7.
@MainActor
@Observable
final class SpoilerFocusController {
    /// The one the hook lines and the filter reach; set by `registered`.
    private(set) static weak var current: SpoilerFocusController?
    /// A filter `perform()` that came before the model made this (a launch by the Focus).
    private static var early: Bool?

    /// How long the Island's alerts stay held after spoilers stop being held: the ticker's last
    /// reading was the quiet state (a green ring), so the first real state after it would fire an
    /// old flag's alert ("Red flag · Lap n"). A step and the push throttle fit in it.
    static let alertRelease: Duration = .seconds(4)

    /// The filter's "Hold spoilers", in a Focus that is on.
    private(set) var filterOn = false {
        didSet { if oldValue, !filterOn, gate.isOn(.spoilerFocus) { releasedAt = .now } }
    }

    /// When spoilers last stopped being held (the Focus ended, or the switch went off).
    @ObservationIgnored private var releasedAt: ContinuousClock.Instant?
    /// Counts the filter's `perform()`s: the launch's read of `current` is dropped if one came
    /// while it was out.
    @ObservationIgnored private var changes = 0

    @ObservationIgnored let gate: FeatureGate

    init(gate: FeatureGate) {
        self.gate = gate
    }

    /// Made in `AppModel`: "Spoiler-safe Focus" in Settings › New in beta 8, its row saying when a
    /// Focus holds spoilers, its "More" page saying how to add the filter.
    static func registered(gate: FeatureGate) -> SpoilerFocusController {
        let focus = SpoilerFocusController(gate: gate)
        gate.register(
            .spoilerFocus, more: { AnyView(SpoilerFocusMorePage()) },
            note: { [weak focus] in focus?.holdingNow == true ? SpoilerFocusText.onNow : nil })
        // The switch changes the notification predicate: the system asks for the filter's context
        // again.
        gate.onChange(.spoilerFocus) { [weak focus] on in
            WatchingReplayFilter.invalidateFocusFilterAppContext()
            if !on, focus?.filterOn == true { focus?.releasedAt = .now }
        }
        current = focus
        if let early {
            focus.filterOn = early
            Self.early = nil
        } else {
            let asked = focus.changes
            Task { [weak focus] in
                let on = (try? await WatchingReplayFilter.current)?.holdSpoilers ?? false
                // A `perform()` that came meanwhile is newer than this read.
                guard let focus, focus.changes == asked else { return }
                focus.filterOn = on
            }
        }
        return focus
    }

    /// The Island's alerts are held: while spoilers are held, and for `alertRelease` after.
    var alertsHeldNow: Bool {
        if holdingNow { return true }
        guard let releasedAt else { return false }
        return ContinuousClock.now - releasedAt < Self.alertRelease
    }

    /// For the Island's hook line: false with no controller.
    static var alertsHeld: Bool { current?.alertsHeldNow ?? false }

    /// Spoilers are held now: the filter on and the switch on.
    var holdingNow: Bool {
        SpoilerFocus.holding(filterOn: filterOn, switchOn: gate.isOn(.spoilerFocus))
    }

    /// For the hook lines: false with no controller (the feature removed or not yet made).
    static var holding: Bool { current?.holdingNow ?? false }

    /// The filter's `perform()`: the Focus started, ended or changed its "Hold spoilers".
    static func filterChanged(holdSpoilers: Bool) {
        if let current {
            current.changes &+= 1
            current.filterOn = holdSpoilers
        } else {
            early = holdSpoilers
        }
    }

    /// The filter's notification predicate: while holding, only the kinds that can't carry a result
    /// (`SpoilerFocus.allowedWhileHolding`); nothing filtered otherwise. Read the switch from the
    /// store, as the system can ask for it outside the app's main actor.
    nonisolated static func notificationPredicate(holdSpoilers: Bool) -> NSPredicate? {
        let switchOn = FeatureSettings(store: UserDefaultsStore()).isOn(.spoilerFocus)
        guard SpoilerFocus.holding(filterOn: holdSpoilers, switchOn: switchOn) else { return nil }
        return NSPredicate(format: "SELF IN %@", argumentArray: [SpoilerFocus.allowedWhileHolding])
    }
}

/// The Focus filter, in Settings › Focus › a Focus › Add Filter › Apex DuoView. Its "Hold spoilers"
/// is off by default: the system sends the default values when the Focus ends, so off has to be
/// what "ended" reads as.
struct WatchingReplayFilter: SetFocusFilterIntent {
    static let title: LocalizedStringResource = "Watching a replay"
    static let description: IntentDescription? = IntentDescription(
        "Keeps Apex DuoView's alerts that could name a result, the Driver of the Day note and the Dynamic Island quiet while this Focus is on."
    )

    @Parameter(title: "Hold spoilers", default: false)
    var holdSpoilers: Bool

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(holdSpoilers ? SpoilerFocusText.held : SpoilerFocusText.notHeld)")
    }

    var appContext: FocusFilterAppContext {
        FocusFilterAppContext(
            notificationFilterPredicate: SpoilerFocusController.notificationPredicate(holdSpoilers: holdSpoilers))
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        SpoilerFocusController.filterChanged(holdSpoilers: holdSpoilers)
        return .result()
    }
}

/// Settings › New in beta 8 › Spoiler-safe Focus › More: how to add the filter, what it holds, and
/// that other apps need the Focus's own silencing.
struct SpoilerFocusMorePage: View {
    var body: some View {
        List {
            Section {
                ForEach(Array(SpoilerFocusText.steps.enumerated()), id: \.offset) { i, step in
                    Text("\(i + 1). \(step)")
                }
            } header: {
                Text(SpoilerFocusText.howTitle).sectionLabel()
            }
            .listRowBackground(Theme.surface)
            Section {
                ForEach(SpoilerFocusText.what, id: \.self) { line in
                    Text(line)
                }
            } header: {
                Text(SpoilerFocusText.whatTitle).sectionLabel()
            }
            .listRowBackground(Theme.surface)
            Section {
                Text(SpoilerFocusText.others)
            } header: {
                Text(SpoilerFocusText.othersTitle).sectionLabel()
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .themedBackground()
        .navigationTitle(SpoilerFocusText.moreTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}
