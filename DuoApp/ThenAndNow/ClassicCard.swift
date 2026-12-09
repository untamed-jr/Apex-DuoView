import LiveTiming
import SwiftUI

/// The classic as a card, in place of its picture (Q9's fallback): the circuit as it was drawn
/// that year, and why there is no picture: "No video on F1 TV", or "F1 TV won't play two races at
/// once on this account" after a refusal. A protected classic (F16) has neither line. The Then
/// strip, "Show result" and the rest of the pane sit under it as they do under the picture.
struct ClassicCard: View {
    let thenAndNow: ThenAndNowController
    let refused: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .fill(Theme.raised)
            VStack(spacing: 10) {
                if let layout = thenAndNow.pickedLayout {
                    ClassicLayoutDrawing(points: layout.points)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Spacer(minLength: 0)
                }
                if let line = reason {
                    Text(line)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 12)
                }
            }
            .padding(.vertical, 12)
        }
        .accessibilityElement(children: .combine)
    }

    /// Why there is no picture; nil for a protected classic (F16), which says nothing more.
    private var reason: String? {
        if refused { return ClassicText.refused }
        if !thenAndNow.pickedHasVideo { return ClassicText.noVideo }
        return nil
    }
}

/// A circuit as F1DB drew it: one line through its normalised points (the larger side spans 0…1,
/// y down, as in the SVG), fitted to the view and centred. Decorative for VoiceOver.
struct ClassicLayoutDrawing: View {
    let points: [TrackPoint]
    var lineWidth: CGFloat = 3

    var body: some View {
        let shape = self.points
        let width = self.lineWidth
        Canvas { context, size in
            guard let path = ClassicDrawing.path(shape, in: size, inset: width) else { return }
            context.stroke(
                path, with: .color(Theme.textPrimary),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}

/// The drawing's path. Plain values in, no actor (as `MapDrawing`).
enum ClassicDrawing {
    /// The points scaled to fit `size` (less `inset` all round), keeping their shape, centred.
    /// nil with fewer than two points or no room.
    static func path(_ points: [TrackPoint], in size: CGSize, inset: CGFloat) -> Path? {
        guard points.count >= 2 else { return nil }
        let xs = points.map(\.x)
        let ys = points.map(\.y)
        guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else { return nil }
        let spanX = max(maxX - minX, 0.000_001)
        let spanY = max(maxY - minY, 0.000_001)
        let width = Double(size.width - 2 * inset)
        let height = Double(size.height - 2 * inset)
        guard width > 0, height > 0 else { return nil }
        let scale = min(width / spanX, height / spanY)
        let offsetX = Double(inset) + (width - spanX * scale) / 2
        let offsetY = Double(inset) + (height - spanY * scale) / 2
        var path = Path()
        for (index, point) in points.enumerated() {
            let p = CGPoint(x: offsetX + (point.x - minX) * scale, y: offsetY + (point.y - minY) * scale)
            if index == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }
}
