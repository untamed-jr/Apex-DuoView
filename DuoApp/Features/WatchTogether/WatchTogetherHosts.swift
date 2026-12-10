import Foundation
import Multiview

/// B8-SP: what Watch together reads and moves in a player, the same for the single player and the
/// multiview (its main feed). Built only from their own public controls, so a group command goes
/// through the clamping, held positions and sync the viewer's own taps get.
@MainActor
protocol WatchTogetherHost: AnyObject {
    /// The video shown (F1 TV's content id).
    var sharedContentId: Int? { get }
    /// The video is a timed session (`TimingRef.isSession`), not highlights or a show.
    var sharedIsSession: Bool { get }
    /// It plays live: never followed (Watch together is for replays).
    var sharedLive: Bool { get }
    /// The feed whose seconds count, for a stream without dates (the main feed in the multiview).
    var sharedChannelId: Int? { get }
    /// Started, without an error: its clock can be read and it can be moved.
    var sharedReady: Bool { get }
    var sharedReading: ClockReading { get }
    var sharedPaused: Bool { get }
    var sharedRate: Double { get }
    /// A place on the player's own timeline (the main feed's, in the multiview).
    func sharedSeek(toSeconds seconds: Double)
    func sharedPlay()
    func sharedPause()
    func sharedSetRate(_ rate: Double)
}

extension MultiviewController: WatchTogetherHost {
    var sharedLive: Bool { isLive }
    var sharedChannelId: Int? { slots.first.flatMap { $0?.id } }

    var sharedReady: Bool {
        isPresented && !isLoading && errorText == nil && timeline != nil
    }

    var sharedReading: ClockReading {
        let clock = sharedClock
        return ClockReading(programDate: clock.programDate, playerSeconds: clock.playerSeconds)
    }

    var sharedPaused: Bool { isPaused }
    var sharedRate: Double { rate }

    func sharedSeek(toSeconds seconds: Double) {
        seek(toSeconds: seconds)
    }

    func sharedPlay() {
        play()
    }

    func sharedPause() {
        pause()
    }

    /// Not remembered for the next multiview: the group's speed isn't the viewer's choice.
    func sharedSetRate(_ rate: Double) {
        setRate(rate, remember: false)
    }
}

extension PlayerController: WatchTogetherHost {
    var sharedLive: Bool { transport.isLive }

    var sharedReady: Bool {
        isPresented && !isLoading && errorText == nil && player != nil && transport.timeline != nil
    }

    var sharedReading: ClockReading {
        let clock = sharedClock
        return ClockReading(programDate: clock.programDate, playerSeconds: clock.playerSeconds)
    }

    var sharedPaused: Bool { (player?.rate ?? 0) == 0 }
    var sharedRate: Double { transport.rate }

    func sharedSeek(toSeconds seconds: Double) {
        seek(toSeconds: seconds)
    }

    func sharedPlay() {
        if sharedPaused { togglePlay() }
    }

    func sharedPause() {
        if !sharedPaused { togglePlay() }
    }

    func sharedSetRate(_ rate: Double) {
        setRate(rate)
    }
}
