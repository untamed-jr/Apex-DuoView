import Multiview
import Observation
import SwiftUI

/// Settings › New in beta 8: which beta.8 features are in this build and whether each is on. Each
/// feature registers itself when the app starts (`AppModel.init`); a row shows only for a
/// registered one, and `isOn` is false for any other. The switches live in `FeatureSettings`, on
/// until turned off. Shared: it stays when any feature is removed, and never names one.
@MainActor
@Observable
final class FeatureGate {
    let settings: FeatureSettings

    /// The features in this build, in `Feature.allCases` order.
    private(set) var registered: [Feature] = []
    /// Bumped on every registration and switch.
    private(set) var revision = 0

    private var on: Set<Feature> = []
    @ObservationIgnored private var mores: [Feature: @MainActor () -> AnyView] = [:]
    @ObservationIgnored private var liveNotes: [Feature: @MainActor () -> String?] = [:]
    @ObservationIgnored private var changes: [Feature: [@MainActor (Bool) -> Void]] = [:]

    init(settings: FeatureSettings) {
        self.settings = settings
    }

    /// Puts a feature's row in Settings. `more`: the row's "More" page. `note`: a line computed each
    /// time the row is drawn (why it does nothing now). Registering twice replaces the closures.
    func register(
        _ f: Feature, more: (@MainActor () -> AnyView)? = nil, note: (@MainActor () -> String?)? = nil
    ) {
        mores[f] = more
        liveNotes[f] = note
        if !registered.contains(f) {
            registered = Feature.allCases.filter { $0 == f || registered.contains($0) }
            if settings.isOn(f) { on.insert(f) }
            revision &+= 1
        }
    }

    /// False unless registered and switched on.
    func isOn(_ f: Feature) -> Bool {
        on.contains(f)
    }

    /// Runs `change` with the new value each time the feature's switch flips.
    func onChange(_ f: Feature, _ change: @escaping @MainActor (Bool) -> Void) {
        changes[f, default: []].append(change)
    }

    func liveNote(_ f: Feature) -> String? {
        liveNotes[f]?()
    }

    func more(_ f: Feature) -> (@MainActor () -> AnyView)? {
        mores[f]
    }

    /// Nothing happens for a feature that isn't registered, or when the switch already reads so.
    func setOn(_ f: Feature, _ wantsOn: Bool) {
        guard registered.contains(f), wantsOn != on.contains(f) else { return }
        settings.set(f, on: wantsOn)
        if wantsOn { on.insert(f) } else { on.remove(f) }
        revision &+= 1
        for change in changes[f] ?? [] { change(wantsOn) }
    }
}
