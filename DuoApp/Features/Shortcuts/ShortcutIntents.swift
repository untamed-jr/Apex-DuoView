import AppIntents
import Foundation
import Multiview

// B8-AI Siri and Shortcuts: the App Intents and the App Shortcuts that put them in Siri, Spotlight,
// the Shortcuts app and the Action button as soon as the app is installed (`DuoShortcuts`, the
// app's one `AppShortcutsProvider`). Titles, descriptions and phrases are string literals: the
// build reads them from the source. What each intent does is `ShortcutsController`'s; what it says
// is `ShortcutText`'s, never a session's title, a position or anything past the picture.
//
// The four that open something start in the background (`[.background, .foreground(.dynamic)]`):
// with the switch off they answer from there and the app never comes forward; with it on they ask
// to continue in the foreground first (`ShortcutsController.performInForeground`).

/// "Open the multiview": the latest live session, else the latest replay.
struct OpenMultiviewIntent: AppIntent {
    static let title: LocalizedStringResource = "Open the multiview"
    static let description: IntentDescription? = IntentDescription(
        "Opens the latest live session in multiview, or the latest replay when nothing is live.")
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let said = try await ShortcutsController.performInForeground(self, .openMultiview)
        return .result(dialog: "\(said)")
    }
}

/// "Watch <driver>'s onboard": a driver from the current session's driver list.
struct WatchOnboardIntent: AppIntent {
    static let title: LocalizedStringResource = "Watch a driver's onboard"
    static let description: IntentDescription? = IntentDescription(
        "Shows a driver's onboard camera in the session you're watching, or in the latest session.")
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]

    @Parameter(title: "Driver", requestValueDialog: "Which driver?")
    var driver: DriverEntity

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let said = try await ShortcutsController.performInForeground(self, .watchOnboard(driver.id))
        return .result(dialog: "\(said)")
    }
}

/// "Open the Kitchen Board": over the player, else by itself on the live session, else the lamp.
struct OpenKitchenBoardIntent: AppIntent {
    static let title: LocalizedStringResource = "Open the Kitchen Board"
    static let description: IntentDescription? = IntentDescription(
        "Opens the Kitchen Board, in step with what you're watching or on the live session.")
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let said = try await ShortcutsController.performInForeground(self, .openBoard)
        return .result(dialog: "\(said)")
    }
}

/// "Show the next session": the Calendar, on the weekend under way or the next.
struct ShowNextSessionIntent: AppIntent {
    static let title: LocalizedStringResource = "Show the next session"
    static let description: IntentDescription? = IntentDescription(
        "Opens the calendar on the weekend under way or the next one.")
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let said = try await ShortcutsController.performInForeground(self, .showNextSession)
        return .result(dialog: "\(said)")
    }
}

/// A driver Siri can be asked for, from the kept driver list (`ShortcutsController.keptDrivers`):
/// the number and the name only.
struct DriverEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Driver"
    static let defaultQuery = DriverQuery()

    /// The racing number.
    let id: String
    let name: String

    init(_ driver: ShortcutDriver) {
        id = driver.number
        name = driver.name
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "Car \(id)")
    }
}

struct DriverQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [DriverEntity] {
        let drivers = ShortcutsController.keptDrivers()
        return identifiers.compactMap { id in drivers.first { $0.number == id }.map(DriverEntity.init) }
    }

    func entities(matching string: String) async throws -> [DriverEntity] {
        ShortcutPlan.match(string, in: ShortcutsController.keptDrivers()).map(DriverEntity.init)
    }

    func suggestedEntities() async throws -> [DriverEntity] {
        ShortcutsController.keptDrivers().map(DriverEntity.init)
    }
}

/// The app's App Shortcuts: each phrase names the app, as Siri needs.
struct DuoShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenMultiviewIntent(),
            phrases: [
                "Open the multiview in \(.applicationName)",
                "Watch the multiview in \(.applicationName)",
                "Open \(.applicationName) multiview",
            ],
            shortTitle: "Multiview",
            systemImageName: "rectangle.split.2x2")
        AppShortcut(
            intent: WatchOnboardIntent(),
            phrases: [
                "Watch \(\.$driver)'s onboard in \(.applicationName)",
                "Show \(\.$driver)'s onboard in \(.applicationName)",
                "Watch an onboard in \(.applicationName)",
            ],
            shortTitle: "Onboard",
            systemImageName: "video")
        AppShortcut(
            intent: OpenKitchenBoardIntent(),
            phrases: [
                "Open the Kitchen Board in \(.applicationName)",
                "Show the Kitchen Board in \(.applicationName)",
            ],
            shortTitle: "Kitchen Board",
            systemImageName: "list.number")
        AppShortcut(
            intent: ShowNextSessionIntent(),
            phrases: [
                "Show the next session in \(.applicationName)",
                "Open the calendar in \(.applicationName)",
            ],
            shortTitle: "Next session",
            systemImageName: "calendar")
        AppShortcut(
            intent: MarkMomentIntent(),
            phrases: [
                "Mark a moment in \(.applicationName)",
                "Mark this moment in \(.applicationName)",
            ],
            shortTitle: "Mark a moment",
            systemImageName: "bookmark")
    }

    static let shortcutTileColor: ShortcutTileColor = .red
}
