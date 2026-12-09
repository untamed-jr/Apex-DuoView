import F1TV
import LiveTiming
import SwiftUI

/// The Kitchen Board (spec feature 3, Q6): the tower on the left screen, the lap or clock, the
/// flag's word, the leader and your driver on the right; nothing crosses the fold.
///
/// - Book: split at the fold (`FoldState.foldFrame`); anywhere else at the middle of the screen's
///   longer side.
/// - The whole background is the flag's colour (`BoardColour`: yellow `#FFD60A` for yellow, safety
///   car and VSC, red `#FF3B30` for a red flag, black otherwise) with dark type on a colour.
/// - Ten minutes after the flag it dims (`BoardState.dimmed`); the controller lets the screen sleep.
/// - Its controls (a tap shows them for 4 s, `StandingCover`) sit low on the right-hand side:
///   "Close"; without a video "Countdown Lamp" and "Match my TV" with −5, −1, +1 and +5 and how far
///   timing runs behind live.
struct KitchenBoardView: View {
    let standing: StandingController
    let fold: FoldState
    let controlsShown: Bool
    /// A control was used: the controls stay 4 s more.
    let onInteraction: @MainActor () -> Void

    var body: some View {
        let board = standing.board
        let colour = board?.flag.colour ?? .black
        GeometryReader { safe in
            let insets = safe.safeAreaInsets
            GeometryReader { screen in
                let halves = Self.halves(screen: screen.size, posture: fold.posture, foldFrame: fold.foldFrame)
                let safeRect = CGRect(
                    x: insets.leading, y: insets.top,
                    width: max(screen.size.width - insets.leading - insets.trailing, 0),
                    height: max(screen.size.height - insets.top - insets.bottom, 0))
                let tower = halves.tower.intersection(safeRect).insetBy(dx: 16, dy: 12)
                let facts = halves.facts.intersection(safeRect).insetBy(dx: 16, dy: 12)
                ZStack {
                    Self.background(colour).ignoresSafeArea()
                    if let board {
                        BoardTower(rows: board.rows, colour: colour)
                            .frame(width: max(tower.width, 0), height: max(tower.height, 0))
                            .position(x: tower.midX, y: tower.midY)
                        BoardFacts(board: board, colour: colour)
                            .frame(width: max(facts.width, 0), height: max(facts.height, 0))
                            .position(x: facts.midX, y: facts.midY)
                        if board.dimmed {
                            Color.black.opacity(0.7).ignoresSafeArea().allowsHitTesting(false)
                        }
                    } else if standing.noLiveSession {
                        Text(BoardText.noLiveSession)
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .frame(width: max(facts.width, 0))
                            .position(x: facts.midX, y: facts.midY)
                    } else {
                        ProgressView()
                            .controlSize(.large)
                            .tint(.white)
                            .position(x: facts.midX, y: facts.midY)
                    }
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        BoardControls(standing: standing, onInteraction: onInteraction)
                    }
                    .frame(width: max(facts.width, 0), height: max(facts.height, 0))
                    .position(x: facts.midX, y: facts.midY)
                    .opacity(controlsShown ? 1 : 0)
                    .allowsHitTesting(controlsShown)
                    .accessibilityHidden(!controlsShown)
                }
                .animation(.easeOut(duration: 0.2), value: controlsShown)
                // A seek drops the board at once: its colour too, with no fade (`afterSeek`).
                .animation(standing.afterSeek ? nil : .easeInOut(duration: 0.4), value: colour)
            }
            .ignoresSafeArea()
        }
    }

    /// The tower's side and the facts' side, in full-screen coordinates (the fold's space). Book
    /// with the fold inside the screen: left of the fold and right of it. Otherwise the longer
    /// side's halves: left and right in landscape, top and bottom in portrait.
    static func halves(screen: CGSize, posture: Posture, foldFrame: CGRect?) -> (tower: CGRect, facts: CGRect) {
        if posture == .book, let fold = foldFrame, fold.minX > 0, fold.maxX < screen.width {
            return (
                CGRect(x: 0, y: 0, width: fold.minX, height: screen.height),
                CGRect(x: fold.maxX, y: 0, width: screen.width - fold.maxX, height: screen.height)
            )
        }
        if screen.width >= screen.height {
            let half = screen.width / 2
            return (
                CGRect(x: 0, y: 0, width: half, height: screen.height),
                CGRect(x: half, y: 0, width: screen.width - half, height: screen.height)
            )
        }
        let half = screen.height / 2
        return (
            CGRect(x: 0, y: 0, width: screen.width, height: half),
            CGRect(x: 0, y: half, width: screen.width, height: screen.height - half)
        )
    }

    static func background(_ colour: BoardColour) -> Color {
        switch colour {
        case .black: return .black
        case .yellow: return Theme.flagYellow
        case .red: return Theme.flagRed
        }
    }

    /// Dark type on a flag's colour, white on black.
    static func type(_ colour: BoardColour) -> Color {
        colour.darkType ? .black : .white
    }
}

/// P1 to P10, then your driver's row when lower: position, team bar, code, gap in big digits, tyre
/// letter. Your driver's row is highlighted. The type grows with the room each row has.
private struct BoardTower: View {
    let rows: [BoardRow]
    let colour: BoardColour

