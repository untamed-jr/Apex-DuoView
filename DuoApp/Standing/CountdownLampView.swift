import F1TV
import LiveTiming
import SwiftUI

/// The Countdown Lamp (spec feature 4, Q7): a calm, nearly black screen counting to the next
/// session of any kind.
///
/// - "Next: {Session}", "{Weekend}", the race's day in small type ("Race Sun 22 Nov"), "Lights out
///   in" and the countdown ("2 d 4 h", "4:12:09", "0:05:00": `Countdown`), redrawn each second.
/// - In the last five minutes five red lights come on, one a minute; at the start they go out and
///   "Live now" shows with "Watch" (the session's page). Debug's pretend session has no page.
/// - The circuit's F1DB outline glows faintly behind (`StandingController.outline`; none without
///   the race history).
/// - Nothing listed: "Next season's calendar isn't on F1 TV yet". Before the calendar is read, or
///   with the listed sessions all over, a spinner while the controller asks again.
/// - The screen is held at its lowest brightness (`ScreenProbe`) while it shows, and put back on close.
/// - Its controls (a tap shows them for 4 s): "Close".
struct CountdownLampView: View {
    let standing: StandingController
    let controlsShown: Bool
    /// "Watch": the live session's page.
    let onWatch: @MainActor (NextSession) -> Void

    /// Nearly black.
    static let background = Color(white: 0.03)
    static let glow = Color(white: 0.55)

    var body: some View {
        ZStack {
            Self.background.ignoresSafeArea()
            ScreenProbe(brightness: 0)
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
            if let outline = standing.outline {
                LampOutline(points: outline.points)
                    .stroke(
                        Self.glow.opacity(0.18), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
                    )
                    .padding(48)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            TimelineView(.periodic(from: .now, by: 1)) { context in
                LampFace(standing: standing, now: context.date, onWatch: onWatch)
            }
            VStack {
                Spacer(minLength: 0)
                Button {
                    standing.close()
                } label: {
                    Text(BoardText.close).frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.glass)
                .padding(.bottom, 24)
            }
            .opacity(controlsShown ? 1 : 0)
            .allowsHitTesting(controlsShown)
            .accessibilityHidden(!controlsShown)
            .animation(.easeOut(duration: 0.2), value: controlsShown)
        }
    }
}

/// What the lamp says at `now`. Reads the controller only (no state is written while drawing).
private struct LampFace: View {
    let standing: StandingController
    let now: Date
    let onWatch: @MainActor (NextSession) -> Void

    var body: some View {
        VStack(spacing: 14) {
            if let session = standing.lampSession(at: now) {
                Text(LampText.next(session.title))
                    .font(.title.bold())
                    .fontWidth(.condensed)
                Text(session.weekend)
                    .font(.title3)
                    .foregroundStyle(Theme.textSecondary)
                if let race = session.raceStart {
                    Text(LampText.race(race, timeZone: .current))
                        .font(.footnote)
                        .foregroundStyle(Theme.textTertiary)
                }
                switch Countdown.reading(to: session.start, now: now) {
                case .counting(let text, let lights):
                    Text(LampText.lightsOutIn)
                        .font(.headline)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.top, 12)
                    Text(text)
                        .font(.system(size: 88, weight: .semibold).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                    if lights > 0 {
                        LampLights(lit: lights)
                    }
                case .live:
                    Text(LampText.liveNow)
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(Theme.accent)
                        .padding(.top, 12)
                    if session.contentId > 0 {
                        Button {
                            onWatch(session)
                        } label: {
                            Text(LampText.watch).frame(minWidth: 44, minHeight: 44)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Theme.accent)
                    }
                }
            } else if standing.calendarEmpty {
                Text(LampText.noNextSeason)
                    .font(.title3)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            } else {
                ProgressView()
                    .tint(Theme.textSecondary)
            }
        }
        .foregroundStyle(Theme.textPrimary)
        .padding(32)
    }
}

/// Five red lights, `lit` of them on (one more each minute of the last five).
private struct LampLights: View {
    let lit: Int

    var body: some View {
        HStack(spacing: 16) {
            ForEach(0..<5, id: \.self) { index in
                Circle()
                    .fill(index < lit ? Theme.flagRed : Color(white: 0.12))
                    .frame(width: 36, height: 36)
                    .shadow(color: index < lit ? Theme.flagRed.opacity(0.8) : .clear, radius: 10)
            }
        }
        .padding(.top, 8)
        // The countdown above says the time.
        .accessibilityHidden(true)
    }
}

/// The circuit's outline: F1DB's points (normalised, the larger side 0...1, y down) fitted into
/// the space, centred.
private struct LampOutline: Shape {
    let points: [TrackPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard points.count > 1 else { return path }
        let xs = points.map(\.x)
        let ys = points.map(\.y)
        guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else { return path }
        let width = max(maxX - minX, .ulpOfOne)
        let height = max(maxY - minY, .ulpOfOne)
        let scale = min(Double(rect.width) / width, Double(rect.height) / height)
        let dx = Double(rect.minX) + (Double(rect.width) - width * scale) / 2
        let dy = Double(rect.minY) + (Double(rect.height) - height * scale) / 2
        func place(_ p: TrackPoint) -> CGPoint {
            CGPoint(x: CGFloat(dx + (p.x - minX) * scale), y: CGFloat(dy + (p.y - minY) * scale))
        }
        path.move(to: place(points[0]))
        for point in points.dropFirst() { path.addLine(to: place(point)) }
        path.closeSubpath()
        return path
    }
}
