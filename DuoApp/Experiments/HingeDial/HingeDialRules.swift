import Multiview

/// E24 Hinge dial: the overlay's decisions, apart from SwiftUI (as `BookModels` is for the mixer).
/// The stops and their layouts are DuoCore's (`HingeDial`, `HingeDialLayouts`); this is when the
/// dial works, which layout a stop may set on this screen, and what counts as the viewer's own pick.
enum HingeDialRules {
    /// One look: the layout area the tiles use (`MultiviewLayoutInput`: the posture, its fold, its
    /// size), the multiview's feed count and timing, Settings' "Hinge mixer", whether Then and Now's
    /// pane holds the layout, and the hinge angle.
    struct Reading: Equatable {
        var input: MultiviewLayoutInput
        var feedCount: Int
        var hasTiming: Bool
        var mixerOn: Bool
        var thenAndNow: Bool
        var angle: Double?

        /// What the layout choice is stored under (`MultiviewController.layoutOption`).
        var key: Key {
            Key(posture: input.posture, feedCount: feedCount, hasTiming: hasTiming)
        }
    }

    /// A layout choice's posture and feed count, and whether timing is in.
    struct Key: Equatable {
        var posture: Multiview.Posture
        var feedCount: Int
        var hasTiming: Bool
    }

    /// The layout showing under a key; nil while the dial isn't working (never compared).
    struct Shown: Equatable {
        var key: Key
        var option: String?
    }

    /// The dial works in book or laptop (the posture the tiles really use), with Settings' "Hinge
    /// mixer" off (both read the hinge, so they never run together), not while Then and Now's pane
    /// holds the layout (⟳ is hidden then too), and when its stops have layouts here: timing in,
    /// at most four feeds. Idle, it stays in place: a ⟳ pause outlasts Then and Now.
    static func active(_ r: Reading) -> Bool {
        guard !r.mixerOn, !r.thenAndNow, r.input.posture == .book || r.input.posture == .laptop else { return false }
        return HingeDialLayouts.optionID(stop: .both, posture: r.input.posture, feedCount: r.feedCount,
                                         hasTiming: r.hasTiming) != nil
    }

    /// The Experiments row's live note (registered in `AppModel`): with the hinge mixer on the dial
    /// does nothing, and says so.
    static func note(mixerOn: Bool) -> String? {
        mixerOn ? HingeDialText.mixerOn : nil
    }

    /// The layout a stop sets: its option when it fits this screen, checked against the options
    /// that fit with and without timing together (laptop with one feed: Picture is `laptop.mainUp`,
    /// only in the plain list). nil leaves the layout as it is.
    static func layout(for stop: DialStop, _ r: Reading) -> String? {
        guard let id = HingeDialLayouts.optionID(stop: stop, posture: r.input.posture, feedCount: r.feedCount,
                                                 hasTiming: r.hasTiming)
        else { return nil }
        let input = r.input
        let usable = Set(LayoutEngine.usableOptionIDs(
            screen: input.screen, foldFrame: input.foldFrame, posture: input.posture,
            feedCount: r.feedCount, hasTiming: true))
            .union(LayoutEngine.usableOptionIDs(
                screen: input.screen, foldFrame: input.foldFrame, posture: input.posture,
                feedCount: r.feedCount, hasTiming: false))
        return usable.contains(id) ? id : nil
    }

    /// A fresh `HingeDial` takes the reading (its first always gives a stop): the first look, the
    /// dial coming on (after Then and Now too), or a new key (another posture, feed count or
    /// timing). A fold frame or screen
    /// that moves with the hinge is not a new key, so the dial's smoothing and hysteresis hold.
    static func startsAfresh(old: Reading, new: Reading) -> Bool {
        old == new || !active(old) || old.key != new.key
    }

    /// The layout changed under the same key, to one the dial didn't set: the viewer's own pick
    /// (⟳, or a preset). `expected`: the layout as read back right after the dial's last set.
    static func isViewerPick(old: Shown, new: Shown, expected: String?) -> Bool {
        guard old.key == new.key, let before = old.option, let after = new.option else { return false }
        return before != after && after != expected
    }

    /// A pause lasts until the posture changes.
    static func resumes(pausedIn: Multiview.Posture, posture: Multiview.Posture) -> Bool {
        posture != pausedIn
    }
}
