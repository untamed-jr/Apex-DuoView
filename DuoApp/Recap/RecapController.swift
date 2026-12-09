import Foundation
import LiveTiming
import Multiview
import Observation
import SwiftUI

/// The recap (build 32): six cards on the outer screen, once per session, when you close the
/// phone after the picture has passed the session's flag.
///
/// Wiring only. When it plays is DuoCore's `RecapGate`, what it says is `Recap.script`, and which
/// sessions qualify is `Recap.eligible` and `Recap.flagPassed`; this class hands them the inputs
/// and holds the cards while they show.
///
/// - **Inputs:** the posture from the players' views (`postureChanged`), the scene phase and
///   whether a session is watched from the app (`appPhase`), and a loop: a wake every 250 ms, a
///   step every 2 s, while a session is watched or the cards show. A step runs the gate only with
///   a known posture (not `.unknown`), a loaded session and a picture time, so a closing step
///   taken mid-seek or mid-load never uses up the step from open to closed.
/// - **Kept across picture in picture only:** the last posture and the gate (a session is still
///   watched there). A player closing resets both, so the next player's first known step is no
///   transition (`RecapGate`'s rule): a session opened with the phone already closed plays no
///   recap until the phone is opened and closed again.
/// - **Shown and marked only with a recap layer on screen:** the players' overlays count
///   themselves in and out (`overlayAppeared`/`overlayDisappeared`); a recap isn't adopted (except
///   Debug's) or marked shown while none is mounted (picture in picture hides the cover), nor
///   while something covers the player (`coveredInPlayer`, as the vote counts its covers: the
///   Kitchen Board, the vote's sheet, the Prediction Pad, Then and Now, the multiview's editor and
///   question, Mirror Lap's and Gap's pickers). The gate counts a cover as the app not in front:
///   a close after the flag made under it waits and plays once the cover goes, the phone still
///   closed; a close before the flag never plays.
/// - **Eligible** (the gate's `eligible`): "Recap after the flag" on, a race, sprint or
///   qualifying (`Recap.eligible`), not shown for this session (`recapShown`, keyed by the
///   timing session's path), and no recap showing or being built.
/// - **Built** off the main actor, at picture time `t`, from data up to `t` only. The favourite's
///   racing number (`FavouriteNumberCache`) and the transcripts at `t` (path → words, from the
///   radio's rows: only clips published by `t`, never "no words") are read on the main actor
///   first, so the builder gets plain values.
/// - **Adopted** only if nothing moved while it was built: the same session, the same seek count,
///   picture time still at or after `t` and the flag, the phone closed (not for "Play the recap
///   now"), the setting on. The session is marked shown only once the cards are in front.
/// - **The background** (the screen going off as the phone shuts, after the close was seen in the
///   front, or during the build): the cards go back to the first and are held, and no card timer
///   moves them meanwhile. Back in the front within `RecapGate.waitSeconds` they play from the
///   first card and the session is marked shown then; later, they go unmarked.
/// - **While the cards show** (every 250 ms): a changed seek count (`PlaybackHost.seekGeneration`,
///   the convention: the clock can read the old time until the seek lands) drops the radio card at
///   once (the only card read after the flag) and hides the cards (`judging`); after
///   `seekWakes` wakes with a picture time (the companion's two 500 ms seek ticks), picture time
///   before the flag dismisses them, else they show again. A landing bumps the count again and
///   re-arms the wait. Without a seek count, picture time back before the flag dismisses them and
///   back before the radio card's clip drops that card. A new session, the player going, the step
///   from closed to open and the setting going off dismiss them.
/// - **"Play the recap now"** (Debug) skips the gate and the posture, not the flag: nothing
///   without a passed flag at picture time. It doesn't mark the session shown, so the real close
///   can still be tried after it.
@MainActor
@Observable
final class RecapController {
    /// The seek guard while the cards show.
    static let guardInterval: Duration = .milliseconds(250)
    /// A step every this many wakes (every 2 s).
    static let wakesPerStep = 8
    /// After a seek, the cards stay hidden this many wakes with a picture time before picture time
    /// is judged: the companion's two 500 ms seek ticks (`CompanionController.seekTicks`).
    static let seekWakes = 4

