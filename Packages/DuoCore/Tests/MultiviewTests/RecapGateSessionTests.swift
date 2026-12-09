import Foundation
import Library
import LiveTiming
import Testing

@testable import Multiview

/// The recap's "once per session", which is the app's `eligible` rule (the setting is on and the
/// session's recap has not been shown) around `RecapGate`. This lives with the settings it
/// reads because the LiveTiming tests cannot reach `BetweenRacesSettings`.
@Suite struct RecapGateSessionTests {
    private static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    /// What the app does at one step: `eligible` from the settings, and on a play, mark it shown.
    private final class Run {
        var gate = RecapGate()
        let settings: BetweenRacesSettings
        let key: String
        var clock: TimeInterval = 0

        init(settings: BetweenRacesSettings, key: String) {
            self.settings = settings
            self.key = key
        }

        func step(closed: Bool, flag: Bool, foreground: Bool = true) -> Bool {
            clock += 1
            let eligible = settings.recapAfterFlag && !settings.recapShown(sessionKey: key)
            let play = gate.step(
                closed: closed, foreground: foreground, flagPassed: flag, eligible: eligible,
                now: RecapGateSessionTests.t0.addingTimeInterval(clock))
            if play { settings.setRecapShown(sessionKey: key) }
            return play
        }
    }

    @Test func gateOncePerSessionAcrossSeeksAndRelaunch() {
        let store = MemoryStore()
        let run = Run(settings: BetweenRacesSettings(store: store), key: "2026/sao-paulo/race")
        #expect(!run.step(closed: false, flag: false))
        #expect(!run.step(closed: false, flag: true))
        #expect(run.step(closed: true, flag: true))
        #expect(run.settings.recapShown(sessionKey: run.key))
        // Opened, dragged back before the flag, forward past it again, shut again: not twice.
        #expect(!run.step(closed: false, flag: true))
        #expect(!run.step(closed: false, flag: false))
        #expect(!run.step(closed: false, flag: true))
        #expect(!run.step(closed: true, flag: true))
        // A background close and a later foreground step, the same.
        #expect(!run.step(closed: false, flag: true))
        #expect(!run.step(closed: true, flag: true, foreground: false))
        #expect(!run.step(closed: true, flag: true))
        // After a relaunch (a new gate and settings on the same store): still not.
        let again = Run(settings: BetweenRacesSettings(store: store), key: run.key)
        #expect(!again.step(closed: false, flag: true))
        #expect(!again.step(closed: true, flag: true))
        // Another session's recap is its own.
        let other = Run(settings: BetweenRacesSettings(store: store), key: "2026/sao-paulo/qualifying")
        #expect(!other.step(closed: false, flag: true))
        #expect(other.step(closed: true, flag: true))
    }

    @Test func gateNeverPlaysWithTheSettingOff() {
        let settings = BetweenRacesSettings(store: MemoryStore())
        settings.recapAfterFlag = false
        let run = Run(settings: settings, key: "k")
        #expect(!run.step(closed: false, flag: true))
        #expect(!run.step(closed: true, flag: true))
        #expect(!run.step(closed: false, flag: true, foreground: false))
        #expect(!run.step(closed: true, flag: true, foreground: false))
        #expect(!run.step(closed: true, flag: true))
        #expect(!settings.recapShown(sessionKey: "k"))
        // Switched on afterwards: the next close plays.
        settings.recapAfterFlag = true
        #expect(!run.step(closed: false, flag: true))
        #expect(run.step(closed: true, flag: true))
    }
}
