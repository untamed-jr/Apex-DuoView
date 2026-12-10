import Foundation
import Testing

@testable import Library

@Suite struct WatchLinkTests {
    static let epoch = WatchEpoch(run: "a", count: 3)
    static let allOn = WatchOptions.Values(pit: true, fastestLap: true)

    static func flag(_ f: WatchFlag, _ epoch: WatchEpoch = epoch, lap: Int? = 12) -> WatchMessage {
        WatchMessage(epoch: epoch, body: .flag(f, lap: lap, driver: f.isYourDriver ? "ANT" : nil))
    }

    // MARK: The wire

    @Test func messagesSurviveTheWire() {
        let messages = [
            Self.flag(.doubleYellow),
            Self.flag(.pit),
            WatchMessage(
                epoch: Self.epoch,
                body: .status(
                    WatchStatus(event: "Las Vegas Grand Prix", session: "Race", lap: 23, totalLaps: 50, playing: true))),
            WatchMessage(epoch: Self.epoch, body: .status(.none)),
        ]
        for m in messages {
            #expect(WatchMessage.decode(m.encoded()) == m)
            #expect(WatchMessage.decode(context: [WatchMessage.contextKey: m.encoded()]) == m)
        }
    }

    @Test func anotherVersionOrNoiseIsDropped() throws {
        var m = Self.flag(.red)
        m.version = WatchMessage.currentVersion + 1
        #expect(WatchMessage.decode(m.encoded()) == nil)
        #expect(WatchMessage.decode(Data("not json".utf8)) == nil)
        #expect(WatchMessage.decode(context: [:]) == nil)
        #expect(WatchMessage.decode(context: [WatchMessage.contextKey: "text"]) == nil)
    }

    @Test func nothingButTheRaceOnTheWire() throws {
        // A flag carries its name, lap and driver code; nothing about the account or the video.
        let text = String(decoding: Self.flag(.fastestLap).encoded(), as: UTF8.self)
        for word in ["token", "http", "url", "account", "email"] { #expect(!text.lowercased().contains(word)) }
    }

    @Test func eachFlagHasItsOwnHapticAndWords() {
        let all = WatchFlag.allCases
        #expect(Set(all.map(\.haptic)).count == all.count)
        #expect(Set(all.map(WatchText.word)).count == all.count)
        #expect(Set(all.map(WatchText.line)).count == all.count)
        #expect(all.filter(\.isYourDriver) == [.pit, .fastestLap])
        #expect(WatchText.lap(23, total: 57) == "Lap 23/57")
        #expect(WatchText.lap(4, total: nil) == "Lap 4")
    }

    // MARK: The watch's screen

    @Test func aFlagShowsForFiveSecondsWithAHaptic() {
        var screen = WatchScreen()
        #expect(screen.receive(Self.flag(.red), now: 100, options: Self.allOn) == .failure)
        #expect(screen.flag(at: 100)?.flag == .red)
        #expect(screen.flag(at: 104.9)?.lap == 12)
        #expect(screen.flag(at: 105) == nil)
        screen.expire(now: 105)
        #expect(screen.flag(at: 101) == nil)
    }

    @Test func aNewerFlagReplacesTheOneShowing() {
        var screen = WatchScreen()
        screen.receive(Self.flag(.yellow), now: 100, options: Self.allOn)
        screen.receive(Self.flag(.safetyCar), now: 102, options: Self.allOn)
        #expect(screen.flag(at: 106)?.flag == .safetyCar)
    }

    @Test func aNewEpochClearsTheFlagAndAnOlderOneIsDropped() {
        var screen = WatchScreen()
        screen.receive(Self.flag(.red), now: 100, options: Self.allOn)
        let newer = WatchEpoch(run: "a", count: 4)
        let status = WatchStatus(event: "E", session: "Race", lap: 10, playing: true)
        #expect(screen.receive(WatchMessage(epoch: newer, body: .status(status)), now: 101, options: Self.allOn) == nil)
        #expect(screen.flag(at: 101) == nil)
        #expect(screen.status == status)
        // A late flag from before the seek: dropped, no haptic.
        #expect(screen.receive(Self.flag(.red), now: 101.1, options: Self.allOn) == nil)
        #expect(screen.flag(at: 101.1) == nil)
        // The phone app launched again: its first count is lower, and it counts.
        let relaunched = WatchEpoch(run: "b", count: 1)
        #expect(screen.receive(Self.flag(.green, relaunched), now: 102, options: Self.allOn) == .success)
    }

    @Test func nothingPlayingClearsTheFlag() {
        var screen = WatchScreen()
        screen.receive(Self.flag(.vsc), now: 100, options: Self.allOn)
        screen.receive(WatchMessage(epoch: Self.epoch, body: .status(.none)), now: 101, options: Self.allOn)
        #expect(screen.flag(at: 101) == nil)
        #expect(screen.status == .none)
    }

    @Test func yourDriversMomentsFollowTheirSwitches() {
        var screen = WatchScreen()
        let pitOnly = WatchOptions.Values(pit: true, fastestLap: false)
        #expect(screen.receive(Self.flag(.fastestLap), now: 100, options: pitOnly) == nil)
        #expect(screen.flag(at: 100) == nil)
        #expect(screen.receive(Self.flag(.pit), now: 100, options: pitOnly) == .start)
        #expect(screen.flag(at: 100)?.driver == "ANT")
        let none = WatchOptions.Values(pit: false, fastestLap: false)
        #expect(screen.receive(Self.flag(.pit), now: 110, options: none) == nil)
        // Track flags don't depend on them.
        #expect(screen.receive(Self.flag(.chequered), now: 111, options: none) == .stop)
    }

    // MARK: The watch's switches

    @Test func aStatusFromAPhoneThatWentQuietGoesStale() {
        let sent = Date(timeIntervalSince1970: 1_000_000)
        let status = WatchStatus(event: "E", session: "Race", lap: 3, playing: true, sentAt: sent)
        #expect(status.shown(at: sent.addingTimeInterval(60)) == status)
        #expect(status.shown(at: sent.addingTimeInterval(WatchStatus.staleSeconds)) == .none)
        // A watch clock behind the phone's by as much: stale too.
        #expect(status.shown(at: sent.addingTimeInterval(-WatchStatus.staleSeconds)) == .none)
        // Unstamped, or nothing playing: as it is.
        var plain = status
        plain.sentAt = nil
        #expect(plain.shown(at: sent.addingTimeInterval(3_600)) == plain)
        #expect(WatchStatus.none.shown(at: sent) == .none)
        #expect(WatchStatus.refreshSeconds * 2 < WatchStatus.staleSeconds)
    }

    @Test func switchesStartOnAndKeepTheirValue() {
        let store = MemoryStore()
        let options = WatchOptions(store: store)
        #expect(options.values == Self.allOn)
        options.pit = false
        #expect(WatchOptions(store: store).values == WatchOptions.Values(pit: false, fastestLap: true))
        store.set(Data("x".utf8), forKey: "watch.fastestLap")
        #expect(WatchOptions(store: store).fastestLap)
    }
}
