import SwiftUI
import UIKit

/// The floating fold control's window, made only while Simulate fold is on (Settings › Debug) and
/// gone the moment it is off: with it off the app has no extra window and behaves as before, so on
/// the phone, where Simulate fold stays off, there is nothing.
///
/// Why a window: Settings, and so Debug's Posture and Hinge angle, can't open over the players,
/// which are full-screen covers. A SwiftUI overlay on `RootView` sits under any cover or sheet
/// presented from it; a window of its own at a level above the app's window covers them all, the
/// multiview and the single player included. It belongs to the app's own window scene (read from
/// `FoldControlAnchor`, a view inside `RootView`), never to the E28 tent's scene on the outer
/// screen, so it never shows there. It is shown without becoming the key window, takes touches
/// only on the control (`FoldControlWindow`), and leaves the status bar, the home indicator and
/// rotation to the app's own screens (`FoldControlHost`).
@MainActor
final class FloatingFoldControl {
    /// Where the chip sits: kept for the app's run, across windows.
    let placement = FoldControlPlacement()
    /// The app's own window, which the control floats over.
    private weak var appWindow: UIWindow?
    private var window: FoldControlWindow?
    private var simulating = false
    private var fold: FoldState?

    /// The app's window, from the anchor (never nil from it: see `AnchorView`).
    func attach(to window: UIWindow?) {
        guard appWindow !== window else { return }
        appWindow = window
        refresh()
    }

    /// Simulate fold turned on or off.
    func setSimulating(_ on: Bool, fold: FoldState) {
        self.fold = fold
        guard simulating != on else { return }
        simulating = on
        refresh()
    }

    private func refresh() {
        guard simulating, let fold, let appWindow, let scene = appWindow.windowScene,
            scene.session.role == .windowApplication
        else {
            takeDown()
            return
        }
        if let window, window.windowScene === scene { return }
        takeDown()
        let host = FoldControlHost(rootView: FoldControlView(fold: fold, placement: placement))
        host.appWindow = appWindow
        host.view.backgroundColor = .clear
        let window = FoldControlWindow(windowScene: scene)
        window.placement = placement
        // Above the app's window and anything it presents (covers, sheets, alerts).
        window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.alert.rawValue + 1)
        window.backgroundColor = .clear
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = host
        // Shown without becoming the key window: the app keeps the keyboard and focus.
        window.isHidden = false
        self.window = window
    }

    private func takeDown() {
        guard let window else { return }
        window.isHidden = true
        window.rootViewController = nil
        self.window = nil
    }
}

/// The control's window: it covers the screen but takes a touch only on the control itself
/// (`FoldControlPlacement.touchFrame`, reported by the control's view); every other touch goes
/// through to the app underneath, as if the window weren't there. It never becomes the key window.
@MainActor
final class FoldControlWindow: UIWindow {
    weak var placement: FoldControlPlacement?

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let frame = placement?.touchFrame, frame.contains(point) else { return nil }
        return super.hitTest(point, with: event)
    }

    override var canBecomeKey: Bool { false }
}

/// The control's root: a window this high, filling the screen, would otherwise decide the status
/// bar, the home indicator and the rotation, so it hands each question to the app's own top
/// screen (a player hides the status bar; the Kitchen Board hides the home indicator).
@MainActor
final class FoldControlHost: UIHostingController<FoldControlView> {
    weak var appWindow: UIWindow?

    /// The app's screen that decides these now: its window's root, or the last presentation over
    /// it that takes them over (a full-screen cover, or one that captures the status bar). A sheet
    /// over a player doesn't, so the player keeps the status bar hidden under it.
    private var appTop: UIViewController? {
        var top = appWindow?.rootViewController
        var next = top?.presentedViewController
        while let presented = next {
            if presented.modalPresentationStyle == .fullScreen || presented.modalPresentationCapturesStatusBarAppearance
            {
                top = presented
            }
            next = presented.presentedViewController
        }
        return top
    }

    override var prefersStatusBarHidden: Bool { appTop?.prefersStatusBarHidden ?? false }
    override var preferredStatusBarStyle: UIStatusBarStyle { appTop?.preferredStatusBarStyle ?? .lightContent }
    override var prefersHomeIndicatorAutoHidden: Bool { appTop?.prefersHomeIndicatorAutoHidden ?? false }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        appTop?.supportedInterfaceOrientations ?? .allButUpsideDown
    }
}

/// A view in `RootView` that hands the window it is in (the app's own) to the floating fold
/// control. It draws nothing and takes no touch.
struct FoldControlAnchor: UIViewRepresentable {
    let control: FloatingFoldControl

    func makeUIView(context: Context) -> AnchorView {
        let view = AnchorView()
        view.isUserInteractionEnabled = false
        view.control = control
        return view
    }

    func updateUIView(_ uiView: AnchorView, context: Context) {
        uiView.control = control
    }

    final class AnchorView: UIView {
        weak var control: FloatingFoldControl?

        /// Only a window is handed on: the root's views may leave the window under a cover, and
        /// the control must stay over the players. `appWindow` is weak, so a window that really
        /// goes still clears it.
        override func didMoveToWindow() {
            super.didMoveToWindow()
            if let window { control?.attach(to: window) }
        }
    }
}
