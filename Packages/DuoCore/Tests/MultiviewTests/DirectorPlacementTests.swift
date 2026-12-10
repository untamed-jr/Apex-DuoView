import F1TV
import Foundation
import Testing

@testable import Multiview

/// B8-DIR: where the auto director puts a battle's onboards.
@Suite struct DirectorPlacementTests {
    static let world = Channel(id: 1025, title: "INTERNATIONAL")
    static let data = Channel(id: 1004, title: "DATA")
    static func onboard(_ number: Int) -> Channel {
        Channel(
            id: 2000 + number, isOnboard: true, title: "CAR \(number)", racingNumber: number,
            driverLastName: "Driver\(number)")
    }
    static let channels: [Channel] = [world, data] + [1, 4, 16, 44, 63, 81].map { onboard($0) }
    static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    static func place(
        _ cars: [Int], _ slots: [Channel?], audio: Int? = nil, usable: Int = 4, lastUsed: [Int: Date] = [:]
    ) -> [DirectorStep] {
        DirectorPlacement.place(
            cars: cars, slots: slots, channels: channels, audioChannelId: audio, usable: usable, lastUsed: lastUsed)
    }

    @Test func theTwoLeastRecentlyUsedTiles() {
        let slots: [Channel?] = [Self.world, Self.onboard(16), Self.onboard(44), Self.onboard(63)]
        // 63 was used longest ago, then 16; 44 most recently.
        let used = [2016: Self.t0.addingTimeInterval(10), 2044: Self.t0.addingTimeInterval(20), 2063: Self.t0]
        #expect(
            Self.place([1, 4], slots, lastUsed: used)
                == [DirectorStep(slot: 3, channel: Self.onboard(1)), DirectorStep(slot: 1, channel: Self.onboard(4))])
        // Never the main tile, nor the feed with the sound.
        #expect(
            Self.place([1, 4], slots, audio: 2063, lastUsed: used)
                == [DirectorStep(slot: 1, channel: Self.onboard(1)), DirectorStep(slot: 2, channel: Self.onboard(4))])
        // A feed never used counts as oldest; a tie goes to the later slot.
        #expect(Self.place([1, 4], slots).map(\.slot) == [3, 2])
    }

    @Test func emptySpotsFirstAndShowingOnboardsStay() {
        // An empty spot first; the car already showing keeps its tile.
        #expect(
            Self.place([1, 44], [Self.world, Self.onboard(44), nil, Self.onboard(63)])
                == [DirectorStep(slot: 2, channel: Self.onboard(1))])
        // Only the first `usable` slots: a fifth slot isn't a tile while four show.
        #expect(
            Self.place([1, 4], [Self.world, Self.onboard(44), Self.onboard(63), Self.data, nil], usable: 4).count == 2)
        #expect(
            Self.place([1, 4], [Self.world, Self.onboard(44), Self.onboard(63), Self.data, nil], usable: 4).map(\.slot)
                == [3, 2])
        // Both showing: nothing to do.
        #expect(Self.place([1, 4], [Self.world, Self.onboard(1), Self.onboard(4)]).isEmpty)
    }

    @Test func offerableOnlyWhenBothCanShow() {
        let four: [Channel?] = [Self.world, Self.onboard(16), Self.onboard(44), Self.onboard(63)]
        func offerable(_ cars: [Int], _ slots: [Channel?], audio: Int? = nil) -> Bool {
            DirectorPlacement.offerable(
                cars: cars, slots: slots, channels: Self.channels, audioChannelId: audio, usable: 4, lastUsed: [:])
        }
        #expect(offerable([1, 4], four))
        // A car without an onboard in this session.
        #expect(!offerable([1, 99], four))
        // Both already showing.
        #expect(!offerable([16, 44], four))
        // One showing, one to place: still worth it.
        #expect(offerable([16, 1], four))
        // Only the main tile and the sound's: no room for two.
        #expect(!offerable([1, 4], [Self.world, Self.onboard(16)], audio: 2016))
        // Two empty spots beside them: room.
        #expect(offerable([1, 4], [Self.world, Self.onboard(16), nil, nil], audio: 2016))
        #expect(DirectorPlacement.onboard(4, in: Self.channels) == Self.onboard(4))
        #expect(
            DirectorPlacement.onboard(4, in: [Channel(id: nil, isOnboard: true, title: "CAR 4", racingNumber: 4)])
                == nil)
    }
}
