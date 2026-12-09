import Foundation
import Testing
import F1TV
@testable import LiveTiming

/// The square circuit is 400 m round, its line at corner 1; corners 1, 2, 3, 4A are at 0, 0.25,
/// 0.5, 0.75 of a lap. A car at 10 m/s takes 40 s a lap.
@Suite struct CornerWatchTests {
    private static let L = MirrorFixture.lightsOut
    private static let lapM = 400.0

    private static func circuit() throws -> Circuit {
        try #require(Circuit.parse(try Fixture.json("circuit-square.json")))
    }

    private static func corner(_ n: Int, _ c: Circuit) throws -> Corner {
        try #require(c.corners.first { $0.number == n })
    }

    /// Runs the director every `stepMs` from `from` to `to`; the cuts as (time, car).
    private static func cuts(_ sq: MirrorFixture.Square, corner: Double, onboards: Set<String>,
                             from: UTCms = L, to: UTCms, stepMs: Int64 = 200) -> [(at: UTCms, car: String)] {
        var director = CornerDirector()
        var out: [(at: UTCms, car: String)] = []
        for t in stride(from: from, through: to, by: Int(stepMs)) {
            let a = CornerWatch.approaches(at: t, corner: corner, lap: sq.lap, series: sq.series, session: sq.session)
            if let car = director.step(at: t, approaches: a, onboards: onboards) { out.append((t, car)) }
        }
        return out
    }

    /// A car held at `metres` before corner 3 (half a lap round).
    private static func parked(_ car: String, metresBefore m: Double) -> MirrorFixture.Run {
        let d = 0.5 - m / lapM
        return MirrorFixture.Run(car: car, knots: [(MirrorFixture.start, d), (MirrorFixture.end, d)])
    }

    /// A car that reaches corner 3 `delay` ms after car 1 does: it waits at the grid until then.
    private static func runner(_ car: String, delay: Int64) -> MirrorFixture.Run {
        MirrorFixture.Run(car: car, knots: [(MirrorFixture.start, -0.01), (L + delay, -0.01), (MirrorFixture.end, -0.01 + Double(MirrorFixture.end - L - delay) / 40_000)])
    }

    // MARK: Corners and geometry

