import Multiview
import Observation
import SwiftUI

/// Settings › Experiments' switchboard in the app: which experiments are in this build, whether
/// each is on, and the line its row shows. Each experiment registers itself when the app starts
/// (`AppModel.init`); a row shows only for a registered one, and `isOn` is false for any other.
/// The switches live in `ExperimentSettings` (all off until turned on); every change goes through
/// here, so the switches are read from it once, at registration, and `isOn` is a cheap read for a
/// view's body. Shared: it stays when any experiment is removed, and never names one.
@MainActor
@Observable
final class ExperimentGate {
    let settings: ExperimentSettings

    /// The experiments in this build, in `Experiment.allCases` order.
    private(set) var registered: [Experiment] = []
    /// A line a row shows under its footer: why a turn-on was refused, or why it does nothing now.
    private(set) var notes: [Experiment: String] = [:]
    /// Bumped on every change (a registration, a switch, a note).
    private(set) var revision = 0

    /// The registered experiments that are on. Its own property, so a view that only asks `isOn`
    /// is not redrawn by a note.
    private var on: Set<Experiment> = []
    /// A turn-on under way: another flip of that switch waits for it.
    @ObservationIgnored private var pending: Set<Experiment> = []
    @ObservationIgnored private var turnOns: [Experiment: @MainActor () async -> String?] = [:]
    @ObservationIgnored private var mores: [Experiment: @MainActor () -> AnyView] = [:]

    init(settings: ExperimentSettings) {
        self.settings = settings
    }

    /// Puts an experiment's row in Settings. `turnOn` runs each time the switch is turned on, and
    /// returns nil to allow it or the line to show (the switch stays off). `more`: the row's "More"
    /// page. Registering twice replaces the closures.
    func register(_ e: Experiment, turnOn: (@MainActor () async -> String?)? = nil,
                  more: (@MainActor () -> AnyView)? = nil) {
        turnOns[e] = turnOn
        mores[e] = more
        if !registered.contains(e) {
            registered = Experiment.allCases.filter { $0 == e || registered.contains($0) }
            if settings.isOn(e) { on.insert(e) }
            revision &+= 1
        }
    }

    /// False unless registered and switched on.
    func isOn(_ e: Experiment) -> Bool {
        on.contains(e)
    }

    /// The row's "More" page, when it has one.
    func more(_ e: Experiment) -> (@MainActor () -> AnyView)? {
        mores[e]
    }

    /// Turning on runs the experiment's `turnOn` first: a line back is kept as the row's note and
    /// the switch stays off; nil turns it on and clears the note. Turning off never asks. Nothing
    /// happens for an experiment that isn't registered, or while its turn-on is still answering.
    func setOn(_ e: Experiment, _ wantsOn: Bool) async {
        guard registered.contains(e), !pending.contains(e), wantsOn != on.contains(e) else { return }
        guard wantsOn else {
            settings.set(e, on: false)
            on.remove(e)
            revision &+= 1
            return
        }
        if let turnOn = turnOns[e] {
            pending.insert(e)
            let refusal = await turnOn()
            pending.remove(e)
            if let refusal {
                setNote(refusal, for: e)
                return
            }
        }
        settings.set(e, on: true)
        on.insert(e)
        setNote(nil, for: e)
        revision &+= 1
    }

    /// The row's note; nil removes it. The same note again changes nothing.
    func setNote(_ note: String?, for e: Experiment) {
        guard notes[e] != note else { return }
        notes[e] = note
        revision &+= 1
    }
}