    private(set) var cards: [RecapCard] = []
    private(set) var index = 0
    /// The viewer's pause (a tap).
    private(set) var paused = false
    /// The system's hold: the app went to the background with the cards up. Cleared only when it
    /// comes back (`resume`); the viewer's pause is left as it was.
    private(set) var held = false
    /// A seek while the cards show: they are hidden until picture time is judged against the flag.
    private(set) var judging = false
    /// The radio card's words: its clip's transcript at the picture time it was built at.
    private(set) var radioText: String?
    /// "Recap after the flag", mirrored: the settings aren't observed.
    private(set) var recapOn: Bool

    var isShowing: Bool { !cards.isEmpty }

    /// The transcripts at picture time `t`, by clip path (only clips published by `t`, with words).
    /// Set by `AppModel` from the radio; empty without it.
    @ObservationIgnored var transcripts: @MainActor (UTCms) -> [String: String] = { _ in [:] }

    @ObservationIgnored private let settings: BetweenRacesSettings
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private var gate = RecapGate()
    @ObservationIgnored private var favourites = FavouriteNumberCache()
    @ObservationIgnored private var loopTask: Task<Void, Never>?
    @ObservationIgnored private var wakes = 0
    /// The last posture a player reported; nil until one has.
    @ObservationIgnored private var posture: Posture?
    /// The app is in the front. `.inactive` (a passing banner, the app switcher) leaves it as it was.
    @ObservationIgnored private var foreground = true
    /// A session is watched: a player's cover shows, or its picture in picture.
    @ObservationIgnored private var watching = false
    /// The recap being built: its session, seek count and picture time; nil while none is.
    @ObservationIgnored private var building: BuildKey?
    /// Bumped by every build and dismissal: a late build is dropped.
    @ObservationIgnored private var buildToken = 0
    /// What the showing cards were built for: the session's path, its flag and the radio card's
    /// clip time.
    @ObservationIgnored private var shownPath: String?
    @ObservationIgnored private var shownFlag: UTCms?
    @ObservationIgnored private var radioUtc: UTCms?
    /// The session to mark shown once the cards are in front; nil once marked, and for Debug.
    @ObservationIgnored private var unmarked: String?
    /// When the app last went to the background; nil in the front.
    @ObservationIgnored private var backgroundSince: Date?
    /// The seek count the showing cards were last judged at (`hostSeekGeneration`).
    @ObservationIgnored private var shownGeneration: Int?
    /// Wakes with a picture time left before a seek is judged.
    @ObservationIgnored private var seekWakesLeft = 0
    /// Recap overlays mounted in the players (a cover on screen).
    @ObservationIgnored private var overlays = 0
    /// Something is over the player the recap would show in (`setCoveredInPlayer`).
    @ObservationIgnored private(set) var coveredInPlayer = false

    private struct BuildKey {
        var path: String
        var generation: Int?
        var t: UTCms
        /// Debug's "Play the recap now": no posture check, and the session isn't marked shown.
        var forced: Bool
    }

    init(settings: BetweenRacesSettings, timing: TimingController) {
        self.settings = settings
        self.timing = timing
        recapOn = settings.recapAfterFlag
    }

    isolated deinit {
        loopTask?.cancel()
    }

    // MARK: Inputs

    /// The scene phase changed, or what is watched did (a player's cover or its picture in
    /// picture). Not watching stops the loop and dismisses the cards; the gate and the last
    /// posture are kept.
    func appPhase(_ phase: ScenePhase, watching: Bool) {
        switch phase {
        case .active:
            foreground = true
            resume()
            backgroundSince = nil
        case .background:
            foreground = false
            if backgroundSince == nil { backgroundSince = Date() }
            hold()
        default: break
        }
        self.watching = watching
        guard watching else {
            stop()
            return
        }
        startLoop()
        if let posture { step(posture: posture, foreground: foreground) }
    }

