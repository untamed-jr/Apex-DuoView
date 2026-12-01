import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

// E25 More feeds: layouts for five to nine feeds, and the heat guard that drops back to four.
// One to four feeds never come here: `wideFrames` and `wideOptionIDs` hand those back to
// `frames` and `optionIDs` untouched.

extension LayoutEngine {
    /// The most feeds a wide layout shows; more count as nine.
    public static let wideMaxFeeds = 9

    /// The five wide ids. None is ever in `optionIDs`.
    public static let wideIDs: Set<String> =
        ["flat.wide.mainCorner", "flat.wide.grid", "book.wide.gridEach", "book.wide.mainLeft",
         "laptop.wide.mainUpGridDown"]

    /// The options for the posture: what `⟳` offers. Up to four feeds these are `optionIDs`;
    /// five to nine (more count as nine) the wide ones.
    public static func wideOptionIDs(posture: Posture, feedCount: Int) -> [String] {
        guard feedCount > 4 else { return optionIDs(posture: posture, feedCount: feedCount) }
        let n = min(feedCount, wideMaxFeeds)
        switch posture {
        case .flat, .unknown:
            return n <= 6 ? ["flat.wide.mainCorner", "flat.wide.grid"] : ["flat.wide.grid"]
        case .book:
            return n <= 7 ? ["book.wide.gridEach", "book.wide.mainLeft"] : ["book.wide.gridEach"]
        case .laptop:
            return ["laptop.wide.mainUpGridDown"]
        case .closed:
            return optionIDs(posture: .closed, feedCount: 4)
        }
    }

    /// The wide options that fit this screen and fold (every tile at least 200 pt wide), in
    /// `wideOptionIDs` order of the posture the layout really uses (book or laptop without a
    /// usable fold lay out as flat). Never empty: if nothing fits, the first option.
    public static func wideUsableOptionIDs(screen: CGSize, foldFrame: CGRect?, posture: Posture,
                                           feedCount: Int) -> [String] {
        guard feedCount > 4 else {
            return usableOptionIDs(screen: screen, foldFrame: foldFrame, posture: posture, feedCount: feedCount)
        }
        if posture == .closed { return wideOptionIDs(posture: .closed, feedCount: feedCount) }
        let (effective, fold) = resolve(screen: screen, foldFrame: foldFrame, posture: posture)
        let all = wideOptionIDs(posture: effective, feedCount: feedCount)
        guard screen.width > 0, screen.height > 0 else { return [all[0]] }
        let n = min(feedCount, wideMaxFeeds)
        let ok = all.filter { id in
            buildWide(id: id, screen: screen, fold: fold, n: n).map { fits($0, screen: screen) } ?? false
        }
        return ok.isEmpty ? [all[0]] : ok
    }

    /// Exactly `feedCount` frames. Up to four feeds: `frames` exactly. Above: up to nine tiles
    /// visible, the rest hidden under tile 0. An id that doesn't fit (or nil, or not a wide id)
    /// falls back through `wideOptionIDs` in order; if none fits, the four-feed layout with the
    /// extras hidden. Closed keeps its two stacked tiles, the rest hidden.
    public static func wideFrames(screen: CGSize, foldFrame: CGRect?, posture: Posture,
                                  feedCount: Int, optionID: String?) -> [TileFrame] {
        guard feedCount > 4 else {
            return frames(screen: screen, foldFrame: foldFrame, posture: posture,
                          feedCount: feedCount, optionID: optionID)
        }
        func hidingExtras(_ tiles: [TileFrame]) -> [TileFrame] {
            var result = tiles
            while result.count < feedCount, let main = result.first {
                result.append(TileFrame(rect: main.rect, visible: false))
            }
            return result
        }
        guard screen.width > 0, screen.height > 0, posture != .closed else {
            return frames(screen: screen, foldFrame: foldFrame, posture: posture,
                          feedCount: feedCount, optionID: nil)
        }
        let n = min(feedCount, wideMaxFeeds)
        let (effective, fold) = resolve(screen: screen, foldFrame: foldFrame, posture: posture)
        let all = wideOptionIDs(posture: effective, feedCount: feedCount)
        let chosen = optionID.flatMap { all.contains($0) ? $0 : nil } ?? all[0]
        for id in [chosen] + all.filter({ $0 != chosen }) {
            if let l = buildWide(id: id, screen: screen, fold: fold, n: n), fits(l, screen: screen) {
                return hidingExtras(l.tiles)
            }
        }
        return hidingExtras(frames(screen: screen, foldFrame: foldFrame, posture: posture,
                                   feedCount: 4, optionID: nil))
    }

    // MARK: Shapes

    /// `count` cells of a `cols` x `rows` grid of the given cell size, centred in the region and
    /// filled row by row.
    private static func cellsIn(_ r: Region, cols: Int, rows: Int, cell: CGSize, count: Int) -> [CGRect] {
        let totalW = CGFloat(cols) * cell.width + gap * CGFloat(cols - 1)
        let totalH = CGFloat(rows) * cell.height + gap * CGFloat(rows - 1)
        let x0 = r.x + (r.w - totalW) / 2
        let y0 = r.y + (r.h - totalH) / 2
        return (0..<count).map { i in
            tile(x0 + CGFloat(i % cols) * (cell.width + gap),
                 y0 + CGFloat(i / cols) * (cell.height + gap), cell.width)
        }
    }

