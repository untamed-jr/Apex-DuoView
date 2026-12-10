import ActivityKit
import LiveTiming
import SwiftUI
import WidgetKit

/// The Island Flag Ring's views: the Lock Screen and the Dynamic Island, for the app's
/// `FlagRingAttributes`. Everything shown is the `FlagRingState` DuoCore worked out at picture
/// time; the views only lay it out.
struct FlagRingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FlagRingAttributes.self) { context in
            FlagRingLockScreen(state: context.state, stale: context.isStale)
                .activityBackgroundTint(.black)
        } dynamicIsland: { context in
            let state = context.state
            let paused = context.isStale || state.paused
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    FlagRingBadge(state: state, diameter: 40, lineWidth: 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 4) {
                        if let position = state.position {
                            Text(IslandText.position(position))
                                .font(.title2.bold().monospacedDigit())
                        }
                        if let lap = state.lap {
                            Text(IslandText.lap(lap, total: state.totalLaps))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(state.flagWord)
                                .font(.subheadline.bold())
                                .foregroundStyle(FlagRingColour.of(state.ring))
                            Text(state.session)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            if paused {
                                Text(IslandText.paused)
                                    .font(.subheadline.bold())
                            }
                        }
                        FlagRingGaps(state: state)
                    }
                }
            } compactLeading: {
                FlagRingBadge(state: state, diameter: 22, lineWidth: 2.5)
            } compactTrailing: {
                Text(IslandText.compactTrailing(state))
                    .font(.callout.bold().monospacedDigit())
            } minimal: {
                Circle()
                    .stroke(state.quiet == true ? FlagRingColour.quiet : FlagRingColour.of(state.ring), lineWidth: 3) // B8-FOC hook
                    .padding(2)
            }
        }
    }
}

/// The ring's colours: the track's, with white for the chequered flag.
enum FlagRingColour {
    static func of(_ ring: RingColour) -> Color {
        switch ring {
        case .green: Color(red: 0x30 / 255, green: 0xD1 / 255, blue: 0x58 / 255)
        case .yellow: Color(red: 0xFF / 255, green: 0xD6 / 255, blue: 0x0A / 255)
        case .red: Color(red: 0xFF / 255, green: 0x3B / 255, blue: 0x30 / 255)
        case .chequered: .white
        }
    }
    static let quiet = Color.gray // B8-FOC hook: a Focus holds spoilers
}

/// The ring in the ring's colour around the car's number, with "SC" or "VSC" beside it in small
/// type.
struct FlagRingBadge: View {
    let state: FlagRingState
    let diameter: CGFloat
    let lineWidth: CGFloat

    var body: some View {
        let colour = state.quiet == true ? FlagRingColour.quiet : FlagRingColour.of(state.ring) // B8-FOC hook
        HStack(spacing: 3) {
            ZStack {
                Circle()
                    .stroke(colour, lineWidth: lineWidth)
                Text(state.number)
                    .font(.system(size: diameter * 0.42, weight: .bold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(lineWidth)
            }
            .frame(width: diameter, height: diameter)
            if let label = state.ringLabel {
                Text(label)
                    .font(.system(size: max(8, diameter * 0.34), weight: .heavy))
                    .foregroundStyle(colour)
            }
        }
    }
}

/// The car's interval to the car ahead, and the car behind's to it ("+1.234 to VER").
struct FlagRingGaps: View {
    let state: FlagRingState

    var body: some View {
        if state.ahead != nil || state.behind != nil {
            HStack(spacing: 8) {
                if let ahead = state.ahead {
                    Text(ahead)
                }
                Spacer(minLength: 0)
                if let behind = state.behind {
                    Text(behind)
                }
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
        }
    }
}

/// The Lock Screen: the ring, the session, the flag, the lap, the position and the gaps; "Paused"
/// when the picture is not moving or the activity went stale.
struct FlagRingLockScreen: View {
    let state: FlagRingState
    let stale: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            FlagRingBadge(state: state, diameter: 46, lineWidth: 4)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(state.session)
                        .font(.headline)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if stale || state.paused {
                        Text(IslandText.paused)
                            .font(.subheadline.bold())
                    }
                }
                HStack(spacing: 10) {
                    Text(state.flagWord)
                        .font(.subheadline.bold())
                        .foregroundStyle(FlagRingColour.of(state.ring))
                    if let lap = state.lap {
                        Text(IslandText.lap(lap, total: state.totalLaps))
                            .font(.subheadline.monospacedDigit())
                    }
                    if let position = state.position {
                        Text(IslandText.position(position))
                            .font(.subheadline.bold().monospacedDigit())
                    }
                }
                FlagRingGaps(state: state)
            }
        }
        .foregroundStyle(.white)
        .padding(16)
    }
}
