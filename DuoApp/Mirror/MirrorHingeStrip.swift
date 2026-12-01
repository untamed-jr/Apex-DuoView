import LiveTiming
import Multiview
import SwiftUI

/// Mirror Lap's gap on the hinge (Q3): the `hinge` region (the fold and both gaps, the whole
/// height) filled with the Gap Thermometer's colour for the gap, from top to bottom (blue at 3 s
/// or more, amber at 2 s, red at 1 s or less), with the pill at its top. The pill may be wider
/// than the strip: it overhangs it, above the tiles, never over one. Neutral while there is no
/// gap to show. Not interactive.
struct MirrorHingeStrip: View {
    let mirror: MirrorLapController
    let timing: TimingController

    var body: some View {
        let gap = MirrorPill.gap(mirror)
        let fill = gap.map { MirrorPill.heatColour(gapMs: $0) } ?? Theme.raised
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(fill.opacity(gap == nil ? 0.5 : 0.9))
                // A gap that goes (a seek, a pause) goes at once: no fade from the later moment's colour.
                .animation(gap == nil ? nil : .easeInOut(duration: 0.4), value: gap ?? Int.min)
                .accessibilityHidden(true)
            MirrorPill(mirror: mirror, timing: timing)
                .fixedSize()
                .padding(.top, 4)
        }
        .allowsHitTesting(false)
    }
}

/// The gap pill: "+0.84" (racing) or "−0.21" (lap against lap), with ▼ closing or ▲ growing over
/// the last 3 s. Nothing while the mirror has no gap (a pause, lap against lap before the held
/// car has come as far round, the pair not on its screens). VoiceOver reads "{CODE} is {gap}
/// behind here". Not interactive.
struct MirrorPill: View {
    let mirror: MirrorLapController
    let timing: TimingController

    var body: some View {
        if mirror.pairPlaced, case .mirroring(let reading)? = mirror.state, let gap = reading.gapMs {
            HStack(spacing: 4) {
                Text(MirrorText.pill(gapMs: gap, mode: mirror.mode))
                    .monospacedDigit()
                if let arrow = Self.arrow(mirror.trend) {
                    Text(arrow)
                        .font(.caption.bold())
                }
            }
            .font(.subheadline.bold())
            .fontWidth(.condensed)
            .foregroundStyle(.white)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .frame(minHeight: 28)
            .background(Theme.background.opacity(0.85), in: Capsule())
            .overlay { Capsule().strokeBorder(Self.heatColour(gapMs: gap), lineWidth: 2) }
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken(reading, gap: gap))
        }
    }

    /// The reading's gap, when it has one and the pair is on its screens.
    @MainActor
    static func gap(_ mirror: MirrorLapController) -> Int? {
        guard mirror.pairPlaced, case .mirroring(let reading)? = mirror.state else { return nil }
        return reading.gapMs
    }

    /// The Gap Thermometer's colour for the size of the gap.
    static func heatColour(gapMs: Int) -> Color {
        let c = CompanionModels.heatColour(GapPair.heat(gapMs: abs(gapMs)))
        return Color(red: c.red, green: c.green, blue: c.blue)
    }

    /// ▼ closing, ▲ growing, nothing when steady.
    static func arrow(_ trend: GapTrend?) -> String? {
        switch trend {
        case .closing?: return "\u{25BC}"
        case .growing?: return "\u{25B2}"
        default: return nil
        }
    }

    /// The car behind at this place: racing, the main car; lap against lap, the main car when its
    /// lap is slower so far, else the held one.
    private func spoken(_ reading: MirrorReading, gap: Int) -> String {
        let drivers = timing.loadedSession?.drivers ?? [:]
        if mirror.mode == .lapAgainstLap, gap < 0 {
            return MirrorText.behindHere(tla: CompanionModels.code(reading.held, drivers: drivers), gapMs: -gap)
        }
        return MirrorText.behindHere(tla: CompanionModels.code(reading.main, drivers: drivers), gapMs: gap)
    }
}

/// The closed phone with Mirror Lap on: over the seam between the two stacked feeds (F14, a
/// declared overlap), the pill, or the pause's line when the mirror is paused, or "not
/// available". Not interactive.
struct MirrorClosedPill: View {
    let mirror: MirrorLapController
    let timing: TimingController

    var body: some View {
        if MirrorPill.gap(mirror) != nil {
            MirrorPill(mirror: mirror, timing: timing)
                .fixedSize()
        } else if let line = MirrorLine.text(mirror, session: timing.loadedSession) {
            Text(line)
                .font(.footnote.bold())
                .fontWidth(.condensed)
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Theme.background.opacity(0.85), in: Capsule())
                .allowsHitTesting(false)
        }
    }
}

/// The line Mirror Lap says when it isn't mirroring: "Mirror Lap needs two onboards and timing —
/// not available for this race", or the pause's (`MirrorText.pause`); nil when there is nothing
/// to say (before the start, a lap done, mirroring).
enum MirrorLine {
    @MainActor
    static func text(_ mirror: MirrorLapController, session: LoadedSession?) -> String? {
        if mirror.unavailable { return MirrorText.notAvailable }
        guard case .paused(let pause)? = mirror.state, let session else { return nil }
        return MirrorText.pause(pause, session: session)
    }
}
