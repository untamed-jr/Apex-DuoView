import Foundation

/// B8-SUB: F1 TV's subtitles on a multiview's main feed, chosen from a menu on the main tile, as the
/// single-feed player offers them. The choice is kept for the video while the multiview is open
/// (a swap or a refresh puts the same language on the new main feed), and forgotten for other
/// content, as the player keeps its own (`PlayerController.wantedSubtitle`).
///
/// A subtitle track of the main feed's legible group, as plain values.
public struct SubtitleTrack: Equatable, Sendable {
    /// The track's index in its legible group.
    public var index: Int
    /// The language (`extendedLanguageTag`), or nil when the track has none.
    public var languageTag: String?
    /// AVFoundation's display name ("English"); may be empty.
    public var displayName: String
    /// A forced-only track (signs, foreign speech): never a choice, the player shows it itself.
    public var forcedOnly: Bool

    public init(index: Int, languageTag: String?, displayName: String, forcedOnly: Bool = false) {
        self.index = index
        self.languageTag = languageTag
        self.displayName = displayName
        self.forcedOnly = forcedOnly
    }

    /// What a choice is remembered by: the language, else the display name (the player's
    /// `subtitleKey`).
    public var key: String { languageTag ?? displayName }
}

/// One line of the main tile's subtitle menu.
public struct SubtitleMenuItem: Identifiable, Equatable, Sendable {
    /// The track's index in its legible group.
    public var id: Int
    public var name: String

    public init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}

/// What to do with the main feed's subtitles once its tracks are known.
public enum SubtitleAction: Equatable, Sendable {
    /// Leave the item's own default (which follows the iPhone's captions setting).
    case keep
    /// No subtitles.
    case off
    /// This track, by its index in the group.
    case track(Int)
}

/// The viewer's subtitle choice for the video open in the multiview. nil `wanted`: not chosen;
/// "": off; otherwise a track's `key`.
public struct SubtitleMemory: Equatable, Sendable {
    public private(set) var contentId: Int?
    public private(set) var wanted: String?

    public init() {}

    /// The multiview shows this video (nil: none). Another video forgets the choice.
    public mutating func showing(_ contentId: Int?) {
        guard contentId != self.contentId else { return }
        self.contentId = contentId
        wanted = nil
    }

    /// The viewer chose a track, or off (nil).
    public mutating func chose(_ track: SubtitleTrack?) {
        wanted = track?.key ?? ""
    }
}

public enum SubtitleChoice {
    /// The menu's tracks in the group's order, forced-only ones left out; an unnamed track reads
    /// "Subtitles 2" (its place in the group, from 1).
    public static func menu(_ tracks: [SubtitleTrack]) -> [SubtitleMenuItem] {
        tracks.filter { !$0.forcedOnly }.map {
            SubtitleMenuItem(
                id: $0.index, name: $0.displayName.isEmpty ? SubtitlesText.untitled($0.index + 1) : $0.displayName)
        }
    }

    /// The remembered choice on a (new) main feed's tracks: off if the group allows none, the
    /// track with the same key, else the item's own default.
    public static func action(wanted: String?, tracks: [SubtitleTrack], canBeOff: Bool) -> SubtitleAction {
        guard let wanted else { return .keep }
        if wanted.isEmpty { return canBeOff ? .off : .keep }
        if let match = tracks.first(where: { !$0.forcedOnly && $0.key == wanted }) { return .track(match.index) }
        return .keep
    }

    /// The menu's tick: the selected track if it is one of the menu's, else nil (off, or a
    /// forced-only track the player shows by itself).
    public static func selected(_ index: Int?, in menu: [SubtitleMenuItem]) -> Int? {
        guard let index, menu.contains(where: { $0.id == index }) else { return nil }
        return index
    }
}

/// The words of the main tile's subtitle menu.
public enum SubtitlesText {
    public static let title = "Subtitles"
    public static let off = "Off"

    public static func untitled(_ number: Int) -> String {
        "Subtitles \(number)"
    }

    /// The menu's heading: whose subtitles they are.
    public static func heading(feed: String) -> String {
        feed.isEmpty ? title : "Subtitles on \(feed)"
    }

    /// VoiceOver's label for the tile's button.
    public static func accessibility(chosen: String?) -> String {
        guard let chosen else { return "Subtitles, off" }
        return "Subtitles, \(chosen)"
    }
}
