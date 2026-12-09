import LiveTiming
import SwiftUI

/// The Lab's Stints: one row per car in race order (position, team colour, code), then a `Canvas`
/// with a bar per stint in the compound's colour (S red, M yellow, H white, I green, W blue),
/// solid for new tyres and hatched for used, the lap number at each stop above the bar, and the
/// race's remaining laps in fog after the picture's lap. Every row shares one lap scale, so the
/// stops line up down the column. A tap on a row picks that car. Rows grow with the iPhone's text
/// size (`@ScaledMetric`).
struct StintRowsView: View {
    let rows: [StintRow]
    /// The lap the picture is on and the race's laps (LapCount); nil outside races.
    let lap: Int?
    let totalLaps: Int?
    /// The car picked (highlighted).
    let selected: String?
    let onTap: @MainActor (String) -> Void

    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 18
    @ScaledMetric(relativeTo: .caption) private var positionWidth: CGFloat = 20
    @ScaledMetric(relativeTo: .caption) private var codeWidth: CGFloat = 34
    @ScaledMetric(relativeTo: .caption2) private var textScale: CGFloat = 1

    var body: some View {
        let laps = StintDrawing.laps(rows: rows, lap: lap, totalLaps: totalLaps)
        let scale = textScale
        VStack(spacing: 1) {
            ForEach(rows, id: \.number) { row in
                Button {
                    onTap(row.number)
                } label: {
                    HStack(spacing: 4) {
                        Rectangle()
                            .fill(Theme.teamColour(row.teamColour))
                            .frame(width: 3)
                        Text(row.position.map { "\($0)" } ?? "")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.textSecondary)
                            .frame(width: positionWidth, alignment: .trailing)
                        Text(row.tla)
                            .font(.caption)
                            .bold()
                            .fontWidth(.condensed)
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .frame(width: codeWidth, alignment: .leading)
                        Canvas { graphics, size in
                            StintDrawing.draw(
                                in: &graphics, size: size, bars: row.bars, laps: laps, lap: lap,
                                totalLaps: totalLaps, textScale: scale)
                        }
                    }
                    .frame(height: rowHeight)
                    .padding(.trailing, 2)
                    .background(row.number == selected ? Theme.raised : Color.clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(StintDrawing.spokenLabel(row))
                .accessibilityValue(StintDrawing.spokenValue(row))
                .accessibilityAddTraits(row.number == selected ? .isSelected : [])
            }
        }
    }
}

/// How a stint row is drawn and read. Plain functions, no actor.
enum StintDrawing {
    /// The laps the scale spans: the race's laps, else the furthest any bar or the picture reached.
    static func laps(rows: [StintRow], lap: Int?, totalLaps: Int?) -> Int {
        let reached = rows.flatMap(\.bars).map(\.toLap).max() ?? 0
        return max(totalLaps ?? 0, lap ?? 0, reached, 1)
    }

    /// The bars in the lower part of the row, the stop laps over them, the fog from the end of the
    /// picture's lap to the race's last.
    static func draw(
        in graphics: inout GraphicsContext, size: CGSize, bars: [StintBar], laps: Int, lap: Int?,
        totalLaps: Int?, textScale: CGFloat
    ) {
        let width = size.width
        let height = size.height
        guard width > 0, height > 0, laps > 0 else { return }
        func x(_ n: Int) -> CGFloat { CGFloat(min(max(n, 0), laps)) / CGFloat(laps) * width }
        let barTop = (height * 0.5).rounded()
        let barHeight = max(height - barTop - 2, 2)

        // The laps still to run, after the picture's lap.
        if let lap, let totalLaps, totalLaps > lap {
            let rect = CGRect(x: x(lap), y: barTop, width: x(totalLaps) - x(lap), height: barHeight)
            graphics.fill(Path(rect), with: .color(Theme.textTertiary.opacity(0.22)))
        }

        for (i, bar) in bars.enumerated() {
            let start = x(bar.fromLap - 1) + (i > 0 ? 1 : 0)
            let end = x(max(bar.toLap, bar.fromLap - 1))
            // A set just fitted has run no lap yet: a sliver, so the stop still shows.
            let rect = CGRect(x: start, y: barTop, width: max(end - start, 2), height: barHeight)
            let colour = TimingColours.tyre(bar.compound.first ?? "?")
            if bar.isNew {
                graphics.fill(Path(rect), with: .color(colour))
            } else {
                graphics.fill(Path(rect), with: .color(colour.opacity(0.28)))
                var hatch = Path()
                var hx = rect.minX - barHeight
                while hx < rect.maxX {
                    hatch.move(to: CGPoint(x: hx, y: rect.maxY))
                    hatch.addLine(to: CGPoint(x: hx + barHeight, y: rect.minY))
                    hx += 4
                }
                var clipped = graphics
                clipped.clip(to: Path(rect))
                clipped.stroke(hatch, with: .color(colour), lineWidth: 1.2)
            }
            // The stop: the lap the car came in on, over the boundary.
            if i > 0 {
                let label = Text("\(bars[i - 1].toLap)")
                    .font(.system(size: max(min(barTop * 0.9, 11 * textScale), 6), weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                let at = CGPoint(x: min(max(start, 6), width - 6), y: barTop)
                graphics.draw(label, at: at, anchor: .bottom)
            }
        }
    }

    /// VoiceOver: "HAM, 3" (code and position).
    static func spokenLabel(_ row: StintRow) -> String {
        guard let position = row.position else { return row.tla }
        return "\(row.tla), \(position)"
    }

    /// VoiceOver: the sets, oldest first ("medium, hard").
    static func spokenValue(_ row: StintRow) -> String {
        row.bars.map { TimingColours.tyreName($0.compound.first ?? "?") }.joined(separator: ", ")
    }
}
