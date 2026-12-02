import F1TV
import Foundation
import LiveTiming
import Multiview
import Observation

/// E27 Voice questions: hold Ask, ask about the race, and an answer card shows. Made by
/// `AppModel` (`registered`, in `VoiceMorePage.swift`); the players' controls show `AskButton`
/// and their views `AnswerCard` while the switch is on.
///
/// - `turnOn` (the switch): on-device English, then the microphone, then speech recognition, asked
///   then and only then. A refusal keeps the switch off with its line.
/// - `begin` (Ask pressed): if iOS Settings took either permission away since, the switch goes off
///   with the line. Else a playing radio clip stops, the session goes to play-and-record
///   (`VoiceListener.listenSession`), the feeds go quiet (`setFeedVolume(0)`, as for a clip) and
///   the microphone runs, for at most `VoiceQuestion.maxListenSeconds`. A clip started meanwhile
///   is stopped at once (`watchRadio`), and the feeds are kept quiet every tick.
/// - `end` (Ask let go, the time limit, iOS stopping the audio, the button going): the microphone
///   off, then the session and the feeds' sound back (`teardown`, the one way listening stops),
///   then the final text, parsed and answered at picture time now, from the loaded session and the
///   calendar snapshot. The card shows for `VoiceQuestion.answerSeconds`.
/// - While the card shows, a seek, scrub or jump of the player (`PlaybackHost.seekGeneration`),
///   picture time going back before the answer's, or another session, clears it within
///   `guardInterval`: an answer never stays up for a moment it came after.
/// - The question's text is kept only until its card closes; nothing is logged or sent.
/// - With the switch off nothing here runs: no button, no prompt, no session change.
@MainActor
@Observable
final class VoiceController {
    /// The seek guard's tick while a card shows, and the radio check while listening.
    static let guardInterval: Duration = .milliseconds(250)

    /// The microphone is on.
    private(set) var listening = false
    /// The words heard so far, or the question asked; "" when none.
    private(set) var heard = ""
    /// The card's answer; nil when no card shows.
    private(set) var answer: String?

    /// The card's first line: the words heard, in quotes; "Listening…" only while the microphone
    /// runs with nothing heard yet; nil otherwise (nothing heard, microphone off: the answer alone).
    var heardLine: String? {
        if !heard.isEmpty { return "\u{201C}\(heard)\u{201D}" }
        return listening ? VoiceText.listening : nil
    }

    @ObservationIgnored let gate: ExperimentGate
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private let calendar: CalendarService
    @ObservationIgnored private let radio: RadioController

    /// The player Ask was held in: its feeds go quiet, and its seeks clear the card.
    @ObservationIgnored private weak var host: (any PlaybackHost)?
    @ObservationIgnored private var listener: VoiceListener?
    /// The session as it was before listening; nil while it is the app's own.
    @ObservationIgnored private var saved: VoiceListener.SavedSession?
    /// The time limit while listening.
    @ObservationIgnored private var listenTask: Task<Void, Never>?
    /// The card's time and its seek guard.
    @ObservationIgnored private var cardTask: Task<Void, Never>?
    /// Bumped by every press and every question: a late answer from an earlier one is dropped.
    @ObservationIgnored private var turn = 0

    init(gate: ExperimentGate, timing: TimingController, calendar: CalendarService, radio: RadioController) {
        self.gate = gate
        self.timing = timing
        self.calendar = calendar
        self.radio = radio
    }

    isolated deinit {
        listenTask?.cancel()
        cardTask?.cancel()
        listener?.cancel()
        if let saved { VoiceListener.restoreSession(saved) }
    }

    // MARK: The switch

    /// Turning the switch on: nil allows it; else the row's line, and the switch stays off.
    func turnOn() async -> String? {
        // A refusal repeated is still a change the row redraws for, so the switch shows off again.
        gate.setNote(nil, for: .voiceQuestions)
        guard LegacySpeech.onDeviceLocale(VoiceQuestion.locale) != nil else { return VoiceText.notEnglish }
        guard await VoiceListener.askMicrophone() else { return VoiceText.permissionsOff }
        guard await LegacySpeech.askPermission() == .allowed else { return VoiceText.permissionsOff }
        return nil
    }

    // MARK: Asking

    /// Ask pressed in `host`'s controls. Nothing while the switch is off or already listening.
    func begin(host: any PlaybackHost) {
        guard gate.isOn(.voiceQuestions), !listening else { return }
        guard VoiceListener.microphoneAllowed, LegacySpeech.permission() == .allowed else {
            switchOff(VoiceText.permissionsOff)
            return
        }
        guard let locale = LegacySpeech.onDeviceLocale(VoiceQuestion.locale),
              let listener = VoiceListener(locale: locale) else {
            switchOff(VoiceText.notEnglish)
            return
        }
        clear()
        turn &+= 1
        let mine = turn
        // The session first: if iOS refuses it, it is already back and nothing else changed.
        guard let saved = try? VoiceListener.listenSession() else { return }
        self.saved = saved
        self.host = host
        self.listener = listener
        // Only a clip that plays (or loads) is stopped: a radio notice on show stays.
        if radio.playing != nil { radio.stop() }
        host.setFeedVolume(0)
        listening = true
        watchRadio(turn: mine)
        do {
            try listener.start(
                onText: { @Sendable [weak self] text in
                    Task { @MainActor [weak self] in self?.partial(text, turn: mine) }
                },
                onStop: { @Sendable [weak self] in
                    Task { @MainActor [weak self] in await self?.stopped(turn: mine) }
                })
        } catch {
            teardown()
            return
        }
        listenTask = Task { [weak self] in
            let until = ContinuousClock.now + .seconds(VoiceQuestion.maxListenSeconds)
            while ContinuousClock.now < until {
                do {
                    try await Task.sleep(for: Self.guardInterval)
                } catch {
                    return
                }
                guard let self, self.turn == mine, self.listening else { return }
                guard self.gate.isOn(.voiceQuestions) else { break }
                // Every tick, whatever `watchRadio` saw: no clip, and the feeds quiet (anything that
                // set them back up, a clip that failed to load included, is undone here).
                self.quietRadio()
            }
            await self?.end()
        }
    }

