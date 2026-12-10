import SwiftUI

/// Apex DuoView on Apple Watch (B8-WCH): the flags the iPhone sends when the picture reaches them,
/// full screen for 5 seconds with a haptic, and the session and the picture's lap between them.
/// It shows only what the phone sends: nothing ahead of the picture.
@main
struct DuoWatchApp: App {
    @State private var model = WatchModel()

    var body: some Scene {
        WindowGroup {
            WatchRootView(model: model)
                .task { model.start() }
        }
    }
}
