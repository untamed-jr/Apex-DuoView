import AVKit
import Multiview
import SwiftUI

/// The picture: a player layer, no controls of its own (`PlayerChrome` has the app's). Picture in
/// picture uses this layer. The view comes from `PlayerController`, which keeps it while picture in
/// picture plays with the cover hidden, so the cover coming back shows the same one.
struct PlayerView: UIViewRepresentable {
    let controller: PlayerController
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerSurfaceView {
        controller.surfaceView(for: player)
    }

    func updateUIView(_ view: PlayerSurfaceView, context: Context) {
        if view.playerLayer.player !== player { view.playerLayer.player = player }
    }
}

/// A view whose own layer is the `AVPlayerLayer`, so it resizes with the view.
final class PlayerSurfaceView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer {
        // layerClass guarantees the type.
        layer as! AVPlayerLayer
    }
}

/// The full-screen cover: the player, a spinner while loading, or the error with Close, under the
/// app's own controls (`PlayerChrome`: ✕, Map, AirPlay, the scrubber, LIVE, speed and audio).
/// Map shows the map and tower as floating panels over the picture (inside the safe area),
/// remembered per posture as in the multiview. Tapping a car there switches to its onboard at the
/// same moment; an onboard shows its driver card under the top bar.
/// While a live programme plays, the next one that goes live is offered at the top
/// (`NextLivePrompt`). "Kitchen Board" shows the board over it, following its picture.
/// Near the end of a live Grand Prix, the Driver of the Day note (build 33).
/// Then and Now (build 25): while its pane shows, the picture and the pane are laid out as the
/// multiview lays them (the posture's Then and Now layout for one feed); the controls keep to the
/// picture's side. Where that layout doesn't fit, the picture stays full screen and the pane is a
/// sheet.
struct PlayerCover: View {
    let controller: PlayerController
    let fold: FoldState
    /// For the next live programme's prompt, the haptics debug label, the companion (haptics),
    /// the Strategy Lab (its panel and button in the chrome, and its seek guard), Then and Now and
    /// the Prediction Pad (its button and sheet, and its seek guard).
    let model: AppModel

    var body: some View {
        GeometryReader { safe in
            let pane = panePlace(safeSize: safe.size, insets: safe.safeAreaInsets)
            cover(pane, screen: Self.fullSize(safeSize: safe.size, insets: safe.safeAreaInsets))
                // Then and Now's list, and its pane where the layout has no room for it.
                .thenAndNowSheet(model.thenAndNow, host: controller, paneAsSheet: pane.asSheet)
                // The Prediction Pad: always a sheet over this player.
                .predictionsSheet(model.predictions, timing: controller.timing)
                // Driver of the Day's ticks and F1's vote page in a sheet (the race plays on
                // behind it). No note is offered, and no recap played or marked, while one of this
                // player's sheets is up.
                .driverOfTheDay(
                    model.vote, host: controller, standing: model.standing, recap: model.recap,
                    covered: model.predictions.sheetShown
                        || model.thenAndNow.sheetShown(for: controller, paneAsSheet: pane.asSheet))
        }
        .overlay(alignment: .top) {
            let promptShows = !controller.isInPictureInPicture && model.nextLive.offer != nil
            VStack(spacing: 0) {
                // While a live programme plays: another one that went live (never in picture in
                // picture).
                NextLivePrompt(model: model, inPictureInPicture: controller.isInPictureInPicture)
                // Near the end of a live Grand Prix: the Driver of the Day note, under the prompt
                // when both show. Under the recap and the Kitchen Board.
                VoteNoteLayer(vote: model.vote, belowPrompt: promptShows)
                PlayerNotice(controller: controller)
                if model.experiments.isOn(.voiceQuestions), let voice = model.voice { AnswerCard(voice: voice) } // E27 hook
                if model.features.isOn(.weather), let weather = model.weather { RainNoteLayer(weather: weather) } // B8-WX hook
            }
            .animation(.snappy, value: model.nextLive.offer?.contentId)
        }
        // Settings › Debug › "Show haptics on screen": "Haptic: Yellow flag" as one plays.
        .overlay(alignment: .top) {
            HapticDebugLabel(haptics: model.haptics, settings: model.companion)
                .padding(.top, 110)
        }
        .statusBarHidden(controller.player != nil)
        // The companion follows this player while it shows: haptics only (no pager, no cards); the
        // Radio panel is the chrome's. The Strategy Lab's panel and the Prediction Pad follow its
        // seeks; Then and Now follows this player, and closes with the cover (the classic stops).
        .onAppear {
            model.companionController.attach(host: controller)
            model.strategy.attach(host: controller)
            model.predictions.attach(host: controller)
            model.thenAndNow.attach(host: controller)
        }
        .onDisappear {
            model.companionController.detach(host: controller)
            model.strategy.detach(host: controller)
            model.predictions.hideSheet()
            model.predictions.detach(host: controller)
            model.thenAndNow.detach(host: controller)
        }
        // The cover reads the fold too: the root's reader sits under the cover, and may not see a
        // change while the cover is up (the recap follows the close). `FoldState` only publishes
        // real changes.
        .foldTracking(fold)
        // The recap over the picture while the phone is closed, and the posture it follows.
        .recapOverlay(model.recap, fold: fold)
        // The Kitchen Board over this player while it follows its picture: last, over the other
        // overlays (an overlay, so this player never disappears under it).
        .kitchenBoardCover(model.standing, over: controller, fold: fold)
    }

