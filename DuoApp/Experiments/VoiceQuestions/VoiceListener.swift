import AVFAudio
import Foundation
import Speech

/// E27 Voice questions: the microphone, turned into text on this iPhone. The only file that
/// captures audio, asks for the microphone or changes the audio session for voice.
///
/// - Recognition is Speech's live-buffer request with `requiresOnDeviceRecognition = true`, set
///   before the task starts. `init?` gives nil unless the recognizer runs on the phone, and there
///   is no other path: no server, no fallback.
/// - The audio goes from the engine's tap into the request and nowhere else: nothing is written
///   to a file, kept or logged. The text is kept only until `finish` returns it (or `cancel`).
/// - The engine is made for each listen, after the session is set, and runs only between `start`
///   and `stop` (also called by `finish` and `cancel`, and by an interruption or an engine
///   configuration change, which then call `onStop`). Every path removes the tap and stops it.
/// - The session: `listenSession()` moves it to play-and-record with the built-in microphone
///   preferred, and gives back what it was; `restoreSession(_:)` puts that back.
final class VoiceListener: @unchecked Sendable {
    enum ListenError: Error {
        /// No microphone input (a 0 Hz or 0-channel format): a tap on it would raise.
        case noInput
    }

    /// The audio session as it was before listening, put back by `restoreSession(_:)`.
    struct SavedSession {
        fileprivate let category: AVAudioSession.Category
        fileprivate let mode: AVAudioSession.Mode
        fileprivate let options: AVAudioSession.CategoryOptions
        fileprivate let preferredInput: AVAudioSessionPortDescription?
    }

    private let lock = NSLock()
    private let recognizer: SFSpeechRecognizer
    private var engine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var observers: [NSObjectProtocol] = []
    private var onText: (@Sendable (String) -> Void)?
    private var onStop: (@Sendable () -> Void)?
    /// The newest text heard; cleared by `finish` and `cancel`.
    private var latest = ""
    /// The recognizer gave its final text, or an error: nothing more comes.
    private var done = false
    /// `finish` waiting for the final text.
    private var waiter: CheckedContinuation<Void, Never>?

    /// Waiting for the final text after the audio ends, at most.
    static let finalWait: Duration = .milliseconds(1_500)

    /// nil unless `locale`'s recognizer recognises on this iPhone.
    init?(locale: Locale) {
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.supportsOnDeviceRecognition else {
            return nil
        }
        self.recognizer = recognizer
    }

    deinit {
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        task?.cancel()
    }

    // MARK: Permission

    /// The microphone is allowed for the app (iOS Settings may take it away later).
    static var microphoneAllowed: Bool {
        AVAudioApplication.shared.recordPermission == .granted
    }

    /// Asks iOS for the microphone (the first time only; later it answers as Settings has it).
    static func askMicrophone() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    // MARK: The audio session

