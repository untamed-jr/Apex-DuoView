import LiveTiming
import SwiftUI

/// Then and Now's pane (the layout's `classic` region, or a sheet when the posture's Then and Now
/// layout doesn't fit): the classic's picture or its card (`ClassicCard`), then
/// - the Then strip: "1991 · Brazilian Grand Prix", and "About lap {n} (estimate)" once marked;
/// - while the classic plays: its own play/pause and scrubber (to find lights out), "Mark lights
///   out" (no mark yet) or "Line up the starts" (once the session has a lights-out time), and the
///   speaker that takes the sound;
/// - "Show result": the winner, pole and fastest lap only on a tap (the classic's result is a
///   spoiler too); a new pick hides it again;
/// - the circuit as it was drawn that year (beside the picture; the card draws it large).
/// The top row has the list ("Races at {circuit}") and ✕, and, without a Now strip in the layout,
/// the Now line with its speaker.
struct ThenAndNowPane: View {
    let thenAndNow: ThenAndNowController
    /// The layout has no Now strip: the Now line shows here.
    let showsNowLine: Bool
    /// The content's leading inset, at least the usual 10 pt (flat: `ThenAndNowPlacement.creaseInset`,
    /// clear of the Duo's crease).
    var leadingInset: CGFloat = 0

    var body: some View {
        DataRegionFrame {
            GeometryReader { proxy in
                let wide = proxy.size.width > proxy.size.height * 1.3
                VStack(alignment: .leading, spacing: 8) {
                    topRow
                    if wide {
                        HStack(alignment: .top, spacing: 12) {
                            picture
                                .frame(width: proxy.size.width * 0.55)
                            ScrollView { details }
                        }
                    } else {
                        picture
                        ScrollView { details }
                    }
                }
                .padding(EdgeInsets(top: 10, leading: max(10, leadingInset), bottom: 10, trailing: 10))
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(ClassicText.title)
    }

    // MARK: Pieces

    private var topRow: some View {
        HStack(spacing: 8) {
            if showsNowLine {
                NowLineLabel(thenAndNow: thenAndNow)
                SpeakerButton(onClassic: false, thenAndNow: thenAndNow)
            }
            Spacer(minLength: 0)
            if let circuit = thenAndNow.circuit {
                Button {
                    thenAndNow.open()
                } label: {
                    Image(systemName: "list.bullet")
                        .font(.footnote.bold())
                        .foregroundStyle(Theme.textPrimary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(ClassicText.racesAt(circuit))
            }
            Button {
                thenAndNow.close()
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.bold())
                    .foregroundStyle(Theme.textPrimary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .frame(minHeight: 44)
    }

    /// The classic's picture (16:9), or its card.
    @ViewBuilder
    private var picture: some View {
        switch thenAndNow.phase {
        case .card(let refused):
            ClassicCard(thenAndNow: thenAndNow, refused: refused)
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .frame(maxWidth: .infinity)
        default:
            ZStack {
                Color.black
                if let player = thenAndNow.player {
                    // A new classic is a new view (its own layer).
                    ClassicPictureView(player: player)
                        .id(ObjectIdentifier(player))
                } else {
                    ProgressView().tint(.white)
                }
            }
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        }
    }

    @ViewBuilder
    private var details: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let race = thenAndNow.picked {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ClassicText.thenLine(race))
                            .rowTitle(.subheadline)
                        if let lap = thenAndNow.aboutLap {
                            Text(ClassicText.aboutLap(lap))
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                    // Beside the picture only: the card draws it large.
                    if thenAndNow.phase == .playing, let layout = thenAndNow.pickedLayout {
                        ClassicLayoutDrawing(points: layout.points, lineWidth: 2)
                            .frame(width: 64, height: 44)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if thenAndNow.phase == .playing, thenAndNow.player != nil {
                ClassicTransport(thenAndNow: thenAndNow)
                HStack(spacing: 8) {
                    if !thenAndNow.hasMark {
                        Button(ClassicText.markLightsOut) { thenAndNow.markLightsOut() }
                            .buttonStyle(.bordered)
                            .tint(Theme.textPrimary)
                            .frame(minHeight: 44)
                    } else if thenAndNow.sessionStarted {
                        Button(ClassicText.lineUp) { thenAndNow.lineUpStarts() }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.accent)
                            .frame(minHeight: 44)
                    }
                    Spacer(minLength: 0)
                    SpeakerButton(onClassic: true, thenAndNow: thenAndNow)
                }
            }
            if let result = thenAndNow.picked?.result {
                if thenAndNow.resultShown {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(ClassicText.resultLines(result), id: \.self) { line in
                            Text(line)
                                .font(.footnote)
                                .foregroundStyle(Theme.textPrimary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                } else {
                    Button(ClassicText.showResult) { thenAndNow.resultShown = true }
                        .buttonStyle(.bordered)
                        .tint(Theme.textPrimary)
                        .frame(minHeight: 44)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The classic's own play/pause and scrubber, to find its lights out. Dragging previews; letting
/// go seeks once. VoiceOver reads "Play"/"Pause" and "Position", as the players' own controls.
private struct ClassicTransport: View {
    let thenAndNow: ThenAndNowController

    @State private var preview: Double?

    var body: some View {
        let paused = thenAndNow.classicPaused
        HStack(spacing: 8) {
            Button {
                thenAndNow.toggleClassicPlay()
            } label: {
                Image(systemName: paused ? "play.fill" : "pause.fill")
                    .font(.footnote.bold())
                    .foregroundStyle(Theme.textPrimary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(paused ? "Play" : "Pause")
            if let duration = thenAndNow.classicDuration {
                let shown = min(max(preview ?? thenAndNow.classicSeconds, 0), duration)
                Slider(
                    value: Binding(get: { shown }, set: { preview = $0 }),
                    in: 0...duration,
                    onEditingChanged: { editing in
                        guard !editing else { return }
                        if let preview { thenAndNow.seekClassic(toSeconds: preview) }
                        preview = nil
                    })
                    .tint(Theme.accent)
                    .accessibilityLabel("Position")
                    .accessibilityValue(MultiviewClock.text(shown))
                Text(MultiviewClock.text(shown))
                    .font(.caption)
                    .fontWidth(.condensed)
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityHidden(true)
            } else {
                Spacer(minLength: 0)
            }
        }
    }
}

/// The Now strip under the session's picture (`nowStrip`): "2026 · Lap 23/71" and its speaker.
struct ThenAndNowNowStrip: View {
    let thenAndNow: ThenAndNowController

    var body: some View {
        HStack(spacing: 8) {
            NowLineLabel(thenAndNow: thenAndNow)
            Spacer(minLength: 0)
            SpeakerButton(onClassic: false, thenAndNow: thenAndNow)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }
}

/// "2026 · Lap 23/71".
private struct NowLineLabel: View {
    let thenAndNow: ThenAndNowController

    var body: some View {
        Text(thenAndNow.nowLine)
            .rowTitle(.subheadline)
            .monospacedDigit()
            .lineLimit(1)
    }
}

/// One sound at a time: the speaker on each side, lit on the side that has it; a tap on the other
/// moves it there. VoiceOver: "Sound on Then" / "Sound on Now", selected on the side with it.
private struct SpeakerButton: View {
    let onClassic: Bool
    let thenAndNow: ThenAndNowController

    var body: some View {
        let hasSound = thenAndNow.soundOnClassic == onClassic
        Button {
            if !hasSound { thenAndNow.moveSound() }
        } label: {
            Image(systemName: hasSound ? "speaker.wave.2.fill" : "speaker.slash")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // The classic's speaker works only while it plays (the card has no sound).
        .disabled(onClassic && thenAndNow.player == nil)
        .accessibilityLabel(onClassic ? "Sound on Then" : "Sound on Now")
        .accessibilityAddTraits(hasSound ? .isSelected : AccessibilityTraits())
    }
}

/// The classic's picture: `ClassicPlayer`'s own view, so the same layer shows wherever the pane is.
private struct ClassicPictureView: UIViewRepresentable {
    let player: ClassicPlayer

    func makeUIView(context: Context) -> PlayerSurfaceView {
        player.surface
    }

    func updateUIView(_ view: PlayerSurfaceView, context: Context) {}
}

// MARK: - Placement

/// Where the session's controls go while the pane shows: the room to leave on the trailing side
/// (the pane on the right) or the bottom (the pane below), past the safe area's own insets, so
/// the bars stay over the session's picture, never over the pane. In book the cut is at the fold's
/// leading edge (`foldMinX`), so nothing sits in the fold. Every rect is in full-screen points.
enum ThenAndNowPlacement {
    /// The pane's leading content inset in flat (and a landscape iPhone), where `flat.thenAndNow`
    /// splits at the middle and the Duo's crease lies under the pane's first 17.5 pt (as F9's
    /// Strategy Lab): its content starts this far in. Declared, untested exception.
    static let creaseInset: CGFloat = 20

    static func controlsInsets(classic: CGRect?, foldMinX: CGFloat?, screen: CGSize, safe: EdgeInsets) -> EdgeInsets {
        guard let classic else { return EdgeInsets() }
        // The pane on the right (book, flat): it starts further in from the safe area's leading
        // edge than from its top. Below (laptop, closed): the other way round. Both measured from
        // the safe area, never from the screen's absolute 0 (a margin or inset is not a side).
        if classic.minX - safe.leading > classic.minY - safe.top {
            var end = classic.minX
            if let foldMinX, foldMinX < end { end = foldMinX }
            return EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: max(screen.width - safe.trailing - end, 0))
        }
        return EdgeInsets(top: 0, leading: 0, bottom: max(screen.height - safe.bottom - classic.minY, 0), trailing: 0)
    }
}

// MARK: - The sheet and the button

extension View {
    /// Then and Now's sheet over the session: the list while it is asked for, and the pane itself
    /// when the layout has no `classic` region (`paneAsSheet`). Dismissing it closes Then and Now.
    func thenAndNowSheet(_ thenAndNow: ThenAndNowController, host: any ThenAndNowHost, paneAsSheet: Bool) -> some View {
        modifier(ThenAndNowSheet(thenAndNow: thenAndNow, host: host, paneAsSheet: paneAsSheet))
    }
}

private struct ThenAndNowSheet: ViewModifier {
    let thenAndNow: ThenAndNowController
    let host: any ThenAndNowHost
    let paneAsSheet: Bool

    func body(content: Content) -> some View {
        content.sheet(isPresented: Binding(
            get: { shown },
            set: { presented in
                // Only the viewer's dismissal closes it (a pick moving the pane into its region
                // hides the sheet by itself).
                if !presented, shown { thenAndNow.close() }
            })
        ) {
            Group {
                if thenAndNow.phase == .list {
                    ClassicListView(thenAndNow: thenAndNow)
                } else {
                    ThenAndNowPane(thenAndNow: thenAndNow, showsNowLine: true)
                        .padding(8)
                        .themedBackground()
                }
            }
            .presentationDetents([.large])
        }
    }

    private var shown: Bool {
        guard thenAndNow.isOn(for: host) else { return false }
        return thenAndNow.phase == .list || paneAsSheet
    }
}

/// The "Then and Now" button beside Map: only where the session has a circuit in the race
/// history. On, it closes Then and Now; off, it opens the list. It reads the timing's status, so
/// it appears once the session's timing (and its circuit's name) is in.
struct ThenAndNowButton: View {
    let thenAndNow: ThenAndNowController
    let host: any ThenAndNowHost
    let timing: TimingController
    var iconOnly = false
    let onInteraction: @MainActor () -> Void

    var body: some View {
        // Read for its changes: the circuit's name comes with the timing.
        let _ = timing.status
        if let item = host.sessionItem, thenAndNow.circuit(for: item) != nil {
            let on = thenAndNow.isOn(for: host)
            Button {
                onInteraction()
                if on { thenAndNow.close() } else { thenAndNow.open() }
            } label: {
                if iconOnly {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.footnote.bold())
                        .foregroundStyle(on ? Theme.accent : .white)
                        .frame(width: 32, height: 32)
                        .videoGlass(in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                } else {
                    MultiviewChromeLabel(title: ClassicText.title, systemImage: "clock.arrow.circlepath")
                }
            }
            .buttonStyle(.plain)
            .fixedSize()
            .accessibilityLabel(ClassicText.title)
            .accessibilityAddTraits(on ? .isSelected : AccessibilityTraits())
        }
    }
}
