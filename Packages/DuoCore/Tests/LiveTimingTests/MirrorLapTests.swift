import F1TV
import Foundation
import Testing

@testable import LiveTiming

/// Task 1's helpers: the São Paulo race slice with positions and its lap geometry, and a
/// synthetic two-car race on the square circuit.
enum MirrorFixture {
    /// The race slice as `RaceFixture.load` builds it, plus its positions, the lap geometry from
    /// MultiViewer's Interlagos outline, and every car's distance over the whole slice.
    struct Race: Sendable {
        var session: LoadedSession
        var lap: LapGeometry
        var series: [String: DistanceSeries]
    }

    static let loadedRace: Race? = try? loadRace()

    static func race() throws -> Race { try #require(loadedRace) }

    static func loadRace() throws -> Race {
        var session = try RaceFixture.load("sp26-race", streamStart: Fixture.raceStart)
        session.positions = PositionSeries.parse(lines: try Fixture.lines("sp26-race/Position.z.jsonStream"))
        let outline = try #require(Circuit.parse(try Fixture.json("circuit-14-2026.json"))).outline
        let lap = try #require(LapGeometry.make(outline: outline, session: session))
        var series: [String: DistanceSeries] = [:]
        for car in session.positions.cars.keys {
            series[car] = DistanceSeries.build(car: car, session: session, lap: lap, upTo: .max)
        }
        return Race(session: session, lap: lap, series: series)
    }

    /// The last position sample of the slice.
    static func sliceEnd(_ race: Race) -> UTCms {
        race.session.positions.cars.values.compactMap(\.last).max() ?? Fixture.raceLightsOut
    }

    /// Two cars running within 2 s of each other at every lap both finished in the slice, at
    /// least 4 laps; of those, the pair with the smallest mean gap at the line.
    struct ClosePair {
        var a: String
        var b: String
        var laps: [Int]
        var meanGapMs: Double
    }

    static func closestPair(_ session: LoadedSession) -> ClosePair? {
        var crossings: [String: [Int: UTCms]] = [:]
        for car in session.positions.cars.keys {
            let laps = session.timing.completedLaps(of: car, upTo: .max)
            crossings[car] = Dictionary(laps.map { ($0.lap, $0.crossedAt) }, uniquingKeysWith: { first, _ in first })
        }
        let cars = crossings.keys.sorted()
        var best: ClosePair?
        for (i, a) in cars.enumerated() {
            for b in cars[(i + 1)...] {
                guard let ca = crossings[a], let cb = crossings[b] else { continue }
                let common = Set(ca.keys).intersection(cb.keys).sorted()
                let gaps = common.compactMap { k in ca[k].flatMap { x in cb[k].map { abs($0 - x) } } }
                guard common.count >= 4, gaps.allSatisfy({ $0 <= 2_000 }) else { continue }
                let mean = Double(gaps.reduce(0, +)) / Double(gaps.count)
                if mean < best?.meanGapMs ?? .infinity { best = ClosePair(a: a, b: b, laps: common, meanGapMs: mean) }
            }
        }
        return best
    }

    // MARK: The square circuit

    /// The stream's start; lights out comes 10 s later.
    static let start: UTCms = 1_000_000
    static let lightsOut: UTCms = start + 10_000
    /// Position samples run to here, every 250 ms.
    static let end: UTCms = start + 400_000

    static let drivers: [String: DriverInfo] = [
        "1": DriverInfo(
            number: "1", tla: "HAM", firstName: "A", lastName: "Ahead", teamName: "T1", teamColour: "FF0000"),
        "2": DriverInfo(
            number: "2", tla: "VER", firstName: "B", lastName: "Behind", teamName: "T2", teamColour: "0000FF"),
    ]

    /// One car on the square: its race distance at moments (laps, linear between them, held
    /// before the first and after the last), moments without a position sample, and the lap
    /// time sent with each crossing.
    struct Run {
        var car: String
        var knots: [(at: UTCms, d: Double)]
        var holes: [Range<UTCms>] = []
        var lapTimes: [Int: String] = [:]

        func distance(at u: UTCms) -> Double {
            guard let first = knots.first, let last = knots.last else { return 0 }
            if u <= first.at { return first.d }
            if u >= last.at { return last.d }
            let i = knots.lastIndex { $0.at <= u } ?? 0
            let a = knots[i]
            let b = knots[i + 1]
            return a.d + (b.d - a.d) * Double(u - a.at) / Double(b.at - a.at)
        }

        /// When the run first reaches each whole lap from 1 on: its crossings of the line.
        var crossings: [(lap: Int, at: UTCms)] {
            var out: [(lap: Int, at: UTCms)] = []
            for (a, b) in zip(knots, knots.dropFirst()) where b.d > a.d {
                var k = max(Int(a.d.rounded(.down)) + 1, 1)
                while Double(k) <= b.d {
                    let f = (Double(k) - a.d) / (b.d - a.d)
                    out.append((k, a.at + Int64((f * Double(b.at - a.at)).rounded())))
                    k += 1
                }
            }
            return out
        }
    }

    /// A lap of `lapMs` from `d0` at `from`, as knots on to `to`.
    static func steady(from: UTCms, d0: Double, lapMs: Double = 40_000, to: UTCms = end) -> [(at: UTCms, d: Double)] {
        [(from, d0), (to, d0 + Double(to - from) / lapMs)]
    }

    struct Square {
        var session: LoadedSession
        var lap: LapGeometry
        var series: [String: DistanceSeries]
        var crossings: [String: [(lap: Int, at: UTCms)]]
    }

    /// The race on `circuit-square.json`, its line at outline point 1 (1000, 0), driven in the
    /// outline's order. Positions come from `zLine`, TimingData lines give the crossings (with
    /// `Run.lapTimes`) and `extra` (a car's fields at a moment); SessionStatus says "Started" at
    /// `lightsOut` unless `started` is false.
    static func square(
        _ runs: [Run], extra: [(at: UTCms, car: String, fields: String)] = [],
        started: Bool = true
    ) throws -> Square {
        let outline = try #require(Circuit.parse(try Fixture.json("circuit-square.json"))).outline
        let lap = try #require(LapGeometry(outline: outline, startIndex: 1, forward: true))
        let geometry = TrackGeometry(outline: OutlineTracer.outline(outline, startingAt: 1))

        var positions: [StreamLine] = []
        for u in stride(from: start, through: end, by: 250) {
            let entries = runs.filter { run in !run.holes.contains { $0.contains(u) } }.map { run -> String in
                let d = run.distance(at: u)
                var p = geometry.point(atProgress: d - d.rounded(.down))
                // F1's (0,0) samples are skipped; the square's corner at the origin is a real place.
                if p.x == 0 && p.y == 0 { p.x = 0.01 }
                return #""\#(run.car)":{"Status":"OnTrack","X":\#(p.x),"Y":\#(p.y),"Z":0}"#
            }
            positions.append(
                zLine(
                    u - start,
                    #"{"Position":[{"Timestamp":"\#(iso(u))","Entries":{\#(entries.joined(separator: ","))}}]}"#))
        }

        var timing: [(at: UTCms, json: String)] = [
            (
                start,
                #"{"Lines":{"#
                    + runs.enumerated().map { #""\#($1.car)":{"Position":"\#($0 + 1)"}"# }.joined(separator: ",") + "}}"
            )
        ]
        var crossings: [String: [(lap: Int, at: UTCms)]] = [:]
        for run in runs {
            crossings[run.car] = run.crossings
            for c in run.crossings {
                let time = run.lapTimes[c.lap].map { #","LastLapTime":{"Value":"\#($0)"}"# } ?? ""
                timing.append((c.at, #"{"Lines":{"\#(run.car)":{"NumberOfLaps":\#(c.lap)\#(time)}}}"#))
            }
        }
        for e in extra { timing.append((e.at, #"{"Lines":{"\#(e.car)":{\#(e.fields)}}}"#)) }
        let timingLines = try timing.enumerated().sorted { ($0.element.at, $0.offset) < ($1.element.at, $1.offset) }
            .map { StreamLine(offsetMs: $0.element.at - start, json: try JSONValue.parse(Data($0.element.json.utf8))) }
        let status =
            started
            ? [StreamLine(offsetMs: lightsOut - start, json: try JSONValue.parse(Data(#"{"Status":"Started"}"#.utf8)))]
            : []

        var session = RaceFixture.synthetic(timing: timingLines, sessionStatus: status, drivers: drivers, start: start)
        session.positions = PositionSeries.parse(lines: positions)
        var series: [String: DistanceSeries] = [:]
        for run in runs { series[run.car] = DistanceSeries.build(car: run.car, session: session, lap: lap, upTo: end) }
        return Square(session: session, lap: lap, series: series, crossings: crossings)
    }

    /// Car 1 starts at −0.01 laps, car 2 at −0.03 (behind it on the grid): both 40 s a lap, so
    /// car 2 runs 0.8 s behind.
    static func twoSteady(
        extra: [(at: UTCms, car: String, fields: String)] = [], holes2: [Range<UTCms>] = [],
        holes1: [Range<UTCms>] = []
    ) throws -> Square {
        try square(
            [
                Run(car: "1", knots: steady(from: lightsOut, d0: -0.01), holes: holes1),
                Run(car: "2", knots: steady(from: lightsOut, d0: -0.03), holes: holes2),
            ], extra: extra)
    }

    static func reading(_ state: MirrorState) -> MirrorReading? {
        if case .mirroring(let r) = state { return r }
        return nil
    }
}

@Suite struct MirrorLapTests {
    // MARK: The race slice

    @Test func fractionNearZeroAtTheLine() throws {
        let race = try MirrorFixture.race()
        var near = 0
        var total = 0
        for crossing in race.session.timing.lineCrossings(upTo: .max) {
            guard let p = race.session.positions.cars[crossing.car]?.at(crossing.at) else { continue }
            let f = race.lap.fraction(of: p)
            #expect(f >= 0 && f < 1)
            total += 1
            if f < 0.02 || f > 0.98 { near += 1 }
        }
        #expect(total >= 100)
        #expect(Double(near) >= 0.9 * Double(total), "\(near) of \(total) crossings within 0.02 laps of the line")
    }

    @Test func distanceRisesOneLapPerCrossing() throws {
        let race = try MirrorFixture.race()
        var compared = 0
        for (car, series) in race.series {
            let laps = race.session.timing.completedLaps(of: car, upTo: .max)
            for (a, b) in zip(laps, laps.dropFirst()) {
                guard let da = series.distance(at: a.crossedAt), let db = series.distance(at: b.crossedAt) else {
                    continue
                }
                compared += 1
                #expect(abs(db - da - 1) <= 0.03, "car \(car), laps \(a.lap) to \(b.lap): \(db - da)")
            }
        }
        #expect(compared >= 80)
    }

    @Test func distanceNeverDecreases() throws {
        let race = try MirrorFixture.race()
        for (car, series) in race.series {
            #expect(series.times.count == series.distance.count)
            #expect(zip(series.times, series.times.dropFirst()).allSatisfy { $0 < $1 }, "car \(car)")
            #expect(zip(series.distance, series.distance.dropFirst()).allSatisfy { $0 <= $1 }, "car \(car)")
        }
    }

    /// The never-decreasing clamp is a guard, not the mechanism: it changes under 1 % of all
    /// cars' samples (the wrap at the line and the re-anchor at crossings keep the distance
    /// rising). A wrong wrap or re-anchor would hold a car flat for most of a lap.
    @Test func clampRarelyEngages() throws {
        let race = try MirrorFixture.race()
        let clamped = race.series.values.reduce(0) { $0 + $1.clamped }
        let samples = race.series.values.reduce(0) { $0 + $1.times.count }
        #expect(samples > 10_000)
        #expect(Double(clamped) < 0.01 * Double(samples), "\(clamped) of \(samples) samples clamped")
    }

    @Test func timeAtDistanceInvertsDistance() throws {
        let race = try MirrorFixture.race()
        var good = 0
        var total = 0
        for series in race.series.values {
            let d = series.distance
            for i in stride(from: 1, to: d.count - 1, by: 10) where d[i] != d[i - 1] && d[i] != d[i + 1] {
                let u = series.times[i]
                let du = try #require(series.distance(at: u))
                let back = try #require(series.time(atDistance: du))
                total += 1
                if abs(back - u) <= 50 { good += 1 }
            }
        }
        #expect(total >= 1_000)
        #expect(Double(good) >= 0.95 * Double(total), "\(good) of \(total)")
    }

    /// Building up to `t1` and extending to `t2` is building up to `t2`, and nothing after the
    /// time asked for is read.
    @Test func extendEqualsBuild() throws {
        let race = try MirrorFixture.race()
        let lightsOut = Fixture.raceLightsOut
        for car in ["12", "44", "77"] {
            let whole = DistanceSeries.build(car: car, session: race.session, lap: race.lap, upTo: lightsOut + 600_000)
            #expect(whole.times.last.map { $0 <= lightsOut + 600_000 } == true)
            var stepped = DistanceSeries.build(car: car, session: race.session, lap: race.lap, upTo: lightsOut - 60_000)
            #expect(stepped.times.isEmpty) // the race's distance starts at lights out
            for t in stride(from: lightsOut, through: lightsOut + 600_000, by: 37_000) {
                stepped.extend(car: car, session: race.session, lap: race.lap, upTo: t)
                #expect(stepped == DistanceSeries.build(car: car, session: race.session, lap: race.lap, upTo: t))
            }
            stepped.extend(car: car, session: race.session, lap: race.lap, upTo: lightsOut + 600_000)
            #expect(stepped == whole)
        }
    }

    @Test func gapAtLineEqualsCrossingDifference() throws {
        let race = try MirrorFixture.race()
        let pair = try #require(MirrorFixture.closestPair(race.session))
        let ca = race.session.timing.completedLaps(of: pair.a, upTo: .max)
        let cb = race.session.timing.completedLaps(of: pair.b, upTo: .max)
        var errors: [Int] = []
        for k in pair.laps {
            let ta = try #require(ca.first { $0.lap == k }?.crossedAt)
            let tb = try #require(cb.first { $0.lap == k }?.crossedAt)
            let (behindAt, aheadAt) = ta > tb ? (ta, tb) : (tb, ta)
            let state = MirrorLap.racing(pair.a, pair.b, at: behindAt, session: race.session, series: race.series)
            let reading = try #require(MirrorFixture.reading(state), "lap \(k): \(state)")
            let gap = try #require(reading.gapMs)
            errors.append(gap - Int(behindAt - aheadAt))
        }
        let sorted = errors.map(abs).sorted()
        let median =
            sorted.count % 2 == 1
            ? Double(sorted[sorted.count / 2])
            : Double(sorted[sorted.count / 2 - 1] + sorted[sorted.count / 2]) / 2
        #expect(median <= 150, "pair \(pair.a)/\(pair.b), errors \(errors)")
        #expect(sorted.last ?? 0 <= 400, "pair \(pair.a)/\(pair.b), errors \(errors)")
    }

    /// Stepping the close pair at 500 ms through the slice, after `MirrorRoles`:
    /// - the lag is never negative;
    /// - inside a hold (the settled main differs from the raw reading's) the lag is 0; outside
    ///   one, the main car is the one behind in timing order (TimingData's Position). Timing's
    ///   order changes only at timing points, so just after a pass it can still show the old
    ///   order (on this slice LIN passes LEC on lap 1 about 2.5 s before timing shows it): there
    ///   it must agree within 5 s, at under 1 % of the steps;
    /// - the held car, at its own time `t − lag`, is never further round than the main car at
    ///   `t` (within the rounding to whole ms): the held feed never shows the car ahead of the
    ///   place the picture has reached.
    @Test func heldNeverAhead() throws {
        let race = try MirrorFixture.race()
        let pair = try #require(MirrorFixture.closestPair(race.session))
        var roles = MirrorRoles()
        var mirrored = 0
        var outOfOrder: [UTCms] = []
        for t in stride(from: Fixture.raceLightsOut, through: MirrorFixture.sliceEnd(race), by: 500) {
            let raw = MirrorLap.racing(pair.a, pair.b, at: t, session: race.session, series: race.series)
            // At lights out it waits for the line; positions never go missing for this pair.
            if t == Fixture.raceLightsOut { #expect(raw == .paused(.beforeStart)) }
            if case .paused(.noPosition) = raw { Issue.record("no position at \(t): \(raw)") }
            guard let r = MirrorFixture.reading(roles.settle(raw, at: t)) else { continue }
            mirrored += 1
            #expect(r.lagMs >= 0)
            if MirrorFixture.reading(raw)?.main == r.main {
                func behindInTiming(_ u: UTCms) -> Bool? {
                    guard let pm = race.session.timing.state(of: r.main, at: u)?.position,
                        let ph = race.session.timing.state(of: r.held, at: u)?.position
                    else { return nil }
                    return pm > ph
                }
                guard let behind = behindInTiming(t) else {
                    Issue.record("no timing position for \(r.main) or \(r.held) at \(t)")
                    continue
                }
                if !behind {
                    // Timing's order moves only at timing points, so it can trail a pass on
                    // track by more than the hold: it must come round within 5 s.
                    outOfOrder.append(t)
                    #expect(
                        stride(from: t, through: t + 5_000, by: 100).contains { behindInTiming($0) == true }, "t \(t)")
                }
            } else {
                #expect(r.lagMs == 0)
            }
            let dMain = try #require(race.series[r.main]?.distance(at: t))
            let dHeld = try #require(race.series[r.held]?.distance(at: t - r.lagMs))
            // Within the held time's rounding to whole ms: 1 ms at 300 km/h is 2e-5 of this lap.
            #expect(dHeld <= dMain + 2e-5, "t \(t)")
        }
        #expect(mirrored >= 1_000)
        #expect(outOfOrder.count * 100 <= mirrored, "main ahead in timing order at \(outOfOrder)")
    }

    /// Racing at picture time gives the same reading from series that stop at each car's first
    /// sample after `t` (the one-sample read-ahead `distance(at:)` interpolates with) as from the
    /// whole slice's, every 2 s over the slice, for the close pair. The engine may read a little
    /// further: the outlier consensus looks up to 2 samples past a sample to accept it (ruled,
    /// positions only); at these steps on this slice no reading depends on it. So this checks that
    /// nothing beyond those bounded read-aheads is read, not that nothing at all after `t` is.
    @Test func racingReadsNothingAfterT() throws {
        let race = try MirrorFixture.race()
        let pair = try #require(MirrorFixture.closestPair(race.session))
        // Extending is building (`extendEqualsBuild`), so the cut series grow as t does.
        var cut: [String: DistanceSeries] = [pair.a: DistanceSeries(), pair.b: DistanceSeries()]
        var steps = 0
        for t in stride(from: Fixture.raceLightsOut, through: MirrorFixture.sliceEnd(race), by: 2_000) {
            for car in [pair.a, pair.b] {
                let times = try #require(race.session.positions.cars[car]).times
                let next = F1Values.lastIndex(in: times, atOrBefore: t).map { $0 + 1 } ?? 0
                cut[car]?.extend(
                    car: car, session: race.session, lap: race.lap, upTo: next < times.count ? times[next] : t)
            }
            steps += 1
            #expect(
                MirrorLap.racing(pair.a, pair.b, at: t, session: race.session, series: cut)
                    == MirrorLap.racing(pair.a, pair.b, at: t, session: race.session, series: race.series), "t \(t)")
        }
        #expect(steps >= 300)
    }

    /// A live race whose series began before SessionStatus said "Started" (built while lights
    /// out wasn't known, so from the formation lap) starts again from the grid once it is:
    /// extended with the real session it is the fresh build, and racing reads the same.
    @Test func liveRaceRestartsAtLightsOut() throws {
        let race = try MirrorFixture.race()
        let pair = try #require(MirrorFixture.closestPair(race.session))
        let L = Fixture.raceLightsOut
        var blank = race.session
        blank.sessionStatus = SessionStatusTimeline()
        var live: [String: DistanceSeries] = [:]
        for car in [pair.a, pair.b] {
            var series = DistanceSeries.build(car: car, session: blank, lap: race.lap, upTo: L - 2_000)
            #expect(!series.times.isEmpty)
            series.extend(car: car, session: race.session, lap: race.lap, upTo: .max)
            #expect(series == race.series[car])
            live[car] = series
        }
        for t in stride(from: L, through: MirrorFixture.sliceEnd(race), by: 500) {
            #expect(
                MirrorLap.racing(pair.a, pair.b, at: t, session: race.session, series: live)
                    == MirrorLap.racing(pair.a, pair.b, at: t, session: race.session, series: race.series), "t \(t)")
        }
    }

    /// The lap geometry's direction: after lights out, over 90 % of the 2 s steps in which a car
    /// moved at least 10 m, its fraction rises; turned the other way, it falls.
    @Test func drivesForwardOnInterlagos() throws {
        let race = try MirrorFixture.race()
        let outline = try #require(Circuit.parse(try Fixture.json("circuit-14-2026.json"))).outline
        #expect(
            LapGeometry.drivesForward(TrackGeometry(outline: outline), positions: race.session.positions)
                == race.lap.forward)
        let start = try #require(
            OutlineTracer.startFinish(
                outline: outline,
                crossings: race.session.timing.lineCrossings(upTo: .max),
                tracks: race.session.positions.cars))
        let reversed = try #require(LapGeometry(outline: outline, startIndex: start, forward: !race.lap.forward))
        var rising = 0
        var falling = 0
        var steps = 0
        for car in race.session.positions.cars.values {
            for t in stride(from: Fixture.raceLightsOut, through: car.last ?? 0, by: 2_000) {
                guard let a = car.mapPoint(at: t), let b = car.mapPoint(at: t + 2_000),
                    hypot(b.x - a.x, b.y - a.y) >= 100
                else { continue }
                func change(_ g: LapGeometry) -> Double {
                    var d = g.fraction(of: b) - g.fraction(of: a)
                    if d > 0.5 { d -= 1 } else if d < -0.5 { d += 1 }
                    return d
                }
                steps += 1
                if change(race.lap) > 0 { rising += 1 }
                if change(reversed) < 0 { falling += 1 }
            }
        }
        #expect(steps >= 5_000)
        #expect(Double(rising) > 0.9 * Double(steps), "\(rising) of \(steps)")
        #expect(Double(falling) > 0.9 * Double(steps), "\(falling) of \(steps)")
    }

    // MARK: Geometry and the series on the square

    @Test func lapGeometryNeedsFourPoints() {
        let three = [TrackPoint(x: 0, y: 0), TrackPoint(x: 10, y: 0), TrackPoint(x: 0, y: 10)]
        #expect(LapGeometry(outline: three, startIndex: 0, forward: true) == nil)
        let square = three + [TrackPoint(x: 10, y: 10)]
        #expect(LapGeometry(outline: square, startIndex: 0, forward: true) != nil)
    }

    @Test func fractionRunsFromTheLineInDrivingDirection() throws {
        let outline = try #require(Circuit.parse(try Fixture.json("circuit-square.json"))).outline
        let ahead = try #require(LapGeometry(outline: outline, startIndex: 1, forward: true))
        let back = try #require(LapGeometry(outline: outline, startIndex: 1, forward: false))
        // The line is at (1000, 0); forward runs to (1000, 1000) next.
        #expect(ahead.fraction(of: TrackPoint(x: 1000, y: 0)) == 0)
        #expect(ahead.fraction(of: TrackPoint(x: 1000, y: 500)) == 0.125)
        #expect(ahead.fraction(of: TrackPoint(x: 500, y: 0)) == 0.875)
        #expect(back.fraction(of: TrackPoint(x: 1000, y: 0)) == 0)
        #expect(back.fraction(of: TrackPoint(x: 500, y: 0)) == 0.125)
        #expect(back.fraction(of: TrackPoint(x: 1000, y: 500)) == 0.875)
    }

    @Test func gridStartsBehindTheLine() throws {
        let square = try MirrorFixture.twoSteady()
        let s1 = try #require(square.series["1"])
        let s2 = try #require(square.series["2"])
        // Nothing before lights out; on the grid the distance is just under 0.
        #expect(s1.times.first == MirrorFixture.lightsOut)
        #expect(abs((s1.distance.first ?? 0) + 0.01) < 1e-6)
        #expect(abs((s2.distance.first ?? 0) + 0.03) < 1e-6)
        // At each crossing the distance is the lap count.
        for (car, series) in [("1", s1), ("2", s2)] {
            for c in square.crossings[car] ?? [] where c.at <= MirrorFixture.end - 1_000 {
                #expect(abs((series.distance(at: c.at) ?? -9) - Double(c.lap)) < 1e-3, "car \(car) lap \(c.lap)")
            }
        }
        // Without a lights-out time the first sample's lap count stands: the grid isn't known.
        let unknown = try MirrorFixture.square(
            [
                MirrorFixture.Run(
                    car: "1",
                    knots: MirrorFixture.steady(
                        from: MirrorFixture.lightsOut, d0: -0.01))
            ], started: false)
        #expect(unknown.series["1"]?.times.first == MirrorFixture.start)
        #expect(abs((unknown.series["1"]?.distance.first ?? 0) - 0.99) < 1e-6)
    }

    @Test func distanceAndTimeAreNilAcrossAHole() throws {
        let hole = (MirrorFixture.lightsOut + 50_000)..<(MirrorFixture.lightsOut + 56_000)
        let square = try MirrorFixture.twoSteady(holes2: [hole])
        let s2 = try #require(square.series["2"])
        #expect(s2.distance(at: hole.lowerBound + 3_000) == nil)
        #expect(s2.distance(at: hole.lowerBound - 1_000) != nil)
        // B covers 0.15 laps across the hole: those distances have no time.
        let inside = try #require(s2.distance(at: hole.lowerBound - 250)) + 0.05
        #expect(s2.time(atDistance: inside) == nil)
        // Outside the series.
        #expect(s2.distance(at: MirrorFixture.lightsOut - 1) == nil)
        #expect(s2.distance(at: MirrorFixture.end + 1) == nil)
        #expect(s2.time(atDistance: -0.5) == nil)
        #expect(s2.time(atDistance: 100) == nil)
        // Inside, time and distance invert.
        let u = MirrorFixture.lightsOut + 20_100
        #expect(abs((s2.time(atDistance: try #require(s2.distance(at: u))) ?? 0) - u) <= 1)
    }

    /// No samples from 0.7 to 1.3 laps: across the gap the fraction goes 0.7 → 0.3, which reads
    /// as no wrap. The crossing inside the gap puts the distance back on the lap count, so it
    /// is 1.3 after the gap and 2 at the next line, with nothing held by the clamp.
    @Test func reanchorsAfterAHoleOverTheLine() throws {
        let L = MirrorFixture.lightsOut
        let hole = (L + 28_400)..<(L + 52_400)
        let square = try MirrorFixture.square([
            MirrorFixture.Run(
                car: "1", knots: MirrorFixture.steady(from: L, d0: -0.01),
                holes: [hole])
        ])
        let s1 = try #require(square.series["1"])
        // The first sample after the gap (on the 250 ms grid) is 1.3025 laps round.
        #expect(abs((s1.distance(at: L + 52_500) ?? -9) - 1.3025) < 1e-3)
        #expect(abs((s1.distance(at: L + 80_400) ?? -9) - 2) < 1e-3)
        #expect(abs((s1.distance(at: L + 120_400) ?? -9) - 3) < 1e-3)
        #expect(s1.clamped == 0)
    }

    /// One position sample 0.4 laps ahead of car 2 (a projection onto the wrong part of the
    /// track) is skipped: the distance stays on the car, nothing is clamped, and racing keeps
    /// car 2 as the car behind, 0.8 s back.
    @Test func oneBadSampleIsSkipped() throws {
        let L = MirrorFixture.lightsOut
        let S = L + 60_000
        func line(_ u: UTCms) -> Double { -0.03 + Double(u - L) / 40_000 }
        let square = try MirrorFixture.square([
            MirrorFixture.Run(car: "1", knots: MirrorFixture.steady(from: L, d0: -0.01)),
            MirrorFixture.Run(
                car: "2",
                knots: [
                    (L, -0.03), (S - 1, line(S - 1)), (S, line(S) + 0.4), (S + 1, line(S + 1)),
                    (MirrorFixture.end, line(MirrorFixture.end)),
                ]),
        ])
        let s2 = try #require(square.series["2"])
        #expect(!s2.times.contains(S))
        #expect(s2.clamped == 0)
        for (u, d) in zip(s2.times, s2.distance) where u >= L {
            #expect(abs(d - line(u)) < 0.01, "u \(u - L)")
        }
        for dt: Int64 in [250, 5_000, 15_000] {
            let r = try #require(
                MirrorFixture.reading(
                    MirrorLap.racing(
                        "1", "2", at: S + dt, session: square.session,
                        series: square.series)))
            #expect(r.main == "2" && abs(r.lagMs - 800) <= 2, "S + \(dt)")
        }
    }

    /// One position sample 0.4 laps behind car 2 is skipped too, and isn't the base for the
    /// samples after it: the distance stays on the car, and racing reads as on the clean
    /// series, except at most one 250 ms step. That bound is this square's (its speed, sample
    /// spacing and the glitch's size), not a general one: elsewhere a skipped sample can change a
    /// reading for up to about two interpolation steps.
    @Test func oneBadSampleBehindIsSkipped() throws {
        let L = MirrorFixture.lightsOut
        let S = L + 60_000
        func line(_ u: UTCms) -> Double { -0.03 + Double(u - L) / 40_000 }
        let a = MirrorFixture.Run(car: "1", knots: MirrorFixture.steady(from: L, d0: -0.01))
        let square = try MirrorFixture.square([
            a,
            MirrorFixture.Run(
                car: "2",
                knots: [
                    (L, -0.03), (S - 1, line(S - 1)), (S, line(S) - 0.4), (S + 1, line(S + 1)),
                    (MirrorFixture.end, line(MirrorFixture.end)),
                ]),
        ])
        let clean = try MirrorFixture.square([
            a, MirrorFixture.Run(car: "2", knots: MirrorFixture.steady(from: L, d0: -0.03)),
        ])
        let s2 = try #require(square.series["2"])
        #expect(!s2.times.contains(S))
        #expect(s2.clamped == 0)
        for (u, d) in zip(s2.times, s2.distance) where u >= L {
            #expect(abs(d - line(u)) < 0.01, "u \(u - L)")
        }
        var differ = 0
        for t in stride(from: S - 5_000, through: S + 70_000, by: 250) {
            let glitched = MirrorLap.racing("1", "2", at: t, session: square.session, series: square.series)
            if glitched != MirrorLap.racing("1", "2", at: t, session: clean.session, series: clean.series) {
                differ += 1
            }
        }
        #expect(differ <= 1)
    }

    /// The feed's own jump: car 2's position steps 130 m (0.325 laps of the square) in one 0.25 s
    /// step and carries on from there. Out of reach of 100 m/s, the new place is taken once
    /// three samples agree, from the first of them. Read with the data 0.75 s past picture time,
    /// the distance is right throughout and the mirror never pauses.
    @Test func realStepIsAcceptedAfterConsensus() throws {
        let L = MirrorFixture.lightsOut
        let S = L + 60_000
        func truth(_ u: UTCms) -> Double { -0.03 + Double(u - L) / 40_000 + (u >= S ? 0.325 : 0) }
        let square = try MirrorFixture.square([
            MirrorFixture.Run(car: "1", knots: MirrorFixture.steady(from: L, d0: -0.01)),
            MirrorFixture.Run(
                car: "2",
                knots: [
                    (L, -0.03), (S - 1, truth(S - 1)), (S, truth(S)),
                    (MirrorFixture.end, truth(MirrorFixture.end)),
                ]),
        ])
        let full = try #require(square.series["2"])
        #expect(full.times.contains(S) && full.clamped == 0)
        var live: [String: DistanceSeries] = ["1": try #require(square.series["1"])]
        var s2 = DistanceSeries.build(car: "2", session: square.session, lap: square.lap, upTo: S - 2_000)
        for t in stride(from: S - 1_000, through: S + 5_000, by: 250) {
            s2.extend(car: "2", session: square.session, lap: square.lap, upTo: t + 750)
            #expect(abs((s2.distance(at: t) ?? -9) - truth(t)) < 0.01, "t \(t - S)")
            live["2"] = s2
            #expect(
                MirrorFixture.reading(MirrorLap.racing("1", "2", at: t, session: square.session, series: live)) != nil,
                "t \(t - S)")
        }
    }

    // MARK: Racing on the square

    @Test func racingGapIsTheTimeBetween() throws {
        let square = try MirrorFixture.twoSteady()
        let t = MirrorFixture.lightsOut + 60_000
        let r = try #require(
            MirrorFixture.reading(MirrorLap.racing("1", "2", at: t, session: square.session, series: square.series)))
        #expect(r.main == "2" && r.held == "1")
        #expect(abs((r.gapMs ?? 0) - 800) <= 2 && abs(r.lagMs - 800) <= 2)
        // Either way round.
        #expect(
            MirrorLap.racing("2", "1", at: t, session: square.session, series: square.series)
                == .mirroring(r))
    }

    @Test func swapAfterOneSecond() throws {
        let L = MirrorFixture.lightsOut
        // B (car 2) runs 0.02 laps behind, gains 0.1 laps over 20 s and passes A (car 1).
        let a = MirrorFixture.Run(car: "1", knots: MirrorFixture.steady(from: L, d0: -0.01))
        let b = MirrorFixture.Run(
            car: "2",
            knots: [
                (L, -0.03), (L + 80_000, 1.97), (L + 100_000, 2.57),
                (MirrorFixture.end, 2.57 + Double(MirrorFixture.end - L - 100_000) / 40_000),
            ])
        let square = try MirrorFixture.square([a, b])
        func raw(_ t: UTCms) -> MirrorState {
            MirrorLap.racing("1", "2", at: t, session: square.session, series: square.series)
        }

        var roles = MirrorRoles()
        var pass: UTCms?
        for t in stride(from: L + 70_000, through: L + 95_000, by: 100) {
            let rawReading = try #require(MirrorFixture.reading(raw(t)))
            let settled = try #require(MirrorFixture.reading(roles.settle(raw(t), at: t)))
            if pass == nil, rawReading.main == "1" { pass = t }
            guard let pass else {
                #expect(rawReading.main == "2" && settled == rawReading)
                continue
            }
            if t < pass + MirrorLap.swapHoldMs {
                #expect(settled.main == "2" && settled.held == "1" && settled.lagMs == 0, "t − pass = \(t - pass)")
            } else {
                #expect(settled == rawReading && settled.main == "1", "t − pass = \(t - pass)")
            }
        }
        let p = try #require(pass)
        #expect(abs(p - (L + 84_000)) <= 200)

        // A backward step forgets the hold: the reading stands as it is.
        var rewound = MirrorRoles()
        _ = rewound.settle(raw(p - 100), at: p - 100)
        #expect(MirrorFixture.reading(rewound.settle(raw(p + 500), at: p + 500))?.main == "2")
        #expect(MirrorFixture.reading(rewound.settle(raw(p + 400), at: p + 400)) == MirrorFixture.reading(raw(p + 400)))
        // So does a pause.
        var paused = MirrorRoles()
        _ = paused.settle(raw(p - 100), at: p - 100)
        #expect(paused.settle(.paused(.tooFarApart), at: p) == .paused(.tooFarApart))
        #expect(MirrorFixture.reading(paused.settle(raw(p + 100), at: p + 100)) == MirrorFixture.reading(raw(p + 100)))
    }

    @Test func pausesInPit() throws {
        let L = MirrorFixture.lightsOut
        let square = try MirrorFixture.twoSteady(extra: [
            (L + 50_000, "2", #""InPit":true"#),
            (L + 60_000, "2", #""InPit":false,"PitOut":true"#),
            (L + 65_000, "2", #""PitOut":false"#),
        ])
        func at(_ t: UTCms) -> MirrorState {
            MirrorLap.racing("1", "2", at: L + t, session: square.session, series: square.series)
        }
        #expect(MirrorFixture.reading(at(45_000)) != nil)
        #expect(at(55_000) == .paused(.inPit(car: "2")))
        #expect(at(62_000) == .paused(.inPit(car: "2")))
        #expect(MirrorFixture.reading(at(70_000)) != nil)
    }

    @Test func pausesWhenOut() throws {
        let L = MirrorFixture.lightsOut
        let retired = try MirrorFixture.twoSteady(extra: [
            (L + 50_000, "2", #""InPit":true"#),
            (L + 50_000, "1", #""Retired":true"#),
        ])
        // Out beats the pits.
        #expect(
            MirrorLap.racing("2", "1", at: L + 55_000, session: retired.session, series: retired.series)
                == .paused(.out(car: "1")))
        let stopped = try MirrorFixture.twoSteady(extra: [(L + 50_000, "2", #""Stopped":true"#)])
        #expect(
            MirrorLap.racing("1", "2", at: L + 55_000, session: stopped.session, series: stopped.series)
                == .paused(.out(car: "2")))
        // A car with no timing at all is out.
        #expect(
            MirrorLap.racing("1", "99", at: L + 55_000, session: stopped.session, series: stopped.series)
                == .paused(.out(car: "99")))
    }

    @Test func pausesWithoutPositions() throws {
        let L = MirrorFixture.lightsOut
        let hole = (L + 50_000)..<(L + 56_000)
        let square = try MirrorFixture.twoSteady(holes2: [hole])
        func at(_ t: UTCms) -> MirrorState {
            MirrorLap.racing("1", "2", at: L + t, session: square.session, series: square.series)
        }
        #expect(MirrorFixture.reading(at(45_000)) != nil)
        #expect(at(53_000) == .paused(.noPosition(car: "2")))
        #expect(MirrorFixture.reading(at(60_000)) != nil)

        // A hole in the car ahead's past: the car behind reaches a place it has no time for.
        let ahead = try MirrorFixture.twoSteady(holes1: [hole])
        #expect(
            MirrorLap.racing("1", "2", at: L + 56_500, session: ahead.session, series: ahead.series)
                == .paused(.noPosition(car: "1")))
    }

    @Test func tooFarApartOverOneLap() throws {
        let L = MirrorFixture.lightsOut
        // B stops at 0.97 laps 40 s after the start; A carries on at 40 s a lap.
        let square = try MirrorFixture.square([
            MirrorFixture.Run(car: "1", knots: MirrorFixture.steady(from: L, d0: -0.01)),
            MirrorFixture.Run(car: "2", knots: [(L, -0.03), (L + 40_000, 0.97), (MirrorFixture.end, 0.97)]),
        ])
        func at(_ t: UTCms) -> MirrorState {
            MirrorLap.racing("1", "2", at: L + t, session: square.session, series: square.series)
        }
        #expect(MirrorFixture.reading(at(78_000)) != nil) // 0.97 laps apart
        #expect(at(80_000) == .paused(.tooFarApart)) // 1.02
    }

    @Test func waitsUntilBothCrossedAfterStart() throws {
        let L = MirrorFixture.lightsOut
        // A crosses the line 0.4 s after lights out; B is slow away and crosses it after 6 s.
        let square = try MirrorFixture.square([
            MirrorFixture.Run(car: "1", knots: MirrorFixture.steady(from: L, d0: -0.01)),
            MirrorFixture.Run(
                car: "2", knots: [(L, -0.03), (L + 6_000, 0)] + MirrorFixture.steady(from: L + 7_000, d0: 0.025)),
        ])
        func at(_ t: UTCms) -> MirrorState {
            MirrorLap.racing("1", "2", at: t, session: square.session, series: square.series)
        }
        #expect(at(L - 2_000) == .paused(.beforeStart)) // on the grid
        #expect(at(L + 3_000) == .paused(.beforeStart)) // only A has crossed
        #expect(MirrorFixture.reading(at(L + 6_500)) != nil)
    }

    // MARK: Lap against lap on the square

    /// A (car 1) at 40 s a lap crosses at 40.4 s, 80.4 s, ... after lights out; B (car 2) at
    /// 41.2 s, 81.2 s, ... Its lap 3 takes 20.3 s to half distance, then 19.7 s.
    static func laps() throws -> MirrorFixture.Square {
        let L = MirrorFixture.lightsOut
        let b: [(at: UTCms, d: Double)] =
            [(L, -0.03), (L + 81_200, 2.0), (L + 101_500, 2.5), (L + 121_200, 3.0)]
            + MirrorFixture.steady(from: L + 121_200, d0: 3.0).dropFirst()
        return try MirrorFixture.square([
            MirrorFixture.Run(
                car: "1", knots: MirrorFixture.steady(from: L, d0: -0.01),
                lapTimes: [1: "0:30.000", 2: "0:40.000", 3: "0:39.500", 4: "0:39.800"]),
            MirrorFixture.Run(car: "2", knots: b, lapTimes: [2: "0:40.100", 3: "0:40.300", 4: "0:39.900"]),
        ])
    }

    static let x = LapPick(car: "1", lap: 2)
    static let y = LapPick(car: "2", lap: 3)

    @Test func lapWindowNeedsPreviousCrossing() throws {
        let square = try Self.laps()
        let L = MirrorFixture.lightsOut
        // Lap 1 has no crossing before it.
        #expect(MirrorLap.lapWindow(LapPick(car: "1", lap: 1), at: L + 200_000, session: square.session) == nil)
        let w = try #require(MirrorLap.lapWindow(Self.x, at: L + 200_000, session: square.session))
        #expect(w.start == L + 40_400 && w.end == L + 80_400)
        // Both crossings must be at or before t.
        #expect(MirrorLap.lapWindow(Self.x, at: L + 80_399, session: square.session) == nil)
        #expect(MirrorLap.lapWindow(Self.x, at: L + 80_400, session: square.session)?.end == L + 80_400)
    }

    @Test func lapsAfterTNotPickable() throws {
        let square = try Self.laps()
        let L = MirrorFixture.lightsOut
        #expect(MirrorLap.pickableLaps(of: "1", at: L + 100_000, session: square.session).map(\.lap) == [2])
        #expect(MirrorLap.pickableLaps(of: "1", at: L + 130_000, session: square.session).map(\.lap) == [2, 3])
        #expect(MirrorLap.pickableLaps(of: "1", at: L + 10_000, session: square.session).isEmpty)
    }

    @Test func fastestLapsPicksEachBest() throws {
        let square = try Self.laps()
        let L = MirrorFixture.lightsOut
        // A's lap 1 (0:30) has no window; its lap 3 (39.5) is its best. B's best is lap 4 (39.9).
        let picks = try #require(MirrorLap.fastestLaps("1", "2", at: L + 200_000, session: square.session))
        #expect(picks.0 == LapPick(car: "1", lap: 3) && picks.1 == LapPick(car: "2", lap: 4))
        // Before B's lap 4 ends, its best so far is lap 2.
        let earlier = try #require(MirrorLap.fastestLaps("1", "2", at: L + 150_000, session: square.session))
        #expect(earlier.1 == LapPick(car: "2", lap: 2))
        // Before either has a timed pickable lap: none.
        #expect(MirrorLap.fastestLaps("1", "2", at: L + 50_000, session: square.session) == nil)
    }

    @Test func lapAgainstLapStartsLevel() throws {
        let square = try Self.laps()
        let L = MirrorFixture.lightsOut
        let wx = try #require(MirrorLap.lapWindow(Self.x, at: L + 200_000, session: square.session))
        let wy = try #require(MirrorLap.lapWindow(Self.y, at: L + 200_000, session: square.session))
        #expect(wy.start == L + 81_200)
        for t in [wy.start - MirrorLap.leadInMs, wy.start - 1, wy.start] {
            let state = MirrorLap.lapAgainstLap(
                Self.x, Self.y, windows: (wx, wy), at: t, session: square.session, series: square.series)
            #expect(state == .mirroring(MirrorReading(main: "2", held: "1", lagMs: wy.start - wx.start, gapMs: 0)))
        }
        // Either way round.
        #expect(
            MirrorLap.lapAgainstLap(
                Self.y, Self.x, windows: (wy, wx), at: wy.start, session: square.session, series: square.series)
                == .mirroring(MirrorReading(main: "2", held: "1", lagMs: wy.start - wx.start, gapMs: 0)))
    }

    /// The windows are resolved once, when both laps have ended (F1): played back from before
    /// the later lap ends, the mirror still runs, though `lapWindow` at that moment has nothing.
    @Test func windowsResolvedAtPickTime() throws {
        let square = try Self.laps()
        let L = MirrorFixture.lightsOut
        let wx = try #require(MirrorLap.lapWindow(Self.x, at: L + 200_000, session: square.session))
        let wy = try #require(MirrorLap.lapWindow(Self.y, at: L + 200_000, session: square.session))
        let t = L + 90_000
        #expect(MirrorLap.lapWindow(Self.y, at: t, session: square.session) == nil)
        let r = try #require(
            MirrorFixture.reading(
                MirrorLap.lapAgainstLap(
                    Self.x, Self.y, windows: (wx, wy), at: t,
                    session: square.session, series: square.series)))
        #expect(r.main == "2" && r.held == "1")
        #expect(r.lagMs > 0 && (r.gapMs ?? 0) > 0)
    }

    @Test func lapAgainstLapDeltaSigned() throws {
        let square = try Self.laps()
        let L = MirrorFixture.lightsOut
        let wx = try #require(MirrorLap.lapWindow(Self.x, at: L + 200_000, session: square.session))
        let wy = try #require(MirrorLap.lapWindow(Self.y, at: L + 200_000, session: square.session))
        func at(_ t: UTCms) -> MirrorState {
            MirrorLap.lapAgainstLap(
                Self.x, Self.y, windows: (wx, wy), at: t, session: square.session, series: square.series)
        }
        // Half distance: B took 20.3 s, A 20.0 s. B's lap is slower so far: +.
        let half = try #require(MirrorFixture.reading(at(L + 101_500)))
        #expect(abs((half.gapMs ?? 0) - 300) <= 20)
        #expect(abs(half.lagMs - (wy.start - wx.start + 300)) <= 20)
        // At the line B has made it all back.
        #expect(abs((MirrorFixture.reading(at(wy.end))?.gapMs ?? 999) - 0) <= 20)
        // The mirror runs 2 s past the later lap's line, then the lap is done.
        #expect(MirrorFixture.reading(at(wy.end + MirrorLap.lapTailMs)) != nil)
        #expect(at(wy.end + MirrorLap.lapTailMs + 1) == .paused(.lapDone))
    }

    /// Two laps 0.4 s apart at their lines, the earlier one losing 1 s by half distance and
    /// winning it back late: mid-lap the held car reaches the main car's place only after
    /// picture time. There the held feed runs level in time (lag 0) and the gap is unknown
    /// (nil, no pill), and the reading is the same when neither car has a sample after `t`, so
    /// nothing past `t` was read. Once the held car's match is back at or before `t`, the gap
    /// returns.
    @Test func lapAgainstLapNeverReadsAfterT() throws {
        let L = MirrorFixture.lightsOut
        let runs = [
            // A: lap 2 from L + 40.4 s, half distance in 21 s, the second half in 19 s.
            MirrorFixture.Run(
                car: "1",
                knots: [(L, -0.01), (L + 40_400, 1.0), (L + 61_400, 1.5), (L + 80_400, 2.0)]
                    + MirrorFixture.steady(from: L + 80_400, d0: 2.0).dropFirst()),
            // B: lap 2 from L + 40.8 s, 40 s a lap throughout.
            MirrorFixture.Run(car: "2", knots: [(L, -0.02)] + MirrorFixture.steady(from: L + 40_800, d0: 1.0)),
        ]
        let square = try MirrorFixture.square(runs)
        let x = LapPick(car: "1", lap: 2)
        let y = LapPick(car: "2", lap: 2)
        let wx = try #require(MirrorLap.lapWindow(x, at: L + 200_000, session: square.session))
        let wy = try #require(MirrorLap.lapWindow(y, at: L + 200_000, session: square.session))
        #expect(wy.start - wx.start == 400)
        func reading(_ t: UTCms, _ series: [String: DistanceSeries]) -> MirrorState {
            MirrorLap.lapAgainstLap(x, y, windows: (wx, wy), at: t, session: square.session, series: series)
        }
        func cut(at t: UTCms) -> [String: DistanceSeries] {
            Dictionary(
                uniqueKeysWithValues: runs.map {
                    ($0.car, DistanceSeries.build(car: $0.car, session: square.session, lap: square.lap, upTo: t))
                })
        }

        // B is 50.5 % round at t; A gets there at L + 61.59 s, after t (a sample time, so the
        // cut series still has the distance at t).
        let t = L + 61_000
        let a = try #require(square.series["1"])
        let b = try #require(square.series["2"])
        let target =
            try #require(a.distance(at: wx.start)) + (try #require(b.distance(at: t)))
            - (try #require(b.distance(at: wy.start)))
        #expect(try #require(a.time(atDistance: target)) > t)
        let unknown = MirrorState.mirroring(MirrorReading(main: "2", held: "1", lagMs: 0, gapMs: nil))
        #expect(reading(t, square.series) == unknown)
        #expect(reading(t, cut(at: t)) == unknown)

        // At 88 % round B (35.2 s) is 0.24 s quicker than A (35.44 s), whose match is 0.16 s
        // before t: known again, from samples at or before t.
        let t2 = L + 76_000
        let r = try #require(MirrorFixture.reading(reading(t2, square.series)))
        #expect(abs((r.gapMs ?? 0) + 240) <= 20 && abs(r.lagMs - 160) <= 20)
        #expect(reading(t2, cut(at: t2)) == .mirroring(r))
    }

    /// No samples of the held car from L + 55 s to L + 63 s, with t = L + 61 s inside the gap:
    /// it has no position at t, whatever comes after, so the full series and the series cut at
    /// t both pause.
    @Test func lapMatchNeedsAPositionAtT() throws {
        let L = MirrorFixture.lightsOut
        let hole = (L + 55_000)..<(L + 63_000)
        let runs = [
            MirrorFixture.Run(
                car: "1",
                knots: [(L, -0.01), (L + 40_400, 1.0), (L + 61_400, 1.5), (L + 80_400, 2.0)]
                    + MirrorFixture.steady(from: L + 80_400, d0: 2.0).dropFirst(), holes: [hole]),
            MirrorFixture.Run(car: "2", knots: [(L, -0.02)] + MirrorFixture.steady(from: L + 40_800, d0: 1.0)),
        ]
        let square = try MirrorFixture.square(runs)
        let x = LapPick(car: "1", lap: 2)
        let y = LapPick(car: "2", lap: 2)
        let wx = try #require(MirrorLap.lapWindow(x, at: L + 200_000, session: square.session))
        let wy = try #require(MirrorLap.lapWindow(y, at: L + 200_000, session: square.session))
        let t = L + 61_000
        let cut = Dictionary(
            uniqueKeysWithValues: runs.map {
                ($0.car, DistanceSeries.build(car: $0.car, session: square.session, lap: square.lap, upTo: t))
            })
        #expect(
            MirrorLap.lapAgainstLap(x, y, windows: (wx, wy), at: t, session: square.session, series: square.series)
                == .paused(.noPosition(car: "1")))
        #expect(
            MirrorLap.lapAgainstLap(x, y, windows: (wx, wy), at: t, session: square.session, series: cut)
                == .paused(.noPosition(car: "1")))
    }

    @Test func sameCarLapsUnavailable() throws {
        let square = try Self.laps()
        let L = MirrorFixture.lightsOut
        let w2 = try #require(MirrorLap.lapWindow(LapPick(car: "1", lap: 2), at: L + 200_000, session: square.session))
        let w3 = try #require(MirrorLap.lapWindow(LapPick(car: "1", lap: 3), at: L + 200_000, session: square.session))
        #expect(
            MirrorLap.lapAgainstLap(
                LapPick(car: "1", lap: 2), LapPick(car: "1", lap: 3), windows: (w2, w3),
                at: L + 130_000, session: square.session, series: square.series)
                == .paused(.unavailable))
    }

    @Test func defaultPairIsGapPairs() throws {
        let square = try MirrorFixture.twoSteady()
        let t = MirrorFixture.lightsOut + 60_000
        let pair = try #require(MirrorLap.defaultPair(favourite: "2", at: t, session: square.session))
        let gap = try #require(GapPair.defaultPair(favourite: "2", at: t, session: square.session))
        #expect(pair == gap)
    }

    // MARK: Words

    @Test func pillTexts() {
        #expect(MirrorText.pill(gapMs: 840, mode: .racing) == "+0.84")
        #expect(MirrorText.pill(gapMs: 210, mode: .lapAgainstLap) == "+0.21")
        #expect(MirrorText.pill(gapMs: -210, mode: .lapAgainstLap) == "\u{2212}0.21")
        #expect(MirrorText.pill(gapMs: 0, mode: .racing) == "+0.00")
        #expect(MirrorText.pill(gapMs: 0, mode: .lapAgainstLap) == "+0.00")
        #expect(MirrorText.pill(gapMs: 12_345, mode: .racing) == "+12.35")
        #expect(MirrorText.pill(gapMs: -4, mode: .lapAgainstLap) == "+0.00")
    }

    @Test func pauseTexts() throws {
        let session = try MirrorFixture.twoSteady().session
        #expect(MirrorText.pause(.inPit(car: "1"), session: session) == "Mirror paused \u{2014} HAM in the pits")
        #expect(MirrorText.pause(.out(car: "2"), session: session) == "VER is out \u{2014} pick another car")
        #expect(MirrorText.pause(.noPosition(car: "2"), session: session) == "Mirror paused")
        #expect(
            MirrorText.pause(.tooFarApart, session: session) == "Too far apart to mirror \u{2014} pick a closer car")
        #expect(
            MirrorText.pause(.unavailable, session: session)
                == "Mirror Lap needs two onboards and timing \u{2014} not available for this race")
        #expect(MirrorText.pause(.beforeStart, session: session) == nil)
        #expect(MirrorText.pause(.lapDone, session: session) == nil)
        // A car the driver list doesn't know goes by its number.
        #expect(MirrorText.pause(.inPit(car: "99"), session: session) == "Mirror paused \u{2014} 99 in the pits")
        #expect(MirrorText.behindHere(tla: "HAM", gapMs: 840) == "HAM is 0.84 s behind here")
        #expect(
            MirrorText.notAvailable == "Mirror Lap needs two onboards and timing \u{2014} not available for this race")
        #expect(
            MirrorText.firstTimeHint
                == "Both cars reach each corner together. The gap on the hinge is the time between them.")
        #expect(MirrorText.title == "Mirror Lap")
        #expect(MirrorText.racing == "Racing")
        #expect(MirrorText.lapAgainstLap == "Lap against lap")
        #expect(MirrorText.pickTwoCars == "Pick two cars")
        #expect(MirrorText.pickTwoLaps == "Pick two laps")
        #expect(MirrorText.fastestLaps == "Fastest laps")
        #expect(MirrorText.gapOnHinge == "Gap on the hinge")
    }
}
