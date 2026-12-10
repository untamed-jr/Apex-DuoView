import LiveTiming
import SwiftUI

// B8-WX Weather: its button in the multiview's top bar, its floating panel and the rain note.
// Kept apart from `WeatherController`, which has no SwiftUI.

/// "Weather" in the multiview's top bar, beside Map and Strategy: opens or closes the panel. Only
/// for content with timing.
struct WeatherButton: View {
    let weather: WeatherController
    let timing: TimingController
    let onInteraction: @MainActor () -> Void

    var body: some View {
        if timing.showsData {
            let showing = weather.panelShown
            Button {
                onInteraction()
                weather.togglePanel()
            } label: {
                MultiviewChromeLabel(title: WeatherText.title, systemImage: showing ? "cloud.sun.fill" : "cloud.sun")
            }
            .buttonStyle(.plain)
            .fixedSize()
            .accessibilityLabel(WeatherText.title)
            .accessibilityAddTraits(showing ? .isSelected : [])
        }
    }
}

/// The Weather panel over the multiview, while open: a floating panel like Map's and Strategy's
/// (moved by its header, resized from its corner, its place saved per posture as "weather").
struct WeatherPanelLayer: View {
    let weather: WeatherController
    let timing: TimingController
    /// Where it may sit, in this view's own space (the safe area).
    let bounds: CGRect
    let postureKey: String

    var body: some View {
        if timing.showsData, weather.panelShown {
            ZStack(alignment: .topLeading) {
                FloatingPanel(
                    name: "weather", defaultFrame: Self.defaultFrame(in: bounds), title: WeatherText.title,
                    closeLabel: WeatherText.close, settings: timing.settings, bounds: bounds, postureKey: postureKey,
                    onClose: { weather.hidePanel() }
                ) {
                    EmptyView()
                } content: {
                    WeatherPanelContent(reading: weather.reading)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    /// At the top, left of the middle: clear of the map's place (top right) and the Lab's (middle).
    static func defaultFrame(in bounds: CGRect) -> CGRect {
        let size = CGSize(width: 240, height: 230)
        return PanelLayout.clamped(
            CGRect(x: bounds.minX + 12, y: bounds.minY + 60, width: size.width, height: size.height), in: bounds)
    }
}

/// The panel's rows: air, track, humidity and wind, each with its arrow over the last 10 minutes
/// of picture time, then rain. "—" for a value F1 doesn't send, or before the first reading.
struct WeatherPanelContent: View {
    let reading: WeatherReading?

    var body: some View {
        let sample = reading?.sample
        let metric = TimingText.usesKilometres(Locale.current.measurementSystem)
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                row(WeatherText.air, WeatherText.temperature(sample?.air), trend: reading?.air)
                row(WeatherText.track, WeatherText.temperature(sample?.track), trend: reading?.track)
                row(WeatherText.humidity, WeatherText.humidity(sample?.humidity), trend: reading?.humidity)
                row(
                    WeatherText.wind,
                    WeatherText.wind(
                        metresPerSecond: sample?.windSpeed, direction: sample?.windDirection, metric: metric),
                    trend: reading?.wind)
                row(
                    WeatherText.rain,
                    sample.map { $0.raining ? WeatherText.raining : WeatherText.dry } ?? WeatherText.absent,
                    trend: nil, highlight: sample?.raining == true)
                Text(WeatherText.trendNote)
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func row(_ label: String, _ value: String, trend: WeatherTrend?, highlight: Bool = false) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text(value)
                .font(.footnote.bold())
                .monospacedDigit()
                .foregroundStyle(highlight ? Theme.radio : Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Image(systemName: Self.symbol(trend))
                .font(.caption.bold())
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 16)
                .opacity(trend == nil ? 0 : 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([label, value, WeatherText.spoken(trend)].compactMap { $0 }.joined(separator: ", "))
    }

    static func symbol(_ trend: WeatherTrend?) -> String {
        switch trend {
        case .rising?: return "arrow.up.right"
        case .falling?: return "arrow.down.right"
        case .steady?, nil: return "arrow.right"
        }
    }
}

/// "Rain at the track": in a player's top stack (the multiview's, open or closed, and the single
/// player's) while the note shows; a tap puts it away. Its `.task` keeps the controller watching
/// while the player shows. `topInset`: the room above it in the stack.
struct RainNoteLayer: View {
    let weather: WeatherController
    var topInset: CGFloat = 8

    var body: some View {
        VStack(spacing: 0) {
            // Always there, so the `.task` runs while the player shows, note or not.
            Color.clear.frame(height: 0).accessibilityHidden(true)
            if weather.rainNote != nil {
                Button {
                    weather.dismissNote()
                } label: {
                    Label(WeatherText.rainNote, systemImage: "cloud.rain.fill")
                        .font(.footnote.bold())
                        .fontWidth(.condensed)
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .videoGlass(in: Capsule())
                .padding(.horizontal, 16)
                .padding(.top, topInset)
                .accessibilityHint(WeatherText.dismissNote)
                .transition(.opacity)
            }
        }
        .animation(weather.seekCleared ? nil : .snappy, value: weather.rainNote)
        .task { await weather.watchPicture() }
    }
}
