import Foundation
import Library
import WatchConnectivity

/// The phone's end of WatchConnectivity for Apple Watch flags (B8-WCH). Made only while the
/// feature is on: with it off, the session is never activated (as in beta 7).
///
/// - **Flags** go as message data, only while the watch app is reachable (on the watch's screen):
///   one that can't go now is dropped, never queued, so nothing lands late.
/// - **The status** (what plays, the picture's lap) also goes as the application context, which
///   keeps only the latest: the watch app shows it when it opens.
///
/// WatchConnectivity calls the delegate on a background queue; this class keeps no state of its
/// own, so it is safe there. The session holds its delegate weakly: the controller keeps this.
final class WatchSessionLink: NSObject, WCSessionDelegate, Sendable {
    override init() {
        super.init()
        let session = WCSession.default
        session.delegate = self
        session.activate()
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

    /// Sends one message: a status to the application context too, then the message now if the
    /// watch app is on screen. A flag that can't go now is dropped.
    @MainActor func send(_ message: WatchMessage) {
        guard ready else { return }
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
    ) {}

    func sessionDidBecomeInactive(_ session: WCSession) {}

    /// The viewer switched to another watch: activate again for the new one.
    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
