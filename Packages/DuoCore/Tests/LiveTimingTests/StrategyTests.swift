import F1TV
import Foundation
import Testing

@testable import LiveTiming

// MARK: Test helpers (named for Strategy so they don't clash with the module's other tests)

/// "HH:MM:SS.mmm" for a stream line's stamp.
private func strategyStamp(_ ms: Int) -> String {
    String(format: "%02d:%02d:%02d.%03d", ms / 3_600_000, ms / 60_000 % 60, ms / 1000 % 60, ms % 1000)
}

/// "1:30.000".
private func strategyLapText(_ ms: Int) -> String {
    String(format: "%d:%02d.%03d", ms / 60_000, ms / 1000 % 60, ms % 1000)
}

/// One synthetic car: its position and F1's gap text, the stints it is on, and its laps.
private struct StrategyCar {
    var number: String
    var position: Int?
    var gap: String
    /// The time of each lap, from lap `firstLap`; the first line is at `firstCrossMs`, the next
    /// one lap time after it, and so on.
    var lapMs: [Int]
    var firstLap = 1
    var firstCrossMs = 100_000
    /// (compound, isNew, startLaps, totalLaps) of each stint.
    var stints: [(String, Bool, Int, Int)] = []
    /// Laps whose last sector is never sent.
    var missingSector: Set<Int> = []
    /// Extra lines for this car (pit stops and the like), as (offset ms, delta).
    var extra: [(Int, String)] = []

    /// The ms offset of the line that ends lap `lap`.
    func crossing(_ lap: Int) -> Int {
        firstCrossMs + lapMs.dropFirst().prefix(lap - firstLap).reduce(0, +)
    }