    var body: some View {
        GeometryReader { proxy in
            let slots = CGFloat(max(rows.count, KitchenBoard.topRows))
            let rowHeight = proxy.size.height / slots
            let size = min(rowHeight * 0.62, 72)
            let type = KitchenBoardView.type(colour)
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    BoardTowerRow(row: row, size: size, type: type, colour: colour)
                        .frame(height: rowHeight)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

private struct BoardTowerRow: View {
    let row: BoardRow
    let size: CGFloat
    let type: Color
    let colour: BoardColour

    var body: some View {
        HStack(spacing: size * 0.3) {
            Text(row.position.map(String.init) ?? "")
                .font(.system(size: size, weight: .bold).monospacedDigit())
                .frame(width: size * 1.3, alignment: .trailing)
            RoundedRectangle(cornerRadius: 2)
                .fill(Theme.teamColour(row.teamColour))
                .frame(width: max(size * 0.12, 4), height: size * 0.95)
            Text(row.tla)
                .font(.system(size: size, weight: .heavy))
                .fontWidth(.condensed)
            Spacer(minLength: 4)
            Text(row.gap)
                .font(.system(size: size * 0.85, weight: .semibold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if let tyre = row.tyre {
                Text(String(tyre))
                    .font(.system(size: size * 0.55, weight: .heavy))
                    .frame(width: size * 0.9, height: size * 0.9)
                    .overlay(Circle().strokeBorder(Self.tyreColour(tyre), lineWidth: max(size * 0.08, 2)))
            } else {
                Color.clear.frame(width: size * 0.9, height: size * 0.9)
            }
        }
        .foregroundStyle(type)
        .padding(.horizontal, 8)
        .background {
            if row.isYou {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(colour.darkType ? Color.black.opacity(0.15) : Theme.accent.opacity(0.45))
            }
        }
        .accessibilityElement(children: .combine)
    }

    static func tyreColour(_ letter: Character) -> Color {
        switch letter {
        case "S": return Theme.tyreSoft
        case "M": return Theme.tyreMedium
        case "H": return Theme.tyreHard
        case "I": return Theme.tyreIntermediate
        case "W": return Theme.tyreWet
        default: return Theme.textSecondary
        }
    }
}

/// The right-hand side: the lap ("LAP 23/71") or the session clock, the flag's word, the leader,
/// and your driver's position and gap.
private struct BoardFacts: View {
    let board: BoardState
    let colour: BoardColour

    var body: some View {
        GeometryReader { proxy in
            let unit = min(proxy.size.height / 8, proxy.size.width / 6)
            VStack(spacing: unit * 0.25) {
                if let line = board.lapLine ?? board.clockLine {
                    Text(line)
                        .font(.system(size: unit * 1.5, weight: .heavy).monospacedDigit())
                        .fontWidth(.condensed)
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                }
                Text(board.flag.word)
                    .font(.system(size: unit * 1.3, weight: .black))
                    .fontWidth(.condensed)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                if let leader = board.leader {
                    Text("P1 " + leader.tla)
                        .font(.system(size: unit * 0.8, weight: .bold))
                        .fontWidth(.condensed)
                }
                if let you = board.you, let position = you.position {
                    Text("P\(position) " + you.tla + "  " + you.gap)
                        .font(.system(size: unit * 0.8, weight: .bold).monospacedDigit())
                        .fontWidth(.condensed)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
            }
            .foregroundStyle(KitchenBoardView.type(colour))
            .frame(width: proxy.size.width, height: proxy.size.height)
            .accessibilityElement(children: .combine)
        }
    }
}

/// "Close"; without a video, "Countdown Lamp" and "Match my TV" (−5, −1, +1, +5 seconds) with
/// "Timing {n} s behind live".
private struct BoardControls: View {
    let standing: StandingController
    let onInteraction: @MainActor () -> Void

    private var boardOnly: Bool {
        if case .boardOnly = standing.mode { return true }
        return false
    }

    var body: some View {
        VStack(spacing: 10) {
            if boardOnly {
                Text(BoardText.matchMyTV)
                    .font(.headline)
                HStack(spacing: 8) {
                    ForEach(BoardClock.steps, id: \.self) { step in
                        Button {
                            onInteraction()
                            standing.nudgeDelay(by: step)
                        } label: {
                            Text(Self.label(step))
                                .monospacedDigit()
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .buttonStyle(.glass)
                    }
                }
                Text(BoardText.behind(seconds: standing.delaySeconds))
                    .font(.subheadline.monospacedDigit())
            }
            HStack(spacing: 12) {
                if boardOnly {
                    Button {
                        onInteraction()
                        standing.switchToLamp()
                    } label: {
                        Text(LampText.title).frame(minHeight: 44)
                    }
                    .buttonStyle(.glass)
                }
                Button {
                    standing.close()
                } label: {
                    Text(BoardText.close).frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.accent)
            }
        }
        .foregroundStyle(.white)
        .padding(16)
        // Tinted dark, so the white type reads on yellow and red as on black.
        .glassEffect(
            .regular.tint(.black.opacity(0.55)),
            in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    /// "−5", "−1", "+1", "+5".
    static func label(_ step: Int) -> String {
        step > 0 ? "+\(step)" : "\u{2212}\(-step)"
    }
}

/// "Kitchen Board", after Radio in the players' top bars (only with timing): the board over this
/// player, following its picture.
struct KitchenBoardButton: View {
    let standing: StandingController
    let host: any BoardVideoHost
    let timing: TimingController
    let onInteraction: @MainActor () -> Void

    var body: some View {
        if timing.showsData {
            Button {
                onInteraction()
                standing.openBoardWithVideo(host: host)
            } label: {
                MultiviewChromeLabel(title: BoardText.title, systemImage: "list.number")
            }
            .buttonStyle(.plain)
            .fixedSize()
        }
    }
}
