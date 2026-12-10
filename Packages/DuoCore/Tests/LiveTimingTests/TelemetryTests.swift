import F1TV
import Foundation
import Testing

@testable import LiveTiming

/// B8-TEL: the telemetry strip under an onboard.
@Suite struct TelemetryTests {
    static let t0: UTCms = 1_794_074_400_000

    @Test func stripIsTheLatestSampleAtOrBeforeThePicture() {
        let t0 = Self.t0
        let samples = [
            CarSample(t: t0, rpm: 11_000, speedKmh: 287, gear: 7, throttle: 104, brake: 0, ch45: 12),
            CarSample(t: t0 + 300, rpm: 10_500, speedKmh: 250, gear: 6, throttle: 0, brake: 104, ch45: 8),
        ]
        // Before the first sample: nothing.
        #expect(Telemetry.strip(at: t0 - 1, samples: samples, channel45: .drs) == nil)
        // Never the later sample, even 1 ms before it; F1's 104 reads as a full bar.
        #expect(
            Telemetry.strip(at: t0 + 299, samples: samples, channel45: .drs)
                == TelemetryStrip(
                    speedKmh: 287, gear: 7, throttle: 100, brake: 0, light: TelemetryLight(label: "DRS", lit: true)))
        #expect(
            Telemetry.strip(at: t0 + 300, samples: samples, channel45: .drs)
                == TelemetryStrip(
                    speedKmh: 250, gear: 6, throttle: 0, brake: 100, light: TelemetryLight(label: "DRS", lit: false)))
        #expect(Telemetry.strip(at: t0, samples: [], channel45: .drs) == nil)
    }

    @Test func stripHidesWhenNoSampleWithinTwoSeconds() {
        let t0 = Self.t0
        let samples = [CarSample(t: t0, speedKmh: 287, gear: 7, throttle: 100, brake: 0)]
        #expect(Telemetry.freshMs == 2_000)
        #expect(Telemetry.strip(at: t0 + 2_000, samples: samples, channel45: .absent)?.speedKmh == 287)
        // No stale numbers: one millisecond more and it hides (the console would still hold it).
        #expect(Telemetry.strip(at: t0 + 2_001, samples: samples, channel45: .absent) == nil)
        #expect(CarDataWindow.readout(samples, at: t0 + 2_001)?.stale == false)
        #expect(Telemetry.strip(at: t0 + 3_600_000, samples: samples, channel45: .absent) == nil)
    }

    @Test func absentChannelsStayAbsent() {
        let t0 = Self.t0
        // Speed only: the rest is nil, never 0, and no light without channel 45.
        let bare = Telemetry.strip(at: t0, samples: [CarSample(t: t0, speedKmh: 250)], channel45: .drs)
        #expect(bare == TelemetryStrip(speedKmh: 250, gear: nil, throttle: nil, brake: nil, light: nil))
        // A sample with none of the four values (rpm only) is no strip.
        #expect(Telemetry.strip(at: t0, samples: [CarSample(t: t0, rpm: 9_000)], channel45: .drs) == nil)
        // 2026's channel 45: no light when it carries nothing; active aero when it moves.
        let sample = CarSample(t: t0, speedKmh: 300, gear: 8, throttle: 100, brake: 0, ch45: 3)
        #expect(Telemetry.strip(at: t0, samples: [sample], channel45: .absent)?.light == nil)
        #expect(
            Telemetry.strip(at: t0, samples: [sample], channel45: .activeAero)?.light
                == TelemetryLight(label: "Aero", lit: true))
        // Below zero reads as an empty bar.
        let negative = CarSample(t: t0, speedKmh: 0, gear: 0, throttle: -3, brake: -1)
        #expect(Telemetry.strip(at: t0, samples: [negative], channel45: .absent)?.throttle == 0)
        #expect(Telemetry.strip(at: t0, samples: [negative], channel45: .absent)?.brake == 0)
    }

    @Test func stripFromTheQualifyingCarData() throws {
        // São Paulo 2026 qualifying, Q1's first 2.5 minutes of CarData (Fixtures/README.md).
        // check:carDataFastestSample = ('11', 1794074504771, {'0': 11541, '2': 219, '3': 5, '4': 77, '5': 100})
        let cars = CarDataWindow.parse(lines: try Fixture.lines("sp26-quali/CarData.z.slice.jsonStream"))
        let car11 = try #require(cars["11"])
        let meaning = Channel45Meaning.of(year: 2026, samples: cars)
        let strip = try #require(Telemetry.strip(at: 1_794_074_504_771, samples: car11, channel45: meaning))
        #expect(strip == TelemetryStrip(speedKmh: 219, gear: 5, throttle: 77, brake: 100, light: nil))

        // In step: at every moment the strip from the whole slice equals the strip from only the
        // samples at or before that moment (nothing past the picture is read).
        let first = try #require(car11.first?.t)
        let last = try #require(car11.last?.t)
        var t = first - 500
        var shown = 0
        while t <= last + 3_000 {
            let known = car11.filter { $0.t <= t }
            let whole = Telemetry.strip(at: t, samples: car11, channel45: meaning)
            #expect(whole == Telemetry.strip(at: t, samples: known, channel45: meaning))
            if whole != nil { shown += 1 }
            t += 137
        }
        #expect(shown > 0)
        // Past the slice's end by more than 2 s: hidden.
        #expect(Telemetry.strip(at: last + 2_001, samples: car11, channel45: meaning) == nil)
    }

    @Test func words() {
        #expect(TelemetryText.gear(nil) == "\u{2014}")
        #expect(TelemetryText.gear(0) == "N")
        #expect(TelemetryText.gear(7) == "7")
        #expect(TelemetryText.fill(nil) == nil)
        #expect(TelemetryText.fill(50) == 0.5)
        #expect(TelemetryText.fill(104) == 1)
        let strip = TelemetryStrip(
            speedKmh: 287, gear: 7, throttle: 100, brake: 0, light: TelemetryLight(label: "DRS", lit: true))
        #expect(
            TelemetryText.spoken(strip, speed: "287 km/h") == "287 km/h, gear 7, throttle 100 %, brake 0 %, DRS open")
        let bare = TelemetryStrip(speedKmh: nil, gear: 0, throttle: nil, brake: nil, light: nil)
        #expect(TelemetryText.spoken(bare, speed: nil) == "neutral")
        #expect(TelemetryText.spoken(TelemetryLight(label: "Aero", lit: false)) == "Aero off")
        #expect(TelemetryText.spoken(TelemetryLight(label: "DRS", lit: false)) == "DRS closed")
    }
}
