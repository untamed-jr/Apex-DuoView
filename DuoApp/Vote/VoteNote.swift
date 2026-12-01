import F1TV
import LiveTiming
import SwiftUI
import UIKit

/// A player the Driver of the Day note shows over: the single-feed player or the multiview.
@MainActor
protocol VoteNoteHost: AnyObject {
    /// The session it shows; nil while it shows none.
    var sessionItem: CatalogItem? { get }
    /// Picture in picture is showing it: the cover may be hidden, so no note is offered.
    var isInPictureInPicture: Bool { get }
}

extension PlayerController: VoteNoteHost {}
extension MultiviewController: VoteNoteHost {}

extension View {
    /// Driver of the Day for `host`: its ticks while this player is on screen, and F1's vote page
    /// in a sheet. The note itself is `VoteNoteLayer`, in the player's top stack under the next
    /// live programme's prompt. `covered`: a sheet, alert or picker of this player's own is up over
    /// it (the Prediction Pad, Then and Now, the feeds editor, the "fewer feeds" question, Mirror
    /// Lap's and Gap's pickers), so a note offered now would not be seen. The recap is told the
    /// same, with the Kitchen Board over this player and the vote's own sheet (it counts its covers
    /// as the vote does).
    func driverOfTheDay(_ vote: VoteController, host: some VoteNoteHost, standing: StandingController,
                        recap: RecapController, covered: Bool) -> some View {
        modifier(DriverOfTheDayTicks(vote: vote, host: host, standing: standing, recap: recap, covered: covered))
    }
}

extension View {
    /// A picker's sheet content in a player (Mirror Lap's car and lap pickers, Gap's driver
    /// picker): tells `onShown` it came (true) and went (false), so the player counts it as a
    /// cover for Driver of the Day and the recap.
    func countsAsPlayerCover(_ onShown: @escaping @MainActor (Bool) -> Void) -> some View {
        onAppear { onShown(true) }
            .onDisappear { onShown(false) }
    }
}

private struct DriverOfTheDayTicks<Host: VoteNoteHost>: ViewModifier {
    let vote: VoteController
    let host: Host
    let standing: StandingController
    let recap: RecapController
    let covered: Bool

    func body(content: Content) -> some View {
        content
            .voteSheet(vote)
            // The player's own sheets are view state: handed to the controller, which the ticks
            // below read (they would see only the value they started with).
            .onChange(of: covered, initial: true) { _, covered in
                vote.setCoveredInPlayer(covered)
            }
            .onChange(of: recapCovered, initial: true) { _, covered in
                recap.setCoveredInPlayer(covered)
            }
            // Every 5 s while this player shows, every 250 ms while the note does. Cancelled when
            // the player goes.
            .task(id: ObjectIdentifier(host)) {
                while !Task.isCancelled {
                    vote.tick(item: host.sessionItem, onScreen: onScreen)
                    do {
                        try await Task.sleep(for: vote.interval)
                    } catch {
                        return
                    }
                }
            }
            .onDisappear { vote.playerGone() }
    }

    /// What covers this player for the recap: its own sheets, alerts and pickers, the Kitchen
    /// Board over it, or F1's vote page.
    private var recapCovered: Bool {
        covered || standing.covers(ObjectIdentifier(host)) || vote.sheetShown
    }

    /// A note offered now would be seen: the app in the front, the player not in picture in
    /// picture, nothing over it (the Kitchen Board, the recap, the vote's own sheet, a sheet or
    /// alert of the player's). Read at each tick.
    private var onScreen: Bool {
        UIApplication.shared.applicationState == .active && !host.isInPictureInPicture
            && !standing.covers(ObjectIdentifier(host)) && !recap.isShowing && !vote.sheetShown
            && !vote.coveredInPlayer
    }
}

/// The note in a player's top stack, at the trailing side: under the player's own top controls,
/// or right under the next live programme's prompt when that shows (`belowPrompt`), so both stay
/// in reach. Its own view, so the note's coming and going reads only the vote controller.
struct VoteNoteLayer: View {
    let vote: VoteController
    /// Something shows above it in the stack: the next live programme's prompt (or, in the
    /// multiview, "Back to where you were").
    let belowPrompt: Bool

    /// Under the player's own top controls, as the next live programme's prompt.
    static let topInset: CGFloat = 56
    /// Under the prompt.
    static let gapBelowPrompt: CGFloat = 8

    var body: some View {
        ZStack {
            if vote.noteVisible {
                VoteNote(vote: vote)
                    .padding(.top, belowPrompt ? Self.gapBelowPrompt : Self.topInset)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        // Hidden for a seek (`judging`): at once, with no slide, within the guard's 250 ms.
        .animation(vote.judging ? nil : .snappy, value: vote.noteVisible)
        .animation(.snappy, value: belowPrompt)
    }
}

/// The note: "Driver of the Day — vote on F1's site", with "Vote" and "Not now", and "Don't ask
/// again" on the first note ever. Glass over the video, as the next live programme's prompt.
struct VoteNote: View {
    let vote: VoteController

    /// At most this wide: on the inner screen flat (951 pt, the fold at 456–496) it stays right of
    /// the fold; on the outer screen (466 pt) it fits with its margins.
    static let maxWidth: CGFloat = 420

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(VoteText.note)
                .font(.subheadline)
                .bold()
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button {
                    vote.vote()
                } label: {
                    Text(VoteText.vote).frame(minHeight: 44)
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.accent)
                Button {
                    vote.notNow()
                } label: {
                    Text(VoteText.notNow).frame(minHeight: 44)
                }
                .buttonStyle(.glass)
                if vote.first {
                    Button {
                        vote.dontAskAgain()
                    } label: {
                        Text(VoteText.dontAskAgain).frame(minHeight: 44)
                    }
                    .buttonStyle(.glass)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: Self.maxWidth, alignment: .leading)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .padding(.horizontal, 16)
    }
}
