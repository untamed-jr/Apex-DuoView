import Multiview
import SwiftUI

/// E12 Race Table: both halves' strips over the multiview's tiles, and the controller's tick
/// while they show (its task ends with them, so nothing runs while the table isn't up).
struct RaceTableOverlays: View {
    let table: RaceTableHalves
    let controller: RaceTableController

    var body: some View {
        ZStack(alignment: .topLeading) {
            RaceTableHalfOverlay(half: table.left, slot: table.leftSlot, controller: controller)
            RaceTableHalfOverlay(half: table.right, slot: table.rightSlot, controller: controller)
        }
        .task(id: [table.leftSlot, table.rightSlot]) {
            await controller.run(left: table.leftSlot, right: table.rightSlot)
        }
    }
}

/// One half's strip, under its tile in the half's upright space and turned with it, so it reads
/// the right way up from that half's end of the table:
/// ```
/// ┌──────────────────────── strip ────────────────────────┐
/// │ ▌HAM P4 · 1.2 to NOR     [⟳ Change car] [◀) Sound here] │
/// └───────────────────────────────────────────────────────┘
/// ```
/// Only the strip itself is laid out and turned (drawn at its upright size about the centre of
/// its place on the screen, then turned a quarter): the tile above it keeps its own touches, and
/// the buttons' touch areas turn with them. Both buttons are at least 44 pt each way.
struct RaceTableHalfOverlay: View {
    let half: TableHalf
    let slot: Int
    let controller: RaceTableController

    var body: some View {
        let upright = half.strip
        let onScreen = half.toScreen(upright)
        DataRegionFrame {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(Theme.teamColour(controller.teamColour(slot: slot)))
                    .frame(width: 4, height: 28)
                    .accessibilityHidden(true)
                Text(controller.strip(slot: slot))
                    .font(.title3.weight(.bold).monospacedDigit())
                    .fontWidth(.condensed)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    controller.changeCar(slot: slot)
                } label: {
                    Label(RaceTableText.changeCar, systemImage: "arrow.triangle.2.circlepath")
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.glass)
                Button {
                    controller.soundHere(slot: slot)
                } label: {
                    Label(RaceTableText.soundHere,
                          systemImage: controller.hasSound(slot: slot) ? "speaker.wave.2.fill" : "speaker.slash")
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.glass)
                .accessibilityAddTraits(controller.hasSound(slot: slot) ? .isSelected : AccessibilityTraits())
            }
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: upright.width, height: upright.height)
        .rotationEffect(.degrees(90 * Double(half.quarterTurns)))
        .position(x: onScreen.midX, y: onScreen.midY)
        .accessibilityElement(children: .contain)
    }
}
