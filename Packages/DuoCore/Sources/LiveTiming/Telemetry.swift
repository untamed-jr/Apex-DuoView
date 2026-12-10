import Foundation

/// B8-TEL Car telemetry: the slim strip under an onboard (a multiview tile, or the single player
/// showing an onboard): speed, gear, a throttle bar, a brake bar and the DRS light, from the car's
/// CarData at picture time.
///
/// - In step: the sample shown is the car's latest at or before picture time, never a later one.
/// - No stale numbers: the strip hides when that sample is more than 2 s before picture time
///   (`freshMs`; the console's readouts hold for 5 s, `CarDataWindow.staleMs`), and before the
///   first sample.
/// - A channel F1 leaves out is nil (absent, never 0), as in `Readouts`; a sample with none of
///   speed, gear, throttle and brake shows no strip. The light follows `Channel45Meaning`: none
///   when channel 45 carries nothing (2026's data has no channel 45), never shown as "off".
public struct TelemetryStrip: Sendable, Equatable {
    public var speedKmh: Int?
    public var gear: Int?
    /// 0–100 (F1 sends up to 104 at times; the bar stops at 100).
    public var throttle: Int?
    /// 0–100.
    public var brake: Int?
    /// The light's label ("DRS", "Aero") and whether it is lit; nil: no light at all.
    public var light: TelemetryLight?

    public init(speedKmh: Int?, gear: Int?, throttle: Int?, brake: Int?, light: TelemetryLight?) {
        self.speedKmh = speedKmh
        self.gear = gear
        self.throttle = throttle
        self.brake = brake
        self.light = light
    }
}

/// The strip's DRS (or 2026 active aero) light: its label and whether it is lit.
public struct TelemetryLight: Sendable, Equatable {
    public var label: String
    public var lit: Bool

    public init(label: String, lit: Bool) {
        self.label = label
        self.lit = lit
    }
}

public enum Telemetry {
    /// The strip hides when its sample is more than this before picture time.
    public static let freshMs: Int64 = 2_000

    /// The strip for one car at `t` (picture time), from its samples (oldest first, as
    /// `CarDataWindow.parse` gives them) with channel 45 read as `channel45`. Nil before the first
    /// sample, when the latest sample at or before `t` is more than `freshMs` old, and when that
    /// sample has none of the four values. Nothing after `t` is read.
    public static func strip(at t: UTCms, samples: [CarSample], channel45: Channel45Meaning) -> TelemetryStrip? {
        guard let (sample, _) = CarDataWindow.readout(samples, at: t), F1Values.sub(t, sample.t) <= freshMs else {
            return nil
        }
        guard sample.speedKmh != nil || sample.gear != nil || sample.throttle != nil || sample.brake != nil else {
            return nil
        }
        var light: TelemetryLight?
        if let label = channel45.label, let lit = channel45.lit(sample.ch45) {
            light = TelemetryLight(label: label, lit: lit)
        }
        return TelemetryStrip(
            speedKmh: sample.speedKmh,
            gear: sample.gear,
            throttle: sample.throttle.map { min(max($0, 0), 100) },
            brake: sample.brake.map { min(max($0, 0), 100) },
            light: light)
    }
}

/// The strip's words. The speed itself is the tower's (`TimingText.speed` in the app: km/h or mph
/// following the phone's measurement system).
public enum TelemetryText {
    /// A channel F1 left out: never shown as 0.
    public static let absent = "\u{2014}"
    public static let throttle = "Throttle"
    public static let brake = "Brake"

    /// The gear: "N" for neutral, "—" when absent.
    public static func gear(_ gear: Int?) -> String {
        guard let gear else { return absent }
        return gear == 0 ? "N" : "\(gear)"
    }

    /// A bar's fill, 0–1; nil (an empty bar) when the channel is absent.
    public static func fill(_ percent: Int?) -> Double? {
        percent.map { Double(min(max($0, 0), 100)) / 100 }
    }

    /// What VoiceOver reads: "287 km/h, gear 7, throttle 100 %, brake 0 %, DRS open". `speed` is
    /// the speed already in the phone's units; absent values are left out.
    public static func spoken(_ strip: TelemetryStrip, speed: String?) -> String {
        var parts: [String] = []
        if let speed { parts.append(speed) }
        if let gear = strip.gear { parts.append(gear == 0 ? "neutral" : "gear \(gear)") }
        if let throttle = strip.throttle { parts.append("throttle \(throttle) %") }
        if let brake = strip.brake { parts.append("brake \(brake) %") }
        if let light = strip.light { parts.append(spoken(light)) }
        return parts.joined(separator: ", ")
    }

    /// "DRS open" or "DRS closed"; 2026's light: "Aero on" or "Aero off".
    public static func spoken(_ light: TelemetryLight) -> String {
        if light.label == Channel45Meaning.drs.label { return "\(light.label) \(light.lit ? "open" : "closed")" }
        return "\(light.label) \(light.lit ? "on" : "off")"
    }
}
