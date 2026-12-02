import AVFoundation
import SwiftUI
import UIKit

/// E28 Two-audience tent: a second picture of a player that already plays, aspect-fit on black.
/// Only a layer: no player is made, nothing is decoded again, nothing is heard from it (the
/// player's own sound and mute are left alone), and it is never picture in picture's source (it
/// isn't registered with the multiview). A new player (the main feed changing) is shown at once.
struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer?

    func makeUIView(context: Context) -> PlayerSurfaceView {
        let view = PlayerSurfaceView()
        view.backgroundColor = .black
        view.isUserInteractionEnabled = false
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ view: PlayerSurfaceView, context: Context) {
        if view.playerLayer.player !== player { view.playerLayer.player = player }
    }

    static func dismantleUIView(_ view: PlayerSurfaceView, coordinator: ()) {
        // The layer lets the player go; the player plays on in the multiview.
        view.playerLayer.player = nil
    }
}
