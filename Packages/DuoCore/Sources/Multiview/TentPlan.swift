import Foundation
import Library

/// What the two-audience tent (Experiment E28) shows on the outer screen: a page of the closed
/// pager and a driver. Remembered between launches.
public struct TentState: Codable, Sendable, Equatable {
    public var page: ClosedPage
    /// The racing number, or nil for the favourite, else the leader.
    public var driver: String?

    public init(page: ClosedPage, driver: String?) {
        self.page = page
        self.driver = driver
    }

    public static let start = TentState(page: .picture, driver: nil)
}

/// The tent's logic: when it is on, and its page and driver steps.
public enum TentPlan {
    /// After one multiview of this many seconds without the outer screen being offered, the row
    /// says it isn't offered to apps while the phone is open.
    public static let notOfferedAfterSeconds = 60.0

    /// The switch is on, the phone is open as a book or a laptop, and iOS has offered the outer
    /// screen. Closed is the normal closed pager; flat lays the outer screen face down.
    public static func isActive(switchOn: Bool, posture: Posture, outerConnected: Bool) -> Bool {
        switchOn && (posture == .book || posture == .laptop) && outerConnected
    }

    /// The next page up or down, as `ClosedPager.page(from:up:)`; it stays put at either end.
    public static func page(_ s: TentState, up: Bool) -> TentState {
        var out = s
        if let page = ClosedPager.page(from: s.page, up: up) { out.page = page }
        return out
    }

    /// The driver after (`forward`) or before the shown one in `order`, wrapping round; unchanged
    /// for an empty order.
    public static func driver(_ s: TentState, forward: Bool, order: [String]) -> TentState {
        var out = s
        if let next = ClosedPager.driver(after: s.driver, forward: forward, order: order) { out.driver = next }
        return out
    }

    /// `s.driver` when they are in `order`, else the favourite when in it, else the leader.
    public static func shownDriver(_ s: TentState, favourite: String?, order: [String]) -> String? {
        if let driver = s.driver, order.contains(driver) { return driver }
        return ClosedPager.defaultDriver(favourite: favourite, order: order)
    }
}

extension ExperimentSettings {
    /// The tent's page and driver; the starting state when none is kept.
    public var tentState: TentState {
        get { value("tent.state", as: TentState.self) ?? .start }
        set { setValue(newValue, forKey: "tent.state") }
    }

    /// Whether iOS has ever offered the outer screen to the tent; nil before it is known.
    public var tentOuterSeen: Bool? {
        get { value("tent.outerSeen", as: Bool.self) }
        set { setValue(newValue, forKey: "tent.outerSeen") }
    }
}

/// The tent's words.
public enum TentText {
    public static let outerScreen = "Outer screen"
    public static let picture = "Picture"
    public static let radio = "Radio"
    public static let gap = "Gap"
    public static let tent = "Tent"
    /// Added with the plan: the panel's second stepper.
    public static let driver = "Driver"
    public static let notOffered = "The outer screen isn't offered to apps while the phone is open"

    public static func page(_ p: ClosedPage) -> String {
        switch p {
        case .picture: return picture
        case .radio: return radio
        case .gap: return gap
        }
    }
}
