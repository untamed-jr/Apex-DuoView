import AppIntents
import F1TV
import Foundation
import Library
import LiveTiming
import Multiview
import Observation

/// B8-AI Siri and Shortcuts: what each App Intent does in the app (`ShortcutIntents.swift`). Made
/// by `AppModel` (`registered`); an intent reaches it through `perform(_:)`.
///
/// - **Cold launch:** an intent that opens the app can run before the model has made this (or
///   before F1 TV's sign-in has been restored): `perform` waits up to `controllerWait` for it, and
///   an action that needs F1 TV waits up to `signInWait` for the sign-in, else asks to sign in.
/// - **Words:** each action answers with one of `ShortcutText`'s lines, which never name a
///   session's title (F1 TV's can carry a result), a position, a time or anything past the picture.
/// - **Drivers:** each time the timing's status moves, the loaded session's driver list (number and
///   name only, `ShortcutPlan.drivers`) is kept under `features.value.shortcuts.drivers`, so Siri
///   knows the drivers also when nothing plays; App Shortcuts' parameters are refreshed when it
///   changes.
/// - **Switched off:** App Shortcuts can't be taken away at run time, so every intent still shows in
///   Siri and Shortcuts, but does nothing and says the feature is off (`ShortcutText.off`).
@MainActor
final class ShortcutsController {
    /// What an intent asks for.
    enum Action: Equatable {
        case openMultiview
        /// A driver's onboard, by racing number.
        case watchOnboard(String)
        case openBoard
        case showNextSession
    }

    nonisolated static let driversKey = "shortcuts.drivers"
    static let controllerWait: Duration = .seconds(5)
    static let signInWait: Duration = .seconds(10)
    static let poll: Duration = .milliseconds(250)

    /// The one the intents reach; set by `registered`.
    private(set) static weak var current: ShortcutsController?

    let gate: FeatureGate
    private weak var model: AppModel?

    init(gate: FeatureGate, model: AppModel) {
        self.gate = gate
        self.model = model
    }

    /// Made in `AppModel`: "Siri and Shortcuts" in Settings › New in beta 8.
    static func registered(gate: FeatureGate, model: AppModel) -> ShortcutsController {
        let shortcuts = ShortcutsController(gate: gate, model: model)
        gate.register(.shortcuts)
        current = shortcuts
        shortcuts.followDrivers()
        return shortcuts
    }

    // MARK: From an intent

    /// Runs `action` and answers with what Siri says or Shortcuts shows.
    static func perform(_ action: Action) async -> String {
        guard let shortcuts = await waitForCurrent() else { return ShortcutText.signIn }
        return await shortcuts.run(action)
    }

    /// For an intent that starts in the background: with the switch off, `ShortcutText.off` from
    /// there (read from the store, so a launch in the background needs no model); with it on, the
    /// app comes forward (`continueInForeground`, which throws if the person declines) and then
    /// `perform(action)`.
    static func performInForeground(_ intent: some AppIntent, _ action: Action) async throws -> String {
        guard switchOn else { return ShortcutText.off }
        try await intent.continueInForeground(nil, alwaysConfirm: false)
        return await perform(action)
    }

    /// The "Siri and Shortcuts" switch, as stored.
    nonisolated static var switchOn: Bool {
        FeatureSettings(store: UserDefaultsStore()).isOn(.shortcuts)
    }

