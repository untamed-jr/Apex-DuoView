import LiveTiming
import SwiftUI

/// The Strategy Lab, in the `lab` region of `flat.strategy` and in the floating "Strategy" panel.
/// Top to bottom, scrolling when it doesn't fit:
///
/// - **Stints** (`StintRowsView`): every car; a tap picks the car Pace and "Pit now?" are for.
/// - **Pace:** the picked car's laps in this stint as dots (clean laps filled) and the trend line
///   with "+0.07 s a lap (estimate)", or "Not enough clean laps yet".
/// - **Pit now?:** "Out P7 · 1.4 s behind ALO · 2.0 s ahead of GAS" for a stop now, then "In 1 lap"
///   to "In 3 laps" (estimates from each car's pace; only while the picked car has a pace trend),
///   "A free stop", and under a safety car or VSC "A stop now costs less (safety car)". With no
///   stop under one measured this session, the note shows alone, with no line and no number.
/// - The pit loss in use, small (never under a safety car or VSC: the lines above then use the
///   safety car's loss, and the green one would contradict them).
///
/// Outside races only Stints, then "Pit now? works in races and sprints.". Without timing or stints:
/// "Strategy needs timing — not available for this session". Only this view reads the Lab's state,
/// so its once-a-second rebuild redraws nothing else.
struct StrategyLabView: View {
    let strategy: StrategyController
    let timing: TimingController
    /// Room on the leading edge: in flat the Duo's crease lies under the Lab's first 17.5 pt (F9).
    var leadingInset: CGFloat = 10

    /// The `lab` region's leading inset, clear of the crease (x 456 to 496; the Lab starts at 478.5).
    static let creaseInset: CGFloat = 20

    @ScaledMetric(relativeTo: .caption) private var paceHeight: CGFloat = 96

