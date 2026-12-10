import AVFoundation
import Foundation
import Multiview

/// B8-SP: the single player's coordinator names its item by the video (`WatchTogetherPlan
/// .itemIdentifier`), not by its stream's URL, which differs for every account and feed. Called on
/// AVFoundation's own queue: it holds only the identifier.
final class SharedItemIdentity: NSObject, AVPlayerPlaybackCoordinatorDelegate, Sendable {
    let identifier: String

    init(identifier: String) {
        self.identifier = identifier
    }

    func playbackCoordinator(_ coordinator: AVPlayerPlaybackCoordinator, identifierFor playerItem: AVPlayerItem)
        -> String
    {
        identifier
    }
}

/// B8-SP: the multiview's coordinator's commands, on AVFoundation's own queue, read into plain
/// values (`SharedCommand`) and handed to the main actor, where the controller applies them and
/// then lets the coordinator know.
final class MultiviewCommandRelay: NSObject, AVPlaybackCoordinatorPlaybackControlDelegate, Sendable {
    private let deliver: @Sendable (SharedCommand, CompletionBox) -> Void

    init(deliver: @escaping @Sendable (SharedCommand, CompletionBox) -> Void) {
        self.deliver = deliver
    }

    func playbackCoordinator(
        _ coordinator: AVDelegatingPlaybackCoordinator,
        didIssue playCommand: AVDelegatingPlaybackCoordinatorPlayCommand,
        completionHandler: @escaping () -> Void
    ) {
        let command = SharedCommand.play(
            item: playCommand.expectedCurrentItemIdentifier, at: playCommand.itemTime.seconds,
            rate: Double(playCommand.rate))
        deliver(command, CompletionBox(completionHandler))
    }

    func playbackCoordinator(
        _ coordinator: AVDelegatingPlaybackCoordinator,
        didIssue pauseCommand: AVDelegatingPlaybackCoordinatorPauseCommand, completionHandler: @escaping () -> Void
    ) {
        deliver(.pause(item: pauseCommand.expectedCurrentItemIdentifier), CompletionBox(completionHandler))
    }

    func playbackCoordinator(
        _ coordinator: AVDelegatingPlaybackCoordinator,
        didIssue seekCommand: AVDelegatingPlaybackCoordinatorSeekCommand,
        completionHandler: @escaping () -> Void
    ) {
        let command = SharedCommand.seek(
            item: seekCommand.expectedCurrentItemIdentifier, to: seekCommand.itemTime.seconds)
        deliver(command, CompletionBox(completionHandler))
    }

    func playbackCoordinator(
        _ coordinator: AVDelegatingPlaybackCoordinator,
        didIssue bufferingCommand: AVDelegatingPlaybackCoordinatorBufferingCommand,
        completionHandler: @escaping () -> Void
    ) {
        deliver(.buffering(item: bufferingCommand.expectedCurrentItemIdentifier), CompletionBox(completionHandler))
    }
}

/// Carries a coordinator's completion handler to the main actor. Unchecked so it compiles whether
/// or not the SDK marks the block Sendable; it is called once, on the main actor.
final class CompletionBox: @unchecked Sendable {
    private let handler: () -> Void

    init(_ handler: @escaping () -> Void) {
        self.handler = handler
    }

    func callAsFunction() {
        handler()
    }
}
