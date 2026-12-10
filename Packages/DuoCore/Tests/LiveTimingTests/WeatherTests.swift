import F1TV
import Foundation
import Testing

@testable import LiveTiming

/// B8-WX: the weather readings, their trends and the rain note, on the São Paulo 2026 fixtures.
/// Offsets below are the WeatherData lines' own (decoded independently in Python from the files).
@Suite struct WeatherTests {
    static func series(_ folder: String, start: UTCms, cutAt: UTCms? = nil) throws -> WeatherSeries {
        var lines = try Fixture.lines("\(folder)/WeatherData.jsonStream")
        if let cutAt { lines = lines.filter { F1Values.add(start, $0.offsetMs) <= cutAt } }
        return HeaderTimeline.build(lapCount: [], clock: [], weather: lines, streamStart: start).conditions
    }

    @Test func readingsFromTheRace() throws {
        let start = Fixture.raceStart
        let series = try Self.series("sp26-race", start: start)
        #expect(series.samples.count == 65)
        // 00:00:55.383 {"AirTemp":"16.3","Humidity":"88.7","Rainfall":"0","TrackTemp":"43.6",
        // "WindDirection":"178","WindSpeed":"1.3"}
        #expect(
            series.samples.first
                == WeatherSample(
                    t: start + 55_383, air: 16.3, track: 43.6, humidity: 88.7, windSpeed: 1.3, windDirection: 178,
                    raining: false))
        // Nothing before the first reading; one reading alone has no trend.
        #expect(series.at(start + 55_382) == nil)
        #expect(series.at(start + 55_383) == WeatherReading(sample: series.samples[0]))
        // 00:09:55.391: air 16.2, track 31.2, humidity 88.3, wind 5.5, rain; against 00:00:55.383,
        // the oldest reading in the 10 minutes before it.
        let reading = try #require(series.at(start + 595_391))
        #expect(reading.sample.raining)
        #expect(reading.air == .steady)
        #expect(reading.track == .falling)
        #expect(reading.humidity == .steady)
        #expect(reading.wind == .rising)
        // The tower's header still reads the same values.
        let header = HeaderTimeline.build(
            lapCount: [], clock: [], weather: try Fixture.lines("sp26-race/WeatherData.jsonStream"),
            streamStart: start
        ).at(start + 595_391)
        #expect(header.airTemp == 16.2)
        #expect(header.trackTemp == 31.2)
        #expect(header.raining)
    }

    @Test func trendsReadOnlyTheLastTenMinutes() throws {
        let start = Fixture.qualiStart
        let series = try Self.series("sp26-quali", start: start)
        // At 00:11:47.911 (air 20.0, track 39.8, humidity 92.7, wind 0.7) the window starts at
        // 00:01:47.911, so the oldest reading in it is 00:02:47.911 (20.1, 29.4, 92.4, 2.3), not
        // the one 10 ms earlier.
        let reading = try #require(series.at(start + 707_911))
        #expect(reading.air == .steady)
        #expect(reading.track == .rising)
        #expect(reading.humidity == .steady)
        #expect(reading.wind == .falling)
        #expect(WeatherSeries.trend(20, 20.5, step: 0.5) == .rising)
        #expect(WeatherSeries.trend(20, 19.6, step: 0.5) == .steady)
        #expect(WeatherSeries.trend(nil, 19.6, step: 0.5) == nil)
    }

    @Test func nothingPastThePicture() throws {
        // The weather at every moment equals the weather built only from the lines up to it.
        let start = Fixture.qualiStart
        let whole = try Self.series("sp26-quali", start: start)
        var t = start
        while t <= start + 1_500_000 {
            let cut = try Self.series("sp26-quali", start: start, cutAt: t)
            #expect(whole.at(t) == cut.at(t))
            #expect(
                whole.rainStart(after: t - 120_000, through: t) == cut.rainStart(after: t - 120_000, through: t))
            t += 29_000
        }
    }

    @Test func rainStartsOnlyAfterADryReading() throws {
        let start = Fixture.qualiStart
        let series = try Self.series("sp26-quali", start: start)
        // Dry until 00:08:47.905, which is wet; dry again at 00:09:47.908; wet from 00:11:47.911.
        #expect(series.rainStart(after: start, through: start + 527_904) == nil)
        #expect(series.rainStart(after: start, through: start + 527_905) == start + 527_905)
        #expect(series.rainStart(after: start + 527_905, through: start + 707_910) == nil)
        #expect(series.rainStart(after: start + 527_905, through: start + 707_911) == start + 707_911)
        // Still raining: no new start.
        #expect(series.rainStart(after: start + 707_911, through: start + 1_500_000) == nil)
        // A session whose first reading is wet has no start.
        let wet = WeatherSeries(samples: [
            WeatherSample(t: 1_000, raining: true), WeatherSample(t: 61_000, raining: true),
        ])
        #expect(wet.rainStart(after: 0, through: 100_000) == nil)
        #expect(WeatherSeries().at(5) == nil)
    }

    @Test func rainNoteInNormalPlayOnly() throws {
        let start = Fixture.qualiStart
        let series = try Self.series("sp26-quali", start: start)
        let rain = start + 527_905
        // Played through at the tick's 250 ms: the note comes once, at the tick that reaches it.
        var watch = RainWatch()
        var found: [UTCms] = []
        var t = rain - 5_000
        while t <= rain + 5_000 {
            if let s = watch.step(to: t, motion: .play, series: series) {
                found.append(s)
                #expect(t >= rain)
            }
            t += 250
        }
        #expect(found == [rain])
        // A seek that lands after the rain started brings no note, nor does the next tick.
        var seeked = RainWatch()
        _ = seeked.step(to: rain - 60_000, motion: .play, series: series)
        #expect(seeked.step(to: rain + 1_000, motion: .seek, series: series) == nil)
        #expect(seeked.step(to: rain + 1_250, motion: .play, series: series) == nil)
        // A jump of over 10 s is a baseline too.
        var jumped = RainWatch()
        _ = jumped.step(to: rain - 6_000, motion: .play, series: series)
        #expect(jumped.step(to: rain + 5_000, motion: .play, series: series) == nil)
        // A wobble back of under 500 ms changes nothing; then play reaches the rain.
        var wobble = RainWatch()
        _ = wobble.step(to: rain - 1_000, motion: .play, series: series)
        #expect(wobble.step(to: rain - 1_400, motion: .play, series: series) == nil)
        #expect(wobble.step(to: rain + 100, motion: .play, series: series) == rain)
        // The note: from the reading, for 12 s of picture time, never before it.
        #expect(!RainWatch.noteShows(start: rain, at: rain - 1))
        #expect(RainWatch.noteShows(start: rain, at: rain))
        #expect(RainWatch.noteShows(start: rain, at: rain + 12_000))
        #expect(!RainWatch.noteShows(start: rain, at: rain + 12_001))
    }

    @Test func linesOutOfOrderAndOutOfRange() {
        var series = WeatherSeries()
        series.add(.object(["AirTemp": .string("20.5"), "Rainfall": .string("0")]), at: 2_000)
        series.add(.object(["AirTemp": .string("19.0"), "Humidity": .string("140")]), at: 1_000)
        #expect(series.samples.map(\.t) == [1_000, 2_000])
        // Humidity over 100 % is no reading; a value F1 leaves out is nil, never 0.
        #expect(series.samples[0].humidity == nil)
        #expect(series.samples[0].windSpeed == nil)
        #expect(series.samples[0].windDirection == nil)
        series.add(.object(["WindDirection": .string("360"), "WindSpeed": .string("2")]), at: 3_000)
        #expect(series.samples[2].windDirection == 0)
    }

    @Test func words() {
        #expect(WeatherText.temperature(16.3) == "16.3°")
        #expect(WeatherText.temperature(-2) == "-2.0°")
        #expect(WeatherText.temperature(nil) == "\u{2014}")
        #expect(WeatherText.humidity(88.7) == "89 %")
        #expect(WeatherText.wind(metresPerSecond: 1.3, direction: 178, metric: true) == "5 km/h from S")
        #expect(WeatherText.wind(metresPerSecond: 1.3, direction: nil, metric: false) == "3 mph")
        #expect(WeatherText.wind(metresPerSecond: nil, direction: 10, metric: true) == "\u{2014}")
        #expect(WeatherText.compass(0) == "N")
        #expect(WeatherText.compass(22) == "N")
        #expect(WeatherText.compass(23) == "NE")
        #expect(WeatherText.compass(337) == "NW")
        #expect(WeatherText.compass(338) == "N")
        #expect(WeatherText.compass(-90) == "W")
        #expect(WeatherText.spoken(.rising) == "rising")
        #expect(WeatherText.spoken(nil) == nil)
        #expect(WeatherText.rainNote == "Rain at the track")
    }
}
