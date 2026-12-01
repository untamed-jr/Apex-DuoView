import F1TV
import SwiftUI

/// Where a tile leads.
enum Route: Hashable {
    case detail(CatalogItem)
    case collection(pageId: Int, title: String)
    case season(Int)
    case weekend(Meeting)
    /// The season calendar, on a weekend (by its key) or on the one under way or next (nil).
    case calendar(focus: String?)
    /// Archive › Atlas: the race history by circuit.
    case atlas

    static func forItem(_ item: CatalogItem) -> Route {
        if let pageId = item.pageId { return .collection(pageId: pageId, title: item.title) }
        return .detail(item)
    }
}

/// The three rooms, for the tab bar's selection (a reminder's tap shows Race Weekend).
enum RoomTab: Hashable {
    case raceWeekend, paddock, archive
}

/// What every room needs from the root: the model and the actions only the root can do.
@MainActor
struct RoomContext {
    let model: AppModel
    /// Plays one feed of a session, full screen; `true` starts a live session from its start.
    let onPlay: @MainActor (CatalogItem, Channel, Bool) -> Void
    let onSignIn: @MainActor () -> Void
    let onSettings: @MainActor () -> Void

    var isSignedIn: Bool {
        if case .signedIn = model.auth { return true }
        return false
    }
}

extension View {
    /// Settings (and Sign in, while signed out) buttons, plus the destinations every room shares.
    func roomChrome(_ context: RoomContext) -> some View {
        toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !context.isSignedIn {
                    Button("Sign in") { context.onSignIn() }
                }
                Button {
                    context.onSettings()
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
            }
        }
        .navigationDestination(for: Route.self) { route in
            switch route {
            case .detail(let item):
                DetailView(item: item, context: context)
            case .collection(let pageId, let title):
                CollectionView(pageId: pageId, title: title, context: context)
            case .season(let year):
                SeasonView(season: year, context: context)
            case .weekend(let meeting):
                WeekendView(meeting: meeting, context: context)
            case .calendar(let focus):
                CalendarView(context: context, focus: focus)
            case .atlas:
                AtlasView(context: context)
            }
        }
    }
}