    /// The whole screen, from the safe area's size and insets.
    private static func fullSize(safeSize: CGSize, insets: EdgeInsets) -> CGSize {
        CGSize(width: safeSize.width + insets.leading + insets.trailing,
               height: safeSize.height + insets.top + insets.bottom)
    }

    /// Then and Now's layout for one feed, in this reader's (the safe area's) space: the pane and
    /// the Now strip, with the room the controls leave for the pane; the picture in the full
    /// screen's space (it ignores the safe area, as it does full screen).
    private struct PanePlace {
        var picture: CGRect
        var classic: CGRect
        var nowStrip: CGRect?
        var controls: EdgeInsets
        /// The pane's leading content inset (flat: clear of the crease).
        var paneLeadingInset: CGFloat
    }

    /// While Then and Now's pane shows: the posture's Then and Now layout for one feed
    /// (`LayoutEngine.frames` and `dataRegions`, as the multiview lays it out). When that layout
    /// doesn't fit (no `classic`), the picture stays full screen and the pane is a sheet.
    private func panePlace(safeSize: CGSize, insets: EdgeInsets) -> (place: PanePlace?, asSheet: Bool) {
        guard model.thenAndNow.showsPane(for: controller) else { return (nil, false) }
        let full = Self.fullSize(safeSize: safeSize, insets: insets)
        let safeRect = CGRect(x: insets.leading, y: insets.top, width: safeSize.width, height: safeSize.height)
        let input = MultiviewLayout.input(posture: fold.posture, foldFrame: fold.foldFrame, screen: full, safeRect: safeRect)
        let option = LayoutEngine.thenAndNowOption(posture: input.posture)
        let regions = LayoutEngine.dataRegions(
            screen: input.screen, foldFrame: input.foldFrame, posture: input.posture, feedCount: 1, optionID: option)
        guard let classic = regions.classic,
              let main = LayoutEngine.frames(
                  screen: input.screen, foldFrame: input.foldFrame, posture: input.posture, feedCount: 1,
                  optionID: option).first
        else { return (nil, true) }
        // The engine's space → the full screen → this reader's space.
        func local(_ rect: CGRect) -> CGRect {
            input.onScreen(rect).offsetBy(dx: -insets.leading, dy: -insets.top)
        }
        // In book the controls end at the fold, never in it.
        let controls = ThenAndNowPlacement.controlsInsets(
            classic: input.onScreen(classic), foldMinX: MultiviewView.bookFoldMinX(input), screen: full, safe: insets)
        // Flat splits at the middle: the pane's content keeps clear of the Duo's crease.
        let leading = input.posture == .flat ? ThenAndNowPlacement.creaseInset : 0
        return (PanePlace(picture: input.onScreen(main.rect), classic: local(classic), nowStrip: regions.nowStrip.map(local),
                          controls: controls, paneLeadingInset: leading), false)
    }

    private func cover(_ pane: (place: PanePlace?, asSheet: Bool), screen: CGSize) -> some View {
        // One picture view whatever the layout, so the kept surface is never moved to another
        // parent when the pane opens or closes: only its frame changes. Full screen, or Then and
        // Now's picture, both in the full screen's space.
        let picture = pane.place?.picture ?? CGRect(origin: .zero, size: screen)
        return ZStack {
            Color.black.ignoresSafeArea()
            if let player = controller.player {
                PlayerView(controller: controller, player: player)
                    .frame(width: picture.width, height: picture.height)
                    .position(x: picture.midX, y: picture.midY)
                    .ignoresSafeArea()
            }
            // Then and Now: the classic's pane, and the Now strip under the picture (book).
            if let place = pane.place, controller.errorText == nil {
                ThenAndNowPane(thenAndNow: model.thenAndNow, showsNowLine: place.nowStrip == nil,
                               leadingInset: place.paneLeadingInset)
                    .frame(width: place.classic.width, height: place.classic.height)
                    .position(x: place.classic.midX, y: place.classic.midY)
                if let strip = place.nowStrip {
                    ThenAndNowNowStrip(thenAndNow: model.thenAndNow)
                        .frame(width: strip.width, height: strip.height)
                        .position(x: strip.midX, y: strip.midY)
                }
            }
            if controller.isLoading {
                // Covers a ready picture until playback starts ("From the start" seeks first).
                Color.black.ignoresSafeArea()
                ProgressView().controlSize(.large).tint(.white)
            }
            if let text = controller.errorText {
                VStack(spacing: 16) {
                    Text(text)
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                    Button("Close") { controller.close() }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                }
                .padding(24)
            }
            // The error has its own Close. With Then and Now's pane, the controls stay over the
            // session's picture, clear of the pane.
            if controller.errorText == nil {
                PlayerChrome(controller: controller, fold: fold, strategy: model.strategy, thenAndNow: model.thenAndNow,
                             predictions: model.showpieces.predictions ? model.predictions : nil,
                             voice: model.experiments.isOn(.voiceQuestions) ? model.voice : nil, // E27 hook
                             telemetry: model.features.isOn(.telemetry) ? model.telemetry : nil, // B8-TEL hook
                             standing: model.standing)
                    .padding(pane.place?.controls ?? EdgeInsets())
            }
        }
    }
}

/// Tap-a-car's notice ("No onboard for car 44 in this session."): tap it away, or it goes after 6 s.
private struct PlayerNotice: View {
    let controller: PlayerController

    var body: some View {
        if let text = controller.notice {
            Button {
                controller.dismissNotice()
            } label: {
                Text(text)
                    .font(.footnote)
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75), in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 60)
            .padding(.horizontal, 16)
            .accessibilityHint("Dismisses this message")
        }
    }
}
