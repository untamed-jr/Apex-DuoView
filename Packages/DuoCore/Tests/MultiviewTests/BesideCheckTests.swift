import F1TV
import Foundation
import Testing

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

    @Test func protectedContentIsNotRefusal() {
        var c = BesideCheck(startedAt: 100)
        let drm = c.secondFailed(error: F1TVError.protectedContent)
        let cancelled = c.secondFailed(error: CancellationError())
        #expect(!drm)
        #expect(!cancelled)
        #expect(!c.refused)
    }

    /// Only F1 TV's own answer counts: a refusal (401/403) or another 4xx.
    @Test func f1TVsAnswerIsRefusal() {
        for error in [
            F1TVError.refused(status: 403), .refused(status: 401), .server(status: 409, message: ""),
            .server(status: 499, message: ""),
        ] {
            var c = BesideCheck(startedAt: 100)
            let answer = c.secondFailed(error: error)
            #expect(answer, "\(error)")
            #expect(c.refused, "\(error)")
        }
    }

    /// The network, a server error (5xx), being signed out, an answer that couldn't be read, or
    /// anything that isn't F1 TV's (a URLError) says nothing about two videos at once.
    @Test func otherFailureIsNotRefusal() {
        let errors: [any Error] = [
            F1TVError.network("offline"), F1TVError.server(status: 500, message: ""),
            F1TVError.server(status: 503, message: ""), F1TVError.notSignedIn, F1TVError.badResponse("x"),
            F1TVError.noVideoPlan, F1TVError.multiviewUnavailable, URLError(.notConnectedToInternet),
        ]
        for error in errors {
            var c = BesideCheck(startedAt: 100)
            let answer = c.secondFailed(error: error)
            #expect(!answer, "\(error)")
            #expect(!c.refused, "\(error)")
        }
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

    /// A stall is judged by when it began: one that began after the 30 s isn't a refusal, however
    /// long.
    @Test func longStallAfterWindowIsNotRefusal() {
        var c = BesideCheck(startedAt: 100)
        let answer = c.stalled(for: 20, at: 151)
        #expect(!answer)
        #expect(!c.refused)
    }

    /// A stall that began within the 30 s is a refusal even when it passes 8 s after them.
    @Test func stallBegunInWindowIsRefusalWhenLong() {
        var c = BesideCheck(startedAt: 100)
        let early = c.stalled(for: 8, at: 133)
        #expect(!early)
        let answer = c.stalled(for: 10, at: 135)
        #expect(answer)
        #expect(c.refused)
    }

    @Test func refusalStays() {
        var c = BesideCheck(startedAt: 100)
        _ = c.stopped(at: 105)
        let later = c.stopped(at: 200)
        #expect(later)
        #expect(c.refused)
    }
}
