import F1TV
import Foundation

/// B8-DIR Auto director: where a battle's two onboards go when the viewer takes the offer ("Show
/// onboards?"). One step per car whose onboard isn't in a slot yet, front car first.
public struct DirectorStep: Sendable, Equatable {
    public var slot: Int
    public var channel: Channel

    public init(slot: Int, channel: Channel) {
        self.slot = slot
        self.channel = channel
    }
}

public enum DirectorPlacement {
    /// The car's onboard among the session's feeds (an onboard channel with its racing number and
    /// an id), or nil.
    public static func onboard(_ car: Int, in channels: [Channel]) -> Channel? {
        channels.first { $0.isOnboard && $0.racingNumber == car && $0.id != nil }
    }

    /// Whether the offer can do what it says: both cars have an onboard, at least one isn't in a
    /// slot yet, and `place` finds a tile for each that isn't.
    public static func offerable(
        cars: [Int], slots: [Channel?], channels: [Channel], audioChannelId: Int?, usable: Int, lastUsed: [Int: Date]
    ) -> Bool {
        let onboards = cars.compactMap { onboard($0, in: channels) }
        guard onboards.count == cars.count else { return false }
        let missing = onboards.filter { channel in !slots.contains { $0?.id == channel.id } }
        guard !missing.isEmpty else { return false }
        let steps = place(
            cars: cars, slots: slots, channels: channels, audioChannelId: audioChannelId, usable: usable,
            lastUsed: lastUsed)
        return steps.count == missing.count
    }

    /// The two least-recently-used tiles for the cars' onboards that aren't showing: an empty spot
    /// first (the first), then the filled slot used longest ago (`lastUsed`, by channel id: when
    /// its feed came into the slots, became the main feed or took the sound; a feed missing from
    /// it counts as oldest), the later slot on a tie. Never the main tile (slot 0), the feed with
    /// the sound, or a slot holding either car's onboard; only the first `usable` slots. A car
    /// without an onboard, or with no tile left, gets no step.
    public static func place(
        cars: [Int], slots: [Channel?], channels: [Channel], audioChannelId: Int?, usable: Int, lastUsed: [Int: Date]
    ) -> [DirectorStep] {
        let onboards = cars.map { onboard($0, in: channels) }
        let pairIDs = Set(onboards.compactMap { $0?.id })
        var free = slots.indices.filter { i in
            guard i > 0, i < usable else { return false }
            guard let channel = slots[i] else { return true }
            if let id = channel.id, pairIDs.contains(id) { return false }
            if let audio = audioChannelId, channel.id == audio { return false }
            return true
        }
        free.sort { a, b in
            let ea = slots[a] == nil
            let eb = slots[b] == nil
            if ea != eb { return ea }
            if ea { return a < b }
            let ua = slots[a]?.id.flatMap { lastUsed[$0] } ?? .distantPast
            let ub = slots[b]?.id.flatMap { lastUsed[$0] } ?? .distantPast
            if ua != ub { return ua < ub }
            return a > b
        }
        var steps: [DirectorStep] = []
        for case let channel? in onboards where !slots.contains(where: { $0?.id == channel.id }) {
            guard !free.isEmpty else { break }
            steps.append(DirectorStep(slot: free.removeFirst(), channel: channel))
        }
        return steps
    }
}
