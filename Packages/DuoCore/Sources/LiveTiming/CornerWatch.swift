import Foundation
import F1TV

/// A corner the viewer picked, by its number and letter (6A and 6B are two corners).
public struct CornerChoice: Codable, Sendable, Hashable {
    public var number: Int
    public var letter: String

    public init(number: Int, letter: String) {
        self.number = number
        self.letter = letter
    }

    public init(_ c: Corner) {
        self.init(number: c.number, letter: c.letter)
    }

    public func matches(_ c: Corner) -> Bool {
        c.number == number && c.letter == letter
    }
}

/// How far a car is from a corner: positive before it, negative past it, in metres.
public struct CornerApproach: Sendable, Equatable {
    public var car: String
    public var metres: Double

    public init(car: String, metres: Double) {
        self.car = car
        self.metres = metres
    }
}

/// Watch This Corner: which cars are near a corner, and which one to show.
public enum CornerWatch {
    static let edgeSlack = 1e-6

    /// A car counts from this far before the corner.
    public static let approachMetres = 150.0
    /// And until this far past it.
    public static let exitMetres = 60.0
    /// A cut holds at least this long.
    public static let minHoldMs: Int64 = 2_500
    /// A step further than this (or back in time) starts the director afresh.
    public static let jumpMs: Int64 = 10_000
    /// How often the app steps the director.
    public static let tickHz = 5.0

    /// The circuit's corners, by number then letter.
    public static func corners(_ circuit: Circuit) -> [Corner] {
        circuit.corners.sorted { ($0.number, $0.letter) < ($1.number, $1.letter) }
    }

    /// The remembered corner if the circuit has it, else the first; nil without corners.
    public static func defaultCorner(_ circuit: Circuit, remembered: CornerChoice?) -> Corner? {
        let all = corners(circuit)
        if let remembered, let c = all.first(where: { remembered.matches($0) }) { return c }
        return all.first
    }

    /// How far round the lap the corner is, 0..<1 from the line, in the driving direction.
    public static func fraction(of corner: Corner, lap: LapGeometry) -> Double {
        lap.fraction(of: corner.at)
    }

    /// The cars within `-exitMetres ... approachMetres` of the corner at `t`, nearest first
    /// (before the corner, then past it). Reads only each car's distance and timing state at `t`.
    public static func approaches(at t: UTCms, corner: Double, lap: LapGeometry,
                                  series: [String: DistanceSeries], session: LoadedSession) -> [CornerApproach] {
        var out: [CornerApproach] = []
        for (car, s) in series {
            guard let d = s.distance(at: t), d.isFinite else { continue }
            var ahead = corner - (d - d.rounded(.down))
            ahead -= (ahead + 0.5).rounded(.down)
            let metres = ahead * lap.length / 10
            // A hair of slack, so a car exactly on an edge is not lost to rounding.
            guard metres >= -exitMetres - edgeSlack, metres <= approachMetres + edgeSlack else { continue }
            if let state = session.timing.state(of: car, at: t),
               state.inPit || state.pitOut || state.retired || state.stopped { continue }
            out.append(CornerApproach(car: car, metres: metres))
        }
        return out.sorted { ($0.metres, $0.car) < ($1.metres, $1.car) }
    }
}

/// Picks which onboard to show at a corner. Feed it the approaches every tick.
public struct CornerDirector: Sendable {
    public private(set) var current: String?
    private var since: UTCms?
    private var last: UTCms?

    public init() {}

    /// The car to cut to, only when it changes. A car stays while it is within the corner's
    /// window and for at least `minHoldMs`; the next is the nearest not yet past the corner,
    /// else the one that passed most recently. Cars without an onboard are skipped.
    public mutating func step(at t: UTCms, approaches: [CornerApproach], onboards: Set<String>) -> String? {
        if let last, t < last || t - last > CornerWatch.jumpMs { current = nil; since = nil }
        last = t
        if let current, let since {
            let stillThere = approaches.first { $0.car == current }.map { $0.metres >= -CornerWatch.exitMetres - CornerWatch.edgeSlack } ?? false
            if stillThere || t - since < CornerWatch.minHoldMs { return nil }
            // It has left the window: forget it, so the same car can be cut to on its next lap.
            self.current = nil
            self.since = nil
        }
        let candidates = approaches.filter { onboards.contains($0.car) && $0.metres >= -CornerWatch.exitMetres - CornerWatch.edgeSlack }
        let next = candidates.filter { $0.metres >= 0 }.min { $0.metres < $1.metres }
            ?? candidates.max { $0.metres < $1.metres }
        guard let next else { return nil }
        current = next.car
        since = t
        return next.car
    }
}

/// The words of Watch This Corner.
public enum CornerText {
    public static let pickCorner = "Pick a corner"
    public static let onboardsOnly = "Only cars with an onboard playing"
    public static let stop = "Stop"
    public static let notAvailable = "Watch This Corner needs the circuit map and two onboards \u{2014} not available for this session"
    /// Settings' row line while no multiview is open (Settings never opens over one): what the
    /// cuts need, since `notAvailable` can only show with a multiview open.
    public static let needs = "Needs a multiview with the circuit map and two onboards playing"

    /// "Turn 6A".
    public static func turn(_ c: CornerChoice) -> String {
        "Turn \(c.number)\(c.letter)"
    }

    /// "NOR into Turn 6A".
    public static func into(tla: String, corner: CornerChoice) -> String {
        "\(tla) into \(turn(corner))"
    }

    /// "Waiting for a car at Turn 6A".
    public static func waiting(_ c: CornerChoice) -> String {
        "Waiting for a car at \(turn(c))"
    }
}
