import Foundation

/// When the session's flag fell, for the recap, the Flag Ring and Driver of the Day. Whole
/// session (it reads past picture time): callers compare it with picture time themselves.
public enum SessionFlag {
    /// - races and sprints: the first non-snapshot "Finished" after `sessionStatus.started`, or
    ///   the first non-snapshot "Finished" when there is no `started` (a live join with the race
    ///   under way);
    /// - qualifying: the first non-snapshot "Finished" at which `timing.sessionPart(at:)` is 3
    ///   (the last part), else nil;
    /// - otherwise the first non-snapshot "Finished".
    public static func time(_ session: LoadedSession) -> UTCms? {
        let finished = session.sessionStatus.changes.filter { $0.status == "Finished" && !$0.isSnapshot }
        if session.info.isRace {
            if let started = session.sessionStatus.started { return finished.first { $0.at >= started }?.at }
            return finished.first?.at
        }
        if session.info.isQualifying {
            return finished.first { session.timing.sessionPart(at: $0.at) == 3 }?.at
        }
        return finished.first?.at
    }
}

/// The track's state as the Kitchen Board shows it.
public enum BoardFlag: String, Sendable, Equatable, Codable {
    case green, yellow, safetyCar, vsc, red, chequered

    /// The board's word for it.
    public var word: String {
        switch self {
        case .green: return "GREEN"
        case .yellow: return "YELLOW"
        case .safetyCar: return "SAFETY CAR"
        case .vsc: return "VSC"
        case .red: return "RED FLAG"
        case .chequered: return "CHEQUERED"
        }
    }

    /// The background: yellow for yellow, safety car and VSC, red for red, black otherwise.
    public var colour: BoardColour {
        switch self {
        case .green, .chequered: return .black
        case .yellow, .safetyCar, .vsc: return .yellow
        case .red: return .red
        }
    }
}

public enum BoardColour: Sendable, Equatable {
    case black, yellow, red

    /// "#RRGGBB" of the flag colour; nil for black.
    public var hex: String? {
        switch self {
        case .black: return nil
        case .yellow: return "#FFD60A"
        case .red: return "#FF3B30"
        }
    }

    /// Dark type on a flag colour; light type on black.
    public var darkType: Bool { self != .black }
}

/// One car on the board.
public struct BoardRow: Sendable, Equatable {
    public var position: Int?
    public var number: String
    public var tla: String
    /// "RRGGBB", or "" when unknown.
    public var teamColour: String
    public var gap: String
    /// The compound's letter (S, M, H, I, W).
    public var tyre: Character?
    public var isYou: Bool

    public init(
        position: Int?, number: String, tla: String, teamColour: String, gap: String, tyre: Character?, isYou: Bool
    ) {
        self.position = position
        self.number = number
        self.tla = tla
        self.teamColour = teamColour
        self.gap = gap
        self.tyre = tyre
        self.isYou = isYou
    }
}

/// What the board shows at one moment.
public struct BoardState: Sendable, Equatable {
    /// P1 to P10, then your driver's row when lower.
    public var rows: [BoardRow]
    public var flag: BoardFlag
    /// "LAP 23/71" in a race with a lap; nil otherwise.
    public var lapLine: String?
    /// The session clock outside races, when there is one.
    public var clockLine: String?
    public var leader: BoardRow?
    public var you: BoardRow?
    /// Ten minutes after the flag: dim and let the screen sleep.
    public var dimmed: Bool

    public init(
        rows: [BoardRow], flag: BoardFlag, lapLine: String?, clockLine: String?, leader: BoardRow?,
        you: BoardRow?, dimmed: Bool
    ) {
        self.rows = rows
        self.flag = flag
        self.lapLine = lapLine
        self.clockLine = clockLine
        self.leader = leader
        self.you = you
        self.dimmed = dimmed
    }
}

/// The Kitchen Board's logic, at picture time `t` only (nothing later than `t` is read, except
/// `SessionFlag.time`, which only tests whether `t` is past it).
public enum KitchenBoard {
    public static let topRows = 10
    /// How long after the flag the board dims.
    public static let sleepAfterFlagMs: Int64 = 600_000

    /// Red beats chequered, which beats the track's own state.
    public static func flag(at t: UTCms, session: LoadedSession) -> BoardFlag {
        let status = session.flags.status(at: t)
        if status == .red { return .red }
        switch session.sessionStatus.status(at: t) {
        case "Finished", "Finalised", "Ends": return .chequered
        default: break
        }
        switch status {
        case .clear, .red: return .green
        case .yellow: return .yellow
        case .safetyCar, .safetyCarInThisLap: return .safetyCar
        case .vsc, .vscEnding: return .vsc
        }
    }

