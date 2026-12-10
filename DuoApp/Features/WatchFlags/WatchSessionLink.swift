import Foundation
import Library
import Synchronization
import WatchConnectivity

/// The phone's end of WatchConnectivity for Apple Watch flags (B8-WCH). Made only while the
/// feature is on and this build carries the watch app (`watchAppInBuild`, a build made with
/// `--watch`): otherwise the session is never activated (as in beta 7).
///
/// - **Flags** go as message data, only while the watch app is reachable (on the watch's screen):
///   one that can't go now is dropped, never queued, so nothing lands late.
/// - **The status** (what plays, the picture's lap) also goes as the application context, which
///   keeps only the latest: the watch app shows it when it opens. Each is stamped with the time
///   it goes, so a watch can tell a phone app that stopped without saying so.
///
/// WatchConnectivity calls the delegate on a background queue; the only state here is behind a
/// mutex. The session holds its delegate weakly: the controller keeps this.
final class WatchSessionLink: NSObject, WCSessionDelegate, Sendable {
    /// Activate again after a switch to another watch: only while the feature is on.
    private let wanted = Mutex(true)
    /// Called (on WatchConnectivity's queue) when what `note` says may have changed.
    private let changed: @Sendable () -> Void

    init(changed: @escaping @Sendable () -> Void) {
        self.changed = changed
        super.init()
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// The app carries the watch app (its Watch folder): only a build made with `--watch` does.
    static var watchAppInBuild: Bool {
        FileManager.default.fileExists(atPath: Bundle.main.bundleURL.appendingPathComponent("Watch").path)
    }

    /// The feature is on (true) or off: off, nothing activates the session again.
    func setWanted(_ on: Bool) {
        wanted.withLock { $0 = on }
    }

    /// Activated, a watch paired and the watch app installed on it.
    @MainActor var ready: Bool {
        let session = WCSession.default
        return session.activationState == .activated && session.isPaired && session.isWatchAppInstalled
    }

    /// The watch app is on the watch's screen: a message goes now.
    @MainActor var reachable: Bool {
        ready && WCSession.default.isReachable
    }

    /// Settings' line: what stands between the phone and the watch; nil before activation.
    @MainActor var note: String? {
        let session = WCSession.default
        guard session.activationState == .activated else { return nil }
        if !session.isPaired { return WatchText.notPaired }
        if !session.isWatchAppInstalled { return WatchText.notInstalled }
        return WatchText.openOnWatch
    }

    /// Sends one message: a status (stamped now) to the application context too, then the
    /// message now if the watch app is on screen. A flag that can't go now is dropped.
    @MainActor func send(_ message: WatchMessage) {
        guard ready else { return }
        var message = message
        if case .status(var status) = message.body {
            status.sentAt = Date()
            message.body = .status(status)
        }
        let data = message.encoded()
        if case .status = message.body {
            try? WCSession.default.updateApplicationContext([WatchMessage.contextKey: data])
        }
        if WCSession.default.isReachable {
            WCSession.default.sendMessageData(data, replyHandler: nil, errorHandler: nil)
        }
    }

    // MARK: WCSessionDelegate

    func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
        error: (any Error)?
    ) {
        changed()
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    /// The viewer switched to another watch: activate again for the new one, while the feature is on.
    func sessionDidDeactivate(_ session: WCSession) {
        guard wanted.withLock({ $0 }) else { return }
        session.activate()
    }

    /// Paired, unpaired, the watch app installed or removed.
    func sessionWatchStateDidChange(_ session: WCSession) {
        changed()
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        changed()
    }
}
