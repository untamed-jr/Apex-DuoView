import LiveTiming
import SwiftUI

extension View {
    /// The recap over a player: its cards while the phone is closed and `recap` shows them, under
    /// the Kitchen Board (applied before it, so the board hides the recap while it is open). It
    /// also tells `recap` the posture, on appearing and on every change. `onShowingChange` hears
    /// the recap starting and ending (the multiview puts its closed Picture page under it). What
    /// covers the player reaches `recap` with the vote's (`driverOfTheDay`).
    func recapOverlay(_ recap: RecapController, fold: FoldState,
                      onShowingChange: @escaping () -> Void = {}) -> some View {
        modifier(RecapOverlay(recap: recap, fold: fold, onShowingChange: onShowingChange))
    }
}

private struct RecapOverlay: ViewModifier {
    let recap: RecapController
    let fold: FoldState
    let onShowingChange: () -> Void

    func body(content: Content) -> some View {
        content
            .overlay { RecapLayer(recap: recap, fold: fold) }
            .onChange(of: fold.posture, initial: true) { _, posture in
                recap.postureChanged(posture)
            }
            .onChange(of: recap.isShowing) { _, _ in onShowingChange() }
            // Counted in and out: a recap is adopted and marked shown only with one mounted.
            .onAppear { recap.overlayAppeared() }
            .onDisappear { recap.overlayDisappeared() }
    }
}

/// Its own view, so the fade reads only the recap and the posture, never the player's body.
private struct RecapLayer: View {
    let recap: RecapController
    let fold: FoldState

    var body: some View {
        // Hidden while a seek is judged against the flag (`judging`): at once, with no fade, so
        // nothing of the later moment stays on screen past the guard's 250 ms.
        let shows = fold.posture == .closed && recap.isShowing && !recap.judging
        ZStack {
            if shows {
                RecapView(recap: recap)
                    .transition(.opacity)
            }
        }
        .animation(recap.judging ? nil : .easeInOut(duration: 0.3), value: shows)
    }
}

/// The recap on the outer screen: one card at a time over the dimmed picture, filling the safe
/// area, each for `Recap.cardSeconds`. A swipe skips to the next card, a tap pauses (and a tap
/// again goes on, with the card's full time). "Swipe to skip" shows on the first card. Silent: the
/// video and its sound play on underneath. Past the last card the recap ends.
struct RecapView: View {
    let recap: RecapController

    /// What restarts the card's timer: another card, or a pause (the viewer's or the system's
    /// hold). A later card taken out leaves the current card's timer running.
    private struct Advance: Equatable {
        var index: Int
        var paused: Bool
    }

    var body: some View {
        let cards = recap.cards
        let index = recap.index
        VStack(alignment: .leading, spacing: 16) {
            RecapProgress(count: cards.count, index: index)
            Text(RecapText.title).sectionLabel()
            Group {
                if cards.indices.contains(index) {
                    RecapCardView(card: cards[index], radioText: recap.radioText)
                        .id(index)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            if index == 0 {
                Text(RecapText.swipeToSkip)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay {
            if recap.paused {
                Image(systemName: "pause.fill")
                    .font(.largeTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(20)
                    .videoGlass(in: Circle())
                    .accessibilityHidden(true)
            }
        }
        .background { Color.black.opacity(0.85).ignoresSafeArea() }
        .contentShape(Rectangle())
        .onTapGesture { recap.togglePause() }
        .gesture(DragGesture(minimumDistance: 24).onEnded { _ in recap.next() })
        .animation(.easeInOut(duration: 0.25), value: index)
        .accessibilityElement(children: .contain)
        .accessibilityAction { recap.togglePause() }
        .accessibilityScrollAction { _ in recap.next() }
        .task(id: Advance(index: index, paused: recap.paused || recap.held)) {
            guard !recap.paused, !recap.held else { return }
            try? await Task.sleep(for: .seconds(Recap.cardSeconds))
            guard !Task.isCancelled else { return }
            recap.next()
        }
    }
}

/// One bar per card along the top: the cards seen and the one showing bright.
private struct RecapProgress: View {
    let count: Int
    let index: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i <= index ? Theme.textPrimary : Theme.textTertiary)
                    .frame(height: 3)
            }
        }
        .accessibilityHidden(true)
    }
}

/// One card's content.
private struct RecapCardView: View {
    let card: RecapCard
    let radioText: String?

