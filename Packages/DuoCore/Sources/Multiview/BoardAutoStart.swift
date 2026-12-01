import Foundation

/// One gravity reading (in g, as the app's motion source reports it) and when it was taken.
public struct MotionSample: Sendable, Equatable {
    public var at: TimeInterval
    public var x: Double
    public var y: Double
    public var z: Double

    public init(at: TimeInterval, x: Double, y: Double, z: Double) {
        self.at = at
        self.x = x
        self.y = y
        self.z = z
    }
}

public enum StandingEvent: Sendable, Equatable {
    case stoodUp, pickedUp
}

/// EKB: tells when the phone has been stood half-open on a table, and when it is picked up again.
///
/// A window of samples is kept while every condition holds: book posture; a hinge angle in
/// `minAngle...maxAngle` whose range over the window is at most `angleRange`; upright; and each
/// gravity component's range (max minus min) at most `stillRange`. Any break (a missing hinge
/// angle included) starts the window again from the current sample. `.stoodUp` fires once, when
/// the window spans `stillSeconds`, and that sample is the reference. After it, `.pickedUp`
/// fires when a component is more than `pickedUpDelta` from the reference or the posture is not
/// book, and the detector starts again. A sample older than the last one resets it.
public struct StandingDetector: Sendable {
    public static let stillSeconds = 15.0
    public static let stillRange = 0.03
    public static let pickedUpDelta = 0.15
    public static let minAngle = 60.0
    public static let maxAngle = 150.0
    public static let angleRange = 3.0
    public static let uprightMin = 0.85
    public static let maxZ = 0.5

    /// Room for the last bit of floating point error in a range or a span (a range of exactly
    /// 0.03 is still).
    private static let slack = 1e-9

    private struct Window {
        var start: TimeInterval
        var minX, maxX, minY, maxY, minZ, maxZ: Double
        var minAngle, maxAngle: Double

        init(_ s: MotionSample, angle: Double) {
            start = s.at
            minX = s.x; maxX = s.x
            minY = s.y; maxY = s.y
            minZ = s.z; maxZ = s.z
            minAngle = angle; maxAngle = angle
        }

        /// This window with the sample added, or nil when it would no longer be still.
        func adding(_ s: MotionSample, angle: Double) -> Window? {
            var w = self
            w.minX = min(minX, s.x); w.maxX = max(maxX, s.x)
            w.minY = min(minY, s.y); w.maxY = max(maxY, s.y)
            w.minZ = min(minZ, s.z); w.maxZ = max(maxZ, s.z)
            w.minAngle = min(minAngle, angle); w.maxAngle = max(maxAngle, angle)
            let still = StandingDetector.stillRange + StandingDetector.slack
            guard w.maxX - w.minX <= still, w.maxY - w.minY <= still, w.maxZ - w.minZ <= still,
                  w.maxAngle - w.minAngle <= StandingDetector.angleRange + StandingDetector.slack
            else { return nil }
            return w
        }
    }

    private var window: Window?
    private var reference: MotionSample?
    private var lastAt: TimeInterval?

    public init() {}

    /// Forgets the window, the stand and the last time.
    public mutating func reset() {
        window = nil
        reference = nil
        lastAt = nil
    }

    public mutating func step(posture: Posture, hingeAngle: Double?, sample: MotionSample) -> StandingEvent? {
        if let lastAt, sample.at < lastAt { reset() }
        lastAt = sample.at

        if let reference {
            let moved = abs(sample.x - reference.x) > Self.pickedUpDelta
                || abs(sample.y - reference.y) > Self.pickedUpDelta
                || abs(sample.z - reference.z) > Self.pickedUpDelta
                || !Self.isFinite(sample)
            guard posture != .book || moved else { return nil }
            let at = sample.at
            reset()
            lastAt = at
            return .pickedUp
        }

        guard Self.eligible(posture: posture, hingeAngle: hingeAngle, sample: sample), let angle = hingeAngle else {
            window = nil
            return nil
        }
        if let current = window {
            window = current.adding(sample, angle: angle) ?? Window(sample, angle: angle)
        } else {
            window = Window(sample, angle: angle)
        }
        guard let window, sample.at - window.start >= Self.stillSeconds - Self.slack else { return nil }
        reference = sample
        self.window = nil
        return .stoodUp
    }

    private static func isFinite(_ s: MotionSample) -> Bool {
        s.at.isFinite && s.x.isFinite && s.y.isFinite && s.z.isFinite
    }

    /// One sample on its own: book, the hinge angle in range, and upright.
    private static func eligible(posture: Posture, hingeAngle: Double?, sample s: MotionSample) -> Bool {
        guard posture == .book, let angle = hingeAngle, angle.isFinite, isFinite(s) else { return false }
        return angle >= minAngle && angle <= maxAngle
            && max(abs(s.x), abs(s.y)) >= uprightMin && abs(s.z) <= maxZ
    }
}

/// The Kitchen Board experiment's words.
public enum BoardAutoText {
    public static let pretendStanding = "Pretend the phone is standing"
}
