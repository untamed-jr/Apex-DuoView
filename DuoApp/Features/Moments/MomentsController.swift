import F1TV
import Foundation
import Library
import LiveTiming
import Multiview
import Observation

/// B8-MOM My moments: marks the picture's time in the session that plays, keeps it on this iPhone
/// (`MomentStore`), and jumps every feed back to it. Made by `AppModel` (`registered`); the
/// multiview's top bar shows its "Moments" chip and sheet, the session's page its list, and the
/// "Mark a moment" intent calls `mark`.
///
/// - **Mark** reads the timing's clock once: picture time and the main feed's seconds from the same
///   reading, and the lap and time into the session at that picture time only
///   (`MomentRules.moment`). Without timing, a replay is marked by the main feed's position; a
///   live feed without timing can't be marked (`MomentRules.canMark`).
/// - **Jump** (a tapped moment): the player showing that session moves to it through its own jump
///   to picture time (every feed of the multiview together), else, without picture time, by
///   seconds. From the session's page, with nothing showing that session, the page opens it and
///   hands the moment to `expect`: it jumps once the session's clock reads, within
///   `pendingWindow`, and is dropped if another session shows for `otherSessionGrace` or the
///   switch goes off.
/// - With the switch off: no chip, no list, no mark; a pending jump is dropped.
@MainActor
@Observable
final class MomentsController {
    /// How long a moment opened from the session's page waits for its session's clock.
    static let pendingWindow: Duration = .seconds(60)
    static let pendingPoll: Duration = .milliseconds(250)
    /// Another session showing this long drops a pending moment (the one before can still show for
    /// a moment, in picture in picture, as the new one opens).
    static let otherSessionGrace: Duration = .seconds(3)

    /// The one the views and the intents reach; set by `registered`.
    private(set) static weak var current: MomentsController?

    /// Bumped by every mark, rename and delete: the lists read it.
    private(set) var revision = 0
    /// The multiview's "My moments" sheet is up.
    var sheetShown = false

    @ObservationIgnored let gate: FeatureGate
    @ObservationIgnored private let store: MomentStore
    @ObservationIgnored private let timing: TimingController
    @ObservationIgnored private weak var multiview: MultiviewController?
    @ObservationIgnored private weak var playback: PlayerController?
    @ObservationIgnored private var pendingTask: Task<Void, Never>?

    init(
        gate: FeatureGate, store: MomentStore, timing: TimingController, multiview: MultiviewController,
        playback: PlayerController
    ) {
        self.gate = gate
        self.store = store
        self.timing = timing
        self.multiview = multiview
        self.playback = playback
    }

    isolated deinit {
        pendingTask?.cancel()
    }

    /// Made in `AppModel`: "My moments" in Settings › New in beta 8.
    static func registered(
        gate: FeatureGate, store: any KeyValueStore, timing: TimingController, multiview: MultiviewController,
        playback: PlayerController
    ) -> MomentsController {
        let moments = MomentsController(
            gate: gate, store: MomentStore(store: store), timing: timing, multiview: multiview, playback: playback)
        gate.register(.moments)
        gate.onChange(.moments) { [weak moments] on in
            guard !on, let moments else { return }
            moments.pendingTask?.cancel()
            moments.pendingTask = nil
            moments.sheetShown = false
        }
        current = moments
        return moments
    }

    var isOn: Bool { gate.isOn(.moments) }

    // MARK: What plays

    /// The session showing now and the player showing it: the multiview, else the single feed.
    private var showing: (item: CatalogItem, multiview: Bool)? {
        if let multiview, multiview.isPresented || multiview.isInPictureInPicture, let item = multiview.sessionItem {
            return (item, true)
        }
        if let playback, playback.isPresented || playback.isInPictureInPicture, let item = playback.sessionItem {
            return (item, false)
        }
        return nil
    }

    /// The content ID of the session showing now; nil with none.
    var showingContentId: Int? { showing?.item.contentId }

    /// How far the viewer has watched `contentId`, for `MomentRules.reached`: the picture's time and
    /// the main feed's position now while a player shows it (one clock reading; no position for a
    /// live feed), else where the viewer left off (`left`, its resume bookmark; nil: nothing
    /// watched). Read at each draw: a backward seek hides a note again at the next one.
    func watched(contentId: Int, leftOff left: Double?) -> (pictureT: UTCms?, position: Double?) {
        guard let showing, showing.item.contentId == contentId else { return (nil, left) }
        let reading = timing.attachedToPlayer && timing.hasTiming ? timing.clockReading : nil
        let isLive = showing.multiview ? (multiview?.isLive ?? false) : (playback?.transport.isLive ?? false)
        let position = isLive ? nil : (reading?.playerSeconds ?? position(multiview: showing.multiview))
        return (reading?.t, position.flatMap { $0.isFinite ? $0 : nil })
    }

