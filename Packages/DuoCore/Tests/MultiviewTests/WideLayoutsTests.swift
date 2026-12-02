import Testing
import Foundation
@testable import Multiview

@Suite struct WideLayoutsTests {
    typealias E = LayoutEngine

    static let postures: [Posture] = [.flat, .book, .laptop]

    /// Screen and fold of a posture on the reference screens.
    static func geometry(_ p: Posture) -> (CGSize, CGRect?) {
        switch p {
        case .flat, .unknown: return (CGSize(width: 951, height: 669), nil)
        case .book: return LayoutEngineTests.referenceGeometry(.book)
        case .laptop: return LayoutEngineTests.referenceGeometry(.laptop)
        case .closed: return (CGSize(width: 300, height: 669), nil)
        }
    }

    @Test func oneToFourUnchanged() {
        for p in Posture.allCases {
            let (screen, fold) = Self.geometry(p)
            for n in 1...4 {
                #expect(E.wideOptionIDs(posture: p, feedCount: n) == E.optionIDs(posture: p, feedCount: n))
                for id in E.optionIDs(posture: p, feedCount: n) {
                    #expect(E.wideFrames(screen: screen, foldFrame: fold, posture: p, feedCount: n, optionID: id)
                            == E.frames(screen: screen, foldFrame: fold, posture: p, feedCount: n, optionID: id))
                }
                #expect(E.wideUsableOptionIDs(screen: screen, foldFrame: fold, posture: p, feedCount: n)
                        == E.usableOptionIDs(screen: screen, foldFrame: fold, posture: p, feedCount: n))
            }
        }
    }

    @Test func everyWideTileFits() {
        for p in Self.postures {
            let (screen, fold) = Self.geometry(p)
            let bounds = CGRect(origin: .zero, size: screen).insetBy(dx: -0.01, dy: -0.01)
            for n in 5...9 {
                for id in E.wideOptionIDs(posture: p, feedCount: n) {
                    let tag = "\(id)/\(n)"
                    let frames = E.wideFrames(screen: screen, foldFrame: fold, posture: p, feedCount: n, optionID: id)
                    #expect(frames.count == n, Comment(rawValue: tag))
                    let visible = frames.filter(\.visible).map(\.rect)
                    #expect(visible.count == min(n, 9), Comment(rawValue: tag))
                    for r in visible {
                        #expect(r.width >= 200 - 0.01, Comment(rawValue: tag))
                        #expect(abs(r.height - r.width * 9 / 16) < 0.01, Comment(rawValue: tag))
                        #expect(bounds.contains(r), Comment(rawValue: tag))
                        if let f = fold { #expect(!r.intersects(f), Comment(rawValue: tag)) }
                    }
                    for i in visible.indices {
                        for j in visible.indices where j > i {
                            #expect(!visible[i].insetBy(dx: 0.01, dy: 0.01).intersects(visible[j]), Comment(rawValue: tag))
                        }
                    }
                    // The id asked for is the layout shown, not a fallback.
                    #expect(E.wideUsableOptionIDs(screen: screen, foldFrame: fold, posture: p, feedCount: n).contains(id),
                            Comment(rawValue: tag))
                    let widths = Set(visible.map { ($0.width * 10).rounded() / 10 }).sorted()
                    print("cells \(tag): widths \(widths)")
                }
            }
        }
    }

    @Test func flatNineIsThreeByThree() {
        let (screen, _) = Self.geometry(.flat)
        let frames = E.wideFrames(screen: screen, foldFrame: nil, posture: .flat, feedCount: 9, optionID: "flat.wide.grid")
        #expect(frames.count == 9 && frames.allSatisfy(\.visible))
        for f in frames { #expect(abs(f.rect.width - 309) <= 0.5) }
        #expect(Set(frames.map { $0.rect.minX.rounded() }).count == 3)
        #expect(Set(frames.map { $0.rect.minY.rounded() }).count == 3)
        // Row by row.
        #expect(frames[0].rect.minY == frames[2].rect.minY)
        #expect(frames[3].rect.minY > frames[2].rect.minY)
    }

    @Test func mainCornerMainIsTwoCells() {
        let (screen, _) = Self.geometry(.flat)
        let grid = E.wideFrames(screen: screen, foldFrame: nil, posture: .flat, feedCount: 6, optionID: "flat.wide.grid")
        let corner = E.wideFrames(screen: screen, foldFrame: nil, posture: .flat, feedCount: 6, optionID: "flat.wide.mainCorner")
        #expect(corner.count == 6 && corner.allSatisfy(\.visible))
        // The corner layout's cells are the 3 x 3 grid's: 309 pt on this screen.
        let cell = corner[1].rect.width
        #expect(abs(cell - 309) <= 0.5)
        #expect(abs(corner[0].rect.width - (2 * cell + 6)) < 0.01)
        #expect(abs(corner[0].rect.height - corner[0].rect.width * 9 / 16) < 0.01)
        // Main at cell (0,0); the others at (0,2), (1,2), (2,0), (2,1), (2,2).
        let x0 = corner[0].rect.minX, y0 = corner[0].rect.minY
        let step = cell + 6, rowStep = corner[1].rect.height + 6
        let expected: [(CGFloat, CGFloat)] = [(2, 0), (2, 1), (0, 2), (1, 2), (2, 2)]
        for (k, (col, row)) in expected.enumerated() {
            let r = corner[k + 1].rect
            #expect(abs(r.minX - (x0 + col * step)) < 0.01, "tile \(k + 1)")
            #expect(abs(r.minY - (y0 + row * rowStep)) < 0.01, "tile \(k + 1)")
        }
        #expect(grid.count == 6)
    }

    @Test func bookGridEachSplitsLeftFirst() {
        let (screen, fold) = Self.geometry(.book)
        let f = E.wideFrames(screen: screen, foldFrame: fold, posture: .book, feedCount: 5, optionID: "book.wide.gridEach")
        let mid = fold!.midX
        #expect(f.prefix(3).allSatisfy { $0.rect.maxX < mid })
        #expect(f.suffix(2).allSatisfy { $0.rect.minX > mid })
        // Two columns, both screens the same cell.
        #expect(Set(f.map { ($0.rect.width * 100).rounded() }).count == 1)
        #expect(f[0].rect.minY == f[1].rect.minY)
        #expect(f[2].rect.minY > f[0].rect.minY)
        let nine = E.wideFrames(screen: screen, foldFrame: fold, posture: .book, feedCount: 9, optionID: "book.wide.gridEach")
        #expect(nine.prefix(5).allSatisfy { $0.rect.maxX < mid })
        #expect(nine.suffix(4).allSatisfy { $0.rect.minX > mid })
    }

    @Test func bookMainLeft() {
        let (screen, fold) = Self.geometry(.book)
        let f = E.wideFrames(screen: screen, foldFrame: fold, posture: .book, feedCount: 7, optionID: "book.wide.mainLeft")
        #expect(f[0].rect.maxX < fold!.minX)
        #expect(f.dropFirst().allSatisfy { $0.rect.minX > fold!.maxX })
        #expect(f[0].rect.width > f[1].rect.width)
    }

    @Test func laptopGridUnderTheFold() {
        let (screen, fold) = Self.geometry(.laptop)
        let f = E.wideFrames(screen: screen, foldFrame: fold, posture: .laptop, feedCount: 9, optionID: nil)
        #expect(f[0].rect.maxY < fold!.minY)
        let grid = f.dropFirst()
        #expect(grid.allSatisfy { $0.rect.minY > fold!.maxY })
        #expect(Set(grid.map { $0.rect.minX.rounded() }).count == 3)
        #expect(Set(grid.map { $0.rect.minY.rounded() }).count == 3)
        #expect(E.wideOptionIDs(posture: .laptop, feedCount: 5) == ["laptop.wide.mainUpGridDown"])
    }

    @Test func overNineHidden() {
        let (screen, _) = Self.geometry(.flat)
        let f = E.wideFrames(screen: screen, foldFrame: nil, posture: .flat, feedCount: 11, optionID: nil)
        #expect(f.count == 11)
        #expect(f.filter(\.visible).count == 9)
        #expect(f[9...].allSatisfy { !$0.visible && $0.rect == f[0].rect })
        #expect(E.wideOptionIDs(posture: .flat, feedCount: 11) == ["flat.wide.grid"])
    }

    @Test func closedUnchanged() {
        let screen = CGSize(width: 300, height: 669)
        let f = E.wideFrames(screen: screen, foldFrame: nil, posture: .closed, feedCount: 7, optionID: nil)
        #expect(f.count == 7)
        #expect(f.filter(\.visible).count == 2)
        #expect(f[0].rect.maxY < f[1].rect.minY)
        #expect(f[2...].allSatisfy { !$0.visible && $0.rect == f[0].rect })
        #expect(f == E.frames(screen: screen, foldFrame: nil, posture: .closed, feedCount: 7, optionID: nil))
        #expect(E.wideOptionIDs(posture: .closed, feedCount: 7) == E.optionIDs(posture: .closed, feedCount: 4))
    }

    @Test func closedIgnoresTheOptionID() {
        let screen = CGSize(width: 300, height: 669)
        let ids: [String?] = [nil, "nonsense"] + Array(E.wideIDs).sorted()
            + E.optionIDs(posture: .closed, feedCount: 4) + E.optionIDs(posture: .flat, feedCount: 4)
            + [E.raceTableID, E.thenAndNowOption(posture: .closed)]
        for n in 5...9 {
            let plain = E.wideFrames(screen: screen, foldFrame: nil, posture: .closed, feedCount: n, optionID: nil)
            for id in ids {
                #expect(E.wideFrames(screen: screen, foldFrame: nil, posture: .closed, feedCount: n, optionID: id) == plain,
                        Comment(rawValue: "\(id ?? "nil")/\(n)"))
            }
        }
    }

    @Test func noFoldLaysOutAsFlat() {
        let (screen, _) = Self.geometry(.flat)
        #expect(E.wideUsableOptionIDs(screen: screen, foldFrame: nil, posture: .book, feedCount: 5)
                == ["flat.wide.mainCorner", "flat.wide.grid"])
        #expect(E.wideUsableOptionIDs(screen: screen, foldFrame: nil, posture: .laptop, feedCount: 8)
                == ["flat.wide.grid"])
        #expect(E.wideFrames(screen: screen, foldFrame: nil, posture: .book, feedCount: 8, optionID: "book.wide.gridEach")
                == E.wideFrames(screen: screen, foldFrame: nil, posture: .flat, feedCount: 8, optionID: "flat.wide.grid"))
    }

    @Test func fallsBackAndFallsThrough() {
        // An id for another posture falls back to the posture's first option.
        let (screen, _) = Self.geometry(.flat)
        let a = E.wideFrames(screen: screen, foldFrame: nil, posture: .flat, feedCount: 6, optionID: "laptop.wide.mainUpGridDown")
        let b = E.wideFrames(screen: screen, foldFrame: nil, posture: .flat, feedCount: 6, optionID: "flat.wide.mainCorner")
        #expect(a == b)
        // A screen too small for 200 pt tiles: the four-feed layout, the rest hidden.
        let tiny = CGSize(width: 300, height: 200)
        let f = E.wideFrames(screen: tiny, foldFrame: nil, posture: .flat, feedCount: 6, optionID: nil)
        #expect(f.count == 6)
        #expect(f[4...].allSatisfy { !$0.visible && $0.rect == f[0].rect })
        #expect(!E.wideUsableOptionIDs(screen: tiny, foldFrame: nil, posture: .flat, feedCount: 6).isEmpty)
    }

    @Test func wideIDsNotInOptionIDs() {
        for p in Posture.allCases {
            for n in 0...12 {
                for timing in [false, true] {
                    #expect(Set(E.optionIDs(posture: p, feedCount: n, hasTiming: timing)).isDisjoint(with: E.wideIDs))
                }
            }
        }
        for p in Self.postures {
            for n in 5...9 {
                #expect(E.wideOptionIDs(posture: p, feedCount: n).allSatisfy { E.wideIDs.contains($0) })
            }
        }
    }

    @Test func warmDropsToFour() {
        var g = WideFeedGuard()
        #expect(g.step(heat: .nominal, now: 0) == 9)
        #expect(g.step(heat: .fair, now: 1) == 9)
        #expect(g.step(heat: .serious, now: 2) == 4)
        var h = WideFeedGuard()
        #expect(h.step(heat: .critical, now: 0) == 4)
    }

    @Test func coolAfterTwoMinutes() {
        var g = WideFeedGuard()
        #expect(g.step(heat: .serious, now: 0) == 4)
        #expect(g.step(heat: .fair, now: 10) == 4)
        #expect(g.step(heat: .nominal, now: 129.9) == 4)
        #expect(g.step(heat: .fair, now: 130) == 9)
        #expect(g.step(heat: .fair, now: 131) == 9)
    }

    @Test func reheatingRestartsWait() {
        var g = WideFeedGuard()
        _ = g.step(heat: .serious, now: 0)
        #expect(g.step(heat: .fair, now: 10) == 4)
        #expect(g.step(heat: .fair, now: 100) == 4)
        #expect(g.step(heat: .serious, now: 105) == 4)
        #expect(g.step(heat: .fair, now: 110) == 4)
        #expect(g.step(heat: .fair, now: 229.9) == 4)
        #expect(g.step(heat: .fair, now: 230) == 9)
    }

    @Test func resolutionCap() {
        let low = WideFeedGuard.maxResolution(tileWidth: 319)
        #expect(low?.width == 640 && low?.height == 360)
        #expect(WideFeedGuard.maxResolution(tileWidth: 320) == nil)
        #expect(WideFeedGuard.coolSeconds == 120 && WideFeedGuard.warmCap == 4 && E.wideMaxFeeds == 9)
        #expect(DeviceHeat.fair < DeviceHeat.serious && DeviceHeat.critical > DeviceHeat.nominal)
    }

    @Test func wideTexts() {
        #expect(WideText.name("flat.wide.mainCorner") == "Main and five")
        #expect(WideText.name("flat.wide.grid") == "Grid")
        #expect(WideText.name("book.wide.gridEach") == "Grid on each screen")
        #expect(WideText.name("book.wide.mainLeft") == "Main left")
        #expect(WideText.name("laptop.wide.mainUpGridDown") == "Main up, grid down")
        #expect(WideText.name("flat.grid") == nil)
        #expect(E.wideIDs.allSatisfy { WideText.name($0) != nil })
        #expect(WideText.warm == "The phone is warm \u{2014} showing four feeds")
        #expect(!WideText.pretendWarm.isEmpty)
    }
}