    /// Ask let go (or the time limit, or the button going): the microphone off, the session and
    /// the feeds' sound back, then the answer at picture time now.
    func end() async {
        guard listening, let listener else { return }
        let mine = turn
        teardown()
        // The words heard so far stay on the card while the final text comes (1.5 s at most).
        let text = await listener.finish()
        guard turn == mine else { return }
        guard gate.isOn(.voiceQuestions) else {
            clear()
            return
        }
        respond(to: text)
    }

    /// The More page's typed question, through the same parser and answers.
    func ask(typed text: String) {
        guard gate.isOn(.voiceQuestions), !listening else { return }
        clear()
        turn &+= 1
        host = nil
        respond(to: text)
    }

    /// The card goes: the question and its answer are dropped.
    func clear() {
        cardTask?.cancel()
        cardTask = nil
        if !heard.isEmpty { heard = "" }
        if answer != nil { answer = nil }
    }

    // MARK: Private

    private func partial(_ text: String, turn mine: Int) {
        guard turn == mine, listening, heard != text else { return }
        heard = text
    }

    /// While listening: a clip the radio starts (the closed phone's Scanner, Rivals) is stopped
    /// at once, before its audio can start (it downloads first), and the feeds go quiet again, so
    /// nothing reaches the microphone for the tick's 250 ms. Observation fires once, before the
    /// change; it is set up again after each one, until listening ends.
    private func watchRadio(turn mine: Int) {
        withObservationTracking {
            _ = radio.playing
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.turn == mine, self.listening else { return }
                self.quietRadio()
                self.watchRadio(turn: mine)
            }
        }
    }

    /// No clip, and the feeds quiet: `stop` sets them back to 1 itself, so they go to 0 after it.
    private func quietRadio() {
        if radio.playing != nil { radio.stop() }
        host?.setFeedVolume(0)
    }

    /// iOS stopped the audio (a call, Siri, a route change): listening ends as if let go.
    private func stopped(turn mine: Int) async {
        guard turn == mine else { return }
        await end()
    }

    /// The one way listening stops: the time limit cancelled, the microphone off, the session back
    /// as it was and the feeds' sound back (1, as after a clip), unless a clip plays: the radio
    /// gives them back when it ends.
    private func teardown() {
        listenTask?.cancel()
        listenTask = nil
        listener?.stop()
        listener = nil
        if let saved {
            VoiceListener.restoreSession(saved)
            self.saved = nil
        }
        if radio.playing == nil { host?.setFeedVolume(1) }
        if listening { listening = false }
    }

    /// The answer at picture time `t` now, from the loaded session (nothing after `t`) and the
    /// calendar snapshot; the card shows it.
    private func respond(to text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let session = timing.loadedSession
        let t = timing.pictureTime
        let favourite = session.flatMap { s in timing.favouriteDriverName.flatMap { Tower.carNumber(forDriver: $0, in: s) } }
        let intent = VoiceQuestion.parse(question, drivers: session?.drivers ?? [:], favourite: favourite)
        let now = Date()
        heard = question
        answer = VoiceAnswer.answer(intent, at: t, session: session, next: calendar.snapshot?.next(after: now),
                                    now: now, timeZone: .current)
        showCard(t: t, path: session?.info.path)
    }

    /// The card for `answerSeconds`; cleared sooner by a seek, picture time going back before `t`,
    /// another session, or the switch going off.
    private func showCard(t: UTCms?, path: String?) {
        cardTask?.cancel()
        let mine = turn
        let generation = host?.seekGeneration
        cardTask = Task { [weak self] in
            let until = ContinuousClock.now + .seconds(VoiceQuestion.answerSeconds)
            while ContinuousClock.now < until {
                do {
                    try await Task.sleep(for: Self.guardInterval)
                } catch {
                    return
                }
                guard let self, self.turn == mine else { return }
                if self.stale(t: t, path: path, generation: generation) { break }
            }
            guard let self, self.turn == mine else { return }
            self.clear()
        }
    }

    private func stale(t: UTCms?, path: String?, generation: Int?) -> Bool {
        guard gate.isOn(.voiceQuestions) else { return true }
        if let generation, host?.seekGeneration != generation { return true }
        if timing.loadedSession?.info.path != path { return true }
        if let t, let now = timing.pictureTime, now < t { return true }
        return false
    }

    /// Permission taken away in iOS Settings, or no on-device English any more: the switch goes
    /// off, and the row says why.
    private func switchOff(_ line: String) {
        gate.setNote(line, for: .voiceQuestions)
        Task { await gate.setOn(.voiceQuestions, false) }
    }
}
