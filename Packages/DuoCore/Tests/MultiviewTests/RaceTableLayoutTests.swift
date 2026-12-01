import Testing
import Foundation
import Library
@testable import Multiview

@Suite struct RaceTableLayoutTests {
    typealias E = LayoutEngine

    static let screen = CGSize(width: 951, height: 669)
    static let bookFold = CGRect(x: 456, y: 0, width: 40, height: 669)

    @Test func middleSplitWithoutFold() throws {
        let t = try #require(E.raceTable(screen: Self.screen, foldFrame: nil))
        #expect(t.left.screenRect.maxX == 455.5)
        #expect(t.right.screenRect.minX == 495.5)
        #expect(t.left.screenRect.minX == 6 && t.right.screenRect.maxX == 945)
        #expect(t.left.screenRect.height == 657 && t.right.screenRect.height == 657)
    }

    @Test func foldFrameSplit() throws {
        let t = try #require(E.raceTable(screen: Self.screen, foldFrame: Self.bookFold))
        // `sides` leaves a gap each side of the fold.
        #expect(t.left.screenRect.maxX == 450)
        #expect(t.right.screenRect.minX == 502)
        // A flat fold (wider than tall) is ignored: the middle split.
        let flat = CGRect(x: 0, y: 300, width: 951, height: 40)
        let m = try #require(E.raceTable(screen: Self.screen, foldFrame: flat))
        #expect(m.left.screenRect.maxX == 455.5)
        // A fold off the screen is ignored too.
        let off = CGRect(x: 2000, y: 0, width: 40, height: 669)
        #expect(E.raceTable(screen: Self.screen, foldFrame: off)?.right.screenRect.minX == 495.5)
    }

    @Test func turnsOppositeTowardFold() throws {
        let t = try #require(E.raceTable(screen: Self.screen, foldFrame: nil))
        #expect(t.left.quarterTurns == 1 && t.right.quarterTurns == -1)
        #expect(E.raceTableTurns(slot: 0) == 1)
        #expect(E.raceTableTurns(slot: 1) == -1)
        #expect(E.raceTableTurns(slot: 2) == 0)
        #expect(E.raceTableTurns(slot: 5) == 0)
    }

    @Test func uprightIsSwapped() throws {
        let t = try #require(E.raceTable(screen: Self.screen, foldFrame: nil))
        for h in [t.left, t.right] {
            #expect(h.upright == CGSize(width: h.screenRect.height, height: h.screenRect.width))
        }
        #expect(t.left.upright == CGSize(width: 657, height: 449.5))
    }

    @Test func toScreenStaysInHalf() throws {
        for fold in [nil, Self.bookFold] {
            let t = try #require(E.raceTable(screen: Self.screen, foldFrame: fold))
            for h in [t.left, t.right] {
                let tile = h.toScreen(h.tile), strip = h.toScreen(h.strip)
                let box = h.screenRect.insetBy(dx: -0.01, dy: -0.01)
                #expect(box.contains(tile) && box.contains(strip))
                #expect(!tile.insetBy(dx: 0.01, dy: 0.01).intersects(strip))
                // Upright tile is 16:9 before and after the turn.
                #expect(abs(h.tile.height - h.tile.width * 9 / 16) < 0.01)
                #expect(abs(tile.width - h.tile.height) < 0.01 && abs(tile.height - h.tile.width) < 0.01)
            }
            #expect(!t.left.screenRect.intersects(t.right.screenRect))
        }
    }

    @Test func tileAtLeast200AndStrip64() throws {
        for fold in [nil, Self.bookFold] {
            let t = try #require(E.raceTable(screen: Self.screen, foldFrame: fold))
            for h in [t.left, t.right] {
                #expect(h.tile.width >= 200)
                #expect(h.strip.height >= 64 - 0.01)
                #expect(h.strip.width == h.tile.width)
                #expect(h.strip.minY == h.tile.maxY + 6)
                #expect(h.strip.maxY <= h.upright.height + 0.01)
            }
        }
        let t = try #require(E.raceTable(screen: Self.screen, foldFrame: nil))
        #expect(abs(t.left.tile.width - 657) < 0.01)
        #expect(abs(t.left.strip.height - 73.9) < 0.1)
        // A screen too short for a 200 pt tile gives nil.
        #expect(E.raceTable(screen: CGSize(width: 951, height: 200), foldFrame: nil) == nil)
    }

