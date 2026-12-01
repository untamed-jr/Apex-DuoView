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
    /// Driver of the Day over `host`: the note at the top of the right half (clear of the fold),
    /// its ticks while this player is on screen, and F1's vote page in a sheet. Put it before the
    /// recap and the Kitchen Board, which cover it.
    func driverOfTheDay(_ vote: VoteController, host: some VoteNoteHost, standing: StandingController) -> some View {
        modifier(DriverOfTheDayLayer(vote: vote, host: host, standing: standing))
    }
}

private struct DriverOfTheDayLayer<Host: VoteNoteHost>: ViewModifier {
    let vote: VoteController
    let host: Host
    let standing: StandingController

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topTrailing) {
                VoteNoteLayer(vote: vote)
            }
            .voteSheet(vote)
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

    /// A note offered now would be seen: the app in the front, the player not in picture in
    /// picture, the Kitchen Board not over it.
    private var onScreen: Bool {
        UIApplication.shared.applicationState == .active && !host.isInPictureInPicture
            && !standing.covers(ObjectIdentifier(host))
    }
}

/// Its own view, so the note's coming and going reads only the vote controller.
private struct VoteNoteLayer: View {
    let vote: VoteController

    var body: some View {
        ZStack {
            if vote.noteVisible {
                VoteNote(vote: vote)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: vote.noteVisible)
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
        // Under the player's own top controls, as the next live programme's prompt.
        .padding(.top, 56)
        .padding(.horizontal, 16)
    }
}
