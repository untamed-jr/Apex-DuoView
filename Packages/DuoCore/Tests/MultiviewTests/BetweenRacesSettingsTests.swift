import Foundation
import Testing
import F1TV
import Library
@testable import Multiview

@Suite struct BetweenRacesSettingsTests {
    private static func make() -> (BetweenRacesSettings, MemoryStore) {
        let mem = MemoryStore()
        return (BetweenRacesSettings(store: mem), mem)
    }

    @Test func defaults() {
        let (s, _) = Self.make()
        #expect(!s.remindersOn)
        #expect(!s.remindersMainOnly)
        #expect(s.reminderLead == 15)
        #expect(s.reminderLead == ReminderPlan.defaultLead)
        #expect(s.tvDelaySeconds == nil)
        #expect(s.tvDelayMeasured == nil)
        #expect(s.keepScreenOn)
        #expect(s.recapAfterFlag)
        #expect(!s.recapShown(sessionKey: "2026/race"))
        #expect(s.islandOn)
        #expect(s.islandAlerts)
        #expect(s.voteReminder)
        #expect(s.voteAskedFor == nil)
        #expect(!s.voteSeen)
        #expect(s.atlasCircuit == nil)
        #expect(!s.atlasShowResults)
    }

    @Test func roundTrip() {
        let (s, mem) = Self.make()
        s.remindersOn = true
        s.remindersMainOnly = true
        s.reminderLead = 60
        s.tvDelaySeconds = 42
        s.tvDelayMeasured = 31
        s.keepScreenOn = false
        s.recapAfterFlag = false
        s.setRecapShown(sessionKey: "2026/race")
        s.islandOn = false
        s.islandAlerts = false
        s.voteReminder = false
        s.voteAskedFor = 1234
        s.voteSeen = true
        s.atlasCircuit = "Interlagos"
        s.atlasShowResults = true

        let t = BetweenRacesSettings(store: mem)
        #expect(t.remindersOn)
        #expect(t.remindersMainOnly)
        #expect(t.reminderLead == 60)
        #expect(t.tvDelaySeconds == 42)
        #expect(t.tvDelayMeasured == 31)
        #expect(!t.keepScreenOn)
        #expect(!t.recapAfterFlag)
        #expect(t.recapShown(sessionKey: "2026/race"))
        #expect(!t.recapShown(sessionKey: "2026/other"))
        #expect(!t.islandOn)
        #expect(!t.islandAlerts)
        #expect(!t.voteReminder)
        #expect(t.voteAskedFor == 1234)
        #expect(t.voteSeen)
        #expect(t.atlasCircuit == "Interlagos")
        #expect(t.atlasShowResults)
    }

    @Test func keysStartWithBetween() {
        let (s, mem) = Self.make()
        s.remindersOn = true
        s.tvDelaySeconds = 5
        s.setRecapShown(sessionKey: "k")
        // Every value is stored under "between." (checked through the keys the class names).
        for key in [BetweenRacesSettings.remindersOnKey, BetweenRacesSettings.tvDelaySecondsKey,
                    BetweenRacesSettings.recapShownKey("k"), BetweenRacesSettings.recapShownIndexKey] {
            #expect(key.hasPrefix("between."))
            #expect(mem.data(forKey: key) != nil)
        }
    }

    @Test func leadOutsideChoicesReads15() {
        let (s, mem) = Self.make()
        for lead in ReminderPlan.leads {
            s.reminderLead = lead
            #expect(s.reminderLead == lead)
        }
        s.reminderLead = 20
        #expect(s.reminderLead == 15)
        // A stored value that is not a choice reads 15, too.
        mem.set(Data("45".utf8), forKey: BetweenRacesSettings.reminderLeadKey)
        #expect(s.reminderLead == 15)
        mem.set(Data("30".utf8), forKey: BetweenRacesSettings.reminderLeadKey)
        #expect(s.reminderLead == 30)
    }

    @Test func corruptFallsBack() {
        let (s, mem) = Self.make()
        let junk = Data("not json".utf8)
        for key in [BetweenRacesSettings.remindersOnKey, BetweenRacesSettings.remindersMainOnlyKey,
                    BetweenRacesSettings.reminderLeadKey, BetweenRacesSettings.tvDelaySecondsKey,
                    BetweenRacesSettings.tvDelayMeasuredKey, BetweenRacesSettings.keepScreenOnKey,
                    BetweenRacesSettings.recapAfterFlagKey, BetweenRacesSettings.recapShownKey("k"),
                    BetweenRacesSettings.recapShownIndexKey, BetweenRacesSettings.islandOnKey,
                    BetweenRacesSettings.islandAlertsKey, BetweenRacesSettings.voteReminderKey,
                    BetweenRacesSettings.voteAskedForKey, BetweenRacesSettings.voteSeenKey,
                    BetweenRacesSettings.atlasCircuitKey, BetweenRacesSettings.atlasShowResultsKey] {
            mem.set(junk, forKey: key)
        }
        #expect(!s.remindersOn)
        #expect(!s.remindersMainOnly)
        #expect(s.reminderLead == 15)
        #expect(s.tvDelaySeconds == nil)
        #expect(s.tvDelayMeasured == nil)
        #expect(s.keepScreenOn)
        #expect(s.recapAfterFlag)
        #expect(!s.recapShown(sessionKey: "k"))
        #expect(s.islandOn)
        #expect(s.islandAlerts)
        #expect(s.voteReminder)
        #expect(s.voteAskedFor == nil)
        #expect(!s.voteSeen)
        #expect(s.atlasCircuit == nil)
        #expect(!s.atlasShowResults)
        // A corrupt index does not stop new marks.
        s.setRecapShown(sessionKey: "k")
        #expect(s.recapShown(sessionKey: "k"))
    }

    @Test func recapShownKeepsFifty() {
        let (s, mem) = Self.make()
        for i in 1...60 { s.setRecapShown(sessionKey: "s\(i)") }
        // The first ten were forgotten (and their values removed), the last fifty kept.
        for i in 1...10 {
            #expect(!s.recapShown(sessionKey: "s\(i)"))
            #expect(mem.data(forKey: BetweenRacesSettings.recapShownKey("s\(i)")) == nil)
        }
        for i in 11...60 { #expect(s.recapShown(sessionKey: "s\(i)")) }
        // Marking one again does not count twice, nor push another out.
        s.setRecapShown(sessionKey: "s30")
        #expect(s.recapShown(sessionKey: "s11"))
        s.setRecapShown(sessionKey: "s61")
        #expect(!s.recapShown(sessionKey: "s11"))
        #expect(s.recapShown(sessionKey: "s12"))
        #expect(s.recapShown(sessionKey: "s30"))
    }

    @Test func delayResetToNil() {
        let (s, mem) = Self.make()
        s.tvDelaySeconds = 45
        s.tvDelayMeasured = 22
        #expect(s.tvDelaySeconds == 45)
        s.tvDelaySeconds = nil
        s.tvDelayMeasured = nil
        #expect(s.tvDelaySeconds == nil)
        #expect(s.tvDelayMeasured == nil)
        #expect(mem.data(forKey: BetweenRacesSettings.tvDelaySecondsKey) == nil)
        #expect(BetweenRacesSettings(store: mem).tvDelaySeconds == nil)
    }
}
