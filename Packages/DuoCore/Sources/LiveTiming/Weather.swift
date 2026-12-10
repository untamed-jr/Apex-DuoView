import F1TV
import Foundation

/// B8-WX Weather: F1's WeatherData through a session (about one reading a minute): air and track
/// temperature, humidity, wind and rain, for the multiview's Weather panel and the rain note.
/// Built by `HeaderTimeline.build` from the same lines as the tower's header, so the archive and
/// live timing both fill it. Everything is read at or before the picture's time.

/// One WeatherData reading, with F1's merged state at that line. A value F1 doesn't send (or one
/// out of any F1 session's range) is nil, never 0.
public struct WeatherSample: Sendable, Equatable {
    public var t: UTCms
    /// °C.
    public var air: Double?
    /// °C.
    public var track: Double?
    /// %.
    public var humidity: Double?
    /// Metres a second.
    public var windSpeed: Double?
    /// Degrees, where the wind blows from (0 north, 90 east).
    public var windDirection: Int?
    public var raining: Bool

    public init(
        t: UTCms, air: Double? = nil, track: Double? = nil, humidity: Double? = nil, windSpeed: Double? = nil,
        windDirection: Int? = nil, raining: Bool = false
    ) {
        self.t = t
        self.air = air
        self.track = track
        self.humidity = humidity
        self.windSpeed = windSpeed
        self.windDirection = windDirection
        self.raining = raining
    }
}

/// Which way a value went over the last 10 minutes of picture time.
public enum WeatherTrend: Sendable, Equatable {
    case rising, falling, steady
}

/// The weather at picture time: the latest reading at or before it, and each value's trend from
/// the readings of the 10 minutes before it (nil: no earlier reading in that window, or the value
/// missing at either end).
public struct WeatherReading: Sendable, Equatable {
    public var sample: WeatherSample
    public var air: WeatherTrend?
    public var track: WeatherTrend?
    public var humidity: WeatherTrend?
    public var wind: WeatherTrend?

    public init(
        sample: WeatherSample, air: WeatherTrend? = nil, track: WeatherTrend? = nil, humidity: WeatherTrend? = nil,
        wind: WeatherTrend? = nil
    ) {
        self.sample = sample
        self.air = air
        self.track = track
        self.humidity = humidity
        self.wind = wind
    }
}

/// A session's weather readings, oldest first.
public struct WeatherSeries: Sendable, Equatable {
    /// Trends compare the reading at picture time with the oldest one at most this much before it.
    public static let trendWindowMs: Int64 = 600_000
    /// A change smaller than this is steady: 0.5 °C, 2 % humidity, 0.5 m/s of wind.
    public static let temperatureStep = 0.5
    public static let humidityStep = 2.0
    public static let windStep = 0.5

    public private(set) var samples: [WeatherSample] = []

    public init(samples: [WeatherSample] = []) {
        self.samples = samples.enumerated().sorted { ($0.element.t, $0.offset) < ($1.element.t, $1.offset) }.map(
            \.element)
    }

    /// One WeatherData line, as F1's merged state after it, at `t`. A line out of time order is
    /// placed where it belongs.
    mutating func add(_ state: JSONValue, at t: UTCms) {
        let sample = WeatherSample(
            t: t,
            air: F1Values.temperature(state["AirTemp"]),
            track: F1Values.temperature(state["TrackTemp"]),
            humidity: F1Values.number(state["Humidity"].string).flatMap { (0...100).contains($0) ? $0 : nil },
            windSpeed: F1Values.number(state["WindSpeed"].string).flatMap { (0...100).contains($0) ? $0 : nil },
            windDirection: F1Values.number(state["WindDirection"].string).flatMap {
                (0...360).contains($0) ? Int($0.rounded()) % 360 : nil
            },
            raining: (F1Values.number(state["Rainfall"].string) ?? 0) > 0)
        if let last = samples.last, t < last.t {
            let i = samples.firstIndex { $0.t > t } ?? samples.count
            samples.insert(sample, at: i)
        } else {
            samples.append(sample)
        }
    }

