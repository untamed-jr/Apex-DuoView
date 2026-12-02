import SwiftUI
import UIKit

/// E28 Two-audience tent: the outer screen's scene, given by `TentAppDelegate` only when a
/// non-interactive external display connects with the switch on. Its window shows `TentOuterView`
/// and takes no touch; the tent is driven from the inner screen's panel. With the switch off it
/// holds nothing: a session that connects then, or one whose switch goes off while it shows, has
/// no window and is ended (`requestSceneSessionDestruction`).
@MainActor
final class TentSceneDelegate: UIResponder, UIWindowSceneDelegate {
    /// The configuration's name (not shown anywhere).
    static let configurationName = "Tent"

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        guard let tent = TentController.current, tent.isEnabled else {
            // A kept tent session that comes back with the switch off makes no window, and is
            // ended, so iOS has the display back and doesn't hand this session out again.
            UIApplication.shared.requestSceneSessionDestruction(session, options: nil, errorHandler: nil)
            return
        }
        let window = UIWindow(windowScene: windowScene)
        window.backgroundColor = .black
        window.overrideUserInterfaceStyle = .dark
        // No touch here (spec): the panel on the inner screen drives it.
        window.isUserInteractionEnabled = false
        window.rootViewController = UIHostingController(rootView: TentOuterView(tent: tent, onSwitchOff: { [weak self] in
            // After the view's update, not inside it: the window goes with that view.
            Task { @MainActor [weak self] in self?.letGo(session) }
        }))
        self.window = window
        // Shown without becoming the key window: the inner screen keeps the keyboard and focus.
        window.isHidden = false
        tent.connected()
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        guard window != nil else { return }
        window = nil
        TentController.current?.disconnected()
    }

    /// The switch went off with the window up: the window goes, the tent hears the outer screen is
    /// gone (once: `sceneDidDisconnect` then finds no window), and the scene's session is ended,
    /// so iOS has the display back.
    private func letGo(_ session: UISceneSession) {
        guard let window, TentController.current?.isEnabled != true else { return }
        window.isHidden = true
        self.window = nil
        TentController.current?.disconnected()
        UIApplication.shared.requestSceneSessionDestruction(session, options: nil, errorHandler: nil)
    }
}
