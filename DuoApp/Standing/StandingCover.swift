import F1TV
import SwiftUI

/// The Kitchen Board or the Countdown Lamp, full screen (`StandingController.mode`). A tap shows
/// the controls for 4 s (a tap while they show hides them); using one keeps them 4 s more.
///
/// The root shows it for the board without a video and for the lamp; a player shows it over
/// itself while the board follows that player (`kitchenBoardCover`). Over a player it is a full
/// screen cover by design: what lives inside the player (the closed phone's pages, a recap, a note)
/// sits under it until the board closes.
struct StandingCover: View {
    let standing: StandingController
    let fold: FoldState
    /// The lamp's "Watch" (the session's page); the root's lamp only.
    var onWatch: @MainActor (NextSession) -> Void = { _ in }

    @State private var controlsShown = false
    /// Bumped by every use of the controls: the 4 s start again.
    @State private var touch = 0

    static let controlsFor: Double = 4

    private struct HideTimer: Equatable {
        var touch: Int
        var shown: Bool
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch standing.mode {
            case .boardWithVideo, .boardOnly:
                KitchenBoardView(standing: standing, fold: fold, controlsShown: controlsShown,
                                 onInteraction: { noteUse() })
            case .lamp:
                CountdownLampView(standing: standing, controlsShown: controlsShown, onWatch: onWatch)
            case .off:
                Color.black.ignoresSafeArea()
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { toggleControls() }
        .accessibilityAction(named: Text(controlsShown ? "Hide controls" : "Show controls")) { toggleControls() }
        .task(id: HideTimer(touch: touch, shown: controlsShown)) {
            guard controlsShown else { return }
            try? await Task.sleep(for: .seconds(Self.controlsFor))
            guard !Task.isCancelled else { return }
            controlsShown = false
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        // The cover reads the fold itself: the root's reader sits under it and may miss a change.
        .foldTracking(fold)
    }

    private func toggleControls() {
        if controlsShown {
            controlsShown = false
        } else {
            controlsShown = true
            touch += 1
        }
    }

    private func noteUse() {
        if controlsShown { touch += 1 }
    }
}

/// The board over a player while it follows that player (`StandingController.covers`): a full
/// screen cover, closed by the board's own "Close" (or by the controller when the player goes).
private struct KitchenBoardCover: ViewModifier {
    let standing: StandingController
    let player: any BoardVideoHost
    let fold: FoldState

    func body(content: Content) -> some View {
        let id = ObjectIdentifier(player)
        return content.fullScreenCover(isPresented: Binding(
            get: { standing.covers(id) },
            set: { if !$0 { standing.close() } })
        ) {
            StandingCover(standing: standing, fold: fold)
        }
    }
}

extension View {
    /// The Kitchen Board over `player` while it follows that player's picture.
    func kitchenBoardCover(_ standing: StandingController, over player: any BoardVideoHost, fold: FoldState) -> some View {
        modifier(KitchenBoardCover(standing: standing, player: player, fold: fold))
    }
}
