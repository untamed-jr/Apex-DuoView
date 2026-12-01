import Testing
import Foundation
@testable import Multiview

@Suite struct BesideCheckTests {
    @Test func notRefusedToStart() {
        let c = BesideCheck(startedAt: 100)
        #expect(!c.refused)
    }

    @Test func refusedWhenSecondFails() {
        var c = BesideCheck(startedAt: 100)
        let answer = c.secondFailed()
        #expect(answer)
        #expect(c.refused)
    }

    @Test func refusedWhenEitherStopsWithin30s() {
        var c = BesideCheck(startedAt: 100)
        let answer = c.stopped(at: 112)
        #expect(answer)
        #expect(c.refused)
        var edge = BesideCheck(startedAt: 100)
        let atEdge = edge.stopped(at: 100 + BesideCheck.watchSeconds)
        #expect(atEdge)
    }

    @Test func laterStopIsNotRefusal() {
        var c = BesideCheck(startedAt: 100)
        let answer = c.stopped(at: 131)
        #expect(!answer)
        #expect(!c.refused)
    }

    @Test func shortStallIsNotRefusal() {
        var c = BesideCheck(startedAt: 100)
        let brief = c.stalled(for: 3, at: 105)
        let atLimit = c.stalled(for: BesideCheck.stallSeconds, at: 110)
        #expect(!brief)
        #expect(!atLimit)
        #expect(!c.refused)
    }

    @Test func longStallWithinWindowIsRefusal() {
        var c = BesideCheck(startedAt: 100)
        let answer = c.stalled(for: 8.5, at: 120)
        #expect(answer)
        #expect(c.refused)
    }

    @Test func longStallAfterWindowIsNotRefusal() {
        var c = BesideCheck(startedAt: 100)
        let answer = c.stalled(for: 20, at: 140)
        #expect(!answer)
        #expect(!c.refused)
    }

    @Test func refusalStays() {
        var c = BesideCheck(startedAt: 100)
        _ = c.stopped(at: 105)
        let later = c.stopped(at: 200)
        #expect(later)
        #expect(c.refused)
    }
}