    /// The largest 16:9 cell of a `cols` x `rows` grid in the region.
    private static func cellSize(_ r: Region, cols: Int, rows: Int) -> CGSize {
        fit((r.w - gap * CGFloat(cols - 1)) / CGFloat(cols), (r.h - gap * CGFloat(rows - 1)) / CGFloat(rows))
    }

    /// A grid of `cols` columns and as many rows as `count` needs, in its own largest cell.
    private static func wideGrid(_ r: Region, cols: Int, count: Int) -> [CGRect] {
        let rows = (count + cols - 1) / cols
        return cellsIn(r, cols: cols, rows: rows, cell: cellSize(r, cols: cols, rows: rows), count: count)
    }

    private static func buildWide(id: String, screen: CGSize, fold: CGRect?, n: Int) -> Layout? {
        guard n >= 5, n <= wideMaxFeeds, let whole = wholeRegion(screen) else { return nil }
        let rects: [CGRect]?
        switch id {
        case "flat.wide.grid":
            let rows = n <= 6 ? 2 : 3
            rects = cellsIn(whole, cols: 3, rows: rows, cell: cellSize(whole, cols: 3, rows: rows), count: n)
        case "flat.wide.mainCorner":
            guard n <= 6 else { return nil }
            let cell = cellSize(whole, cols: 3, rows: 3)
            let cells = cellsIn(whole, cols: 3, rows: 3, cell: cell, count: 9)
            let main = tile(cells[0].minX, cells[0].minY, 2 * cell.width + gap)
            let others = [2, 5, 6, 7, 8].map { cells[$0] }
            rects = [main] + others.prefix(n - 1)
        case "book.wide.gridEach":
            guard let f = fold, let (l, r) = sides(whole, f) else { return nil }
            let left = (n + 1) / 2, right = n / 2
            let rows = (left + 1) / 2
            let small = Region(x: 0, y: 0, w: min(l.w, r.w), h: min(l.h, r.h))
            let cell = cellSize(small, cols: 2, rows: rows)
            rects = cellsIn(l, cols: 2, rows: rows, cell: cell, count: left)
                + cellsIn(r, cols: 2, rows: rows, cell: cell, count: right)
        case "book.wide.mainLeft":
            guard let f = fold, let (l, r) = sides(whole, f) else { return nil }
            rects = [one(l)] + wideGrid(r, cols: 2, count: n - 1)
        case "laptop.wide.mainUpGridDown":
            guard let f = fold, let (t, b) = halves(whole, f) else { return nil }
            rects = [one(t)] + wideGrid(b, cols: 3, count: n - 1)
        default: rects = nil
        }
        guard let rs = rects, rs.count == n else { return nil }
        return Layout(tiles: rs.map { TileFrame(rect: $0) })
    }
}

/// The phone's thermal state as the layout sees it (the app maps iOS's to this one).
public enum DeviceHeat: Int, Comparable, Sendable {
    case nominal, fair, serious, critical

    public static func < (a: DeviceHeat, b: DeviceHeat) -> Bool { a.rawValue < b.rawValue }
}

/// How many feeds may show: nine, or four from the first serious or critical reading until the
/// phone has been nominal or fair for two minutes without a break.
public struct WideFeedGuard: Sendable {
    public static let coolSeconds: TimeInterval = 120
    public static let warmCap = 4

    private var warm = false
    private var coolSince: TimeInterval?

    public init() {}

    public mutating func step(heat: DeviceHeat, now: TimeInterval) -> Int {
        if heat >= .serious {
            warm = true
            coolSince = nil
        } else if warm {
            let since = coolSince ?? now
            coolSince = since
            if now - since >= Self.coolSeconds {
                warm = false
                coolSince = nil
            }
        }
        return warm ? Self.warmCap : LayoutEngine.wideMaxFeeds
    }

    /// A tile under 320 pt wide asks for at most 640 x 360; nil is no cap.
    public static func maxResolution(tileWidth: Double) -> (width: Int, height: Int)? {
        tileWidth < 320 ? (640, 360) : nil
    }
}

public enum WideText {
    /// The name of a wide layout; nil for any other id.
    public static func name(_ id: String) -> String? {
        switch id {
        case "flat.wide.mainCorner": return "Main and five"
        case "flat.wide.grid": return "Grid"
        case "book.wide.gridEach": return "Grid on each screen"
        case "book.wide.mainLeft": return "Main left"
        case "laptop.wide.mainUpGridDown": return "Main up, grid down"
        default: return nil
        }
    }

    public static let warm = "The phone is warm \u{2014} showing four feeds"
    public static let pretendWarm = "Pretend the phone is warm"
}
