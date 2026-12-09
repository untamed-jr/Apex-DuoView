import LiveTiming
import SwiftUI

/// A circuit as F1DB drew it: one closed line through its normalised points, scaled to fit with
/// its shape kept and centred (`ClassicDrawing.path`), in the app's colours. Decorative for
/// VoiceOver: the circuit's name is said beside it.
struct CircuitDrawing: View {
    let points: [TrackPoint]
    var colour: Color = Theme.textPrimary
    var lineWidth: CGFloat = 2

    var body: some View {
        let shape = self.points
        let colour = self.colour
        let width = self.lineWidth
        Canvas { context, size in
            guard let path = ClassicDrawing.path(shape, in: size, inset: width) else { return }
            context.stroke(
                path, with: .color(colour),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}
