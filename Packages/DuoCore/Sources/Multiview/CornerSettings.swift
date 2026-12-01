import Foundation
import LiveTiming

/// The corner Watch This Corner remembers for each circuit.
extension ExperimentSettings {
    private static func cornerKey(_ circuitKey: Int) -> String { "corner.\(circuitKey)" }

    public func corner(circuitKey: Int) -> CornerChoice? {
        value(Self.cornerKey(circuitKey), as: CornerChoice.self)
    }

    /// nil forgets it.
    public func setCorner(_ c: CornerChoice?, circuitKey: Int) {
        setValue(c, forKey: Self.cornerKey(circuitKey))
    }
}