    @Test func toScreenMapsTopTowardFold() throws {
        let t = try #require(E.raceTable(screen: Self.screen, foldFrame: nil))
        let top = CGRect(x: 0, y: 0, width: 100, height: 10)
        #expect(t.left.toScreen(top).maxX == t.left.screenRect.maxX)
        #expect(t.right.toScreen(top).minX == t.right.screenRect.minX)
        // The upright bottom edge is away from the fold.
        let bottom = CGRect(x: 0, y: t.left.upright.height - 10, width: 100, height: 10)
        #expect(t.left.toScreen(bottom).minX == t.left.screenRect.minX)
        #expect(t.right.toScreen(bottom).maxX == t.right.screenRect.maxX)
        // Upright left-to-right runs top-to-bottom on the left half, bottom-to-top on the right.
        let a = CGRect(x: 0, y: 0, width: 50, height: 10), b = CGRect(x: 100, y: 0, width: 50, height: 10)
        #expect(t.left.toScreen(a).minY < t.left.toScreen(b).minY)
        #expect(t.right.toScreen(a).minY > t.right.toScreen(b).minY)
    }

    @Test func framesTwoVisibleRestHidden() throws {
        let t = try #require(E.raceTable(screen: Self.screen, foldFrame: nil))
        let f = E.raceTableFrames(screen: Self.screen, foldFrame: nil, feedCount: 4)
        #expect(f.count == 4)
        #expect(f[0].visible && f[1].visible && !f[2].visible && !f[3].visible)
        #expect(f[0].rect == t.left.toScreen(t.left.tile))
        #expect(f[1].rect == t.right.toScreen(t.right.tile))
        #expect(f[2].rect == f[0].rect && f[3].rect == f[0].rect)
        #expect(E.raceTableFrames(screen: Self.screen, foldFrame: nil, feedCount: 2).count == 2)
        #expect(E.raceTableFrames(screen: Self.screen, foldFrame: nil, feedCount: 1).isEmpty)
        #expect(E.raceTableFrames(screen: Self.screen, foldFrame: nil, feedCount: 0).isEmpty)
    }

    @Test func portraitScreenGivesNil() {
        let portrait = CGSize(width: 669, height: 951)
        #expect(E.raceTable(screen: portrait, foldFrame: nil) == nil)
        #expect(E.raceTableFrames(screen: portrait, foldFrame: nil, feedCount: 3).isEmpty)
        #expect(E.raceTable(screen: .zero, foldFrame: nil) == nil)
    }

    @Test func raceTableNotInOptionIDs() {
        for p in Posture.allCases {
            for n in 0...12 {
                for timing in [false, true] {
                    #expect(!E.optionIDs(posture: p, feedCount: n, hasTiming: timing).contains(E.raceTableID))
                }
                #expect(!E.wideOptionIDs(posture: p, feedCount: n).contains(E.raceTableID))
            }
        }
        #expect(E.raceTableID == "flat.raceTable" && E.raceTableCreaseGap == 40)
    }

    @Test func pairRoundTrip() {
        let mem = MemoryStore()
        let s = ExperimentSettings(store: mem)
        #expect(s.raceTablePair == nil)
        s.raceTablePair = ["44", "4"]
        #expect(s.raceTablePair == ["44", "4"])
        #expect(ExperimentSettings(store: mem).raceTablePair == ["44", "4"])
        s.raceTablePair = nil
        #expect(s.raceTablePair == nil)
        #expect(s.value("raceTable.pair", as: [String].self) == nil)
    }

    @Test func raceTableTexts() {
        #expect(RaceTableText.strip(tla: "HAM", position: 4, gap: "1.2", otherTla: "NOR") == "HAM P4 \u{00B7} 1.2 to NOR")
        #expect(!RaceTableText.changeCar.isEmpty && !RaceTableText.soundHere.isEmpty)
    }
}