    /// A player's recap overlay came on screen: cards adopted while none was can be marked now.
    func overlayAppeared() {
        overlays += 1
        markShown()
    }

    /// A player's recap overlay went (its cover closed, or picture in picture hid it).
    func overlayDisappeared() {
        overlays = max(overlays - 1, 0)
    }

    /// Something came over the player or went (set by the player, as `VoteController`'s is): the
    /// Kitchen Board over it, the vote's sheet, a sheet, alert or picker of the player's own. No
    /// recap is adopted or marked shown under it; cards adopted before it can be marked once it goes.
    func setCoveredInPlayer(_ covered: Bool) {
        guard coveredInPlayer != covered else { return }
        coveredInPlayer = covered
        if !covered { markShown() }
    }

    /// A player's view saw the posture change (or appeared). The step from closed to open
    /// dismisses the cards.
    func postureChanged(_ next: Posture) {
        if isShowing, posture == .closed, next != .closed { dismiss() }
        step(posture: next, foreground: foreground)
    }

    /// One step: the gate, with the posture and the scene phase, and on its yes the build. Called
    /// on posture and scene-phase changes and every 2 s while a session is watched.
    func step(posture next: Posture, foreground front: Bool) {
        posture = next
        foreground = front
        guard watching else { return }
        startLoop()
        // The gate only with what it needs to judge: a known posture, a recap layer on screen, a
        // session and a picture time. A cover over the player counts as not in front, so the gate
        // still sees every close (a phone closed under a cover before the flag never plays) and
        // holds a close made under a cover after the flag until the cover goes.
        guard next != .unknown, overlays > 0, let session = timing.loadedSession,
            let t = timing.pictureTime
        else { return }
        let path = session.info.path
        let eligible =
            recapOn && Recap.eligible(session) && !settings.recapShown(sessionKey: path)
            && !isShowing && building == nil
        let passed = flagPassed(at: t, session: session)
        if gate.step(
            closed: next == .closed, foreground: front && !coveredInPlayer, flagPassed: passed, eligible: eligible,
            now: Date())
        {
            build(session: session, t: t, forced: false)
        }
    }

    // MARK: The cards

    /// The next card; past the last, the recap ends. Nothing in the background: a card timer that
    /// outlives the app's going away never runs the cards out unseen.
    func next() {
        guard isShowing, foreground else { return }
        if index + 1 < cards.count {
            index += 1
            if paused { paused = false }
        } else {
            dismiss()
        }
    }

    func togglePause() {
        guard isShowing else { return }
        paused.toggle()
    }

    /// Ends the recap (the closed Picture page shows), and drops a build under way. `afterSeek`:
    /// ended by a seek's own pass (the radio card was the last), so `judging` stays up for that
    /// pass and the cards go with no fade; the next wake lowers it.
    func dismiss(afterSeek: Bool = false) {
        buildToken &+= 1
        building = nil
        shownPath = nil
        shownFlag = nil
        radioUtc = nil
        unmarked = nil
        shownGeneration = nil
        seekWakesLeft = 0
        if !cards.isEmpty { cards = [] }
        if index != 0 { index = 0 }
        if paused { paused = false }
        if held { held = false }
        if !afterSeek, judging { judging = false }
        if radioText != nil { radioText = nil }
    }

    /// The app went to the background with the cards up (the screen going off as the phone shut,
    /// or another app): back to the first card, held, so none runs out unseen.
    private func hold() {
        guard isShowing else { return }
        if index != 0 { index = 0 }
        if !held { held = true }
    }

