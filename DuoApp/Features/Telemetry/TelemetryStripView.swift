import LiveTiming
import SwiftUI

// B8-TEL Car telemetry: the strip's views. Kept apart from `TelemetryController`, which has no
// SwiftUI. Each reads only `telemetry.strips[number]`, so the tile or the chrome around it never
// follows the 4 Hz values; each keeps the controller's tick running while it shows.

/// Over a multiview onboard tile, at its bottom trailing corner (the feed's name is at the bottom
/// leading one): the strip, at most 60 % of the tile's width, in its compact form (speed and gear)
/// when the whole strip doesn't fit. On the main tile (`clearsCorner`) it stands `cornerClearance`
/// in from the trailing edge, beside the subtitles button that can sit in that corner, never under
/// it. Takes no touches: the tile's tap and hold reach underneath.
struct TelemetryTileStrip: View {
    /// The main tile's subtitles button: a 44 pt square in the bottom trailing corner.
    static let cornerClearance: CGFloat = 44

    let telemetry: TelemetryController
    let number: String
    var clearsCorner = false

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottomTrailing) {
                Color.clear
                if let strip = telemetry.strips[number] {
                    TelemetryStripView(strip: strip)
                        .frame(maxWidth: max(proxy.size.width * 0.6, 0), alignment: .trailing)
                        .padding(6)
                        .padding(.trailing, clearsCorner ? Self.cornerClearance : 0)
                        .transition(.opacity)
                }
            }
        }
        .allowsHitTesting(false)
        .animation(telemetry.seekCleared ? nil : .easeOut(duration: 0.2), value: telemetry.strips[number] == nil)
        .task { await telemetry.read() }
    }
}

/// The single player's onboard: the strip under its driver card, at the leading edge.
struct TelemetryPlayerStrip: View {
    let telemetry: TelemetryController
    let controller: PlayerController

    var body: some View {
        if let onboard = controller.onboard, controller.timing.showsData {
            HStack(spacing: 0) {
                if let strip = telemetry.strips[onboard.number] {
                    TelemetryStripView(strip: strip)
                        .frame(maxWidth: 320, alignment: .leading)
                        .transition(.opacity)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.top, 4)
            .allowsHitTesting(false)
            .animation(
                telemetry.seekCleared ? nil : .easeOut(duration: 0.2), value: telemetry.strips[onboard.number] == nil
            )
            .task(id: onboard.number) { await telemetry.read() }
        }
    }
}

/// The strip itself, from plain values: the speed in the phone's units (as the tower and the
/// driver card), the gear, the throttle and brake bars, and the DRS (or 2026 aero) light when the
/// data carries one. A channel F1 leaves out shows "—" or an empty bar, never 0.
struct TelemetryStripView: View {
    let strip: TelemetryStrip

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(full: true)
            row(full: false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TelemetryText.spoken(strip, speed: speedText))
    }

    private var speedText: String? {
        strip.speedKmh.map {
            TimingText.speed(kmh: $0, metric: TimingText.usesKilometres(Locale.current.measurementSystem))
        }
    }

    private func row(full: Bool) -> some View {
        HStack(spacing: 6) {
            Text(speedText ?? TelemetryText.absent)
                .font(.caption2)
                .bold()
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .fixedSize()
            Text(TelemetryText.gear(strip.gear))
                .font(.caption2)
                .bold()
                .monospacedDigit()
                .foregroundStyle(Color.black)
                .frame(minWidth: 16, minHeight: 16)
                .background(Theme.textPrimary, in: RoundedRectangle(cornerRadius: 3, style: .continuous))
                .fixedSize()
            if full {
                bar(TelemetryText.fill(strip.throttle), colour: Theme.timingGreen)
                bar(TelemetryText.fill(strip.brake), colour: Theme.flagRed)
                if let light = strip.light {
                    Text(light.label)
                        .font(.caption2)
                        .bold()
                        .fontWidth(.condensed)
                        .foregroundStyle(light.lit ? Color.black : Theme.textTertiary)
                        .padding(.horizontal, 4)
                        .frame(minHeight: 16)
                        .background(
                            light.lit ? Theme.timingGreen : Color.clear,
                            in: RoundedRectangle(cornerRadius: 3, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .stroke(light.lit ? Color.clear : Theme.textTertiary, lineWidth: 1)
                        )
                        .fixedSize()
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .videoGlass(in: Capsule())
        .fixedSize()
    }

    /// A 36 pt bar, filled to `fill` (0–1); empty when the channel is absent.
    private func bar(_ fill: Double?, colour: Color) -> some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color.white.opacity(0.2))
            Capsule().fill(colour).frame(width: 36 * (fill ?? 0))
        }
        .frame(width: 36, height: 5)
    }
}
