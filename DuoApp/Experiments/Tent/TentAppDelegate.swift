import UIKit

/// E28 Two-audience tent: the app delegate, through `@UIApplicationDelegateAdaptor` in
/// `DuoApp.swift`. It is there whatever the switch says, because iOS asks the app delegate for a
/// scene's configuration only if one exists at launch. It does nothing else.
///
/// - Every scene but an external display's gets iOS's default configuration
///   (`UISceneConfiguration(name: nil, sessionRole:)`, which SwiftUI's own scene delegate fills
///   in), as without a delegate.
/// - A non-interactive external display (the outer screen, if iOS offers it while the phone is
///   open) connecting while the switch is on gets the tent's scene, which shows `TentOuterView`.
///   With the switch off it gets the configuration iOS chose for it itself
///   (`connectingSceneSession.configuration`), as without a delegate. The switch is read as the
///   scene connects. `TentController.current` is made in `AppModel.init`, before any scene
///   connects; nil counts as off.
@MainActor
final class TentAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let role = connectingSceneSession.role
        guard role == .windowExternalDisplayNonInteractive else {
            return UISceneConfiguration(name: nil, sessionRole: role)
        }
        guard TentController.current?.isEnabled == true else { return connectingSceneSession.configuration }
        let configuration = UISceneConfiguration(name: TentSceneDelegate.configurationName, sessionRole: role)
        configuration.delegateClass = TentSceneDelegate.self
        return configuration
    }
}
