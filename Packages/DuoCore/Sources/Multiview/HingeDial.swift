import Foundation

/// The three stops of the hinge dial (E24).
public enum DialStop: String, Codable, Sendable, CaseIterable {
    case picture, both, data
}

/// E24: the hinge angle chooses between more picture and more data. A `HingeMixer` does all the
/// angle handling (smoothing, dead zone, settling); its commentary level is the share, which a
/// stop with hysteresis is read from: 2/3 and over is Picture, 1/3 and under is Data, and
/// Picture and data lie between.
public struct HingeDial: Sendable {
    public static let pictureFrom = 2.0 / 3.0
    public static let dataTo = 1.0 / 3.0
    /// The share a reading must pass a threshold by to leave the stop it is in.
    public static let hysteresis = 0.05
    /// Seconds the chip naming the stop shows.
    public static let chipSeconds = 2.0

    /// The share is a `Float` and the thresholds are `Double`s: a share this close to one is on it
    /// (100° is exactly 1/3 and must be Data).
    private static let epsilon = 1e-6

    private var mixer = HingeMixer()

    /// The stop in force; nil before the first reading.
    public private(set) var stop: DialStop?

    public init() {}

    /// Nothing left for `settle()` to do (the inner mixer's).
    public var isSettled: Bool { mixer.isSettled }

    /// Takes a reading. Returns the new stop when it differs from `stop` (the first always returns).
    public mutating func update(angle: Double) -> DialStop? {
        guard let levels = mixer.update(angle: angle) else { return nil }
        return apply(share: Double(levels.commentary))
    }

    /// One more step towards the latest reading, as `HingeMixer.settle()` does.
    public mutating func settle() -> DialStop? {
        guard let levels = mixer.settle() else { return nil }
        return apply(share: Double(levels.commentary))
    }

    private mutating func apply(share: Double) -> DialStop? {
        let next = Self.stop(share: share, current: stop)
        guard next != stop else { return nil }
        stop = next
        return next
    }

    /// The stop for a share, given the one in force. With none, the plain thresholds. A stop is left
    /// only once the share is `hysteresis` past its threshold, and a stop is entered the same way;
    /// from Picture a share far enough down goes straight to Data (and the other way).
    public static func stop(share: Double, current: DialStop?) -> DialStop {
        let h = hysteresis
        guard let current else {
            if share >= pictureFrom - epsilon { return .picture }
            if share <= dataTo + epsilon { return .data }
            return .both
        }
        switch current {
        case .picture:
            if share < pictureFrom - h - epsilon {
                return share < dataTo - h - epsilon ? .data : .both
            }
            return .picture
        case .both:
            if share >= pictureFrom + h - epsilon { return .picture }
            if share <= dataTo - h + epsilon { return .data }
            return .both
        case .data:
            if share > dataTo + h + epsilon {
                return share >= pictureFrom + h - epsilon ? .picture : .both
            }
            return .data
        }
    }
}

/// The layout option each stop sets.
public enum HingeDialLayouts {
    /// nil when there is no timing, more than four feeds, or the posture is not book or laptop.
    public static func optionID(stop: DialStop, posture: Posture, feedCount: Int, hasTiming: Bool) -> String? {
        guard hasTiming, feedCount <= 4 else { return nil }
        switch posture {
        case .book:
            switch stop {
            case .picture: return feedCount >= 2 ? "book.perScreen" : "book.across"
            case .both: return "book.dataScreen"
            case .data: return "book.logbook"
            }
        case .laptop:
            switch stop {
            case .picture: return LayoutEngine.optionIDs(posture: .laptop, feedCount: feedCount)[0]
            case .both: return "laptop.scrubDeck"
            case .data: return "laptop.raceEngineer"
            }
        case .closed, .flat, .unknown:
            return nil
        }
    }
}

/// The dial's words.
public enum HingeDialText {
    public static func name(_ s: DialStop) -> String {
        switch s {
        case .picture: return "Picture"
        case .both: return "Picture and data"
        case .data: return "Data"
        }
    }

    public static let paused = "Dial paused"
    public static let mixerOn = "Turn off the hinge mixer to use the hinge dial"
}