    /// Back in the front (also after a banner or Control Centre, which never held them): held
    /// cards play from the first if the app was away no longer than a pending recap waits
    /// (`RecapGate.waitSeconds`), and the session is marked shown then; longer, they go. Only the
    /// hold is cleared: the viewer's pause stays.
    private func resume() {
        guard isShowing else { return }
        if held {
            // Away too long, or the phone opened meanwhile (Debug's cards wait for a close).
            if let since = backgroundSince, Date().timeIntervalSince(since) > RecapGate.waitSeconds {
                dismiss()
                return
            }
            if unmarked != nil, posture != .closed {
                dismiss()
                return
            }
            held = false
        }
        markShown()
    }

    /// Marks the session's recap shown once its cards are in front: in the foreground, not held,
    /// with a recap overlay mounted and nothing over the player. Never for Debug.
    private func markShown() {
        guard let path = unmarked, isShowing, foreground, !held, overlays > 0, !coveredInPlayer else { return }
        unmarked = nil
        settings.setRecapShown(sessionKey: path)
    }

    /// Debug's "Play the recap now": past the gate and the posture, never past the flag. Nothing
    /// without a session whose flag picture time has reached.
    func playNow() {
        guard !isShowing, building == nil, let session = timing.loadedSession, let t = timing.pictureTime,
            flagPassed(at: t, session: session)
        else { return }
        startLoop()
        build(session: session, t: t, forced: true)
    }

    // MARK: Settings

    /// "Recap after the flag": off dismisses the cards at once.
    func setRecapOn(_ on: Bool) {
        settings.recapAfterFlag = on
        if recapOn != on { recapOn = on }
        if !on { dismiss() }
    }

    // MARK: Building

    /// Picture time `t` has reached the session's flag, with the timing in hand (not hidden while
    /// a live session catches up).
    private func flagPassed(at t: UTCms, session: LoadedSession) -> Bool {
        timing.hasTiming && !timing.timingHidden && Recap.flagPassed(at: t, session: session)
    }

    /// Builds the cards at `t` off the main actor, from plain values read here.
    private func build(session: LoadedSession, t: UTCms, forced: Bool) {
        let key = BuildKey(path: session.info.path, generation: timing.hostSeekGeneration, t: t, forced: forced)
        let favourite = favourites.number(
            in: session, name: timing.favouriteDriverName,
            revision: timing.sessionRevision)
        let texts = transcripts(t)
        buildToken &+= 1
        let mine = buildToken
        building = key
        Task { [weak self] in
            let made = await RecapController.script(at: t, session: session, favourite: favourite, transcripts: texts)
            guard let self, self.buildToken == mine else { return }
            self.building = nil
            self.adopt(made, key: key, texts: texts)
        }
    }

    /// The transcripts at picture time `t`, by clip path, from the radio's rows: only clips
    /// published by `t` (the rows can be cut later, with "Show the whole race" on), and only
    /// words, never "no words recognised". The rows carry none with Transcripts off.
    nonisolated static func transcripts(in rows: [RadioRowModel], session: LoadedSession, at t: UTCms) -> [String:
        String]
    {
        let visible = Set(session.radio.visible(at: t).map(\.path))
        var texts: [String: String] = [:]
        for row in rows where visible.contains(row.path) {
            if case .text(let words) = row.transcript { texts[row.path] = words }
        }
        return texts
    }

    @concurrent
    nonisolated static func script(
        at t: UTCms, session: LoadedSession, favourite: String?,
        transcripts: [String: String]
    ) async -> [RecapCard] {
        Recap.script(
            at: t, session: session, favourite: favourite,
            hasTranscript: { transcripts[$0.path] != nil })
    }