    var body: some View {
        switch card {
        case .podium(let top, let rest, let qualifying):
            VStack(alignment: .leading, spacing: 14) {
                Text(qualifying ? RecapText.topTen : RecapText.podium).heading(.title)
                ForEach(top, id: \.number) { place in
                    RecapPlaceRow(place: place, style: .title)
                }
                if !rest.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(rest, id: \.number) { place in
                            RecapPlaceRow(place: place, style: .body)
                        }
                    }
                    .padding(.top, 6)
                }
            }
        case .driver(let driver):
            VStack(alignment: .leading, spacing: 14) {
                Text(RecapText.driverTitle(tla: driver.tla)).heading(.title)
                if let places = driver.placesLine {
                    Text(places)
                        .font(.system(.largeTitle).monospacedDigit())
                        .bold()
                        .fontWidth(.condensed)
                        .foregroundStyle(Theme.textPrimary)
                }
                HStack(spacing: 10) {
                    Text(RecapText.stops(driver.stops)).rowTitle(.title3)
                    ForEach(Array(driver.compounds.enumerated()), id: \.offset) { _, compound in
                        RecapTyre(compound: compound)
                    }
                }
                if let best = driver.bestLapMs {
                    Label(Tower.lapText(best), systemImage: "stopwatch")
                        .font(.system(.title3).monospacedDigit())
                        .foregroundStyle(Theme.textPrimary)
                }
            }
        case .fastestLap(let place, let lapMs, let lap):
            VStack(alignment: .leading, spacing: 14) {
                Text(RecapText.fastestLap).heading(.title)
                RecapPlaceRow(place: place, style: .title)
                Text(Tower.lapText(lapMs))
                    .font(.system(.largeTitle).monospacedDigit())
                    .bold()
                    .foregroundStyle(Theme.timingPurple)
                if let lap {
                    Text(RecapWords.lap(lap))
                        .font(.title3)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        case .biggestGain(let place, let from, let to):
            VStack(alignment: .leading, spacing: 14) {
                Text(RecapText.mostPlacesGained).heading(.title)
                RecapPlaceRow(place: place, style: .title)
                Text(RecapText.places(start: from, finish: to))
                    .font(.system(.largeTitle).monospacedDigit())
                    .bold()
                    .fontWidth(.condensed)
                    .foregroundStyle(Theme.timingGreen)
            }
        case .story(let beats):
            RecapStory(beats: beats)
                .frame(maxHeight: .infinity)
        case .radio(_, let tla):
            VStack(alignment: .leading, spacing: 14) {
                Text(RecapText.teamRadio).heading(.title)
                Label(tla, systemImage: "waveform")
                    .font(.title2.bold())
                    .foregroundStyle(Theme.radio)
                if let radioText {
                    Text("\u{201C}\(radioText)\u{201D}")
                        .font(.title3)
                        .foregroundStyle(Theme.textPrimary)
                        .minimumScaleFactor(0.6)
                }
            }
        }
    }
}

/// A car's place: its position, a bar in its team's colour and its code.
private struct RecapPlaceRow: View {
    let place: RecapPlace
    let style: Font.TextStyle