    /// The controller once the model has made it; nil if it hasn't within `controllerWait`.
    static func waitForCurrent() async -> ShortcutsController? {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: controllerWait)
        while current == nil, clock.now < deadline {
            try? await Task.sleep(for: poll)
        }
        return current
    }

    func run(_ action: Action) async -> String {
        guard gate.isOn(.shortcuts) else { return ShortcutText.off }
        guard let model else { return ShortcutText.signIn }
        switch action {
        case .showNextSession:
            if model.standing.coversRoot { model.standing.close() }
            // As a tapped test reminder: Race Weekend, Settings closed, the Calendar on the weekend
            // under way or next. A player's cover stays over it (closing the viewer's video is not
            // this shortcut's to do): Siri says so.
            model.openFromReminder(weekendKey: "", contentId: 0)
            return model.playback.isPresented || model.multiview.isPresented
                ? ShortcutText.calendarBehindVideo : ShortcutText.openingCalendar
        case .openBoard:
            return await openBoard(model)
        case .openMultiview:
            return await openSession(model)
        case .watchOnboard(let number):
            return await watchOnboard(number, model)
        }
    }

    // MARK: Actions

    /// The latest live session, else the latest to have started: its multiview where the account
    /// has it, else its main feed.
    private func openSession(_ model: AppModel) async -> String {
        guard let account = await signedIn(model) else { return ShortcutText.signIn }
        guard let (item, detail) = await currentSession(model) else { return ShortcutText.noSession }
        if ShortcutPlan.usesMultiview(channelCount: detail.channels.count, accountHasMultiview: account.hasMultiview) {
            if model.standing.coversRoot { model.standing.close() }
            await model.openMultiview(item: item, detail: detail)
            return ShortcutText.openingMultiview
        }
        guard let main = ShortcutPlan.mainFeed(detail.channels) else { return ShortcutText.noSession }
        await play(item, main, model)
        return ShortcutText.openingFeed
    }

    /// The player showing a session switches to the driver's onboard (the multiview places it as
    /// tap-a-car does); with none, the current session's onboard plays in the single-feed player.
    private func watchOnboard(_ number: String, _ model: AppModel) async -> String {
        guard await signedIn(model) != nil else { return ShortcutText.signIn }
        guard let racingNumber = Int(number) else { return ShortcutText.noOnboard }
        let multiview = model.multiview
        if multiview.isPresented || multiview.isInPictureInPicture {
            guard ShortcutPlan.onboard(number, in: multiview.channels) != nil else { return ShortcutText.noOnboard }
            guard multiview.errorText == nil, !multiview.isLoading else { return ShortcutText.playerBusy }
            if multiview.onboardNumber(inSlot: 0) == number { return ShortcutText.onboardShowing }
            // A notice back (no free spot, a stopped onboard): it is shown on screen; Siri says its own.
            return multiview.showOnboard(racingNumber: racingNumber) == nil
                ? ShortcutText.openingOnboard : ShortcutText.couldNotPlace
        }
        let playback = model.playback
        if playback.isPresented || playback.isInPictureInPicture {
            guard playback.errorText == nil, !playback.isLoading, playback.player != nil else {
                return ShortcutText.playerBusy
            }
            if playback.onboard?.number == number { return ShortcutText.onboardShowing }
            return await playback.showOnboard(racingNumber: racingNumber) == nil
                ? ShortcutText.openingOnboard : ShortcutText.noOnboard
        }
        guard let (item, detail) = await currentSession(model) else { return ShortcutText.noSession }
        guard let onboard = ShortcutPlan.onboard(number, in: detail.channels) else { return ShortcutText.noOnboard }
        await play(item, onboard, model)
        return ShortcutText.openingOnboard
    }

    /// The Kitchen Board over the player that shows a session; with none, by itself on the live
    /// session; with nothing live, the Countdown Lamp. A player only in picture in picture holds the
    /// timing: the board waits for it to come back full screen.
    private func openBoard(_ model: AppModel) async -> String {
        if model.multiview.isInPictureInPicture || model.playback.isInPictureInPicture {
            return ShortcutText.boardInPictureInPicture
        }
        if model.multiview.isPresented {
            model.standing.openBoardWithVideo(host: model.multiview)
            return ShortcutText.openingBoard
        }
        if model.playback.isPresented {
            model.standing.openBoardWithVideo(host: model.playback)
            return ShortcutText.openingBoard
        }
        guard await signedIn(model) != nil else { return ShortcutText.signIn }
        let live = (try? await model.catalogue.liveNow()) ?? []
        if let board = RaceWeekendRoom.boardItem(live), !model.timing.attachedToPlayer {
            model.standing.openBoardOnly(board)
            return ShortcutText.openingBoard
        }
        model.standing.openLamp()
        return ShortcutText.openingLamp
    }

    // MARK: Helpers

    /// The session "Open the multiview" opens, with its feeds, titled as the session's page does.
    private func currentSession(_ model: AppModel) async -> (CatalogItem, VideoDetail)? {
        await model.calendar.refresh()
        let live = (try? await model.catalogue.liveNow()) ?? []
        let sessions = (model.calendar.underWay?.1.sessions ?? []) + (model.calendar.latest?.1.sessions ?? [])
        guard var item = ShortcutPlan.session(liveNow: live, sessions: sessions, now: Date()),
            let detail = try? await model.catalogue.video(contentId: item.contentId)
        else { return nil }
        if item.title.isEmpty { item.title = detail.title }
        if item.timingRef == nil { item.timingRef = detail.timingRef }
        return (item, detail)
    }

    /// One feed in the single-feed player: the multiview (and its picture in picture) and any
    /// cover over the rooms go first, and the multiview's stop lands before the new PLAY.
    private func play(_ item: CatalogItem, _ channel: Channel, _ model: AppModel) async {
        if model.standing.coversRoot { model.standing.close() }
        if model.multiview.isPresented || model.multiview.isInPictureInPicture {
            model.multiview.close()
            await model.multiview.waitForStop()
        }
        await model.playback.play(item: item, channel: channel)
    }

    /// The account once signed in; nil if it isn't within `signInWait` (the launch's restore can
    /// still be running when an intent opens the app).
    private func signedIn(_ model: AppModel) async -> Account? {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: Self.signInWait)
        while true {
            if case .signedIn(let account) = model.auth { return account }
            guard clock.now < deadline else { return nil }
            try? await Task.sleep(for: Self.poll)
        }
    }

    // MARK: Drivers

    /// The kept driver list (the last session whose timing loaded); empty before any.
    nonisolated static func keptDrivers() -> [ShortcutDriver] {
        FeatureSettings(store: UserDefaultsStore()).value(driversKey, as: [ShortcutDriver].self) ?? []
    }

    /// Keeps the loaded session's drivers each time the timing's status moves.
    private func followDrivers() {
        guard let timing = model?.timing else { return }
        withObservationTracking {
            _ = timing.status
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.keepDrivers()
                self?.followDrivers()
            }
        }
    }

    private func keepDrivers() {
        guard gate.isOn(.shortcuts), let session = model?.timing.loadedSession else { return }
        let drivers = ShortcutPlan.drivers(session.drivers)
        guard !drivers.isEmpty, drivers != Self.keptDrivers() else { return }
        gate.settings.setValue(drivers, forKey: Self.driversKey)
        DuoShortcuts.updateAppShortcutParameters()
    }
}