    /// Shows the cards if nothing moved while they were built, and only then marks the session
    /// shown (not for "Play the recap now"). With the app gone to the background meanwhile, they
    /// are held on the first card and marked when it comes back (`resume`).
    private func adopt(_ made: [RecapCard], key: BuildKey, texts: [String: String]) {
        guard !made.isEmpty, !isShowing, watching, recapOn || key.forced,
            let session = timing.loadedSession, session.info.path == key.path,
            timing.hostSeekGeneration == key.generation,
            let now = timing.pictureTime, key.t <= now, flagPassed(at: now, session: session),
            let flag = SessionFlag.time(session),
            key.forced || (posture == .closed && overlays > 0 && !coveredInPlayer)
        else { return }
        if !key.forced, settings.recapShown(sessionKey: key.path) { return }
        var radio: (utc: UTCms, text: String?)?
        for card in made {
            if case .radio(let clip, _) = card { radio = (clip.utc, texts[clip.path]) }
        }
        shownPath = key.path
        shownFlag = flag
        radioUtc = radio?.utc
        radioText = radio?.text
        shownGeneration = key.generation
        seekWakesLeft = 0
        judging = false
        index = 0
        paused = false
        held = !foreground
        cards = made
        unmarked = key.forced ? nil : key.path
        markShown()
    }

    // MARK: The loop

    private func startLoop() {
        guard loopTask == nil else { return }
        wakes = 0
        loopTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: RecapController.guardInterval)
                } catch {
                    return
                }
                self?.wake()
            }
        }
    }

    /// Stops the loop and dismisses the cards: nothing is watched (the player closed; picture in
    /// picture still counts as watched). The gate and the last posture start afresh, so the next
    /// player's first step is no transition.
    private func stop() {
        loopTask?.cancel()
        loopTask = nil
        dismiss()
        gate = RecapGate()
        posture = nil
        coveredInPlayer = false
    }

    /// Every 250 ms: the guard while the cards show, and a step every eighth wake.
    private func wake() {
        guard watching else {
            stop()
            return
        }
        wakes &+= 1
        if isShowing {
            guardShowing()
        } else if judging {
            // A seek's dismissal a wake ago: nothing shows now, so the flag goes.
            judging = false
        }
        if wakes % Self.wakesPerStep == 0, let posture { step(posture: posture, foreground: foreground) }
    }

    /// The cards never show a moment the picture hasn't reached. A changed seek count drops the
    /// radio card and hides the cards at once, then waits `seekWakes` wakes with a picture time
    /// (the clock can read the old time until the seek lands; the landing bumps the count again
    /// and re-arms the wait) before judging. Picture time before the flag dismisses them; before
    /// the radio card's clip drops that card. A new session or the player going dismisses them.
    /// With no picture time the judgement waits for one.
    private func guardShowing() {
        guard let session = timing.loadedSession, session.info.path == shownPath, timing.attachedToPlayer else {
            dismiss()
            return
        }
        let generation = timing.hostSeekGeneration
        if generation != shownGeneration {
            shownGeneration = generation
            seekWakesLeft = Self.seekWakes
            // Hidden first, so whatever goes on this pass goes with no fade: the radio card, and
            // the whole recap when that card was its last.
            if !judging { judging = true }
            dropRadioCard(afterSeek: true)
            guard isShowing else { return }
        }
        guard let t = timing.pictureTime else { return }
        if seekWakesLeft > 0 {
            seekWakesLeft -= 1
            guard seekWakesLeft == 0 else { return }
        }
        if let flag = shownFlag, t < flag {
            dismiss()
            return
        }
        if let utc = radioUtc, t < utc { dropRadioCard() }
        if isShowing, judging { judging = false }
    }

    /// Takes the radio card out; past the last card, the recap ends (`afterSeek`: on a seek's pass,
    /// see `dismiss(afterSeek:)`).
    private func dropRadioCard(afterSeek: Bool = false) {
        radioUtc = nil
        radioText = nil
        guard let at = cards.firstIndex(where: { if case .radio = $0 { return true } else { return false } }) else {
            return
        }
        var kept = cards
        kept.remove(at: at)
        if kept.isEmpty || index >= kept.count {
            dismiss(afterSeek: afterSeek)
            return
        }
        if at < index { index -= 1 }
        cards = kept
    }
}