    var body: some View {
        HStack(spacing: 10) {
            Text("\(place.position)")
                .font(.system(style).monospacedDigit())
                .bold()
                .foregroundStyle(Theme.textSecondary)
                .frame(minWidth: 28, alignment: .trailing)
            RoundedRectangle(cornerRadius: 2)
                .fill(Theme.teamColour(place.teamColour))
                .frame(width: 4)
            Text(place.tla.isEmpty ? place.number : place.tla)
                .font(.system(style))
                .bold()
                .fontWidth(.condensed)
                .foregroundStyle(Theme.textPrimary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

/// A stint's compound: a ring in F1's colour around its first letter.
private struct RecapTyre: View {
    let compound: String

    var body: some View {
        Text(String(compound.prefix(1)))
            .font(.caption.bold())
            .foregroundStyle(Theme.textPrimary)
            .frame(width: 26, height: 26)
            .overlay { Circle().strokeBorder(Self.colour(compound), lineWidth: 3) }
            .accessibilityLabel(compound)
    }

    static func colour(_ compound: String) -> Color {
        switch compound.first {
        case "S": return Theme.tyreSoft
        case "M": return Theme.tyreMedium
        case "H": return Theme.tyreHard
        case "I": return Theme.tyreIntermediate
        case "W": return Theme.tyreWet
        default: return Theme.textSecondary
        }
    }
}

/// The story strip: lights out, each safety car, VSC and red flag, and the flag, on one line.
private struct RecapStory: View {
    let beats: [RecapBeat]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(beats.enumerated()), id: \.offset) { i, beat in
                RecapBeatMark(beat: beat)
                if i < beats.count - 1 {
                    Rectangle()
                        .fill(Theme.hairline)
                        .frame(minWidth: 6, maxWidth: .infinity)
                        .frame(height: 2)
                        .padding(.bottom, 22)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}

/// One beat: its symbol in the flag's colour, a short label for a safety car or VSC, and its lap.
private struct RecapBeatMark: View {
    let beat: RecapBeat

    var body: some View {
        let look = Self.look(beat)
        VStack(spacing: 4) {
            Image(systemName: look.symbol)
                .font(.title3)
                .foregroundStyle(look.colour)
                .frame(width: 36, height: 36)
                .background(Theme.raised, in: Circle())
            Text(look.short ?? " ")
                .font(.caption2.bold())
                .foregroundStyle(look.colour)
            Text(Self.lap(beat).map(RecapWords.lap) ?? " ")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(Theme.textSecondary)
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(look.spoken + (Self.lap(beat).map { " \u{00B7} \(RecapWords.lap($0))" } ?? ""))
    }

    private static func lap(_ beat: RecapBeat) -> Int? {
        switch beat {
        case .lightsOut: return nil
        case .safetyCar(let lap), .vsc(let lap), .red(let lap), .chequered(let lap): return lap
        }
    }

    private static func look(_ beat: RecapBeat) -> (symbol: String, colour: Color, short: String?, spoken: String) {
        switch beat {
        case .lightsOut: return ("play.fill", Theme.timingGreen, nil, RecapWords.lightsOut)
        case .safetyCar: return ("car.fill", Theme.flagYellow, RecapWords.sc, RecapWords.safetyCar)
        case .vsc: return ("car", Theme.flagYellow, RecapWords.vsc, RecapWords.virtualSafetyCar)
        case .red: return ("flag.fill", Theme.flagRed, nil, RecapWords.redFlag)
        case .chequered: return ("flag.checkered", Theme.textPrimary, nil, RecapWords.chequeredFlag)
        }
    }
}

/// Words the recap shows that `RecapText` doesn't hold: the app's own words for the flags (the
/// timeline's, the Flag Ring's "SC" and "VSC") and the compact lap. Listed in the CHANGELOG's
/// "Words this build adds".
private enum RecapWords {
    static let lightsOut = "Lights out"
    static let safetyCar = "Safety car"
    static let virtualSafetyCar = "Virtual safety car"
    static let redFlag = "Red flag"
    static let chequeredFlag = "Chequered flag"
    static let sc = "SC"
    static let vsc = "VSC"

    /// "L52".
    static func lap(_ n: Int) -> String { "L\(n)" }
}
