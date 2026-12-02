import SwiftUI
import UIKit

/// E28 Two-audience tent: the outer screen's scene, given by `TentAppDelegate` only when a
/// non-interactive external display connects with the switch on. Its window shows `TentOuterView`
/// and takes no touch; the tent is driven from the inner screen's panel.
@MainActor
final class TentSceneDelegate: UIResponder, UIWindowSceneDelegate {
    /// The configuration's name (not shown anywhere).
    static let configurationName = "Tent"

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        // A kept tent session that comes back with the switch off makes no window.
        guard let windowScene = scene as? UIWindowScene, let tent = TentController.current, tent.isEnabled else { return }
        let window = UIWindow(windowScene: windowScene)
        window.backgroundColor = .black
        window.overrideUserInterfaceStyle = .dark
        // No touch here (spec): the panel on the inner screen drives it.
        window.isUserInteractionEnabled = false
        window.rootViewController = UIHostingController(rootView: TentOuterView(tent: tent))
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
}
