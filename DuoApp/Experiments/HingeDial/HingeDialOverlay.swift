import Multiview
import SwiftUI

/// E24 Hinge dial: in book or laptop, in a multiview with timing, opening and closing the hinge
/// steps the layout through three stops, more open for more picture. A leaf view over the
/// multiview, as `HingeMixerOverlay` is, so the hinge's readings redraw only it.
/// - Nothing at all (no reading, no timer) unless Settings › Experiments › "Hinge dial" is on.
/// - Works while `HingeDialRules.active`: book or laptop (`input`, the posture the tiles use),
///   Settings' "Hinge mixer" off, Then and Now's pane not up, timing in and at most four feeds.
///   With the mixer on, the Experiments row says to turn it off (its live note, registered in
///   `AppModel`); the mixer never reads the dial.
/// - Coming on (or with a new posture, feed count or timing), a fresh `HingeDial` takes the
///   angle; then each change of `FoldState.hingeAngle` is a reading, and the dial settles on a
///   100 ms timer as the mixer does. A nil angle is never a reading.
/// - A new stop sets the multiview's layout to the stop's option when it fits this screen
///   (`HingeDialRules.layout`), through ⟳'s own setter (so it is remembered as a ⟳ pick is), and
///   names the stop for 2 s once the multiview shows it. A stop whose layout doesn't fit, or isn't
///   offered, leaves the layout as it is with no chip.
/// - The viewer's own pick while it works (⟳, a preset) pauses it until the posture changes, with
///   "Dial paused" for 2 s.
struct HingeDialOverlay: View {
    let fold: FoldState
    let controller: MultiviewController
    let gate: ExperimentGate
    let companion: CompanionSettings
    /// The multiview's layout area, as its tiles are laid out.
    let input: MultiviewLayoutInput
    /// Then and Now's pane holds the layout: the dial waits.
    let thenAndNow: Bool

    /// The hinge mixer's settling: how often, and for how many steps at most.
    private static let settleStep: Duration = .milliseconds(100)
    private static let settleStepLimit = 60

    @State private var dial = HingeDial()
    /// The layout as `layoutOption` read it back right after the dial's last set.
    @State private var expected: String?
    /// Paused by the viewer's own pick, in this posture.
    @State private var pausedIn: Multiview.Posture?
    @State private var chip: String?
    /// Bumped by each chip: it shows for 2 s from the last one.
    @State private var chipChanges = 0
    @State private var chipShown = false

    var body: some View {
        if gate.isOn(.hingeDial) {
            dialLayer
        }
    }

    private var dialLayer: some View {
        let reading = HingeDialRules.Reading(
            input: input, feedCount: controller.effectiveFeedCount, hasTiming: controller.timing.hasTiming,
            mixerOn: companion.hingeMixer, thenAndNow: thenAndNow, angle: fold.hingeAngle)
        let key = reading.key
        let shown = HingeDialRules.Shown(
            key: key,
            option: HingeDialRules.active(reading) ? layoutShown(key) : nil)
        return ZStack {
            if chipShown, let chip {
                HingeDialChip(text: chip)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: chipShown)
        .onChange(of: reading, initial: true) { old, new in
            look(old: old, new: new)
        }
        .onChange(of: shown) { old, new in
            guard pausedIn == nil, HingeDialRules.isViewerPick(old: old, new: new, expected: expected) else { return }
            pausedIn = new.key.posture
            show(HingeDialText.paused)
        }
        // After a reading: keep stepping until the dial reaches where the hinge came to rest.
        // Sleeps first, so the reading (onChange) has always been taken before the first look.
        .task(id: reading) {
            guard HingeDialRules.active(reading) else { return }
            for _ in 0..<Self.settleStepLimit {
                do {
                    try await Task.sleep(for: Self.settleStep)
                } catch {
                    return
                }
                // A step that wakes as the reading changes never writes under the old key.
                guard !Task.isCancelled, pausedIn == nil, !dial.isSettled else { return }
                apply(dial.settle(), reading)
            }
        }
        .task(id: chipChanges) {
            guard chipChanges > 0 else { return }
            chipShown = true
            do {
                try await Task.sleep(for: .seconds(HingeDial.chipSeconds))
            } catch {
                return
            }
            chipShown = false
        }
        .onDisappear {
            dial = HingeDial()
            expected = nil
            pausedIn = nil
            chip = nil
            chipShown = false
        }
    }

    /// The layout the multiview shows under `key` (the remembered choice, or the default).
    /// Read without `hidden` (no stop is a showpiece): a hidden showpiece still remembered reads
    /// as shown here, where the multiview shows its default.
    private func layoutShown(_ key: HingeDialRules.Key) -> String {
        controller.layoutOption(for: key.posture, feedCount: key.feedCount, hasTiming: key.hasTiming)
    }

    /// One look at the posture, the feeds, the timing, the mixer setting, Then and Now and the angle.
    private func look(old: HingeDialRules.Reading, new: HingeDialRules.Reading) {
        if let paused = pausedIn, HingeDialRules.resumes(pausedIn: paused, posture: new.input.posture) {
            pausedIn = nil
        }
        guard HingeDialRules.active(new) else {
            // Written only when there is something to let go, so an idle look changes no state.
            if dial.stop != nil { dial = HingeDial() }
            if expected != nil { expected = nil }
            return
        }
        guard pausedIn == nil else { return }
        if HingeDialRules.startsAfresh(old: old, new: new) {
            dial = HingeDial()
            expected = nil
        }
        guard let angle = new.angle else { return }
        apply(dial.update(angle: angle), new)
    }

    /// A new stop from a reading or a settling step: its layout, when it fits, and its name once
    /// the multiview reads that layout back (never a chip naming a layout that didn't take).
    private func apply(_ stop: DialStop?, _ reading: HingeDialRules.Reading) {
        guard let stop, let id = HingeDialRules.layout(for: stop, reading) else { return }
        let key = reading.key
        let current = layoutShown(key)
        if current != id {
            // ⟳'s setter: the layout after `current` in [current, id] is `id`, stored for this key.
            // Coupled to ⟳: anything ⟳'s `cycleLayout` ever does besides storing runs here too.
            controller.cycleLayout(posture: key.posture, feedCount: key.feedCount, hasTiming: key.hasTiming,
                                   usable: [current, id])
        }
        expected = layoutShown(key)
        // Laptop with one feed and timing: Main up (Picture) isn't offered, Scrub Deck stays.
        if expected == id { show(HingeDialText.name(stop)) }
    }

    private func show(_ text: String) {
        chip = text
        chipChanges &+= 1
    }
}

/// The stop's name, or "Dial paused", where the mixer's bar shows (the two never run together).
/// Clear glass over the video; never takes a touch.
private struct HingeDialChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .videoGlass(in: Capsule())
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
    }
}
