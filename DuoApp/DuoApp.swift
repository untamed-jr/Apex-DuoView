import F1TV
import SwiftUI

@main
struct DuoApp: App {
    @State private var model = AppModel()
    /// The opening plays once per launch, over the app (which starts loading underneath).
    @State private var openingDone = false
    /// The welcome tour shows once, on the first launch (Settings › Help plays it again).
    @AppStorage("welcomeTourSeen") private var tourSeen = false

    init() {
        AppTips.configure()
    }
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .preferredColorScheme(.dark)
                .tint(Theme.textPrimary)
                .foregroundStyle(Theme.textPrimary)
                .task {
                    await model.restore()
                    // Once F1 TV is prepared: the calendar, and what hangs on it.
                    await model.calendar.refresh()
                }
                .onChange(of: scenePhase) { _, phase in
                    // Transcripts only while radio is on screen: not in the background (picture in
                    // picture, audio).
                    model.radio.setAppActive(phase != .background)
                    // The Kitchen Board's timing reader and the screen's stay-awake: let go in the
                    // background, taken up again on activation.
                    if phase == .background {
                        model.standing.setAppActive(false)
                    } else if phase == .active {
                        model.standing.setAppActive(true)
                    }
                    // The Island Flag Ring: asked for in the front, kept on leaving.
                    model.island.appPhase(phase, watching: model.watchingSession)
                    // The recap: a close in the background waits for the front (30 min at most).
                    model.recap.appPhase(phase, watching: model.watchingSession)
                    guard phase == .active else { return }
                    Task { await model.revalidate() }
                    Task { await model.calendar.refresh() }
                }
                // A player opening or closing (picture in picture counts as watching): closing ends
                // the Island's activity at once, and the recap's cards and loop.
                .onChange(of: model.watchingSession, initial: true) { _, watching in
                    model.island.appPhase(scenePhase, watching: watching)
                    model.recap.appPhase(scenePhase, watching: watching)
                }
                // Under the opening, so the opening fades out onto the tour's first card.
                .overlay {
                    if !tourSeen {
                        WelcomeTourView { withAnimation(.easeOut(duration: 0.3)) { tourSeen = true } }
                            .transition(.opacity)
                    }
                }
                .overlay {
                    if !openingDone {
                        OpeningView { openingDone = true }
                            .preferredColorScheme(.dark)
                    }
                }
        }
    }
}