    /// `favourite` is the favourite driver's racing number (`Tower.carNumber(forDriver:in:)`
    /// finds it from "My driver"), or nil.
    public static func state(at t: UTCms, session: LoadedSession, favourite: String?) -> BoardState {
        let all = Tower.rows(at: t, session: session, favourite: favourite).map { row in
            BoardRow(
                position: row.position, number: row.number, tla: row.tla, teamColour: row.teamColour, gap: row.gap,
                tyre: row.tyre?.compound, isYou: favourite != nil && row.number == favourite)
        }
        var rows = Array(all.prefix(topRows))
        let you = all.first { $0.isYou }
        if let you, !rows.contains(where: { $0.isYou }) { rows.append(you) }

        let header = session.header.at(t)
        let isRace = session.info.isRace
        let lapLine = isRace ? header.lap.map { BoardText.lap($0, total: header.totalLaps) } : nil
        let clockLine = isRace ? nil : header.clockRemaining.map { BoardText.clock(seconds: $0) }
        let dimmed = SessionFlag.time(session).map { t >= F1Values.add($0, sleepAfterFlagMs) } ?? false
        return BoardState(
            rows: rows, flag: flag(at: t, session: session), lapLine: lapLine, clockLine: clockLine,
            leader: all.first { $0.position == 1 }, you: you, dimmed: dimmed)
    }
}

/// The board's own clock when no video plays: picture time is now minus the viewer's delay.
public enum BoardClock {
    public static let defaultDelay = 30
    public static let maxDelay = 600
    public static let steps = [-5, -1, 1, 5]

    /// A measured delay under this is ignored: no TV runs that close to live timing.
    public static let minMeasuredDelay = 5

    /// What the viewer saved, else what the app measured (when at least 5 s), else 30 s; always
    /// within 0...600.
    public static func startingDelay(saved: Int?, measured: Int?) -> Int {
        let usable = measured.flatMap { $0 >= minMeasuredDelay ? $0 : nil }
        return min(max(saved ?? usable ?? defaultDelay, 0), maxDelay)
    }

    /// `delay` moved by `by` seconds, within 0...600.
    public static func step(_ delay: Int, by: Int) -> Int {
        let (sum, overflow) = delay.addingReportingOverflow(by)
        return min(max(overflow ? (by > 0 ? maxDelay : 0) : sum, 0), maxDelay)
    }

    /// The program date that `PictureClock(offsetMs:)` turns into picture time `now − delay`.
    public static func programDate(now: Date, delaySeconds: Int, offsetMs: Int64) -> Date {
        let nowMs = PictureClock.milliseconds(now.timeIntervalSince1970) ?? 0
        let picture = F1Values.sub(nowMs, Int64(delaySeconds) * 1000)
        return Date(timeIntervalSince1970: Double(F1Values.sub(picture, offsetMs)) / 1000)
    }

    /// How far a picture runs behind now, in whole seconds (rounded to the nearest); never negative.
    public static func measuredDelay(now: Date, pictureTime: UTCms) -> Int {
        guard let nowMs = PictureClock.milliseconds(now.timeIntervalSince1970) else { return 0 }
        let behind = F1Values.sub(nowMs, pictureTime)
        guard behind > 0 else { return 0 }
        return Int(min(F1Values.add(behind, 500) / 1000, Int64(Int32.max)))
    }

    /// "Match my TV"'s measured starting value: as `measuredDelay(now:pictureTime:)`, but only for
    /// a player's picture (`fromPlayer`) read from a real program date (`estimated` false); nil
    /// otherwise. An estimate is the session start plus the player's position, not the stream's
    /// delay; the board's own clock is made from the viewer's delay and would only hand it back.
    public static func measuredDelay(now: Date, pictureTime: UTCms, estimated: Bool, fromPlayer: Bool) -> Int? {
        guard fromPlayer, !estimated else { return nil }
        return measuredDelay(now: now, pictureTime: pictureTime)
    }
}

/// The board's words.
public enum BoardText {
    public static let title = "Kitchen Board"
    public static let matchMyTV = "Match my TV"
    public static let close = "Close"
    public static let noLiveSession = "No live session — the board needs a session to follow"
    public static let keepScreenOn = "Keep the screen on"
    public static let reset = "Reset"

    /// "LAP 23/71", or "LAP 23" without a total.
    public static func lap(_ n: Int, total: Int?) -> String {
        total.map { "LAP \(n)/\($0)" } ?? "LAP \(n)"
    }

    /// "12:34", or "1:02:03" from an hour.
    public static func clock(seconds: Int) -> String {
        let s = max(seconds, 0)
        if s >= 3600 { return String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) }
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    /// "Timing 30 s behind live".
    public static func behind(seconds: Int) -> String { "Timing \(seconds) s behind live" }
}
