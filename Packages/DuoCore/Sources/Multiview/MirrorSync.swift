import Foundation
import LiveTiming

/// Smooths Mirror Lap's lag (the held feed's target offset behind the main feed), which moves
/// by a few tenths a corner, so the held feed follows it without stutter.
public struct MirrorSmoother: Sendable {
    /// Seconds.
    public static let timeConstant = 1.0

    private var lag: Double?
    private var rate = 0.0
    private var clock: TimeInterval?

    public init() {}

    /// Exponential smoothing with α = min(dt / 1 s, 1), and the smoothed lag's rate of change
    /// (seconds per second). `clock` is picture time in seconds (not wall time: at another
    /// playback speed the lag still moves with the picture), so the rate is per second of
    /// picture time. The first update, one more than 1 s after the last, or one with the clock
    /// stepped back starts again at the raw lag with rate 0.
    public mutating func update(lagSeconds: Double, at clock: TimeInterval) -> (lag: Double, rate: Double) {
        guard let lag, let last = self.clock, clock >= last, clock - last <= Self.timeConstant else {
            self.lag = lagSeconds
            self.clock = clock
            rate = 0
            return (lagSeconds, 0)
        }
        let dt = clock - last
        guard dt > 0 else { return (lag, rate) }
        let smoothed = lag + min(dt / Self.timeConstant, 1) * (lagSeconds - lag)
        rate = (smoothed - lag) / dt
        self.lag = smoothed
        self.clock = clock
        return (smoothed, rate)
    }

    public mutating func reset() {
        lag = nil
        rate = 0
        clock = nil
    }
}

/// Keeps Mirror Lap's held feed on a lag that keeps changing. After the first alignment it
/// corrects mostly by rate: it follows the lag's own drift and closes the remaining error over
/// 2 s, within ±10 %.
///
/// A departure from the spec, which holds the onboard through `SyncPolicy` as beta.2 does
/// (nudge ±3 %, tolerance 0.1 s): a fixed nudge can't keep up with a target that moves by a few
/// tenths a corner, so this follows the lag's rate, with a ±10 % range and a 0.05 s tolerance.
public enum MirrorSync {
    /// Seconds of error left alone while the lag holds still ...
    public static let tolerance = 0.05
    /// ... and, once nudging, the error it nudges down to before stopping (hysteresis, so the
    /// rate doesn't flick on and off around `tolerance`).
    public static let releaseTolerance = 0.03
    /// Errors over this many seconds are seeked.
    public static let seekThreshold = 1.0
    /// The time over which an error is closed by rate.
    public static let correctionSeconds = 2.0
    /// The most the rate moves from the chosen speed (a fraction).
    public static let maxRateChange = 0.1

    /// - Parameters:
    ///   - error: the held feed's time minus where it should be, in seconds (+ = held feed
    ///     ahead); nil when no comparable time exists.
    ///   - lagRate: the smoothed lag's rate of change (`MirrorSmoother`), seconds per second of
    ///     picture time.
    ///   - baseRate: the playback rate the user chose.
    ///   - aligned: whether the held feed has been aligned since the mirror (re)started.
    ///   - nudging: whether the last action was a nudge: it then carries on until the error is
    ///     within `releaseTolerance`.
    /// `.none` means play at `baseRate`. A nil or non-finite error also returns `.none`.
    public static func action(error: Double?, lagRate: Double, baseRate: Double, aligned: Bool,
                              nudging: Bool = false) -> SyncAction {
        guard let error, error.isFinite else { return .none }
        if !aligned || abs(error) > seekThreshold { return .seek(by: -error) }
        if abs(error) <= (nudging ? releaseTolerance : tolerance) && abs(lagRate) < 0.005 { return .none }
        let follow = 1 - min(max(lagRate, -maxRateChange), maxRateChange)
        let factor = min(max(follow - error / correctionSeconds, 1 - maxRateChange), 1 + maxRateChange)
        return .nudge(rate: baseRate * factor)
    }
}

/// Whether Mirror Lap's gap is closing or growing: ▼ or ▲ when it moved more than 50 ms over the
/// last 3 s of picture time.
public struct MirrorTrend: Sendable {
    static let windowMs: Int64 = 3_000
    static let steadyMs = 50

    private var history: [(at: UTCms, gapMs: Int)] = []

    public init() {}

    /// Compares `gapMs` with the gap 3 s earlier (the latest reading at or before then). Nil
    /// until there are 3 s of history; a step back in time starts the history again.
    public mutating func update(gapMs: Int, at t: UTCms) -> GapTrend? {
        if let last = history.last, t < last.at { history.removeAll() }
        history.append((t, gapMs))
        let cutoff = t - Self.windowMs
        guard let i = history.lastIndex(where: { $0.at <= cutoff }) else { return nil }
        let then = history[i].gapMs
        history.removeFirst(i)
        let change = gapMs - then
        if change < -Self.steadyMs { return .closing }
        if change > Self.steadyMs { return .growing }
        return .steady
    }
}
