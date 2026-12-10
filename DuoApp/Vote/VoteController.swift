import F1TV
import Foundation
import LiveTiming
import Multiview
import Observation

/// Driver of the Day (build 33): a small note near the end of a live Grand Prix, and F1's vote page
/// in a sheet when "Vote" is tapped.
///
/// Wiring only. When the note is offered is DuoCore's `DriverOfTheDay.shouldOffer` (a live Grand
/// Prix, 6 laps to go or within 15 minutes of the flag, the reminder on, once per race); this class
/// hands it the inputs at picture time and holds the note while it shows.
///
/// - **Ticks:** the players' `driverOfTheDay` layer calls `tick(item:onScreen:)` every 5 s while a
///   player shows, and every 250 ms while the note shows (the seek guard).
/// - **An offer** reads the header's lap and total at picture time `t` only, and the session's flag
///   time (`SessionFlag.time`, which `shouldOffer` counts only once `t` has reached it). It needs a
///   player attached to the timing with the timing in hand (not hidden while a live session catches
///   up), the timing and the item live, and the note able to be seen (`onScreen`: the app in the
///   front, not in picture in picture, nothing over the player: the Kitchen Board, the recap, the
///   vote's sheet, or a sheet or alert of the player's own, `coveredInPlayer`). It needs the same
///   seek count (`PlaybackHost.seekGeneration`) as the tick before: the clock can read the old time
///   until a seek lands, so a tick after a seek waits for the next.
/// - **Shown:** only then are `voteAskedFor` (the item's content id) and `voteSeen` written;
///   `first` is whether the note was never seen before (it then offers "Don't ask again").
/// - **While the note shows** (every 250 ms): a changed seek count hides it at once (`judging`);
///   `seekWakes` wakes later, picture time is judged with the same rule (`shouldOffer` with no note
///   open and nothing asked yet: the window alone). Out of the window, the note goes, and the race
///   stays asked for: no second note. In it, the note shows again. Without a seek, picture time out
///   of the window (back before the last laps, or past the flag's 15 minutes) ends it too. Another
///   item, no item, the player attached no more or the reminder going off end it.
/// - **Debug's note** (`debugShow`) shows in the next player on screen, past every rule, and writes
///   nothing (its "Don't ask again" only closes it); it goes with its buttons or with the player it
///   showed in.
/// - **Covered while up:** a note already showing stays when something comes over the player (by
///   design, as under the Kitchen Board); only a new offer waits.
@MainActor
@Observable
final class VoteController {
    /// A tick while no note shows.
    static let tickInterval: Duration = .seconds(5)
    /// The seek guard while the note shows.
    static let guardInterval: Duration = .milliseconds(250)
    /// After a seek, the note stays hidden this many guard wakes with a picture time before picture
    /// time is judged: the companion's two 500 ms seek ticks, as the recap waits.
    static let seekWakes = 4

    /// The note is up (hidden meanwhile while a seek is judged: `judging`).
    private(set) var noteShown = false
    /// The first note ever: it also offers "Don't ask again".
    private(set) var first = false
    /// F1's vote page in its sheet.
    var sheetShown = false
    /// A seek while the note shows: hidden until picture time is judged.
    private(set) var judging = false
    /// "Driver of the Day reminder", mirrored: the settings aren't observed.
    private(set) var reminderOn: Bool

    /// A sheet or alert of the player's own is up over it (the Prediction Pad, Then and Now, the
    /// feeds editor, the "fewer feeds" question): no note is offered under it. Set by the player.
    private(set) var coveredInPlayer = false

    /// The note on screen: up, and not hidden for a seek.
    var noteVisible: Bool { noteShown && !judging }

    /// How long the players' note layer waits before its next tick.
    var interval: Duration { noteShown ? Self.guardInterval : Self.tickInterval }

    @ObservationIgnored private let settings: BetweenRacesSettings
    @ObservationIgnored private let timing: TimingController
    /// The content the note shows for; nil for Debug's.
    @ObservationIgnored private var shownFor: Int?
    /// Debug's note: no rule judges it.
    @ObservationIgnored private var debug = false
    /// Debug's note has been in a player (a tick came while it was up).
    @ObservationIgnored private var debugSeen = false
    /// The seek count at the last tick, and whether there was one since the player came.
    @ObservationIgnored private var lastGeneration: Int?
    @ObservationIgnored private var ticked = false
    /// The seek count the showing note was last judged at.
    @ObservationIgnored private var shownGeneration: Int?
    /// Guard wakes with a picture time left before a seek is judged.
    @ObservationIgnored private var seekWakesLeft = 0

    init(settings: BetweenRacesSettings, timing: TimingController) {
        self.settings = settings
        self.timing = timing
        reminderOn = settings.voteReminder
    }

    // MARK: Ticks