    var timing: [StreamLine] {
        let place = position.map { #""Position":"\#($0)","# } ?? ""
        var out = [
            timingLine(
                "00:00:00.000",
                [(number, place + #""GapToLeader":"\#(gap)","IntervalToPositionAhead":{"Value":"\#(gap)"}"#)])
        ]
        for (i, ms) in lapMs.enumerated() {
            let lap = firstLap + i
            let sectors = (0..<3).filter { !($0 == 2 && missingSector.contains(lap)) }
                .map { #""\#($0)":{"Value":"30.000"}"# }.joined(separator: ",")
            out.append(
                timingLine(
                    strategyStamp(crossing(lap)),
                    [
                        (
                            number,
                            #""NumberOfLaps":\#(lap),"LastLapTime":{"Value":"\#(strategyLapText(ms))"},"Sectors":{\#(sectors)}"#
                        )
                    ]))
        }
        for (at, delta) in extra { out.append(timingLine(strategyStamp(at), [(number, delta)])) }
        return out
    }

    var stintLines: [StreamLine] {
        guard !stints.isEmpty else { return [] }
        let body = stints.enumerated().map { i, s in
            #""\#(i)":{"Compound":"\#(s.0)","New":"\#(s.1 ? "true" : "false")","StartLaps":\#(s.2),"TotalLaps":\#(s.3)}"#
        }.joined(separator: ",")
        return [line(#"00:00:00.500{"Lines":{"\#(number)":{"Stints":{\#(body)}}}}"#)]
    }
}

private let strategyStart: UTCms = 1_000_000

private func strategySorted(_ lines: [StreamLine]) -> [StreamLine] {
    lines.enumerated().sorted { ($0.element.offsetMs, $0.offset) < ($1.element.offsetMs, $1.offset) }.map(\.element)
}

private func strategySession(
    type: String = "Race", _ cars: [StrategyCar], trackStatus: [StreamLine] = [],
    drivers: [String: DriverInfo] = [:], cutMs: Int64 = .max
) -> LoadedSession {
    RaceFixture.synthetic(
        type: type, timing: strategySorted(cars.flatMap(\.timing)).filter { $0.offsetMs <= cutMs },
        trackStatus: trackStatus.filter { $0.offsetMs <= cutMs },
        drivers: drivers, stints: cars.flatMap(\.stintLines).filter { $0.offsetMs <= cutMs },
        start: strategyStart)
}

private func strategyLaps(_ count: Int, _ ms: Int = 90_000) -> [Int] { Array(repeating: ms, count: count) }

/// The laps (1...count) of a car on one stint of `count` laps.
private func strategyCar(
    _ number: String, _ position: Int, gap: String, ms: Int = 90_000, laps: Int = 8,
    compound: String = "MEDIUM"
) -> StrategyCar {
    StrategyCar(
        number: number, position: position, gap: gap, lapMs: strategyLaps(laps, ms),
        stints: [(compound, true, 0, laps)])
}

/// The last timing line of a session's TimingData.
private func strategyEnd(_ session: LoadedSession) -> UTCms { session.timing.updateTimes.last ?? 0 }

@Suite struct StrategyTests {
    // MARK: Fixture (sp26-race)

    @Test func stintsMatchTimingAppData() throws {
        let race = try RaceFixture.race()
        let t = strategyEnd(race)
        let rows = Strategy.stints(at: t, session: race)
        let stints = race.stints.at(t)
        #expect(rows.count == 22)
        var withBars = 0
        for row in rows {
            let known = stints[row.number] ?? []
            #expect(row.bars.count == known.count)
            guard let last = known.last, let running = row.bars.last else { continue }
            withBars += 1
            #expect(running.running && running.compound == last.compound && running.isNew == last.isNew)
            #expect(running.toLap - running.fromLap + 1 == last.totalLaps - last.startLaps)
            #expect(row.bars.dropLast().allSatisfy { !$0.running })
        }
        #expect(withBars > 0)
    }

    @Test func stintRowsInRaceOrder() throws {
        let race = try RaceFixture.race()
        // check:raceTowerOrderAtLightsOutPlus10min (77, retired, is last at P22)
        let rows = Strategy.stints(at: RaceFixture.raceT, session: race)
        #expect(
            rows.map(\.number).joined(separator: ",") == "12,1,6,30,63,27,3,81,23,44,87,41,16,14,55,10,43,51,18,5,11,77"
        )
        #expect(rows.map(\.position) == (1...22).map(Optional.some))
        #expect(rows[0].tla == "ANT" && rows[0].teamColour == "00D7B6")

        // Cars without a position follow, by number.
        let session = strategySession([
            StrategyCar(number: "30", position: nil, gap: "", lapMs: [], stints: [("SOFT", true, 0, 0)]),
            strategyCar("44", 2, gap: "+1.000", laps: 2),
            StrategyCar(number: "4", position: nil, gap: "", lapMs: [], stints: [("SOFT", true, 0, 0)]),
            strategyCar("9", 1, gap: "", laps: 2),
        ])
        let order = Strategy.stints(at: strategyEnd(session), session: session)
        #expect(order.map(\.number) == ["9", "44", "4", "30"])
        #expect(order.map(\.position) == [1, 2, nil, nil])
    }

    @Test func nothingAfterT() throws {
        let race = try RaceFixture.race()
        for offset in [200_000, 400_000, 600_000] as [Int64] {
            let t = Fixture.raceLightsOut + offset
            let cut = try RaceFixture.load("sp26-race", streamStart: Fixture.raceStart, cutAt: t)
            #expect(Strategy.stints(at: t, session: cut) == Strategy.stints(at: t, session: race))
            #expect(
                Strategy.safetyCarLossMs(until: t, session: cut) == Strategy.safetyCarLossMs(until: t, session: race))
            #expect(
                Strategy.pitLoss(at: t, session: cut, storedMs: nil)
                    == Strategy.pitLoss(at: t, session: race, storedMs: nil))
            for number in race.drivers.keys {
                #expect(
                    Strategy.cleanLaps(of: number, at: t, session: cut)
                        == Strategy.cleanLaps(of: number, at: t, session: race))
                #expect(
                    Strategy.pace(of: number, at: t, session: cut) == Strategy.pace(of: number, at: t, session: race))
                #expect(
                    Strategy.pitNow(car: number, at: t, session: cut, pitLossMs: 22_000)
                        == Strategy.pitNow(car: number, at: t, session: race, pitLossMs: 22_000))
            }
        }
    }

    @Test func rejoinNowMatchesPitCircle() throws {
        let race = try RaceFixture.race()
        let t = strategyEnd(race)
        var compared = 0
        for number in race.drivers.keys {
            let old = PitCircle.rejoin(car: number, at: t, session: race, pitLossMs: 22_000)
            let new = Strategy.pitNow(car: number, at: t, session: race, pitLossMs: 22_000)
            #expect((old == nil) == (new == nil))
            guard let old, let new else { continue }
            compared += 1
            // The lines use 22 s unless the track is under a safety car with stops to measure.
            if new.safetyCar && new.safetyCarLossMs != nil { continue }
            #expect(new.now.position == old.position)
            #expect(new.now.behind == old.behind)
            // With no car ahead of the rejoin, Rejoin's gap is the lead over the car behind.
            if old.behind != nil { #expect(new.now.behindMs == old.gapMs) } else { #expect(new.now.behindMs == 0) }
        }
        #expect(compared > 10)
    }

    /// The plan's gate (`fuelAllowancePlausibleOnSlice`: at least one car with a trend on this
    /// slice, and a median corrected slope within +-300 ms a lap) cannot run: the whole slice is
    /// on intermediates, and a wet lap is never clean (F28), so no car has a trend. This pins
    /// that, so the gate is not silently dropped; the gate's numbers are in the task report.
    @Test func sliceIsWetSoNoCarHasATrend() throws {
        let race = try RaceFixture.race()
        let t = strategyEnd(race)
        let rows = Strategy.stints(at: t, session: race)
        #expect(rows.compactMap(\.bars.last).count == 22)
        #expect(rows.compactMap(\.bars.last).allSatisfy { $0.compound == "INTERMEDIATE" })
        for number in race.drivers.keys {
            let trend = try #require(Strategy.pace(of: number, at: t, session: race))
            #expect(trend.slopeMsPerLap == nil && trend.interceptMs == nil)
            #expect(trend.laps.allSatisfy { !$0.clean })
        }
        // It does time laps (2 to 8 for the leader), so the dots are there.
        #expect(try #require(Strategy.pace(of: "12", at: t, session: race)).laps.map(\.lap) == Array(2...8))
    }

    // MARK: Clean laps and trend

    @Test func cleanLapRules() throws {
        // 90 s laps, the line for lap n at 100 s + 90 s (n − 1). Lap 5 has the stop's entry
        // (in lap; the count goes up in the lane) and lap 6 its exit (out lap); lap 8 is under a
        // yellow, lap 10 under a safety car, lap 11 follows it, lap 13 has no last sector, lap 14
        // runs 100 s.
        var car = strategyCar("1", 1, gap: "", laps: 14)
        car.lapMs[13] = 100_000
        car.missingSector = [13]
        let c4 = 100_000 + 3 * 90_000
        let c5 = c4 + 90_000
        let c7 = 100_000 + 6 * 90_000
        let c9 = 100_000 + 8 * 90_000
        car.extra = [(c4 + 60_000, #""InPit":true"#), (c5 + 10_000, #""InPit":false,"PitOut":true"#)]
        let status = lines(
            "\(strategyStamp(c7 + 20_000)){\"Status\":\"2\"}", "\(strategyStamp(c7 + 40_000)){\"Status\":\"1\"}",
            "\(strategyStamp(c9 + 20_000)){\"Status\":\"4\"}", "\(strategyStamp(c9 + 60_000)){\"Status\":\"1\"}")
        let session = strategySession([car], trackStatus: status)
        let laps = Strategy.cleanLaps(of: "1", at: strategyStart + 2_000_000, session: session)
        #expect(laps.map(\.lap) == Array(1...14))
        let clean = Set(laps.filter(\.clean).map(\.lap))
        #expect(clean == [2, 3, 4, 7, 9, 12])
        #expect(laps.first { $0.lap == 14 }?.ms == 100_000)

        // Only laps the picture has reached.
        #expect(Strategy.cleanLaps(of: "1", at: strategyStart + 99_999, session: session).isEmpty)
        #expect(
            Strategy.cleanLaps(of: "1", at: strategyStart + Int64(c4 + 90_000), session: session).map(\.lap) == [
                1, 2, 3, 4, 5,
            ])
        // A car with no stints has none.
        #expect(Strategy.cleanLaps(of: "9", at: strategyStart + 2_000_000, session: session).isEmpty)
    }

    @Test func trendHiddenUnderFiveCleanLaps() throws {
        // Laps 2-5 are four clean laps: the laps show, the line doesn't.
        let four = strategySession([strategyCar("1", 1, gap: "", laps: 5)])
        let trend = try #require(Strategy.pace(of: "1", at: strategyStart + 2_000_000, session: four))
        #expect(trend.laps.count == 5 && trend.laps.filter(\.clean).count == 4)
        #expect(trend.slopeMsPerLap == nil && trend.interceptMs == nil)
        // Five clean laps (2-6): the line is there.
        let five = strategySession([strategyCar("1", 1, gap: "", laps: 6)])
        let shown = try #require(Strategy.pace(of: "1", at: strategyStart + 2_000_000, session: five))
        #expect(shown.slopeMsPerLap != nil && shown.interceptMs != nil)
        // Nothing outside races and sprints, and none for a car with no stints.
        let quali = strategySession(type: "Qualifying", [strategyCar("1", 1, gap: "", laps: 8)])
        #expect(Strategy.pace(of: "1", at: strategyStart + 2_000_000, session: quali) == nil)
        #expect(Strategy.pace(of: "1", at: strategyStart + 2_000_000, session: four)?.laps.isEmpty == false)
        #expect(Strategy.pace(of: "9", at: strategyStart + 2_000_000, session: four)?.laps.isEmpty == true)
    }

    @Test func trendSlopeWithFuel() throws {
        // Laps 2-7 all at 90 000 ms: the fuel burnt makes each lap look 51.2 ms slower once it
        // is added back, so the slope is the allowance and the line starts at 90 000.
        let session = strategySession([strategyCar("1", 1, gap: "", laps: 7)])
        let trend = try #require(Strategy.pace(of: "1", at: strategyStart + 2_000_000, session: session))
        #expect(trend.laps.filter(\.clean).map(\.lap) == [2, 3, 4, 5, 6, 7])
        #expect(abs(try #require(trend.slopeMsPerLap) - 51.2) < 1e-6)
        #expect(abs(try #require(trend.interceptMs) - 90_000) < 1e-6)
        #expect(StrategyText.trend(slopeMsPerLap: try #require(trend.slopeMsPerLap)) == "+0.05 s a lap (estimate)")

        // Real tyre wear shows in it: laps 2-7 each 100 ms slower than the last, in raw time
        // 90 000, 90 100 ...: corrected slope 151.2.
        var wearing = strategyCar("1", 1, gap: "", laps: 7)
        wearing.lapMs = [90_000, 90_000, 90_100, 90_200, 90_300, 90_400, 90_500]
        let worn = strategySession([wearing])
        let slope = try #require(Strategy.pace(of: "1", at: strategyStart + 2_000_000, session: worn)?.slopeMsPerLap)
        #expect(abs(slope - 151.2) < 1e-6)

        // The fit counts from the stint's first lap, not the race's: the same laps on a stint
        // that began on lap 20 give the same slope and intercept.
        var late = strategyCar("1", 1, gap: "", laps: 26)
        late.stints = [("MEDIUM", true, 0, 19), ("HARD", true, 0, 7)]
        let lateTrend = try #require(
            Strategy.pace(of: "1", at: strategyStart + 3_000_000, session: strategySession([late])))
        #expect(lateTrend.laps.first?.lap == 20)
        #expect(abs(try #require(lateTrend.slopeMsPerLap) - 51.2) < 1e-6)
        #expect(abs(try #require(lateTrend.interceptMs) - 90_000) < 1e-6)
    }

    @Test func wetStintHasNoTrend() throws {
        for compound in ["INTERMEDIATE", "WET"] {
            let session = strategySession([strategyCar("1", 1, gap: "", laps: 12, compound: compound)])
            let trend = try #require(Strategy.pace(of: "1", at: strategyStart + 2_000_000, session: session))
            #expect(trend.laps.count == 12 && trend.laps.allSatisfy { !$0.clean })
            #expect(trend.slopeMsPerLap == nil && trend.interceptMs == nil)
        }
        // The same laps on slicks have one.
        let dry = strategySession([strategyCar("1", 1, gap: "", laps: 12)])
        #expect(Strategy.pace(of: "1", at: strategyStart + 2_000_000, session: dry)?.slopeMsPerLap != nil)
    }

    // MARK: Projections

    /// 1 is the leader; each of the others is `gap` behind it. Cars run the given lap times.
    private func field(_ spec: [(String, String, Int)], laps: Int = 8) -> LoadedSession {
        strategySession(spec.enumerated().map { i, c in strategyCar(c.0, i + 1, gap: c.1, ms: c.2, laps: laps) })
    }

    @Test func projectionWithEqualPaceEqualsNow() throws {
        let session = field([("1", "", 90_000), ("2", "+20.000", 90_000), ("3", "+30.000", 90_000)])
        let t = strategyEnd(session)
        let result = try #require(Strategy.pitNow(car: "1", at: t, session: session, pitLossMs: 22_000))
        #expect(result.now == RejoinLine(position: 2, behind: "2", behindMs: 2_000, ahead: "3", aheadMs: 8_000))
        #expect(result.inLaps.count == 3)
        #expect(result.inLaps.allSatisfy { $0 == result.now })
        #expect(!result.safetyCar && result.safetyCarLossMs == nil)
    }

    @Test func projectionFasterCarBehindCloses() throws {
        // 2 is 1 s a lap faster than the leader, 3 is 3 s a lap faster.
        let session = field([("1", "", 90_000), ("2", "+20.000", 89_000), ("3", "+30.000", 87_000)])
        let t = strategyEnd(session)
        let result = try #require(Strategy.pitNow(car: "1", at: t, session: session, pitLossMs: 22_000))
        #expect(result.now == RejoinLine(position: 2, behind: "2", behindMs: 2_000, ahead: "3", aheadMs: 8_000))
        // 2 at 19, 18, 17 s; 3 at 27, 24, 21 s, against the leader's 22 s.
        #expect(result.inLaps[0] == RejoinLine(position: 2, behind: "2", behindMs: 3_000, ahead: "3", aheadMs: 5_000))
        #expect(result.inLaps[1] == RejoinLine(position: 2, behind: "2", behindMs: 4_000, ahead: "3", aheadMs: 2_000))
        #expect(result.inLaps[2] == RejoinLine(position: 3, behind: "3", behindMs: 1_000, ahead: nil, aheadMs: 0))
    }

    @Test func projectionFlatWithoutATrend() throws {
        // Four laps each: three clean ones, no trend, so each car's typical lap goes on flat.
        let session = field([("1", "", 90_000), ("2", "+5.000", 89_000), ("3", "+9.000", 90_000)], laps: 4)
        let t = strategyEnd(session)
        #expect(Strategy.pace(of: "2", at: t, session: session)?.slopeMsPerLap == nil)
        let result = try #require(Strategy.pitNow(car: "1", at: t, session: session, pitLossMs: 6_000))
        #expect(result.now == RejoinLine(position: 2, behind: "2", behindMs: 1_000, ahead: "3", aheadMs: 3_000))
        #expect(result.inLaps.map(\.behindMs) == [2_000, 3_000, 4_000])
        #expect(result.inLaps.map(\.aheadMs) == [3_000, 3_000, 3_000])
    }

    @Test func projectionIgnoresStintStart() throws {
        // Equal 90 s laps; 2's running stint began on lap 20, the others' on lap 1. With the
        // fuel allowance left in, 2 would drift 51.2 ms × 19 a lap against them.
        var cars = [
            strategyCar("1", 1, gap: "", laps: 26),
            strategyCar("2", 2, gap: "+10.000", laps: 26),
            strategyCar("3", 3, gap: "+23.000", laps: 26),
        ]
        cars[1].stints = [("MEDIUM", true, 0, 19), ("HARD", true, 0, 7)]
        let session = strategySession(cars)
        let t = strategyEnd(session)
        #expect(try #require(Strategy.pace(of: "2", at: t, session: session)).laps.first?.lap == 20)
        let result = try #require(Strategy.pitNow(car: "2", at: t, session: session, pitLossMs: 12_000))
        #expect(result.now == RejoinLine(position: 2, behind: "1", behindMs: 22_000, ahead: "3", aheadMs: 1_000))
        #expect(result.inLaps[2] == result.now)
        #expect(result.inLaps.allSatisfy { $0 == result.now })
    }

    @Test func freeStopWhenGapBehindOverLoss() throws {
        let session = field([("1", "", 90_000), ("2", "+10.000", 90_000), ("3", "+40.000", 90_000)])
        let t = strategyEnd(session)
        // 2 has 30 s to the car behind: a 22 s stop is free, a 35 s one isn't.
        #expect(Strategy.pitNow(car: "2", at: t, session: session, pitLossMs: 22_000)?.free == true)
        #expect(Strategy.pitNow(car: "2", at: t, session: session, pitLossMs: 35_000)?.free == false)
        // 1 has 10 s to 2.
        #expect(Strategy.pitNow(car: "1", at: t, session: session, pitLossMs: 22_000)?.free == false)
        // Nobody behind the last car.
        #expect(Strategy.pitNow(car: "3", at: t, session: session, pitLossMs: 22_000)?.free == true)
    }

    @Test func rejoinHandComputed() throws {
        // Gaps 0, 5, 10 and 30 s, a 22 s stop, worked by hand.
        let gaps = ["1": 0, "2": 5_000, "3": 10_000, "4": 30_000]
        func place(_ car: String, inPit: Set<String> = [], loss: Int = 22_000) -> PitCircle.RejoinPlace? {
            PitCircle.rejoin(car: car, gaps: gaps, inPit: inPit, leader: "1", pitLossMs: loss)
        }
        func n(_ car: String, _ ms: Int) -> PitCircle.RejoinNeighbour { PitCircle.RejoinNeighbour(car: car, gapMs: ms) }
        // 1 out at 22 s: behind 3 (10 s) by 12 s, ahead of 4 (30 s) by 8 s: P3.
        #expect(place("1") == PitCircle.RejoinPlace(position: 3, behind: n("3", 12_000), ahead: n("4", 8_000)))
        // 2 out at 27 s: behind 3 by 17 s, ahead of 4 by 3 s: P3.
        #expect(place("2") == PitCircle.RejoinPlace(position: 3, behind: n("3", 17_000), ahead: n("4", 3_000)))
        // 3 out at 32 s: behind 4 by 2 s, nobody to be ahead of: P4.
        #expect(place("3") == PitCircle.RejoinPlace(position: 4, behind: n("4", 2_000), ahead: nil))
        // 4 out at 52 s: behind 3 by 42 s: P4.
        #expect(place("4") == PitCircle.RejoinPlace(position: 4, behind: n("3", 42_000), ahead: nil))
        // With 3 in the pit lane it is no car to come out behind: 2 is behind 1 by 27 s: P2.
        #expect(
            place("2", inPit: ["3"]) == PitCircle.RejoinPlace(position: 2, behind: n("1", 27_000), ahead: n("4", 3_000))
        )
        // A short stop for the leader keeps the lead: ahead of 2 (5 s) by 3 s.
        #expect(place("1", loss: 2_000) == PitCircle.RejoinPlace(position: 1, behind: nil, ahead: n("2", 3_000)))
        #expect(place("9") == nil)

        // The same through the session, as the pit circle's text and Strategy's lines.
        let session = strategySession([
            strategyCar("1", 1, gap: "", laps: 2), strategyCar("2", 2, gap: "+5.000", laps: 2),
            strategyCar("3", 3, gap: "+10.000", laps: 2), strategyCar("4", 4, gap: "+30.000", laps: 2),
        ])
        let t = strategyEnd(session)
        let line = try #require(Strategy.pitNow(car: "2", at: t, session: session, pitLossMs: 22_000)).now
        #expect(line == RejoinLine(position: 3, behind: "3", behindMs: 17_000, ahead: "4", aheadMs: 3_000))
        #expect(
            PitCircle.rejoin(car: "2", at: t, session: session, pitLossMs: 22_000)
                == Rejoin(position: 3, behind: "3", gapMs: 17_000))
        let lead = try #require(Strategy.pitNow(car: "1", at: t, session: session, pitLossMs: 2_000)).now
        #expect(lead == RejoinLine(position: 1, behind: nil, behindMs: 0, ahead: "2", aheadMs: 3_000))
        // No car behind it: Rejoin's gap is the lead over the car behind.
        #expect(
            PitCircle.rejoin(car: "1", at: t, session: session, pitLossMs: 2_000)
                == Rejoin(position: 1, behind: nil, gapMs: 3_000))
    }

    @Test func pitNowNeedsARacingCarInARace() throws {
        let base = [
            strategyCar("1", 1, gap: "", laps: 3), strategyCar("2", 2, gap: "+5.000", laps: 3),
            strategyCar("3", 3, gap: "+8.000", laps: 3), strategyCar("4", 4, gap: "+9.000", laps: 3),
        ]
        var cars = base
        cars[1].extra = [(1_000, #""InPit":true"#)]
        cars[2].extra = [(1_000, #""Retired":true"#)]
        cars[3].extra = [(1_000, #""Stopped":true"#)]
        let session = strategySession(cars)
        let t = strategyEnd(session)
        #expect(Strategy.pitNow(car: "1", at: t, session: session, pitLossMs: 22_000) != nil)
        #expect(Strategy.pitNow(car: "2", at: t, session: session, pitLossMs: 22_000) == nil) // in the pits
        #expect(Strategy.pitNow(car: "3", at: t, session: session, pitLossMs: 22_000) == nil) // retired
        #expect(Strategy.pitNow(car: "4", at: t, session: session, pitLossMs: 22_000) == nil) // stopped
        #expect(Strategy.pitNow(car: "99", at: t, session: session, pitLossMs: 22_000) == nil)
        // The pit lane's car is no car to come out behind.
        #expect(Strategy.pitNow(car: "1", at: t, session: session, pitLossMs: 6_000)?.now.behind == nil)
        let quali = strategySession(type: "Qualifying", base)
        #expect(Strategy.pitNow(car: "1", at: strategyEnd(quali), session: quali, pitLossMs: 22_000) == nil)
    }

    @Test func qualifyingHasStintsOnly() throws {
        let quali = try RaceFixture.quali()
        let t = strategyEnd(quali)
        #expect(Strategy.pace(of: "12", at: t, session: quali) == nil)
        #expect(Strategy.pitNow(car: "12", at: t, session: quali, pitLossMs: 22_000) == nil)
        #expect(!Strategy.stints(at: t, session: quali).isEmpty)
        #expect(Strategy.safetyCarLossMs(until: t, session: quali) == nil)
    }

    // MARK: Safety car

    /// 1-3 lap every 120 s under a safety car (lines at 100, 220, 340, 460 s); 4 does the same
    /// but stops: in at 290 s, the lap-3 count in the lane at 335 s, out at 340 s, then lap 4 at
    /// 475 s. The safety car is out from 150 to 700 s.
    /// With `lapped`, a fifth car a lap behind that stops too (lap 1 and 2 at 220 and 340 s, in at
    /// 400 s, the lap-3 count in the lane at 445 s, out at 450 s, lap 4 at 595 s); with `cutMs`,
    /// only the lines up to that offset.
    fileprivate func underSafetyCar(
        gaps: [String], safetyCar: Bool = true, lapped: Bool = false,
        cutMs: Int64 = .max
    ) -> LoadedSession {
        var timing: [StreamLine] = [
            timingLine(
                "00:00:00.000",
                [
                    ("1", #""Position":"1","GapToLeader":"","IntervalToPositionAhead":{"Value":""}"#),
                    (
                        "2",
                        #""Position":"2","GapToLeader":"\#(gaps[0])","IntervalToPositionAhead":{"Value":"\#(gaps[0])"}"#
                    ),
                    (
                        "3",
                        #""Position":"3","GapToLeader":"\#(gaps[1])","IntervalToPositionAhead":{"Value":"\#(gaps[1])"}"#
                    ),
                    (
                        "4",
                        #""Position":"4","GapToLeader":"\#(gaps[2])","IntervalToPositionAhead":{"Value":"\#(gaps[2])"}"#
                    ),
                ])
        ]
        for (i, stamp) in ["00:01:40.000", "00:03:40.000", "00:05:40.000", "00:07:40.000"].enumerated() {
            for number in ["1", "2", "3"] { timing.append(timingLine(stamp, [(number, #""NumberOfLaps":\#(i + 1)"#)])) }
        }
        timing += [
            timingLine("00:01:40.000", [("4", #""NumberOfLaps":1"#)]),
            timingLine("00:03:40.000", [("4", #""NumberOfLaps":2"#)]),
            timingLine("00:04:50.000", [("4", #""InPit":true"#)]),
            timingLine("00:05:35.000", [("4", #""NumberOfLaps":3"#)]),
            timingLine("00:05:40.000", [("4", #""InPit":false,"PitOut":true"#)]),
            timingLine("00:07:55.000", [("4", #""NumberOfLaps":4"#)]),
        ]
        if lapped {
            timing += [
                timingLine(
                    "00:00:00.100",
                    [("5", #""Position":"5","GapToLeader":"+1L","IntervalToPositionAhead":{"Value":"+1L"}"#)]),
                timingLine("00:03:40.000", [("5", #""NumberOfLaps":1"#)]),
                timingLine("00:05:40.000", [("5", #""NumberOfLaps":2"#)]),
                timingLine("00:06:40.000", [("5", #""InPit":true"#)]),
                timingLine("00:07:25.000", [("5", #""NumberOfLaps":3"#)]),
                timingLine("00:07:30.000", [("5", #""InPit":false,"PitOut":true"#)]),
                timingLine("00:09:55.000", [("5", #""NumberOfLaps":4"#)]),
            ]
        }
        let status = safetyCar ? lines(#"00:02:30.000{"Status":"4"}"#, #"00:11:40.000{"Status":"1"}"#) : []
        return RaceFixture.synthetic(
            timing: strategySorted(timing).filter { $0.offsetMs <= cutMs },
            trackStatus: status.filter { $0.offsetMs <= cutMs }, start: strategyStart)
    }

    @Test func safetyCarLossFromStopsUnderOne() throws {
        let session = underSafetyCar(gaps: ["+3.000", "+20.000", "+40.000"])
        let t = strategyStart + 500_000
        // 4 went in after the line at 220 s and came out before the one at 475 s: 255 s between
        // those lines; the cars that didn't stop took 240 s from 220 to 460: 15 s.
        #expect(Strategy.safetyCarLossMs(until: t, session: session) == 15_000)
        // Before it is out of the lane there is no stop to measure.
        #expect(Strategy.safetyCarLossMs(until: strategyStart + 474_999, session: session) == nil)
        // Under a safety car it isn't a clean stop for the session's pit loss.
        #expect(PitCircle.sessionStops(until: t, session: session).isEmpty)

        // The lines use it in place of the pit loss: 2 (3 s behind) stopping for 22 s would be
        // out at 25 s, behind 3 (20 s); for 15 s it is out at 18 s, behind the leader.
        let result = try #require(Strategy.pitNow(car: "2", at: t, session: session, pitLossMs: 22_000))
        #expect(result.safetyCar && result.safetyCarLossMs == 15_000)
        #expect(result.now == RejoinLine(position: 2, behind: "1", behindMs: 18_000, ahead: "3", aheadMs: 2_000))

        // The same stop with the safety car over is not a measurable stop under one at t, and the
        // lines go back to the loss given.
        let late = strategyStart + 750_000
        let after = try #require(Strategy.pitNow(car: "2", at: late, session: session, pitLossMs: 22_000))
        #expect(!after.safetyCar && after.safetyCarLossMs == nil)
        #expect(after.now.behind == "3" && after.now.behindMs == 5_000)
    }

    @Test func safetyCarNoteWithoutNumber() throws {
        // Under a safety car with no stops under one yet: the flag, no number, and the lines
        // are for the loss given.
        let session = underSafetyCar(gaps: ["+3.000", "+20.000", "+40.000"])
        let early = strategyStart + 400_000 // 4 is out of the lane, a lap short of its line
        let result = try #require(Strategy.pitNow(car: "2", at: early, session: session, pitLossMs: 22_000))
        #expect(result.safetyCar)
        #expect(result.safetyCarLossMs == nil)
        #expect(result.now.behind == "3" && result.now.behindMs == 5_000)

        // The same stop in the green isn't one under a safety car.
        let green = underSafetyCar(gaps: ["+3.000", "+20.000", "+40.000"], safetyCar: false)
        #expect(Strategy.safetyCarLossMs(until: strategyStart + 500_000, session: green) == nil)
        #expect(
            Strategy.pitNow(car: "2", at: strategyStart + 500_000, session: green, pitLossMs: 22_000)?.safetyCar
                == false)
    }

    // MARK: Stints and pit loss

    @Test func secondStintStartsAfterFirst() throws {
        var car = strategyCar("44", 1, gap: "", laps: 25)
        // MEDIUM for 20 laps, then used HARD (3 laps old when fitted) for 5.
        car.stints = [("MEDIUM", true, 0, 20), ("HARD", false, 3, 8)]
        let session = strategySession([car])
        let row = try #require(Strategy.stints(at: strategyEnd(session), session: session).first)
        #expect(
            row.bars == [
                StintBar(compound: "MEDIUM", isNew: true, fromLap: 1, toLap: 20, running: false),
                StintBar(compound: "HARD", isNew: false, fromLap: 21, toLap: 25, running: true),
            ])
        #expect(row.tla == "44" && row.teamColour == "" && row.position == 1)
        // A set just fitted has run no laps.
        car.stints = [("MEDIUM", true, 0, 20), ("HARD", true, 0, 0)]
        let fresh = strategySession([car])
        #expect(
            Strategy.stints(at: strategyEnd(fresh), session: fresh)[0].bars.last
                == StintBar(compound: "HARD", isNew: true, fromLap: 21, toLap: 20, running: true))
    }

    @Test func pitLossSources() throws {
        // Session: the stop of PitCircleTests' `sessionStopsAreCleanAndMeasured` shape, 26 s.
        func laps(_ count: Int) -> [StreamLine] {
            [timingLine("00:00:00.000", [("44", #""Position":"1""#)])]
                + (1...count).map {
                    timingLine(strategyStamp(100_000 + ($0 - 1) * 90_000), [("44", #""NumberOfLaps":\#($0)"#)])
                }
        }
        let timing =
            laps(4) + [
                timingLine("00:07:25.000", [("44", #""InPit":true"#)]),
                timingLine("00:07:45.000", [("44", #""NumberOfLaps":5"#)]),
                timingLine("00:07:50.000", [("44", #""InPit":false,"PitOut":true"#)]),
                timingLine("00:09:36.000", [("44", #""NumberOfLaps":6"#)]),
            ]
        let session = RaceFixture.synthetic(timing: strategySorted(timing), start: strategyStart)
        let t = strategyStart + 576_000
        #expect(
            Strategy.pitLoss(at: t, session: session, storedMs: 19_000)
                == PitLossInUse(ms: 26_000, source: .session(stops: 1)))
        let before = t - 1
        #expect(
            Strategy.pitLoss(at: before, session: session, storedMs: 19_000)
                == PitLossInUse(ms: 19_000, source: .stored))
        #expect(
            Strategy.pitLoss(at: before, session: session, storedMs: nil) == PitLossInUse(ms: 22_000, source: .typical))
    }

    @Test func strategyTexts() throws {
        #expect(StrategyText.title == "Strategy")
        #expect(StrategyText.stints == "Stints")
        #expect(StrategyText.pace == "Pace")
        #expect(StrategyText.pitNowTitle == "Pit now?")
        #expect(StrategyText.freeStop == "A free stop")
        #expect(StrategyText.safetyCarNote == "A stop now costs less (safety car)")
        #expect(StrategyText.notEnoughCleanLaps == "Not enough clean laps yet")
        #expect(StrategyText.racesOnly == "Pit now? works in races and sprints.")
        #expect(StrategyText.noTiming == "Strategy needs timing \u{2014} not available for this session")
        #expect(StrategyText.out(7) == "Out P7")
        #expect(StrategyText.behind(ms: 1_400, tla: "ALO") == "1.4 s behind ALO")
        #expect(StrategyText.ahead(ms: 2_000, tla: "GAS") == "2.0 s ahead of GAS")
        #expect(StrategyText.inLaps(1) == "In 1 lap")
        #expect(StrategyText.inLaps(2) == "In 2 laps")
        #expect(StrategyText.inLaps(3) == "In 3 laps")
        #expect(StrategyText.trend(slopeMsPerLap: 70) == "+0.07 s a lap (estimate)")
        #expect(StrategyText.trend(slopeMsPerLap: -20) == "\u{2212}0.02 s a lap (estimate)")
        #expect(StrategyText.trend(slopeMsPerLap: -1_230) == "\u{2212}1.23 s a lap (estimate)")
        // Rounded to the hundredth before the sign: no minus sign on nothing.
        #expect(StrategyText.trend(slopeMsPerLap: -3) == "+0.00 s a lap (estimate)")
        #expect(StrategyText.trend(slopeMsPerLap: 0) == "+0.00 s a lap (estimate)")
        #expect(StrategyText.trend(slopeMsPerLap: 51.2) == "+0.05 s a lap (estimate)")
        #expect(
            StrategyText.pitLoss(PitLossInUse(ms: 21_800, source: .session(stops: 6)), circuit: "Interlagos")
                == "Pit loss 21.8 s (this race, 6 stops)")
        #expect(
            StrategyText.pitLoss(PitLossInUse(ms: 21_800, source: .session(stops: 1)), circuit: "Interlagos")
                == "Pit loss 21.8 s (this race, 1 stop)")
        #expect(
            StrategyText.pitLoss(PitLossInUse(ms: 19_000, source: .stored), circuit: "Interlagos")
                == "Pit loss 19.0 s (Interlagos, stored)")
        #expect(
            StrategyText.pitLoss(PitLossInUse(ms: 19_000, source: .stored), circuit: "") == "Pit loss 19.0 s (stored)")
        #expect(
            StrategyText.pitLoss(PitLossInUse(ms: 22_000, source: .typical), circuit: "Interlagos")
                == "Pit loss 22.0 s (typical)")
        #expect(Strategy.fuelMsPerLap == 51.2 && Strategy.minCleanLaps == 5 && Strategy.cleanFactor == 1.07)
        #expect(Strategy.projectedLaps == [1, 2, 3])
    }

    @Test func circuitShortNameParsed() throws {
        let race = try #require(TimingSessionInfo.parse(try Fixture.json("sp26-race/SessionInfo.json")))
        #expect(race.circuitShortName == "Interlagos")
        let bare = try #require(TimingSessionInfo.parse(try JSONValue.parse(Data(#"{"Path":"2026/x/"}"#.utf8))))
        #expect(bare.circuitShortName == "")
    }
}

extension StrategyTests {
    @Test func projectionFollowsWearOnALateStint() throws {
        // 2's stint began on lap 20 and its laps 20-26 rise 100 ms a lap (90 000 ... 90 600) while
        // the leader holds 90 000: the fit gives a corrected slope of 151.2, so raw laps 27-29
        // project at 90 700, 90 800 and 90 900 and 2 loses 700, 800 and 900 ms to the leader on
        // each: 10 700, 11 500 and 12 400 ms behind after 1, 2 and 3 laps.
        var cars = [
            strategyCar("1", 1, gap: "", laps: 26), strategyCar("2", 2, gap: "+10.000", laps: 26),
            strategyCar("3", 3, gap: "+23.000", laps: 26),
        ]
        cars[1].stints = [("MEDIUM", true, 0, 19), ("HARD", true, 0, 7)]
        cars[1].lapMs = (1...26).map { $0 < 20 ? 90_000 : 90_000 + 100 * ($0 - 20) }
        let session = strategySession(cars)
        let t = strategyEnd(session)
        let trend = try #require(Strategy.pace(of: "2", at: t, session: session))
        #expect(abs(try #require(trend.slopeMsPerLap) - 151.2) < 1e-6)
        #expect(abs(try #require(trend.interceptMs) - 90_000) < 1e-6)
        // The leader stops for 12 s: out at 12 000 ms.
        let result = try #require(Strategy.pitNow(car: "1", at: t, session: session, pitLossMs: 12_000))
        #expect(result.now == RejoinLine(position: 2, behind: "2", behindMs: 2_000, ahead: "3", aheadMs: 11_000))
        #expect(result.inLaps[0] == RejoinLine(position: 2, behind: "2", behindMs: 1_300, ahead: "3", aheadMs: 11_000))
        #expect(result.inLaps[1] == RejoinLine(position: 2, behind: "2", behindMs: 500, ahead: "3", aheadMs: 11_000))
        // 2 is at 12 400 ms, past the 12 000: the leader comes out in front of it.
        #expect(result.inLaps[2] == RejoinLine(position: 1, behind: nil, behindMs: 0, ahead: "2", aheadMs: 400))
    }

    @Test func trendReadsOnlyLapsTheLineHasReached() throws {
        // Eight 90 s laps, the line for lap n at 100 s + 90 s (n - 1); a yellow in lap 7.
        let car = strategyCar("1", 1, gap: "", laps: 8)
        let c5 = 100_000 + 4 * 90_000
        let c6 = c5 + 90_000
        let status = lines(
            "\(strategyStamp(c6 + 20_000)){\"Status\":\"2\"}", "\(strategyStamp(c6 + 40_000)){\"Status\":\"1\"}")
        let session = strategySession([car], trackStatus: status)
        // (a) four clean laps at lap 5's line, five at lap 6's.
        let at5 = try #require(Strategy.pace(of: "1", at: strategyStart + Int64(c5), session: session))
        #expect(at5.laps.map(\.lap) == [1, 2, 3, 4, 5] && at5.slopeMsPerLap == nil)
        let justBefore6 = try #require(Strategy.pace(of: "1", at: strategyStart + Int64(c6 - 1), session: session))
        #expect(justBefore6.slopeMsPerLap == nil)
        let at6 = try #require(Strategy.pace(of: "1", at: strategyStart + Int64(c6), session: session))
        #expect(at6.laps.map(\.lap) == [1, 2, 3, 4, 5, 6] && at6.slopeMsPerLap != nil)
        // (b) before the yellow arrives lap 6 is clean; once lap 7 is in, lap 7 is not.
        let before = Strategy.cleanLaps(of: "1", at: strategyStart + Int64(c6 + 10_000), session: session)
        #expect(before.filter(\.clean).map(\.lap) == [2, 3, 4, 5, 6])
        let after = Strategy.cleanLaps(of: "1", at: strategyStart + Int64(c6 + 90_000), session: session)
        #expect(after.filter(\.clean).map(\.lap) == [2, 3, 4, 5, 6])
        #expect(after.last == PaceLap(lap: 7, ms: 90_000, clean: false))
        // (c) a session cut at t gives what the whole one gives at t.
        for cut in [c5, c6 - 1, c6, c6 + 10_000, c6 + 90_000] {
            let t = strategyStart + Int64(cut)
            let short = strategySession([car], trackStatus: status, cutMs: Int64(cut))
            #expect(Strategy.pace(of: "1", at: t, session: short) == Strategy.pace(of: "1", at: t, session: session))
            #expect(
                Strategy.cleanLaps(of: "1", at: t, session: short)
                    == Strategy.cleanLaps(of: "1", at: t, session: session))
        }
    }

    @Test func safetyCarCutMatchesWholeSession() throws {
        let gaps = ["+3.000", "+20.000", "+40.000"]
        let whole = underSafetyCar(gaps: gaps)
        for cut: Int64 in [300_000, 420_000, 475_000, 500_000, 750_000] {
            let short = underSafetyCar(gaps: gaps, cutMs: cut)
            let t = strategyStart + cut
            #expect(
                Strategy.safetyCarLossMs(until: t, session: short) == Strategy.safetyCarLossMs(until: t, session: whole)
            )
            for car in ["1", "2", "3", "4"] {
                #expect(
                    Strategy.pitNow(car: car, at: t, session: short, pitLossMs: 22_000)
                        == Strategy.pitNow(car: car, at: t, session: whole, pitLossMs: 22_000))
            }
        }
        // The stop is only measurable once the car is round: 475 s.
        #expect(Strategy.safetyCarLossMs(until: strategyStart + 474_000, session: whole) == nil)
        #expect(Strategy.safetyCarLossMs(until: strategyStart + 475_000, session: whole) == 15_000)
    }

    @Test func lappedCarStoppingUnderASafetyCar() throws {
        // A fifth car a lap down also stops under it: lap 2 to lap 4 takes 255 s against the
        // field's 240 s between the same lap numbers, so its cost is the same 15 s and the median
        // of the two stops stays 15 s. (The field is compared by lap number, not by the clock.)
        let session = underSafetyCar(gaps: ["+3.000", "+20.000", "+40.000"], lapped: true)
        #expect(Strategy.safetyCarLossMs(until: strategyStart + 600_000, session: session) == 15_000)
        // Before its own lap 4 only the first stopper counts, with the same answer.
        #expect(Strategy.safetyCarLossMs(until: strategyStart + 500_000, session: session) == 15_000)
    }

    @Test func clean107PercentUsesTheLapsThatPassTheOtherTests() throws {
        // Laps 2-5 at 90 000 are clean. Laps 6-12 (99 000) are under a yellow, so they are not
        // candidates; lap 13 (97 000) is. The median of the candidates is 90 000 (limit 96 300),
        // so lap 13 is not clean; the median of every lap would be 99 000 (limit 105 930) and
        // would let it through.
        var car = strategyCar("1", 1, gap: "", laps: 13)
        car.lapMs = [90_000, 90_000, 90_000, 90_000, 90_000] + strategyLaps(7, 99_000) + [97_000]
        let c5 = car.crossing(5)
        let c12 = car.crossing(12)
        let status = lines(
            "\(strategyStamp(c5 + 10_000)){\"Status\":\"2\"}", "\(strategyStamp(c12 - 10_000)){\"Status\":\"1\"}")
        let session = strategySession([car], trackStatus: status)
        let laps = Strategy.cleanLaps(of: "1", at: strategyStart + 2_000_000, session: session)
        #expect(laps.map(\.lap) == Array(1...13))
        #expect(laps.filter(\.clean).map(\.lap) == [2, 3, 4, 5])
        #expect(laps.last == PaceLap(lap: 13, ms: 97_000, clean: false))
    }
}