    /// The index of the latest reading at or before `t`.
    func lastIndex(atOrBefore t: UTCms) -> Int? {
        var lo = 0
        var hi = samples.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if samples[mid].t <= t { lo = mid + 1 } else { hi = mid }
        }
        return lo > 0 ? lo - 1 : nil
    }

    /// The weather at `t`: nil before the first reading. Nothing after `t` is read.
    public func at(_ t: UTCms) -> WeatherReading? {
        guard let i = lastIndex(atOrBefore: t) else { return nil }
        let now = samples[i]
        let from = F1Values.sub(t, Self.trendWindowMs)
        guard let first = samples[...i].firstIndex(where: { $0.t >= from }), first < i else {
            return WeatherReading(sample: now)
        }
        let then = samples[first]
        return WeatherReading(
            sample: now,
            air: Self.trend(then.air, now.air, step: Self.temperatureStep),
            track: Self.trend(then.track, now.track, step: Self.temperatureStep),
            humidity: Self.trend(then.humidity, now.humidity, step: Self.humidityStep),
            wind: Self.trend(then.windSpeed, now.windSpeed, step: Self.windStep))
    }

    static func trend(_ then: Double?, _ now: Double?, step: Double) -> WeatherTrend? {
        guard let then, let now else { return nil }
        if now - then >= step { return .rising }
        if then - now >= step { return .falling }
        return .steady
    }

    /// The first reading in `(from, t]` with rain whose reading before it was dry: the rain
    /// starting. A session whose first reading is wet has no start until a dry one comes first.
    public func rainStart(after from: UTCms, through t: UTCms) -> UTCms? {
        guard t > from, let last = lastIndex(atOrBefore: t) else { return nil }
        var i = (lastIndex(atOrBefore: from) ?? -1) + 1
        while i <= last {
            if i > 0, samples[i].raining, !samples[i - 1].raining { return samples[i].t }
            i += 1
        }
        return nil
    }
}

/// The rain note: "Rain at the track" when the picture reaches the first reading with rain after
/// a dry one, in normal play only (as `EventDetector` reports events): the first step, a seek, a
/// step back of `EventDetector.backStepMs` or more and a jump of over `EventDetector.jumpMs` set a
/// new baseline and report nothing, so a seek that lands after the rain started brings no note,
/// and the note never comes before the picture reaches the reading.
public struct RainWatch: Sendable {
    /// The note shows for this much picture time from the reading.
    public static let noteMs: Int64 = 12_000

    private var previous: UTCms?

    public init() {}

    /// The rain start crossed since the last step (its reading's time), or nil.
    public mutating func step(to t: UTCms, motion: PictureMotion, series: WeatherSeries) -> UTCms? {
        if motion == .play, let from = previous, t < from, F1Values.sub(from, t) < EventDetector.backStepMs {
            return nil
        }
        guard motion == .play, let from = previous, t >= from, F1Values.sub(t, from) <= EventDetector.jumpMs else {
            previous = t
            return nil
        }
        previous = t
        return series.rainStart(after: from, through: t)
    }

    /// Whether the note for a start at `start` shows at picture time `t`: from the reading, for
    /// `noteMs`; never before it (a step back before it hides it).
    public static func noteShows(start: UTCms, at t: UTCms) -> Bool {
        t >= start && F1Values.sub(t, start) <= noteMs
    }
}

/// The Weather panel's and the rain note's words. Temperatures in °C as the tower's header; the
/// wind in the phone's units (km/h, or mph with the US and UK systems), as the speed readouts.
public enum WeatherText {
    public static let title = "Weather"
    public static let rainNote = "Rain at the track"
    /// The note's VoiceOver hint.
    public static let dismissNote = "Dismisses this note"
    public static let air = "Air"
    public static let track = "Track"
    public static let humidity = "Humidity"
    public static let wind = "Wind"
    public static let rain = "Rain"
    public static let raining = "Raining"
    public static let dry = "Dry"
    public static let trendNote = "Arrows: the last 10 minutes"
    public static let close = "Close Weather"
    public static let absent = "\u{2014}"

    /// "16.3°", or "—".
    public static func temperature(_ celsius: Double?) -> String {
        guard let celsius, celsius.isFinite else { return absent }
        return String(format: "%.1f°", celsius)
    }

    /// "89 %", or "—".
    public static func humidity(_ percent: Double?) -> String {
        guard let percent, percent.isFinite else { return absent }
        return "\(Int(percent.rounded())) %"
    }

    /// "5 km/h from S" (metric) or "3 mph from S"; "5 km/h" without a direction; "—" without a
    /// speed.
    public static func wind(metresPerSecond: Double?, direction: Int?, metric: Bool) -> String {
        guard let speed = metresPerSecond, speed.isFinite else { return absent }
        let value = metric ? "\(Int((speed * 3.6).rounded())) km/h" : "\(Int((speed * 2.236_936).rounded())) mph"
        guard let direction else { return value }
        return "\(value) from \(compass(direction))"
    }

    /// The nearest of the eight compass points: "N", "NE", "E", …
    public static func compass(_ degrees: Int) -> String {
        let points = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let normal = ((degrees % 360) + 360) % 360
        return points[Int((Double(normal) / 45).rounded()) % 8]
    }

    /// What VoiceOver reads for a trend.
    public static func spoken(_ trend: WeatherTrend?) -> String? {
        switch trend {
        case .rising?: return "rising"
        case .falling?: return "falling"
        case .steady?: return "steady"
        case nil: return nil
        }
    }
}