    /// One tick from the player on screen: `item` is the session it shows (nil for none), and
    /// `onScreen` whether a note would be seen there now. With the note up it is the seek guard;
    /// without, the offer.
    func tick(item: CatalogItem?, onScreen: Bool = true) {
        let generation = timing.hostSeekGeneration
        // A seek since the last tick: this tick's picture time may still be the old one.
        let settled = ticked && generation == lastGeneration
        ticked = true
        lastGeneration = generation
        if noteShown {
            guardNote(item: item, generation: generation)
            return
        }
        guard settled, onScreen, reminderOn, let item, timing.isLiveContent, timing.attachedToPlayer,
            timing.hasTiming, !timing.timingHidden,
            let session = timing.loadedSession, let t = timing.pictureTime,
            offered(item: item, session: session, at: t, noteOpen: false, askedFor: settings.voteAskedFor)
        else { return }
        if SpoilerFocusController.holding { return } // B8-FOC hook: a Focus holds spoilers
        show(for: item.contentId, generation: generation)
    }

    /// The player went (its cover closed, or picture in picture hid it): the note and the sheet go
    /// with it. Debug's note waiting for a player stays.
    func playerGone() {
        ticked = false
        lastGeneration = nil
        if sheetShown { sheetShown = false }
        if coveredInPlayer { coveredInPlayer = false }
        if !debug || debugSeen { dismiss() }
    }

    /// The player's own sheets and alerts came or went (`coveredInPlayer`).
    func setCoveredInPlayer(_ covered: Bool) {
        if coveredInPlayer != covered { coveredInPlayer = covered }
    }

    // MARK: The note

    /// "Vote": F1's page in its sheet, and the note goes.
    func vote() {
        dismiss()
        sheetShown = true
    }

    /// "Not now": the note goes. The race stays asked for.
    func notNow() {
        dismiss()
    }

    /// "Don't ask again": the reminder goes off, and the note with it. On Debug's note it only
    /// closes the note, so Debug writes nothing.
    func dontAskAgain() {
        if debug {
            dismiss()
            return
        }
        setReminderOn(false)
    }

    /// Settings › Debug › "Show the Driver of the Day note": the note with all its buttons, in the
    /// next player on screen, past every rule. It writes nothing.
    func debugShow() {
        dismiss()
        debug = true
        first = true
        noteShown = true
    }

    // MARK: Settings

    /// "Driver of the Day reminder": off ends a note showing.
    func setReminderOn(_ on: Bool) {
        settings.voteReminder = on
        if reminderOn != on { reminderOn = on }
        if !on { dismiss() }
    }

    // MARK: Private

    /// DuoCore's rule at picture time `t`: the header's lap and total at `t`, the session's flag
    /// time (counted only once `t` has reached it).
    private func offered(
        item: CatalogItem, session: LoadedSession, at t: UTCms, noteOpen: Bool,
        askedFor: Int?
    ) -> Bool {
        let header = session.header.at(t)
        return DriverOfTheDay.shouldOffer(
            isLive: item.isLive, isGrandPrix: DriverOfTheDay.isGrandPrix(session.info), lap: header.lap,
            totalLaps: header.totalLaps, flagAt: SessionFlag.time(session), pictureTime: t, now: Date(),
            settingOn: reminderOn, noteOpen: noteOpen, askedFor: askedFor, contentId: item.contentId)
    }

    /// The note comes up for `contentId`, and only now is the race marked asked for.
    private func show(for contentId: Int, generation: Int?) {
        first = !settings.voteSeen
        settings.voteAskedFor = contentId
        settings.voteSeen = true
        shownFor = contentId
        shownGeneration = generation
        seekWakesLeft = 0
        debug = false
        debugSeen = false
        if judging { judging = false }
        noteShown = true
    }

    /// Every 250 ms while the note shows. A changed seek count hides it at once and waits
    /// `seekWakes` wakes with a picture time (a landing bumps the count again and re-arms the
    /// wait); then picture time out of the window ends it, else it shows again. Without the timing
    /// in hand it stays hidden until it is back.
    private func guardNote(item: CatalogItem?, generation: Int?) {
        if debug {
            debugSeen = true
            return
        }
        guard reminderOn, let item, item.contentId == shownFor, timing.attachedToPlayer else {
            dismiss()
            return
        }
        if generation != shownGeneration {
            shownGeneration = generation
            seekWakesLeft = Self.seekWakes
            if !judging { judging = true }
        }
        guard timing.hasTiming, !timing.timingHidden, let session = timing.loadedSession,
            let t = timing.pictureTime
        else {
            if !judging { judging = true }
            return
        }
        if seekWakesLeft > 0 {
            seekWakesLeft -= 1
            guard seekWakesLeft == 0 else { return }
        }
        // The window alone: no note open, nothing asked for yet.
        guard offered(item: item, session: session, at: t, noteOpen: false, askedFor: nil) else {
            dismiss()
            return
        }
        if judging { judging = false }
    }

    private func dismiss() {
        shownFor = nil
        shownGeneration = nil
        seekWakesLeft = 0
        debug = false
        debugSeen = false
        if judging { judging = false }
        if noteShown { noteShown = false }
    }
}
