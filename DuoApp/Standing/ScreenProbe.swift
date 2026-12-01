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

/// The probe's view: it reads its screen once it has a window, and again each time its scene
/// becomes active: iOS puts the user's brightness back while the app is away (and the user may
/// change it from Control Center), so the lamp dims again on return, and what it puts back on
/// close is that newer brightness, not the one found first.
final class ScreenProbeView: UIView {
    /// The brightness to hold; nil lets go (and puts back what was found).
    var wanted: CGFloat? {
        didSet { apply() }
    }
    /// The screen held, its brightness before, and the brightness read back after holding it.
    private weak var held: UIScreen?
    private var saved: CGFloat?
    private var applied: CGFloat?

    override init(frame: CGRect) {
        super.init(frame: frame)
        NotificationCenter.default.addObserver(
            self, selector: #selector(sceneDidActivate(_:)), name: UIScene.didActivateNotification, object: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            restore()
        } else {
            apply()
        }
    }

    /// Its own scene came back to the front: hold the brightness again.
    @objc private func sceneDidActivate(_ notification: Notification) {
        guard let scene = window?.windowScene, (notification.object as? UIScene) === scene else { return }
        apply()
    }

    private func apply() {
        guard let wanted else {
            restore()
            return
        }
        guard let screen = window?.windowScene?.screen else { return }
        // The first hold, or the brightness moved since this view set it (iOS restored it while
        // the app was away, or the user changed it): that is the brightness to put back.
        if saved == nil || held !== screen || screen.brightness != applied {
            saved = screen.brightness
            held = screen
        }
        if screen.brightness != wanted { screen.brightness = wanted }
        applied = screen.brightness
    }

    /// Puts back the brightness found, once.
    func restore() {
        if let saved, let held { held.brightness = saved }
        saved = nil
        held = nil
        applied = nil
    }
}
