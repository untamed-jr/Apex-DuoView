import AppIntents
import Foundation
import Multiview

/// B8-AI with B8-MOM: "Mark a moment" marks the picture's time in the session that plays, as the
/// multiview's "Mark this moment" does (`MomentsController.mark`). It runs without bringing the
/// app forward (the Action button while watching, picture in picture). It says only that the
/// moment was marked, never its lap or time.
///
/// Removed before B8-MOM: this file and its entry in `DuoShortcuts` are B8-AI's last commit.
struct MarkMomentIntent: AppIntent {
    static let title: LocalizedStringResource = "Mark a moment"
    static let description: IntentDescription? = IntentDescription(
        "Keeps the moment you're watching in My moments, to jump back to later.")
    static let supportedModes: IntentModes = .background

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        .result(dialog: "\(await Self.mark())")
    }

    @MainActor
    static func mark() async -> String {
        guard let shortcuts = await ShortcutsController.waitForCurrent() else { return ShortcutText.nothingPlaying }
        guard shortcuts.gate.isOn(.shortcuts) else { return ShortcutText.off }
        guard let moments = MomentsController.current, moments.isOn else { return ShortcutText.momentsOff }
        switch moments.mark() {
        case .marked: return ShortcutText.marked
        case .off: return ShortcutText.momentsOff
        case .nothingPlaying: return ShortcutText.nothingPlaying
        case .notYet: return ShortcutText.cannotMark
        case .full: return ShortcutText.momentsFull
        }
    }
}