    @Test func fractionOfCornersRisesInDrivingDirection() throws {
        let sq = try MirrorFixture.twoSteady()
        let circuit = try Self.circuit()
        let fractions = CornerWatch.corners(circuit).map { CornerWatch.fraction(of: $0, lap: sq.lap) }
        #expect(fractions.count == 4)
        for (f, expected) in zip(fractions, [0.0, 0.25, 0.5, 0.75]) { #expect(abs(f - expected) < 1e-6) }
    }

    @Test func noCornersNoDefault() {
        let c = Circuit(outline: [], corners: [], marshalSectors: [], rotationDegrees: 0)
        #expect(CornerWatch.corners(c).isEmpty)
        #expect(CornerWatch.defaultCorner(c, remembered: CornerChoice(number: 3, letter: "")) == nil)
    }

    @Test func defaultIsRememberedElseFirst() throws {
        let p = TrackPoint(x: 0, y: 0)
        let c = Circuit(outline: [], corners: [Corner(number: 6, letter: "B", at: p), Corner(number: 2, at: p),
                                               Corner(number: 6, letter: "A", at: p)], marshalSectors: [], rotationDegrees: 0)
        #expect(CornerWatch.corners(c).map(CornerChoice.init) == [CornerChoice(number: 2, letter: ""),
                                                                  CornerChoice(number: 6, letter: "A"),
                                                                  CornerChoice(number: 6, letter: "B")])
        #expect(CornerWatch.defaultCorner(c, remembered: nil).map(CornerChoice.init) == CornerChoice(number: 2, letter: ""))
        #expect(CornerWatch.defaultCorner(c, remembered: CornerChoice(number: 6, letter: "B")).map(CornerChoice.init)
                == CornerChoice(number: 6, letter: "B"))
        // One this circuit does not have falls back to the first.
        #expect(CornerWatch.defaultCorner(c, remembered: CornerChoice(number: 9, letter: "")).map(CornerChoice.init)
                == CornerChoice(number: 2, letter: ""))
        #expect(CornerChoice(number: 6, letter: "A").matches(c.corners[2]))
        #expect(!CornerChoice(number: 6, letter: "A").matches(c.corners[0]))
    }

    // MARK: Approaches

    @Test func approachWindowEdges() throws {
        let sq = try MirrorFixture.square([Self.parked("1", metresBefore: 151), Self.parked("2", metresBefore: 150),
                                           Self.parked("3", metresBefore: -60), Self.parked("4", metresBefore: -61)])
        let a = CornerWatch.approaches(at: Self.L + 5_000, corner: 0.5, lap: sq.lap, series: sq.series, session: sq.session)
        #expect(a.map(\.car) == ["3", "2"] || a.map(\.car) == ["2", "3"], "\(a)")
        let at = Dictionary(uniqueKeysWithValues: a.map { ($0.car, $0.metres) })
        #expect(abs(try #require(at["2"]) - 150) < 0.01)
        #expect(abs(try #require(at["3"]) + 60) < 0.01)
        #expect(at["1"] == nil && at["4"] == nil)
        // Sorted nearest first: the car past the corner is the smaller number.
        #expect(a.map(\.metres) == a.map(\.metres).sorted())
    }

    @Test func aheadWrapsAroundTheLine() throws {
        // Corner 1 is at the line: a car 100 m before it is at 0.75 of the lap before.
        let sq = try MirrorFixture.square([MirrorFixture.Run(car: "1", knots: [(MirrorFixture.start, 0.75), (MirrorFixture.end, 0.75)])])
        let a = CornerWatch.approaches(at: Self.L + 5_000, corner: 0, lap: sq.lap, series: sq.series, session: sq.session)
        #expect(a.count == 1)
        #expect(abs((a.first?.metres ?? 0) - 100) < 0.01)
    }

    @Test func pitAndRetiredExcluded() throws {
        let runs = (1...4).map { Self.parked(String($0), metresBefore: Double(20 * $0)) }
        let extra: [(at: UTCms, car: String, fields: String)] = [
            (Self.L + 1_000, "1", #""InPit":true"#),
            (Self.L + 1_000, "2", #""PitOut":true"#),
            (Self.L + 1_000, "3", #""Retired":true"#),
            (Self.L + 1_000, "4", #""Stopped":true"#),
        ]
        let sq = try MirrorFixture.square(runs + [Self.parked("5", metresBefore: 30)], extra: extra)
        let before = CornerWatch.approaches(at: Self.L + 500, corner: 0.5, lap: sq.lap, series: sq.series, session: sq.session)
        #expect(Set(before.map(\.car)) == ["1", "2", "3", "4", "5"])
        let after = CornerWatch.approaches(at: Self.L + 2_000, corner: 0.5, lap: sq.lap, series: sq.series, session: sq.session)
        #expect(after.map(\.car) == ["5"])
    }

    // MARK: The director on the square

    /// Three cars 8 s apart (80 m) reach corner 3 one after another; each lap the same order.
    @Test func cutsInArrivalOrder() throws {
        let sq = try MirrorFixture.square([Self.runner("1", delay: 0), Self.runner("2", delay: 8_000), Self.runner("3", delay: 16_000)])
        let cuts = Self.cuts(sq, corner: 0.5, onboards: ["1", "2", "3"], to: Self.L + 100_000)
        #expect(cuts.count >= 6)
        #expect(cuts.map(\.car).prefix(6) == ["1", "2", "3", "1", "2", "3"], "\(cuts)")
        // Each cut comes while that car is still to reach the corner or has just passed it.
        for cut in cuts {
            let s = try #require(sq.series[cut.car])
            let d = try #require(s.distance(at: cut.at))
            let toCorner = 0.5 - (d - d.rounded(.down))
            let wrapped = toCorner - (toCorner + 0.5).rounded(.down)
            #expect(wrapped * Self.lapM >= -60 && wrapped * Self.lapM <= 150, "car \(cut.car) at \(cut.at)")
        }
        // The car arriving first is shown first and stays until it is 60 m past: the next one
        // (8 s, 80 m, behind) is already inside the window, so the cut waits for that exit.
        let first = try #require(sq.series["1"]?.time(atDistance: 0.5))
        #expect(cuts[0].at <= first - 10_000, "the nearest car is cut to as it enters the window")
        #expect(abs(cuts[1].at - (first + 6_000)) <= 400, "the next car is cut to as the first leaves")
    }

    /// The first car leaves the window (into the pit) a moment after its cut, so only the hold
    /// keeps the next car from taking over at once.
    @Test func holdsTwoAndAHalfSeconds() throws {
        let runs = [Self.runner("1", delay: 0), Self.runner("2", delay: 1_000), Self.runner("3", delay: 2_000)]
        // Car 1 enters the window 15 s - 0 before the corner and pits 0.4 s after the cut.
        let cutTime = Self.L + 5_400
        let extra: [(at: UTCms, car: String, fields: String)] = [(cutTime + 400, "1", #""InPit":true"#)]
        let sq = try MirrorFixture.square(runs, extra: extra)
        let cuts = Self.cuts(sq, corner: 0.5, onboards: ["1", "2", "3"], to: Self.L + 60_000)
        #expect(cuts.count >= 3, "\(cuts)")
        for (a, b) in zip(cuts, cuts.dropFirst()) { #expect(b.at - a.at >= CornerWatch.minHoldMs, "\(a) \(b)") }
        #expect(cuts[0].car == "1")
        #expect(cuts[1].car != "1")
        #expect(cuts[1].at - cuts[0].at <= CornerWatch.minHoldMs + 200, "taken over as soon as the hold ends")
    }

    @Test func skipsCarsWithoutOnboard() throws {
        let sq = try MirrorFixture.square([Self.runner("1", delay: 0), Self.runner("2", delay: 8_000), Self.runner("3", delay: 16_000)])
        let cuts = Self.cuts(sq, corner: 0.5, onboards: ["2"], to: Self.L + 100_000)
        // One car with an onboard is cut to again on each lap.
        #expect(cuts.count >= 2)
        #expect(cuts.allSatisfy { $0.car == "2" })
    }

    @Test func cutsAmongNineFeeds() throws {
        let runs = (1...9).map { Self.runner(String($0), delay: Int64($0 - 1) * 4_000) }
        let sq = try MirrorFixture.square(runs)
        let onboards: Set<String> = ["1", "2", "3", "4", "5", "6", "8", "9"]
        let cuts = Self.cuts(sq, corner: 0.5, onboards: onboards, to: Self.L + 120_000)
        #expect(cuts.count >= 8)
        #expect(cuts.allSatisfy { onboards.contains($0.car) })
        #expect(!cuts.contains { $0.car == "7" })
    }

    @Test func seekResetsDirector() {
        var d = CornerDirector()
        let a = [CornerApproach(car: "1", metres: 40)]
        #expect(d.step(at: 1_000_000, approaches: a, onboards: ["1"]) == "1")
        #expect(d.step(at: 1_000_200, approaches: a, onboards: ["1"]) == nil)
        // Jump of 11 s: the same car, still there, is cut to afresh.
        #expect(d.step(at: 1_011_200, approaches: a, onboards: ["1"]) == "1")
        #expect(d.current == "1")
    }

    @Test func stepBackResetsDirector() {
        var d = CornerDirector()
        let a = [CornerApproach(car: "1", metres: 40)]
        #expect(d.step(at: 1_000_000, approaches: a, onboards: ["1"]) == "1")
        #expect(d.step(at: 999_800, approaches: a, onboards: ["1"]) == "1")
        // No approaches after a reset: nothing to show, and no current.
        #expect(d.step(at: 990_000, approaches: [], onboards: ["1"]) == nil)
        #expect(d.current == nil)
    }

    @Test func prefersNearestNotPastThenMostRecentlyPassed() {
        var d = CornerDirector()
        let both = [CornerApproach(car: "1", metres: -50), CornerApproach(car: "2", metres: 20)]
        #expect(d.step(at: 1_000_000, approaches: both, onboards: ["1", "2"]) == "2")
        var e = CornerDirector()
        let passed = [CornerApproach(car: "1", metres: -50), CornerApproach(car: "2", metres: -10)]
        #expect(e.step(at: 1_000_000, approaches: passed, onboards: ["1", "2"]) == "2")
        // A car beyond the exit is never chosen.
        var f = CornerDirector()
        #expect(f.step(at: 1_000_000, approaches: [CornerApproach(car: "1", metres: -61)], onboards: ["1"]) == nil)
    }

    /// A car 50 m past the corner and another 20 m before it, in the same step: the one still
    /// to arrive is cut to.
    @Test func nearestNotPastOnTheSquare() throws {
        let sq = try MirrorFixture.square([Self.parked("1", metresBefore: -50), Self.parked("2", metresBefore: 20)])
        let t = Self.L + 5_000
        let a = CornerWatch.approaches(at: t, corner: 0.5, lap: sq.lap, series: sq.series, session: sq.session)
        #expect(a.map(\.car) == ["1", "2"], "\(a)")
        var d = CornerDirector()
        #expect(d.step(at: t, approaches: a, onboards: ["1", "2"]) == "2")
    }

    @Test func cornerTexts() {
        let c = CornerChoice(number: 6, letter: "A")
        #expect(CornerText.turn(c) == "Turn 6A")
        #expect(CornerText.turn(CornerChoice(number: 1, letter: "")) == "Turn 1")
        #expect(CornerText.into(tla: "NOR", corner: c) == "NOR into Turn 6A")
        #expect(CornerText.waiting(c) == "Waiting for a car at Turn 6A")
        #expect(CornerText.pickCorner == "Pick a corner")
        #expect(CornerText.onboardsOnly == "Only cars with an onboard playing")
        #expect(CornerText.stop == "Stop")
        #expect(CornerText.notAvailable == "Watch This Corner needs the circuit map and two onboards \u{2014} not available for this session")
        #expect(CornerText.needs == "Needs a multiview with the circuit map and two onboards playing")
    }

    // MARK: The race slice

    @Test func saoPauloTurnOneCuts() throws {
        let race = try MirrorFixture.race()
        let circuit = try #require(Circuit.parse(try Fixture.json("circuit-14-2026.json")))
        let turnOne = try #require(CornerWatch.corners(circuit).first)
        #expect(turnOne.number == 1)
        let frac = CornerWatch.fraction(of: turnOne, lap: race.lap)
        let onboards = Set(race.series.keys)
        var director = CornerDirector()
        var cuts: [(at: UTCms, car: String)] = []
        for t in stride(from: Fixture.raceLightsOut, through: MirrorFixture.sliceEnd(race), by: 200) {
            let a = CornerWatch.approaches(at: t, corner: frac, lap: race.lap, series: race.series, session: race.session)
            if let car = director.step(at: t, approaches: a, onboards: onboards) { cuts.append((t, car)) }
        }
        print("saoPauloTurnOneCuts: \(cuts.count) cuts")
        #expect(cuts.count >= 20, "\(cuts.count) cuts")
        for (a, b) in zip(cuts, cuts.dropFirst()) { #expect(b.at - a.at >= CornerWatch.minHoldMs) }
        // The cut car really does reach (or has just passed) Turn 1: its own series gets to the
        // corner within a bounded time of the cut. This reads the future, which a test may.
        for cut in cuts {
            let s = try #require(race.series[cut.car])
            let d = try #require(s.distance(at: cut.at))
            let ahead = frac - (d - d.rounded(.down))
            let wrapped = ahead - (ahead + 0.5).rounded(.down)
            let reach = try #require(s.time(atDistance: d + wrapped), "car \(cut.car) at \(cut.at)")
            #expect(reach - cut.at >= -10_000 && reach - cut.at <= 25_000, "car \(cut.car) reaches Turn 1 \(reach - cut.at) ms from its cut")
        }
    }

    /// Approaches read nothing after `t`: series that stop at each car's first sample after `t`
    /// (the one-sample read-ahead `distance(at:)` interpolates with) give the same approaches as
    /// the whole slice's.
    @Test func approachesReadNothingAfterT() throws {
        let race = try MirrorFixture.race()
        let circuit = try #require(Circuit.parse(try Fixture.json("circuit-14-2026.json")))
        let frac = CornerWatch.fraction(of: try #require(CornerWatch.corners(circuit).first), lap: race.lap)
        var cut: [String: DistanceSeries] = Dictionary(uniqueKeysWithValues: race.series.keys.map { ($0, DistanceSeries()) })
        var steps = 0, nonEmpty = 0
        for t in stride(from: Fixture.raceLightsOut, through: MirrorFixture.sliceEnd(race), by: 2_000) {
            for car in cut.keys {
                let times = try #require(race.session.positions.cars[car]).times
                let next = F1Values.lastIndex(in: times, atOrBefore: t).map { $0 + 1 } ?? 0
                cut[car]?.extend(car: car, session: race.session, lap: race.lap, upTo: next < times.count ? times[next] : t)
            }
            let live = CornerWatch.approaches(at: t, corner: frac, lap: race.lap, series: cut, session: race.session)
            let full = CornerWatch.approaches(at: t, corner: frac, lap: race.lap, series: race.series, session: race.session)
            #expect(live == full, "t \(t)")
            steps += 1
            if !full.isEmpty { nonEmpty += 1 }
        }
        #expect(steps >= 300)
        #expect(nonEmpty >= 20, "the check must see cars at the corner")
    }
}
