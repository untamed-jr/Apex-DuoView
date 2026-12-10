import AVFoundation
import Multiview
import Observation

/// B8-SUB Subtitles in multiview: F1 TV's subtitles on the multiview's main feed, from a menu on
/// the main tile (`MainTileSubtitlesMenu`). Made by `AppModel` (`registered`) and held by the
/// multiview (`MultiviewController.subtitles`).
///
/// - It follows the main feed (slot 0's player, observed): each new main item's legible group is
///   loaded once, and the menu lists its tracks (`SubtitleChoice.menu`). No tracks: no menu.
/// - A choice is kept for the video (`SubtitleMemory`): a swap, a drag or a refresh puts the same
///   language on the new main feed (`SubtitleChoice.action`); another video forgets it.
/// - A feed that leaves the main spot goes back to its own default selection, as every non-main
///   feed has in beta 7; so does the main feed when the switch goes off.
/// - With the switch off nothing here runs: no observation, no group loaded, no menu.
@MainActor
@Observable
final class MultiviewSubtitlesController {
    /// The main feed's tracks for the menu; empty hides it.
    private(set) var options: [SubtitleMenuItem] = []
    /// The ticked track; nil: off (or only a forced track, which the player shows by itself).
    private(set) var selected: Int?
    /// The group allows no subtitles ("Off" in the menu).
    private(set) var canBeOff = true

    @ObservationIgnored let gate: FeatureGate
    @ObservationIgnored private weak var multiview: MultiviewController?
    @ObservationIgnored private var memory = SubtitleMemory()
    /// The main feed's item and its loaded group.
    @ObservationIgnored private var mainItem: AVPlayerItem?
    @ObservationIgnored private var group: AVMediaSelectionGroup?
    /// This controller changed the main item's selection: it goes back to automatic when the item
    /// leaves the main spot.
    @ObservationIgnored private var changedSelection = false
    /// Bumped by every observation pass, so a stale one's `onChange` does nothing.
    @ObservationIgnored private var watchToken = 0

    private init(gate: FeatureGate, multiview: MultiviewController) {
        self.gate = gate
        self.multiview = multiview
    }

    /// Registers the feature and returns its controller, following the multiview while on.
    static func registered(gate: FeatureGate, multiview: MultiviewController) -> MultiviewSubtitlesController {
        let subtitles = MultiviewSubtitlesController(gate: gate, multiview: multiview)
        gate.register(.subtitles)
        gate.onChange(.subtitles) { [weak subtitles] on in subtitles?.switched(on: on) }
        if gate.isOn(.subtitles) { subtitles.watch() }
        return subtitles
    }

    /// The menu shows: the switch on and the main feed has subtitles.
    var shows: Bool {
        gate.isOn(.subtitles) && !options.isEmpty
    }

    /// The ticked track's name, for the button's label; nil when off.
    var chosenName: String? {
        options.first(where: { $0.id == selected })?.name
    }

    /// A track from `options`, or nil for off. Kept for the video.
    func select(_ id: Int?) {
        guard gate.isOn(.subtitles), let item = mainItem, let group else { return }
        if let id, group.options.indices.contains(id) {
            let option = group.options[id]
            item.select(option, in: group)
            memory.chose(Self.track(option, index: id))
            selected = SubtitleChoice.selected(id, in: options)
        } else {
            guard group.allowsEmptySelection else { return }
            item.select(nil, in: group)
            memory.chose(nil)
            selected = nil
        }
        changedSelection = true
    }

    // MARK: Following the main feed

    private func switched(on: Bool) {
        if on {
            watch()
        } else {
            watchToken &+= 1
            letGoOfMain()
        }
    }

    /// Reads slot 0's player (observed: swaps, drags, refreshes, a new open and a close all change
    /// it), then follows it until the next change.
    private func watch() {
        guard gate.isOn(.subtitles), let multiview else { return }
        watchToken &+= 1
        let token = watchToken
        let item = withObservationTracking {
            multiview.slots.first.flatMap { $0?.id }.flatMap { multiview.player(for: $0) }?.currentItem
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.watchToken == token else { return }
                self.watch()
            }
        }
        memory.showing(multiview.subtitlesContentId)
        guard item !== mainItem else { return }
        letGoOfMain()
        mainItem = item
        guard let item else { return }
        let itemID = ObjectIdentifier(item)
        item.asset.loadMediaSelectionGroup(for: .legible) { @Sendable [weak self] group, _ in
            let box = PlayerAudioGroupBox(group)
            Task { @MainActor [weak self] in self?.groupLoaded(itemID: itemID, box: box) }
        }
    }

    private func groupLoaded(itemID: ObjectIdentifier, box: PlayerAudioGroupBox) {
        guard gate.isOn(.subtitles), let item = mainItem, ObjectIdentifier(item) == itemID,
            let group = box.group
        else { return }
        self.group = group
        let shown = AVMediaSelectionGroup.mediaSelectionOptions(
            from: group.options, withoutMediaCharacteristics: [.containsOnlyForcedSubtitles])
        let tracks = group.options.enumerated().map { index, option in
            Self.track(option, index: index, forcedOnly: !shown.contains(option))
        }
        switch SubtitleChoice.action(wanted: memory.wanted, tracks: tracks, canBeOff: group.allowsEmptySelection) {
        case .keep:
            break
        case .off:
            item.select(nil, in: group)
            changedSelection = true
        case .track(let index):
            item.select(group.options[index], in: group)
            changedSelection = true
        }
        let menu = SubtitleChoice.menu(tracks)
        let current = item.currentMediaSelection.selectedMediaOption(in: group).flatMap {
            group.options.firstIndex(of: $0)
        }
        if options != menu { options = menu }
        let tick = SubtitleChoice.selected(current, in: menu)
        if selected != tick { selected = tick }
        if canBeOff != group.allowsEmptySelection { canBeOff = group.allowsEmptySelection }
    }

    /// The feed leaving the main spot (or the switch going off) gets its own default selection
    /// back; the menu empties until the next main feed's group is in.
    private func letGoOfMain() {
        if changedSelection, let item = mainItem, let group { item.selectMediaOptionAutomatically(in: group) }
        changedSelection = false
        mainItem = nil
        group = nil
        if !options.isEmpty { options = [] }
        if selected != nil { selected = nil }
        if !canBeOff { canBeOff = true }
    }

    private static func track(_ option: AVMediaSelectionOption, index: Int, forcedOnly: Bool = false) -> SubtitleTrack {
        SubtitleTrack(
            index: index, languageTag: option.extendedLanguageTag, displayName: option.displayName,
            forcedOnly: forcedOnly)
    }
}