    var body: some View {
        Group {
            if strategy.unavailable {
                StrategyMessage(text: StrategyText.noTiming)
            } else if let state = strategy.state {
                ScrollView(.vertical) {
                    content(state)
                        .padding(.leading, leadingInset)
                        .padding(.trailing, 10)
                        .padding(.vertical, 8)
                }
                .scrollIndicators(.hidden)
            } else if !timing.hasTiming {
                StrategyMessage(text: timing.loadingText, busy: true)
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func content(_ state: StrategyState) -> some View {
        let codes = Dictionary(state.rows.map { ($0.number, $0.tla) }, uniquingKeysWith: { first, _ in first })
        return VStack(alignment: .leading, spacing: 8) {
            Text(StrategyText.stints).sectionLabel()
            StintRowsView(
                rows: state.rows, lap: state.lap, totalLaps: state.totalLaps, selected: strategy.car,
                onTap: { number in strategy.car = number })
            if state.isRace {
                paceSection(state, codes: codes)
                pitNowSection(state, codes: codes)
                // Under a safety car or VSC, never the green pit loss: with a stop under one
                // measured the lines above use that loss, and with none no number shows at all.
                if !state.neutralised {
                    Text(
                        StrategyText.pitLoss(state.pitLoss, circuit: timing.loadedSession?.info.circuitShortName ?? "")
                    )
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
                }
            } else {
                Text(StrategyText.racesOnly)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    // MARK: Pace

    @ViewBuilder
    private func paceSection(_ state: StrategyState, codes: [String: String]) -> some View {
        sectionTitle(StrategyText.pace, car: state.car, codes: codes)
        if let pace = state.pace {
            let firstLap = state.rows.first { $0.number == state.car }?.bars.last?.fromLap
            Canvas { graphics, size in
                PaceDrawing.draw(in: &graphics, size: size, pace: pace, firstLap: firstLap)
            }
            .frame(height: paceHeight)
            .accessibilityHidden(true)
            Text(pace.slopeMsPerLap.map { StrategyText.trend(slopeMsPerLap: $0) } ?? StrategyText.notEnoughCleanLaps)
                .font(.footnote.monospacedDigit())
                .foregroundStyle(pace.slopeMsPerLap == nil ? Theme.textSecondary : Theme.textPrimary)
        }
    }

    // MARK: Pit now?

    @ViewBuilder
    private func pitNowSection(_ state: StrategyState, codes: [String: String]) -> some View {
        sectionTitle(StrategyText.pitNowTitle, car: state.car, codes: codes)
        if let pit = state.pitNow {
            if Self.safetyCarNoteAlone(state) {
                // No stop under one to measure: the note alone, no line and no number.
                Text(StrategyText.safetyCarNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.flagYellow)
            } else {
                Text(Self.line(pit.now, codes: codes))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(Theme.textPrimary)
                // The projections need the car's pace trend: with too few clean laps, "now" only
                // (the spec's anti-goal).
                if state.pace?.slopeMsPerLap != nil, pit.inLaps.count == Strategy.projectedLaps.count {
                    ForEach(Strategy.projectedLaps.indices, id: \.self) { i in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(StrategyText.inLaps(Strategy.projectedLaps[i]))
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                            Text(Self.line(pit.inLaps[i], codes: codes))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(Theme.textPrimary)
                        }
                    }
                    Text("estimate")
                        .font(.caption2)
                        .foregroundStyle(Theme.textTertiary)
                }
                if pit.free {
                    Text(StrategyText.freeStop)
                        .font(.footnote)
                        .bold()
                        .foregroundStyle(Theme.timingGreen)
                }
                if pit.safetyCar {
                    Text(StrategyText.safetyCarNote)
                        .font(.footnote)
                        .foregroundStyle(Theme.flagYellow)
                }
            }
        } else if let car = state.car {
            // In the pits, out, or its gap not known: the pit circle's own line.
            Text(PitCircleText.noWindow(tla: codes[car] ?? car))
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    /// A section's label, with the picked car's code beside it.
    private func sectionTitle(_ title: String, car: String?, codes: [String: String]) -> some View {
        HStack(spacing: 6) {
            Text(title).sectionLabel()
            if let car {
                Text(codes[car] ?? car)
                    .font(.caption)
                    .bold()
                    .fontWidth(.condensed)
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .padding(.top, 4)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// Under a safety car or VSC with no stop under one measured this session: the note alone.
    static func safetyCarNoteAlone(_ state: StrategyState) -> Bool {
        state.neutralised && !state.scLossMeasured
    }

    /// "Out P7 · 1.4 s behind ALO · 2.0 s ahead of GAS" (codes for racing numbers).
    static func line(_ rejoin: RejoinLine, codes: [String: String]) -> String {
        var parts = [StrategyText.out(rejoin.position)]
        if let behind = rejoin.behind {
            parts.append(StrategyText.behind(ms: rejoin.behindMs, tla: codes[behind] ?? behind))
        }
        if let ahead = rejoin.ahead {
            parts.append(StrategyText.ahead(ms: rejoin.aheadMs, tla: codes[ahead] ?? ahead))
        }
        return parts.joined(separator: " \u{00B7} ")
    }
}

/// Instead of the Lab: why there is none, or loading.
private struct StrategyMessage: View {
    let text: String
    var busy = false

    var body: some View {
        VStack(spacing: 8) {
            if busy {
                ProgressView().tint(Theme.textSecondary)
            }
            Text(text)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The Pace chart: the running stint's laps as dots (clean filled, the others hollow), slower
/// higher, and the trend line through them, drawn in raw lap times (the fuel allowance taken back
/// out, as `Strategy.pitNow` projects). The scale is the clean laps' (all the laps' with none
/// clean); a lap outside it sits on the edge. Plain functions, no actor.
enum PaceDrawing {
    static func draw(in graphics: inout GraphicsContext, size: CGSize, pace: PaceTrend, firstLap: Int?) {
        let laps = pace.laps
        guard !laps.isEmpty, size.width > 12, size.height > 12 else { return }
        let inset: CGFloat = 6
        let lowLap = laps.map(\.lap).min() ?? 0
        let highLap = max(laps.map(\.lap).max() ?? 0, lowLap + 1)
        let scaleLaps = laps.contains(where: \.clean) ? laps.filter(\.clean) : laps
        var lowMs = Double(scaleLaps.map(\.ms).min() ?? 0)
        var highMs = Double(scaleLaps.map(\.ms).max() ?? 0)
        // At least a second of height, and a little room above and below.
        if highMs - lowMs < 1_000 {
            let mid = (highMs + lowMs) / 2
            lowMs = mid - 500
            highMs = mid + 500
        }
        let pad = (highMs - lowMs) * 0.1
        lowMs -= pad
        highMs += pad
        func x(_ lap: Double) -> CGFloat {
            inset + CGFloat((lap - Double(lowLap)) / Double(highLap - lowLap)) * (size.width - 2 * inset)
        }
        func y(_ ms: Double) -> CGFloat {
            let clamped = min(max(ms, lowMs), highMs)
            return size.height - inset - CGFloat((clamped - lowMs) / (highMs - lowMs)) * (size.height - 2 * inset)
        }

        var base = Path()
        base.move(to: CGPoint(x: inset, y: size.height - 0.5))
        base.addLine(to: CGPoint(x: size.width - inset, y: size.height - 0.5))
        graphics.stroke(base, with: .color(Theme.hairline), lineWidth: 1)

        if let slope = pace.slopeMsPerLap, let intercept = pace.interceptMs, let firstLap {
            func raw(_ lap: Int) -> Double { intercept + (slope - Strategy.fuelMsPerLap) * Double(lap - firstLap) }
            var line = Path()
            line.move(to: CGPoint(x: x(Double(lowLap)), y: y(raw(lowLap))))
            line.addLine(to: CGPoint(x: x(Double(highLap)), y: y(raw(highLap))))
            graphics.stroke(line, with: .color(Theme.accent), lineWidth: 1.5)
        }

        for lap in laps {
            let at = CGPoint(x: x(Double(lap.lap)), y: y(Double(lap.ms)))
            let dot = Path(ellipseIn: CGRect(x: at.x - 3, y: at.y - 3, width: 6, height: 6))
            if lap.clean {
                graphics.fill(dot, with: .color(Theme.textPrimary))
            } else {
                graphics.stroke(dot, with: .color(Theme.textSecondary), lineWidth: 1)
            }
        }
    }
}

extension PanelLayout {
    /// Where the Strategy panel starts: tall enough for a few stint rows, centred under the
    /// controls' top bar. Saved as "strategy" per posture, as the others are.
    static func defaultStrategyFrame(in bounds: CGRect) -> CGRect {
        let size = CGSize(width: 340, height: 420)
        return clamped(
            CGRect(x: bounds.midX - size.width / 2, y: bounds.minY + 60, width: size.width, height: size.height),
            in: bounds)
    }
}
