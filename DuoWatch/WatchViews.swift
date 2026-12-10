import Library
import SwiftUI

/// A flag full screen while it shows; otherwise what plays and the two switches.
struct WatchRootView: View {
    let model: WatchModel

    var body: some View {
        if let flag = model.flag {
            FlagScreen(flag: flag)
        } else {
            NavigationStack {
                StatusList(model: model)
            }
        }
    }
}

/// One flag, filling the screen: the big word, the line under it, the lap, and your driver's
/// three letters for a pit stop or a fastest lap.
struct FlagScreen: View {
    let flag: WatchShownFlag

    var body: some View {
        ZStack {
            background.ignoresSafeArea()
            VStack(spacing: 4) {
                if let driver = flag.driver {
                    Text(driver).font(.headline)
                }
                Text(WatchText.word(flag.flag))
                    .font(.system(size: 30, weight: .heavy))
                    .minimumScaleFactor(0.5)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                Text(WatchText.line(flag.flag)).font(.footnote)
                if let lap = flag.lap {
                    Text(WatchText.lap(lap, total: nil)).font(.footnote).monospacedDigit()
                }
            }
            .padding(.horizontal, 6)
            .foregroundStyle(foreground)
        }
        .accessibilityElement(children: .combine)
    }

    private var background: Color {
        switch flag.flag.colour {
        case .yellow: return Color(red: 1, green: 0.84, blue: 0)
        case .red: return Color(red: 0.86, green: 0.08, blue: 0.08)
        case .green: return Color(red: 0, green: 0.62, blue: 0.29)
        case .chequered: return .black
        case .white: return .white
        case .purple: return Color(red: 0.6, green: 0.2, blue: 0.9)
        }
    }

    private var foreground: Color {
        switch flag.flag.colour {
        case .red, .chequered, .purple, .green: return .white
        case .yellow, .white: return .black
        }
    }
}

/// Between flags: the event, the session and the picture's lap (or "Paused", or nothing
/// playing), then your driver's two switches.
struct StatusList: View {
    let model: WatchModel

    var body: some View {
        List {
            Section {
                status
            }
            Section {
                Toggle(WatchText.pitSwitch, isOn: Binding(get: { model.pitOn }, set: { model.setPit($0) }))
                Toggle(
                    WatchText.fastestLapSwitch,
                    isOn: Binding(get: { model.fastestLapOn }, set: { model.setFastestLap($0) }))
            } header: {
                Text(WatchText.yourDriver)
            } footer: {
                Text(WatchText.yourDriverFooter)
            }
        }
        .navigationTitle(WatchText.appName)
    }

    @ViewBuilder
    private var status: some View {
        let s = model.screen.status
        if let session = s.session {
            VStack(alignment: .leading, spacing: 2) {
                if let event = s.event {
                    Text(event).font(.footnote).foregroundStyle(.secondary)
                }
                Text(session).font(.headline)
                if let lap = s.lap {
                    Text(WatchText.lap(lap, total: s.totalLaps)).font(.title3).monospacedDigit()
                }
                if !s.playing {
                    Text(WatchText.paused).font(.footnote).foregroundStyle(.secondary)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(WatchText.nothingPlaying).font(.headline)
                Text(WatchText.nothingPlayingHint).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}
