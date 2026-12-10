import F1TV
import Foundation
import Testing

@testable import LiveTiming

/// B8-DIR: battle detection, ranking and the offers' cool-downs, on the São Paulo 2026 race
/// (`RaceFixture`: 2 minutes before lights out to 12 minutes after; laps of about 1:26) and on
/// hand-written timing.
@Suite struct AutoDirectorTests {
    static func number(_ tla: String, in session: LoadedSession) throws -> String {
        try #require(session.drivers.first { $0.value.tla == tla }?.key)
    }

    static func pair(_ front: String, _ back: String, in session: LoadedSession) throws -> BattlePair {
        BattlePair(front: try number(front, in: session), back: try number(back, in: session))
    }

    @Test func closeForTwoLapsInTheRace() throws {
        let race = try RaceFixture.race()
        let lightsOut = Fixture.raceLightsOut
        let hadRus = try Self.pair("HAD", "RUS", in: race)
        // HAD (P4) and RUS (P5) have been within 1.0 s without a break for two of RUS's laps at
        // 3 min 10 s after lights out, not 5 s before.
        #expect(BattleWatch.battles(at: lightsOut + 185_000, session: race).isEmpty)
        let at190 = BattleWatch.battles(at: lightsOut + 190_000, session: race)
        #expect(at190.map(\.pair) == [hadRus])
        #expect(at190.first?.position == 4)
        #expect(at190.first?.reason == .close)
        #expect(at190.first?.gapMs == 740)
        // Later several at once, front of the race first.
        let at225 = BattleWatch.battles(at: lightsOut + 225_000, session: race)
        #expect(
            at225.map(\.pair) == [
                try Self.pair("ALB", "PIA", in: race), try Self.pair("PIA", "HAM", in: race),
                try Self.pair("PER", "BOR", in: race),
            ])
        #expect(at225.map(\.position) == [7, 8, 20])
    }

    @Test func closingOverThreeLapsInTheRace() throws {
        let race = try RaceFixture.race()
        let lightsOut = Fixture.raceLightsOut
        // VER's gap at the line to ALB shrank on each of the last three laps, by over 0.9 s.
        let at375 = BattleWatch.battles(at: lightsOut + 375_000, session: race)
        let albVer = try #require(at375.first { $0.pair == (try? Self.pair("ALB", "VER", in: race)) })
        #expect(albVer.reason == .closing)
        #expect(albVer.position == 7)
        #expect(albVer.gapMs == 350)
        #expect(BattleWatch.closing(albVer.pair, at: lightsOut + 375_000, timing: race.timing))
        // Not two laps earlier.
        #expect(!BattleWatch.closing(albVer.pair, at: lightsOut + 200_000, timing: race.timing))
    }

    @Test func nothingPastThePicture() throws {
        // The battles at t from a session cut at t are the whole session's at t.
        let race = try RaceFixture.race()
        for offset: Int64 in [190_000, 375_000, 560_000] {
            let t = Fixture.raceLightsOut + offset
            let cut = try RaceFixture.load("sp26-race", streamStart: Fixture.raceStart, cutAt: t)
            #expect(BattleWatch.battles(at: t, session: cut) == BattleWatch.battles(at: t, session: race))
            #expect(BattleWatch.quiet(at: t, session: cut) == BattleWatch.quiet(at: t, session: race))
        }
    }

    @Test func quietOnTheFirstLapUnderARedFlagAndOutsideRaces() throws {
        let race = try RaceFixture.race()
        let lightsOut = Fixture.raceLightsOut
        // The leader finishes lap 1 about 1 min 32 s after lights out.
        #expect(BattleWatch.quiet(at: lightsOut - 60_000, session: race))
        #expect(BattleWatch.quiet(at: lightsOut + 60_000, session: race))
        #expect(!BattleWatch.quiet(at: lightsOut + 100_000, session: race))
        // Qualifying: intervals are lap-time differences, never a battle.
        let quali = try RaceFixture.quali()
        #expect(BattleWatch.quiet(at: Fixture.qualiQ1 + 60_000, session: quali))
        #expect(BattleWatch.battles(at: Fixture.qualiQ1 + 60_000, session: quali).isEmpty)
        // A red flag.
        let red = RaceFixture.synthetic(
            timing: [
                timingLine("00:00:01.000", [("1", #""Position":"1","NumberOfLaps":"3""#)])
            ],
            trackStatus: lines(#"00:00:05.000{"Status":"5"}"#, #"00:00:09.000{"Status":"1"}"#))
        #expect(!BattleWatch.quiet(at: 1_004_000, session: red))
        #expect(BattleWatch.quiet(at: 1_006_000, session: red))
        #expect(!BattleWatch.quiet(at: 1_010_000, session: red))
    }

    @Test func quietUnderASafetyCarOrAVSC() {
        // The controller's ruling: as under a red flag, no offers under a safety car (4), a VSC
        // (6) or a VSC ending (7).
        let session = RaceFixture.synthetic(
            timing: [
                timingLine("00:00:01.000", [("1", #""Position":"1","NumberOfLaps":"3""#)])
            ],
            trackStatus: lines(
                #"00:00:05.000{"Status":"4"}"#, #"00:00:09.000{"Status":"1"}"#, #"00:00:12.000{"Status":"6"}"#,
                #"00:00:15.000{"Status":"7"}"#, #"00:00:17.000{"Status":"1"}"#))
        #expect(!BattleWatch.quiet(at: 1_004_000, session: session))
        #expect(BattleWatch.quiet(at: 1_006_000, session: session))
        #expect(!BattleWatch.quiet(at: 1_010_000, session: session))
        #expect(BattleWatch.quiet(at: 1_013_000, session: session))
        #expect(BattleWatch.quiet(at: 1_016_000, session: session))
        #expect(!BattleWatch.quiet(at: 1_018_000, session: session))
    }

    static let closePair = timingLine(
        "00:00:01.000",
        [
            ("1", #""Position":"1","NumberOfLaps":"2""#),
            ("4", #""Position":"2","IntervalToPositionAhead":{"Value":"+0.800"},"LastLapTime":{"Value":"0:05.000"}"#),
        ])

    @Test func onlyGreenRunningCounts() {
        // Laps of 5 s: close for 10 s. Behind a safety car from 2 s to 8 s the pair is within
        // 1.0 s throughout, but the 2 laps count only from the restart: a battle at 18 s, not 11 s.
        let session = RaceFixture.synthetic(
            timing: [Self.closePair],
            trackStatus: lines(#"00:00:02.000{"Status":"4"}"#, #"00:00:08.000{"Status":"1"}"#))
        let pair = BattlePair(front: "1", back: "4")
        #expect(BattleWatch.battles(at: 1_011_000, session: session).isEmpty)
        #expect(BattleWatch.battles(at: 1_017_999, session: session).isEmpty)
        #expect(
            BattleWatch.battles(at: 1_018_000, session: session)
                == [BattleCandidate(pair: pair, position: 1, gapMs: 800, reason: .close)])
        // The same timing with no safety car: a battle from 11 s.
        let green = RaceFixture.synthetic(timing: [Self.closePair])
        #expect(BattleWatch.battles(at: 1_011_000, session: green).map(\.pair) == [pair])
    }

    @Test func closeNeedsTwoLapsWithoutABreak() {
        // Laps of 5 s: close for 10 s. A gap over 1.0 s at 9 s starts the count again.
        let session = RaceFixture.synthetic(timing: [
            timingLine(
                "00:00:01.000",
                [
                    ("1", #""Position":"1","NumberOfLaps":"2""#),
                    (
                        "4",
                        #""Position":"2","IntervalToPositionAhead":{"Value":"+0.800"},"LastLapTime":{"Value":"0:05.000"}"#
                    ),
                    ("16", #""Position":"3","IntervalToPositionAhead":{"Value":"+2.000"}"#),
                ]),
            timingLine("00:00:06.000", [("4", #""IntervalToPositionAhead":{"Value":"+0.700"}"#)]),
            timingLine("00:00:09.000", [("4", #""IntervalToPositionAhead":{"Value":"+1.200"}"#)]),
            timingLine("00:00:10.000", [("4", #""IntervalToPositionAhead":{"Value":"+0.600"}"#)]),
            timingLine("00:00:25.000", [("4", #""InPit":true"#)]),
        ])
        let pair = BattlePair(front: "1", back: "4")
        #expect(BattleWatch.battles(at: 1_008_900, session: session).isEmpty)
        #expect(BattleWatch.battles(at: 1_019_999, session: session).isEmpty)
        #expect(
            BattleWatch.battles(at: 1_020_000, session: session)
                == [BattleCandidate(pair: pair, position: 1, gapMs: 600, reason: .close)])
        // In the pits: no battle.
        #expect(BattleWatch.battles(at: 1_025_000, session: session).isEmpty)
    }

    @Test func yourDriverFirst() {
        func battle(_ front: String, _ back: String, _ position: Int) -> BattleCandidate {
            BattleCandidate(pair: BattlePair(front: front, back: back), position: position, gapMs: 500, reason: .close)
        }
        let all = [battle("1", "4", 1), battle("16", "44", 5), battle("81", "63", 9)]
        #expect(BattleWatch.ranked(all, favourite: nil) == all)
        #expect(BattleWatch.ranked(all, favourite: "63").map(\.position) == [9, 1, 5])
        #expect(BattleWatch.ranked(all, favourite: "16").map(\.position) == [5, 1, 9])
        #expect(BattleWatch.ranked(all.reversed(), favourite: "99").map(\.position) == [1, 5, 9])
    }

    // MARK: The offers

    static let a = BattleCandidate(pair: BattlePair(front: "1", back: "4"), position: 1, gapMs: 600, reason: .close)
    static let b = BattleCandidate(pair: BattlePair(front: "16", back: "44"), position: 5, gapMs: 400, reason: .close)

    @Test func oneOfferAtATimeAndOneAMinute() {
        var coach = DirectorCoach()
        let t0: UTCms = 10_000_000
        let yes: (BattlePair) -> Bool = { _ in true }
        #expect(coach.step(at: t0, motion: .play, battles: [Self.a, Self.b], quiet: false, offerable: yes) == Self.a)
        // Still battling: the same offer, its gap updated.
        var closer = Self.a
        closer.gapMs = 300
        #expect(
            coach.step(at: t0 + 1_000, motion: .play, battles: [Self.b, closer], quiet: false, offerable: yes) == closer
        )
        // Its battle ends: it goes; the other waits for the minute.
        #expect(coach.step(at: t0 + 2_000, motion: .play, battles: [Self.b], quiet: false, offerable: yes) == nil)
        #expect(coach.step(at: t0 + 59_999, motion: .play, battles: [Self.b], quiet: false, offerable: yes) == nil)
        #expect(coach.step(at: t0 + 60_000, motion: .play, battles: [Self.b], quiet: false, offerable: yes) == Self.b)
    }

    @Test func dismissRestsThePairForFiveMinutes() {
        var coach = DirectorCoach()
        let t0: UTCms = 10_000_000
        let yes: (BattlePair) -> Bool = { _ in true }
        #expect(coach.step(at: t0, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == Self.a)
        coach.dismiss(at: t0)
        #expect(coach.offer == nil)
        // Every second for 5 minutes: never offered again, though it battles on.
        var t = t0 + 1_000
        while t < t0 + 300_000 {
            #expect(coach.step(at: t, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == nil)
            t += 1_000
        }
        #expect(coach.step(at: t0 + 300_000, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == Self.a)
    }

    @Test func aPassInsideThePairIsTheSameBattle() {
        let yes: (BattlePair) -> Bool = { _ in true }
        let t0: UTCms = 10_000_000
        var passed = Self.a
        passed.pair = BattlePair(front: "4", back: "1")
        passed.gapMs = 200
        // A standing offer follows the pass, its order and gap updated.
        var follower = DirectorCoach()
        #expect(follower.step(at: t0, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == Self.a)
        #expect(follower.step(at: t0 + 1_000, motion: .play, battles: [passed], quiet: false, offerable: yes) == passed)
        // A dismissed pair stays resting for the 5 minutes after one passes the other.
        var coach = DirectorCoach()
        #expect(coach.step(at: t0, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == Self.a)
        coach.dismiss(at: t0)
        var t = t0 + 1_000
        while t < t0 + 300_000 {
            #expect(coach.step(at: t, motion: .play, battles: [passed], quiet: false, offerable: yes) == nil)
            t += 1_000
        }
        #expect(coach.step(at: t0 + 300_000, motion: .play, battles: [passed], quiet: false, offerable: yes) == passed)
    }

    @Test func withdrawKeepsTheRestsAndTheMinute() {
        let yes: (BattlePair) -> Bool = { _ in true }
        let t0: UTCms = 10_000_000
        var coach = DirectorCoach()
        #expect(coach.step(at: t0, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == Self.a)
        coach.dismiss(at: t0)
        // Unavailable for a moment (Rivals opened and closed): the rest and the minute stay.
        coach.withdraw()
        let both = [Self.a, Self.b]
        #expect(coach.step(at: t0 + 1_000, motion: .play, battles: both, quiet: false, offerable: yes) == nil)
        #expect(coach.step(at: t0 + 59_500, motion: .play, battles: both, quiet: false, offerable: yes) == nil)
        #expect(coach.step(at: t0 + 60_000, motion: .play, battles: both, quiet: false, offerable: yes) == Self.b)
    }

    @Test func anUntouchedOfferGoesAfterThirtySeconds() {
        var coach = DirectorCoach()
        let t0: UTCms = 10_000_000
        let yes: (BattlePair) -> Bool = { _ in true }
        var shown: [UTCms: BattleCandidate?] = [:]
        var t = t0
        while t <= t0 + 60_000 {
            shown[t] = coach.step(at: t, motion: .play, battles: [Self.a, Self.b], quiet: false, offerable: yes)
            t += 500
        }
        #expect(shown[t0] == Self.a)
        #expect(shown[t0 + 30_000] == Self.a)
        #expect(shown[t0 + 30_500] == .some(nil))
        #expect(shown[t0 + 59_500] == .some(nil))
        // A minute after it was offered, the next pair; the expired one rests.
        #expect(shown[t0 + 60_000] == Self.b)
    }

    @Test func quietAndNotOfferable() {
        var coach = DirectorCoach()
        let t0: UTCms = 10_000_000
        #expect(coach.step(at: t0, motion: .play, battles: [Self.a], quiet: true, offerable: { _ in true }) == nil)
        // A pair whose onboards can't be shown is passed over.
        #expect(
            coach.step(
                at: t0 + 500, motion: .play, battles: [Self.a, Self.b], quiet: false, offerable: { $0 != Self.a.pair })
                == Self.b)
        // Its onboards now both on screen: the offer goes.
        #expect(
            coach.step(
                at: t0 + 1_000, motion: .play, battles: [Self.a, Self.b], quiet: false, offerable: { _ in false })
                == nil)
        // Quiet (a red flag) withdraws an offer.
        var other = DirectorCoach()
        #expect(other.step(at: t0, motion: .play, battles: [Self.a], quiet: false, offerable: { _ in true }) == Self.a)
        #expect(
            other.step(at: t0 + 500, motion: .play, battles: [Self.a], quiet: true, offerable: { _ in true }) == nil)
    }

    @Test func aRewindForgetsWhatCameLater() {
        var coach = DirectorCoach()
        let t0: UTCms = 10_000_000
        let yes: (BattlePair) -> Bool = { _ in true }
        #expect(coach.step(at: t0, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == Self.a)
        coach.dismiss(at: t0 + 1_000)
        // A seek back to before the offer: nothing on that tick (the clock may still read the old
        // time), then the pair is offered again at once: its rest and the minute were later.
        #expect(coach.step(at: t0 - 20_000, motion: .seek, battles: [Self.a], quiet: false, offerable: yes) == nil)
        #expect(coach.step(at: t0 - 19_750, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == Self.a)
        // A step back of 500 ms or more in play counts as a seek: the offer goes at once.
        #expect(coach.step(at: t0 - 21_000, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == nil)
        // A forward jump keeps the rest decided before it.
        var jumper = DirectorCoach()
        #expect(jumper.step(at: t0, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == Self.a)
        jumper.dismiss(at: t0)
        #expect(jumper.step(at: t0 + 120_000, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == nil)
        #expect(jumper.step(at: t0 + 121_000, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == nil)
        #expect(jumper.step(at: t0 + 300_000, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == nil)
        #expect(jumper.step(at: t0 + 300_500, motion: .play, battles: [Self.a], quiet: false, offerable: yes) == Self.a)
    }

    @Test func words() {
        #expect(
            DirectorText.offer(position: 4, front: "NOR", back: "PIA", gapMs: 600)
                == "Battle for P4: NOR and PIA, 0.6 s. Show onboards?")
        #expect(DirectorText.gap(1_049) == "1.0 s")
        #expect(DirectorText.gap(-5) == "0.0 s")
    }
}
