import Foundation
import Library
import Observation
import WatchConnectivity
import WatchKit

/// The watch app's state: DuoCore's `WatchScreen` fed with what the phone sends, the haptic for
/// each flag, and the two switches for your driver's moments (kept on the watch).
@MainActor
@Observable
final class WatchModel {
    /// What shows, as the phone last told it.
    private(set) var screen = WatchScreen()
    /// The clock the screen was last read at (seconds, monotonic): moves on with each message and
    /// when a flag's 5 seconds are over, so the view redraws then.
    private(set) var now: TimeInterval = ProcessInfo.processInfo.systemUptime
    /// The wall clock, moved on with each message and every 15 s: a status the phone stopped
    /// refreshing goes stale against it (`WatchStatus.shown(at:)`).
    private(set) var wallNow = Date()
    private(set) var pitOn: Bool
    private(set) var fastestLapOn: Bool

    @ObservationIgnored private let options: WatchOptions
    @ObservationIgnored private var receiver: WatchReceiver?
    @ObservationIgnored private var expiry: Task<Void, Never>?
    @ObservationIgnored private var clock: Task<Void, Never>?

    init() {
        let options = WatchOptions(store: WatchDefaultsStore())
        self.options = options
        pitOn = options.pit
        fastestLapOn = options.fastestLap
    }

    /// The flag on screen now, if any.
    var flag: WatchShownFlag? { screen.flag(at: now) }

    /// What plays, or nothing once the phone has stopped refreshing it.
    var status: WatchStatus { screen.status.shown(at: wallNow) }

    /// Starts listening to the phone (once). Messages are taken on the main queue in the order
    /// WatchConnectivity delivered them.
    func start() {
        guard receiver == nil, WCSession.isSupported() else { return }
        receiver = WatchReceiver { [weak self] message in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.receive(message) }
            }
        }
        clock = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(15))
                } catch {
                    return
                }
                self?.wallNow = Date()
            }
        }
    }

    func setPit(_ on: Bool) {
        options.pit = on
        pitOn = on
    }

    func setFastestLap(_ on: Bool) {
        options.fastestLap = on
        fastestLapOn = on
    }

    /// One message from the phone: the screen takes it, and a flag plays its haptic.
    func receive(_ message: WatchMessage) {
        let t = ProcessInfo.processInfo.systemUptime
        now = t
        wallNow = Date()
        let values = WatchOptions.Values(pit: pitOn, fastestLap: fastestLapOn)
        guard let haptic = screen.receive(message, now: t, options: values) else { return }
        WKInterfaceDevice.current().play(Self.hapticType(haptic))
        expiry?.cancel()
        expiry = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(WatchScreen.flagSeconds))
            } catch {
                return
            }
            guard let self else { return }
            let t = ProcessInfo.processInfo.systemUptime
            self.now = t
            self.screen.expire(now: t)
        }
    }

    /// WatchKit's haptic of the same name.
    static func hapticType(_ haptic: WatchHaptic) -> WKHapticType {
        switch haptic {
        case .click: return .click
        case .directionUp: return .directionUp
        case .notification: return .notification
        case .retry: return .retry
        case .failure: return .failure
        case .success: return .success
        case .stop: return .stop
        case .start: return .start
        case .navigationGenericManeuver: return .navigationGenericManeuver
        }
    }
}

/// The watch's end of WatchConnectivity: decodes what the phone sends on WatchConnectivity's
/// queue and hands it on as a Sendable value. Keeps no state of its own.
final class WatchReceiver: NSObject, WCSessionDelegate, Sendable {
    private let deliver: @Sendable (WatchMessage) -> Void

    init(deliver: @escaping @Sendable (WatchMessage) -> Void) {
        self.deliver = deliver
        super.init()
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// Once active: the latest status the phone left, if any.
    func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
        error: (any Error)?
    ) {
        guard activationState == .activated,
            let message = WatchMessage.decode(context: session.receivedApplicationContext)
        else { return }
        deliver(message)
    }

    func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        guard let message = WatchMessage.decode(messageData) else { return }
        deliver(message)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let message = WatchMessage.decode(context: applicationContext) else { return }
        deliver(message)
    }
}

/// `KeyValueStore` over the watch's own UserDefaults (the two switches).
struct WatchDefaultsStore: KeyValueStore {
    func data(forKey key: String) -> Data? {
        UserDefaults.standard.data(forKey: key)
    }

    func set(_ data: Data?, forKey key: String) {
        UserDefaults.standard.set(data, forKey: key)
    }
}
