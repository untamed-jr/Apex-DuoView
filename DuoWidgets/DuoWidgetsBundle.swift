import SwiftUI
import WidgetKit

/// The widget extension: the Island Flag Ring's Live Activity and the countdown widget.
@main
struct DuoWidgetsBundle: WidgetBundle {
    var body: some Widget {
        FlagRingLiveActivity()
        CountdownWidget()
    }
}
