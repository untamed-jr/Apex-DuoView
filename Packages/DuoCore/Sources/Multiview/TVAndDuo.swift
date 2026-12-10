import Foundation

/// B8-TV TV and Duo: with an AirPlay route, the multiview's main feed plays on the TV and the Duo
/// keeps the rest. Only the main feed's player may go to the TV (`allowsExternal`), so a swap sends
/// the new main feed there and the old one back to its tile.
public enum TVRoute {
    /// Whether a feed's player may play on the TV: the main feed's alone.
    public static func allowsExternal(channelId: Int, main: Int?) -> Bool {
        main != nil && channelId == main
    }
}

/// What the multiview's TV watch knows between two reads of the main feed's player.
public struct TVHandover: Equatable, Sendable {
    /// The main feed plays on the TV.
    public private(set) var onTV = false
    /// The main feed at the last read.
    public private(set) var main: Int?

    public init() {}

    /// One read: the main feed's channel id, whether its player plays on the TV, and the feed with
    /// the sound. True when the sound should move to the main feed now: the TV has just taken a
    /// main feed (the route came up, or a swap sent a new main feed there) that isn't the one
    /// heard. Once per handover: a viewer who then moves the sound to a tile keeps that choice.
    public mutating func read(main: Int?, onTV: Bool, audio: Int?) -> Bool {
        let handedOver = onTV && (!self.onTV || main != self.main)
        self.main = main
        self.onTV = onTV && main != nil
        return handedOver && main != nil && audio != main
    }

    /// The multiview closed, or the switch went off.
    public mutating func reset() {
        self = TVHandover()
    }
}

/// The main feed's program date while it plays on the TV. AirPlay may not pass the stream's dates
/// on (`currentDate()` reads nil), and the picture clock's fallback (the session's start plus the
/// player's seconds) can run ahead of the picture when the stream starts before the session. So
/// each dated reading's offset (program date minus player seconds) is kept per feed, and while the
/// feed is on the TV an undated reading gets its date from it: the picture's own time, never ahead.
public struct TVDateKeeper: Equatable, Sendable {
    /// One feed's offset, and the stream (the player's item) it was read from: a refreshed or
    /// replayed feed is a new stream, whose seconds may count from another origin (live).
    private struct Kept: Equatable, Sendable {
        let stream: ObjectIdentifier?
        /// Program date (seconds since 1970) minus player seconds.
        let offset: Double
    }

    /// The video the offsets belong to.
    private var content: Int?
    /// By channel id.
    private var offsets: [Int: Kept] = [:]

    public init() {}

    /// One reading of the main feed: its date (nil: none came), its player seconds, which feed of
    /// which video it is (and which stream of it), and whether it plays on the TV. The date to use:
    /// the one read, else one filled in from the same stream's last dated reading while on the TV,
    /// else none.
    public mutating func date(
        read: Date?, playerSeconds: Double, channelId: Int, stream: ObjectIdentifier? = nil, content: Int?, onTV: Bool
    ) -> Date? {
        if content != self.content {
            self.content = content
            offsets = [:]
        }
        guard playerSeconds.isFinite else { return read }
        if let read {
            note(read: read, playerSeconds: playerSeconds, channelId: channelId, stream: stream)
            return read
        }
        guard onTV, let kept = offsets[channelId], kept.stream == stream else { return nil }
        return Date(timeIntervalSince1970: kept.offset + playerSeconds)
    }

    /// Any feed's reading (the TV watch reads every tile's), so a feed swapped into the main spot
    /// while the TV is on already has its offset. Undated or timeless readings change nothing.
    public mutating func note(read: Date?, playerSeconds: Double, channelId: Int, stream: ObjectIdentifier? = nil) {
        guard let read, playerSeconds.isFinite else { return }
        offsets[channelId] = Kept(stream: stream, offset: read.timeIntervalSince1970 - playerSeconds)
    }

    /// The multiview closed, or the switch went off.
    public mutating func reset() {
        self = TVDateKeeper()
    }
}

/// The words of TV and Duo.
public enum TVText {
    /// The top bar's AirPlay chip.
    public static let chip = "AirPlay"
    /// The main tile while its feed plays on the TV.
    public static let onTV = "On your TV"

    /// VoiceOver's label for the main tile's note.
    public static func accessibility(feed: String) -> String {
        feed.isEmpty ? onTV : "\(feed), on your TV"
    }
}