    /// Play-and-record, the built-in microphone preferred (AirPods stay in their music mode), and
    /// active. What the session was is given back for `restoreSession(_:)`; on a throw it has
    /// already been put back.
    static func listenSession() throws -> SavedSession {
        let session = AVAudioSession.sharedInstance()
        let saved = SavedSession(category: session.category, mode: session.mode, options: session.categoryOptions,
                                 preferredInput: session.preferredInput)
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothA2DP, .defaultToSpeaker])
            if let mic = session.availableInputs?.first(where: { $0.portType == .builtInMic }) {
                try session.setPreferredInput(mic)
            }
            try session.setActive(true)
        } catch {
            restoreSession(saved)
            throw error
        }
        return saved
    }

    /// The session back as it was before `listenSession()`. If iOS refuses that category, the
    /// players' own playback setup, so the session is never left recording.
    static func restoreSession(_ saved: SavedSession) {
        let session = AVAudioSession.sharedInstance()
        try? session.setPreferredInput(saved.preferredInput)
        do {
            try session.setCategory(saved.category, mode: saved.mode, options: saved.options)
        } catch {
            try? session.setCategory(.playback, mode: .moviePlayback)
        }
    }

    // MARK: Listening

    /// Starts the microphone into an on-device recognition. Partial text comes through `onText`
    /// (on Speech's queue). `onStop` comes once if iOS stops the audio first (a call, Siri, a route
    /// or format change); the text so far is still given by `finish`. On a throw, nothing runs.
    func start(onText: @escaping @Sendable (String) -> Void, onStop: @escaping @Sendable () -> Void) throws {
        cancel()
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw ListenError.noInput }
        lock.withLock {
            self.engine = engine
            self.request = request
            self.onText = onText
            self.onStop = onStop
            latest = ""
            done = false
        }
        // The audio thread: the buffer goes into the request, nothing else. iOS 27 deprecates
        // `installTap`; its replacement hands over a read-only buffer, copied for the request.
        do {
            try input.installAudioTap(onBus: 0, bufferSize: 1024, format: format) { @Sendable [weak self] buffer, _ in
                self?.append(AVAudioPCMBuffer(copying: buffer))
            }
        } catch {
            cancel()
            throw error
        }
        observe(engine)
        do {
            engine.prepare()
            try engine.start()
        } catch {
            cancel()
            throw error
        }
        let task = recognizer.recognitionTask(with: request) { @Sendable [weak self] result, error in
            // Plain values out of Speech's objects, then handed on.
            let text = result?.bestTranscription.formattedString
            let final = (result?.isFinal ?? false) || error != nil
            self?.heard(text, final: final)
        }
        let cancelNow = lock.withLock {
            guard self.request === request else { return true }
            self.task = task
            return false
        }
        if cancelNow { task.cancel() }
    }

    /// The microphone off: the tap removed and the engine stopped. Safe to call more than once.
    func stop() {
        let (engine, observers) = lock.withLock {
            let taken = (self.engine, self.observers)
            self.engine = nil
            self.observers = []
            return taken
        }
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        guard let engine else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }

    /// The microphone off (if it isn't yet), the audio ended, then the final text, waited for up
    /// to `finalWait`. Nothing is kept once it returns. "" when nothing was heard.
    func finish() async -> String {
        stop()
        let request = lock.withLock { self.request }
        request?.endAudio()
        await waitForFinal()
        let (text, task) = lock.withLock {
            let taken = (latest, self.task)
            clear()
            return taken
        }
        task?.cancel()
        return text
    }

    /// Stops at once and forgets everything; a `finish` waiting returns "".
    func cancel() {
        stop()
        let (task, waiter) = lock.withLock {
            let taken = (self.task, self.waiter)
            clear()
            return taken
        }
        task?.cancel()
        waiter?.resume()
    }

    // MARK: Private

    /// Under the lock: no request, task, callbacks or text.
    private func clear() {
        request = nil
        task = nil
        onText = nil
        onStop = nil
        latest = ""
        done = true
        waiter = nil
    }

    private func append(_ buffer: AVAudioPCMBuffer) {
        let request = lock.withLock { self.request }
        request?.append(buffer)
    }

    private func heard(_ text: String?, final: Bool) {
        let (callback, waiter) = lock.withLock { () -> ((@Sendable (String) -> Void)?, CheckedContinuation<Void, Never>?) in
            guard self.request != nil else { return (nil, nil) }
            if let text { latest = text }
            guard final else { return (onText, nil) }
            done = true
            let waiting = self.waiter
            self.waiter = nil
            return (onText, waiting)
        }
        if let text, let callback { callback(text) }
        waiter?.resume()
    }

    /// Returns once the final text came, or after `finalWait`. Resumed exactly once.
    private func waitForFinal() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let now = lock.withLock {
                if done || task == nil || waiter != nil { return true }
                waiter = continuation
                return false
            }
            if now {
                continuation.resume()
                return
            }
            Task { [weak self] in
                try? await Task.sleep(for: Self.finalWait)
                self?.timedOut()
            }
        }
    }

    private func timedOut() {
        let waiter = lock.withLock {
            let waiting = self.waiter
            self.waiter = nil
            return waiting
        }
        waiter?.resume()
    }

    /// A call or Siri (the interruption's raw type 1 is "began"), or a route or format change that
    /// stops the engine: the microphone goes off, the audio ends, and `onStop` is told once.
    private func observe(_ engine: AVAudioEngine) {
        let interruption = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance(), queue: nil
        ) { @Sendable [weak self] note in
            let began = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == 1
            if began { self?.stoppedBySystem() }
        }
        let change = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil
        ) { @Sendable [weak self] _ in
            self?.stoppedBySystem()
        }
        lock.withLock { observers = [interruption, change] }
    }

    private func stoppedBySystem() {
        let (running, onStop) = lock.withLock {
            let taken = (self.engine != nil, self.onStop)
            self.onStop = nil
            return taken
        }
        guard running else { return }
        stop()
        let request = lock.withLock { self.request }
        request?.endAudio()
        onStop?()
    }
}
