import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// One half of the Race Table: the half of the screen, the quarter turn that faces its viewer,
/// and the tile and strip laid out upright (as the viewer sees them) in the turned box.
public struct TableHalf: Sendable, Equatable {
    /// The half on the screen.
    public var screenRect: CGRect
    /// +1 for the left half (its top towards the fold), -1 for the right.
    public var quarterTurns: Int
    /// The half turned a quarter: `screenRect.height` wide, `screenRect.width` tall.
    public var upright: CGSize
    /// The feed's tile and the strip under it, in upright space (origin at the upright box's
    /// top-left).
    public var tile: CGRect
    public var strip: CGRect

    public init(screenRect: CGRect, quarterTurns: Int, tile: CGRect, strip: CGRect) {
        self.screenRect = screenRect
        self.quarterTurns = quarterTurns
        self.upright = CGSize(width: screenRect.height, height: screenRect.width)
        self.tile = tile
        self.strip = strip
    }

    /// An upright rect on the screen.
    public func toScreen(_ r: CGRect) -> CGRect {
        let s = screenRect
        if quarterTurns > 0 {
            return CGRect(x: s.maxX - r.minY - r.height, y: s.minY + r.minX, width: r.height, height: r.width)
        }
        return CGRect(x: s.minX + r.minY, y: s.maxY - r.minX - r.width, width: r.height, height: r.width)
    }
}

extension LayoutEngine {
    public static let raceTableID = "flat.raceTable"

    /// The width left clear in the middle when iOS gives no fold frame (the crease measured at
    /// x 456 to 496 on the 951 pt screen).
    public static let raceTableCreaseGap: CGFloat = 40

    /// The two halves, or nil when the screen is not wider than tall or a tile would be under
    /// 200 pt wide.
    public static func raceTable(screen: CGSize, foldFrame: CGRect?) -> (left: TableHalf, right: TableHalf)? {
        guard screen.width > screen.height, let whole = wholeRegion(screen) else { return nil }
        var halves: (Region, Region)?
        if let raw = foldFrame {
            let f = raw.intersection(CGRect(origin: .zero, size: screen))
            if !f.isNull, f.width > 0, f.height > f.width { halves = sides(whole, f) }
        }
        let (l, r): (Region, Region)
        if let h = halves {
            (l, r) = h
        } else {
            let w = (whole.w - raceTableCreaseGap) / 2
            guard w > 0 else { return nil }
            l = Region(x: whole.x, y: whole.y, w: w, h: whole.h)
            r = Region(x: whole.x + w + raceTableCreaseGap, y: whole.y, w: w, h: whole.h)
        }
        guard let left = tableHalf(l, turns: 1), let right = tableHalf(r, turns: -1) else { return nil }
        return (left, right)
    }

    /// The tile and strip of one half, upright.
    private static func tableHalf(_ region: Region, turns: Int) -> TableHalf? {
        let (w, h) = (region.h, region.w)
        let s = fit(w, h - gap - minStripHeight)
        guard s.width >= minWidth, s.height > 0 else { return nil }
        let u = (w - s.width) / 2
        let tile = CGRect(x: u, y: 0, width: s.width, height: s.height)
        let strip = CGRect(x: u, y: tile.maxY + gap, width: s.width, height: h - tile.maxY - gap)
        return TableHalf(screenRect: region.rect, quarterTurns: turns, tile: tile, strip: strip)
    }

    /// Exactly `feedCount` frames: tiles 0 and 1 are the two halves' tiles on the screen, the rest
    /// hidden under tile 0. Empty when there is no Race Table here or fewer than two feeds.
    public static func raceTableFrames(screen: CGSize, foldFrame: CGRect?, feedCount: Int) -> [TileFrame] {
        guard feedCount >= 2, let t = raceTable(screen: screen, foldFrame: foldFrame) else { return [] }
        let pair = [t.left.toScreen(t.left.tile), t.right.toScreen(t.right.tile)]
        return (0..<feedCount).map { $0 < 2 ? TileFrame(rect: pair[$0]) : TileFrame(rect: pair[0], visible: false) }
    }

    /// The quarter turn of a slot's picture: +1 for slot 0, -1 for slot 1, 0 for the rest.
    public static func raceTableTurns(slot: Int) -> Int {
        switch slot {
        case 0: return 1
        case 1: return -1
        default: return 0
        }
    }
}

extension ExperimentSettings {
    /// The two cars (their driver numbers or codes) the Race Table keeps; nil when unset.
    public var raceTablePair: [String]? {
        get { value("raceTable.pair", as: [String].self) }
        set { setValue(newValue, forKey: "raceTable.pair") }
    }
}

public enum RaceTableText {
    /// "HAM P4 · 1.2 to NOR".
    public static func strip(tla: String, position: Int, gap: String, otherTla: String) -> String {
        "\(tla) P\(position) \u{00B7} \(gap) to \(otherTla)"
    }

    public static let changeCar = "Change car"
    public static let soundHere = "Sound here"
}
