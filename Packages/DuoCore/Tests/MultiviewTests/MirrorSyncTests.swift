import Foundation
import LiveTiming
import Testing

@testable import Multiview

@Suite struct MirrorSyncTests {
    /// A nudge to `rate`, within rounding.
    static func isNudge(_ action: SyncAction, _ rate: Double) -> Bool {
        if case .nudge(let r) = action { return abs(r - rate) < 1e-12 }
        return false
    }

    // MARK: MirrorSync.action

    @Test func firstAlignmentSeeks() {
        // Not aligned yet: a seek, however small the error.
        #expect(MirrorSync.action(error: 0.02, lagRate: 0, baseRate: 1, aligned: false) == .seek(by: -0.02))
        #expect(MirrorSync.action(error: -0.3, lagRate: 0.05, baseRate: 1, aligned: false) == .seek(by: 0.3))
    }

    @Test func beyondOneSecondSeeks() {
        #expect(MirrorSync.action(error: 1.5, lagRate: 0, baseRate: 1, aligned: true) == .seek(by: -1.5))
        #expect(MirrorSync.action(error: -2, lagRate: 0, baseRate: 1, aligned: true) == .seek(by: 2))
        // One second exactly is still corrected by rate.
        #expect(Self.isNudge(MirrorSync.action(error: 1.0, lagRate: 0, baseRate: 1, aligned: true), 0.9))
    }

    @Test func noneWithinTolerance() {
        #expect(MirrorSync.action(error: 0.05, lagRate: 0, baseRate: 1, aligned: true) == SyncAction.none)
        #expect(MirrorSync.action(error: -0.04, lagRate: 0.004, baseRate: 1.5, aligned: true) == SyncAction.none)
        // No comparable time, or a broken one: leave the feed alone.
        #expect(MirrorSync.action(error: nil, lagRate: 0, baseRate: 1, aligned: false) == SyncAction.none)
        #expect(MirrorSync.action(error: .nan, lagRate: 0, baseRate: 1, aligned: true) == SyncAction.none)
        #expect(MirrorSync.action(error: .infinity, lagRate: 0, baseRate: 1, aligned: true) == SyncAction.none)
        // Within tolerance but the lag is moving: follow it.
        #expect(Self.isNudge(MirrorSync.action(error: 0, lagRate: 0.01, baseRate: 1, aligned: true), 0.99))
    }

    /// Nudging starts beyond 0.05 s and, once started, carries on down to 0.03 s.
    @Test func nudgeHasHysteresis() {
        #expect(MirrorSync.action(error: 0.04, lagRate: 0, baseRate: 1, aligned: true) == SyncAction.none)
        #expect(Self.isNudge(MirrorSync.action(error: 0.06, lagRate: 0, baseRate: 1, aligned: true), 0.97))
        #expect(
            Self.isNudge(MirrorSync.action(error: 0.04, lagRate: 0, baseRate: 1, aligned: true, nudging: true), 0.98))
        #expect(
            Self.isNudge(MirrorSync.action(error: -0.04, lagRate: 0, baseRate: 1, aligned: true, nudging: true), 1.02))
        #expect(
            MirrorSync.action(error: 0.03, lagRate: 0, baseRate: 1, aligned: true, nudging: true) == SyncAction.none)
        #expect(
            MirrorSync.action(error: -0.02, lagRate: 0, baseRate: 1, aligned: true, nudging: true) == SyncAction.none)
    }

    @Test func followsLagDrift() {
        // The lag grows 0.05 s each second: the held feed plays 5 % slow to stay on it.
        #expect(Self.isNudge(MirrorSync.action(error: 0, lagRate: 0.05, baseRate: 1, aligned: true), 0.95))
        #expect(Self.isNudge(MirrorSync.action(error: 0, lagRate: -0.05, baseRate: 2, aligned: true), 2.1))
        // Never past ±10 %.
        #expect(Self.isNudge(MirrorSync.action(error: 0, lagRate: 0.5, baseRate: 1, aligned: true), 0.9))
    }

    @Test func correctsErrorOverTwoSeconds() {
        // 0.1 s ahead, closed over 2 s: 5 % slow.
        #expect(Self.isNudge(MirrorSync.action(error: 0.1, lagRate: 0, baseRate: 1, aligned: true), 0.95))
        // 0.4 s would want 20 %: clamped to 10 %.
        #expect(Self.isNudge(MirrorSync.action(error: 0.4, lagRate: 0, baseRate: 1, aligned: true), 0.9))
        #expect(Self.isNudge(MirrorSync.action(error: -0.4, lagRate: 0, baseRate: 1, aligned: true), 1.1))
    }

    // MARK: MirrorSmoother

    @Test func smootherHalvesAStep() {
        var s = MirrorSmoother()
        #expect(s.update(lagSeconds: 0, at: 10) == (lag: 0, rate: 0))
        let first = s.update(lagSeconds: 1, at: 10.5)
        #expect(abs(first.lag - 0.5) < 1e-9 && abs(first.rate - 1) < 1e-9)
        let second = s.update(lagSeconds: 1, at: 11)
        #expect(abs(second.lag - 0.75) < 1e-9 && abs(second.rate - 0.5) < 1e-9)
        // More than a second since the last update: the whole step at once.
        let third = s.update(lagSeconds: 3, at: 12.5)
        #expect(third.lag == 3 && third.rate == 0)
    }

    @Test func smootherResetsAfterGap() {
        var s = MirrorSmoother()
        _ = s.update(lagSeconds: 0, at: 0)
        _ = s.update(lagSeconds: 1, at: 0.5)
        // More than a second later: the raw lag, rate 0.
        #expect(s.update(lagSeconds: 2, at: 1.6) == (lag: 2, rate: 0))
        // A clock that steps back starts again too.
        #expect(s.update(lagSeconds: 4, at: 1.0) == (lag: 4, rate: 0))
        s.reset()
        #expect(s.update(lagSeconds: 7, at: 1.2) == (lag: 7, rate: 0))
    }

    // MARK: MirrorTrend

    @Test func trendOverThreeSeconds() {
        var trend = MirrorTrend()
        let t0: UTCms = 1_000_000
        // Under 3 s of history: nothing to say.
        #expect(trend.update(gapMs: 800, at: t0) == nil)
        #expect(trend.update(gapMs: 790, at: t0 + 1_000) == nil)
        #expect(trend.update(gapMs: 760, at: t0 + 2_000) == nil)
        // 3 s on, 60 ms less: closing.
        #expect(trend.update(gapMs: 740, at: t0 + 3_000) == .closing)
        // Against 790 at t0 + 1 s: 50 ms is not beyond 50.
        #expect(trend.update(gapMs: 740, at: t0 + 4_000) == .steady)
        // Against 760 at t0 + 2 s.
        #expect(trend.update(gapMs: 820, at: t0 + 5_000) == .growing)
        // A step back starts the history again.
        #expect(trend.update(gapMs: 820, at: t0 + 4_500) == nil)
        #expect(trend.update(gapMs: 700, at: t0 + 7_500) == .closing)
    }
}
