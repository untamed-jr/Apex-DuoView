import SwiftUI
import UIKit

/// Holds the brightness of the screen this view is on (`window?.windowScene?.screen`, never
/// `UIScreen.main`) at `brightness` while the view is in a window, and puts back what it found
/// when the view leaves its window (the lamp closes). nil holds nothing.
struct ScreenProbe: UIViewRepresentable {
    /// 0 is the lowest the screen allows.
    let brightness: CGFloat?

    func makeUIView(context: Context) -> ScreenProbeView {
        let view = ScreenProbeView()
        view.isUserInteractionEnabled = false
        view.wanted = brightness
        return view
    }

    func updateUIView(_ view: ScreenProbeView, context: Context) {
        view.wanted = brightness
    }

    static func dismantleUIView(_ view: ScreenProbeView, coordinator: ()) {
        view.restore()
    }
}

/// The probe's view: it reads its screen once it has a window.
final class ScreenProbeView: UIView {
    /// The brightness to hold; nil lets go (and puts back what was found).
    var wanted: CGFloat? {
        didSet { apply() }
    }
    /// The screen held, and its brightness before.
    private weak var held: UIScreen?
    private var saved: CGFloat?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            restore()
        } else {
            apply()
        }
    }

    private func apply() {
        guard let wanted else {
            restore()
            return
        }
        guard let screen = window?.windowScene?.screen else { return }
        if saved == nil {
            saved = screen.brightness
            held = screen
        }
        if screen.brightness != wanted { screen.brightness = wanted }
    }

    /// Puts back the brightness found, once.
    func restore() {
        if let saved, let held { held.brightness = saved }
        saved = nil
        held = nil
    }
}
