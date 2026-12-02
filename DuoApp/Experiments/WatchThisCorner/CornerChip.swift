import LiveTiming
import Multiview
import SwiftUI

// E26 Watch This Corner: its button in the multiview's top bar and its chip. Kept apart from
// `CornerController`, which has no SwiftUI.

/// "Watch This Corner" in the multiview's top bar, while `available`: opens the corner picker
/// (also while the cuts run, to change the corner). Its icon alone on the closed phone's narrow bar.
struct CornerButton: View {
    let corner: CornerController
    let iconOnly: Bool
    let onInteraction: @MainActor () -> Void

    var body: some View {
        if corner.available {
            Button {
                onInteraction()
                corner.picking = true
            } label: {
                if iconOnly {
                    Image(systemName: "scope")
                        .font(.footnote.bold())
                        .foregroundStyle(corner.corner == nil ? .white : Theme.accent)
                        .frame(width: 32, height: 32)
                        .videoGlass(in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                } else {
                    MultiviewChromeLabel(title: ExperimentText.title(.watchThisCorner), systemImage: "scope")
                }
            }
            .buttonStyle(.plain)
            .fixedSize()
            .accessibilityLabel(ExperimentText.title(.watchThisCorner))
            .accessibilityAddTraits(corner.corner != nil ? .isSelected : AccessibilityTraits())
        }
    }
}

/// While the cuts run, at the top of the multiview: the line ("HAM into Turn 3", or "Waiting for a
/// car at Turn 3"), "Only cars with an onboard playing" under it, and "Stop", which ends the cuts
/// and puts the tiles back in the order they had.
struct CornerChip: View {
    let corner: CornerController
    /// Room above it in the multiview's top stack.
    let topInset: CGFloat

    var body: some View {
        if let line = corner.line {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(line)
                        .font(.footnote.bold())
                        .fontWidth(.condensed)
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Text(CornerText.onboardsOnly)
                        .font(.caption2)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
                .accessibilityElement(children: .combine)
                Button {
                    corner.stop()
                } label: {
                    Text(CornerText.stop)
                        .font(.footnote.bold())
                        .fontWidth(.condensed)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, 16)
            .padding(.trailing, 4)
            .videoGlass(in: Capsule())
            .padding(.horizontal, 16)
            .padding(.top, topInset)
            .transition(.opacity)
        }
    }
}

extension View {
    /// While the cuts run (`running`), a change of `value` (the multiview's tile placement) moves
    /// the tiles at once, with no glide: the cut is instant, like a TV director's. Applied inside the
    /// placement's own `.animation`, so it takes that animation away. Stop's restore glides again.
    func cornerCutsInstant<V: Equatable>(_ running: Bool, value: V) -> some View {
        transaction(value: value) { transaction in
            if running { transaction.animation = nil }
        }
    }
}