    // MARK: Moments

    func moments(contentId: Int) -> [Moment] {
        _ = revision
        return store.moments(contentId: contentId)
    }

    enum MarkOutcome: Equatable {
        case marked(Moment)
        /// The switch is off.
        case off
        case nothingPlaying
        /// No picture time yet (and a live feed without timing).
        case notYet
        /// The session already has `MomentRules.perSession`.
        case full
    }

    /// Marks the picture's time in the session that shows, with an optional note.
    @discardableResult
    func mark(note: String = "") -> MarkOutcome {
        guard isOn else { return .off }
        guard let showing else { return .nothingPlaying }
        let reading = timing.attachedToPlayer && timing.hasTiming ? timing.clockReading : nil
        let isLive = showing.multiview ? (multiview?.isLive ?? false) : (playback?.transport.isLive ?? false)
        guard MomentRules.canMark(hasPictureTime: reading != nil, isLive: isLive) else { return .notYet }
        let seconds = reading?.playerSeconds ?? position(multiview: showing.multiview)
        guard seconds.isFinite else { return .notYet }
        let moment = MomentRules.moment(
            id: UUID().uuidString, contentId: showing.item.contentId, t: reading?.t, seconds: seconds,
            session: reading == nil ? nil : timing.loadedSession, note: note, isLive: isLive)
        guard store.add(moment) else { return .full }
        revision &+= 1
        return .marked(moment)
    }

    func rename(_ moment: Moment, note: String) {
        store.rename(id: moment.id, contentId: moment.contentId, note: note)
        revision &+= 1
    }

    func delete(_ moment: Moment) {
        store.delete(id: moment.id, contentId: moment.contentId)
        revision &+= 1
    }

    // MARK: Jumps

    /// A tapped moment: the player showing its session jumps to it. False when nothing showing
    /// that session moved (the session's page then opens it and calls `expect`).
    @discardableResult
    func jump(to moment: Moment) -> Bool {
        guard isOn, let showing, showing.item.contentId == moment.contentId else { return false }
        pendingTask?.cancel()
        pendingTask = nil
        // Seconds only for a moment without picture time, or a session with no timing: while the
        // timing loads, the feed's seconds can name another picture time (a live window, a swap).
        return move(to: moment, multiview: showing.multiview, allowSeconds: moment.t == nil || !timing.showsData)
    }

    /// The session's page opened `moment`'s session: jump once its clock reads.
    func expect(_ moment: Moment) {
        pendingTask?.cancel()
        pendingTask = Task { [weak self] in
            let clock = ContinuousClock()
            let deadline = clock.now.advanced(by: MomentsController.pendingWindow)
            var otherSince: ContinuousClock.Instant?
            while clock.now < deadline {
                do {
                    try await Task.sleep(for: MomentsController.pendingPoll)
                } catch {
                    return
                }
                guard let self, self.isOn else { return }
                guard let showing = self.showing else { continue }
                // Another session shows for `otherSessionGrace`: the moment is no longer wanted.
                guard showing.item.contentId == moment.contentId else {
                    let since = otherSince ?? clock.now
                    otherSince = since
                    if clock.now - since >= MomentsController.otherSessionGrace {
                        self.pendingTask = nil
                        return
                    }
                    continue
                }
                otherSince = nil
                // With picture time, wait for the session's clock; seconds only for a moment that
                // has none, or once the timing said the session has none.
                let noTiming = !self.timing.showsData
                if self.move(to: moment, multiview: showing.multiview, allowSeconds: moment.t == nil || noTiming) {
                    self.pendingTask = nil
                    return
                }
            }
            self?.pendingTask = nil
        }
    }

    /// Moves the player to `moment`: by picture time when it has one and the clock reads, else by
    /// the feed's seconds when allowed. True when a seek went out.
    private func move(to moment: Moment, multiview inMultiview: Bool, allowSeconds: Bool) -> Bool {
        if let t = moment.t, timing.attachedToPlayer, timing.clockReading != nil {
            if inMultiview, let multiview { return multiview.jump(toPictureTime: t) }
            if !inMultiview, let playback { return playback.jump(toPictureTime: t) }
        }
        guard allowSeconds else { return false }
        if inMultiview, let multiview {
            let before = multiview.seekGeneration
            multiview.seek(toSeconds: moment.seconds)
            return multiview.seekGeneration != before
        }
        if !inMultiview, let playback, playback.transport.timeline != nil {
            let before = playback.seekGeneration
            playback.seek(toSeconds: moment.seconds)
            return playback.seekGeneration != before
        }
        return false
    }

    private func position(multiview inMultiview: Bool) -> Double {
        inMultiview ? (multiview?.position ?? .nan) : (playback?.transport.position ?? .nan)
    }
}
