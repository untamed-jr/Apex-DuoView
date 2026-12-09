import LiveTiming
import SwiftUI

/// The Prediction Pad's car grid: every car's code in its team colour, in tower order (before the
/// start, the starting grid), each cell at least 44 × 44 pt. The picked car is lit; for the podium,
/// each car already picked carries its place (1, 2, 3).
struct CallGrid: View {
    let cars: [PadCar]
    /// The cars picked, lit.
    var selected: Set<String> = []
    /// A place shown on a car (the podium being picked).
    var places: [String: Int] = [:]
    let onPick: @MainActor (String) -> Void

    /// The narrowest cell: a code at the default size with room, never under 44 pt.
    static let cellWidth: CGFloat = 52

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: Self.cellWidth), spacing: 6)], spacing: 6) {
            ForEach(cars, id: \.number) { car in
                let lit = selected.contains(car.number) || places[car.number] != nil
                Button {
                    onPick(car.number)
                } label: {
                    VStack(spacing: 3) {
                        Text(car.tla)
                            .font(.subheadline.bold())
                            .fontWidth(.condensed)
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Capsule()
                            .fill(Theme.teamColour(car.teamColour))
                            .frame(height: 3)
                            .padding(.horizontal, 8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(
                        lit ? Theme.teamColour(car.teamColour).opacity(0.35) : Theme.raised,
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                    )
                    .overlay(alignment: .topTrailing) {
                        if let place = places[car.number] {
                            Text("\(place)")
                                .font(.caption2.bold().monospacedDigit())
                                .foregroundStyle(Theme.textPrimary)
                                .padding(.top, 2)
                                .padding(.trailing, 4)
                                .accessibilityHidden(true)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(car.tla)
                .accessibilityValue(places[car.number].map { "\($0)" } ?? "")
                .accessibilityAddTraits(lit ? .isSelected : AccessibilityTraits())
            }
        }
    }
}

/// "{CODE} finishes": the places 1 to the field's size, then "Out", each at least 44 × 44 pt.
struct FinishGrid: View {
    /// How many cars are in the race.
    let field: Int
    /// The place picked (nil inside: "Out"); nil when nothing is picked.
    var selected: Int??
    let onPick: @MainActor (Int?) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: CallGrid.cellWidth), spacing: 6)], spacing: 6) {
            ForEach(1...max(field, 1), id: \.self) { place in
                cell(
                    Text("\(place)").font(.subheadline.bold().monospacedDigit()), lit: selected == .some(place),
                    label: "\(place)"
                ) { onPick(place) }
            }
            cell(
                Text(PredictionText.out).font(.subheadline.bold()).fontWidth(.condensed),
                lit: selected == .some(nil), label: PredictionText.out
            ) { onPick(nil) }
        }
    }

    private func cell(_ text: Text, lit: Bool, label: String, action: @escaping @MainActor () -> Void) -> some View {
        Button(action: action) {
            text
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(
                    lit ? Theme.accent.opacity(0.35) : Theme.raised,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(lit ? .isSelected : AccessibilityTraits())
    }
}

/// "Yes" and "No", side by side, each at least 44 pt tall.
struct YesNoPicker: View {
    /// The answer picked; nil when nothing is.
    var selected: Bool?
    let onPick: @MainActor (Bool) -> Void

    var body: some View {
        HStack(spacing: 6) {
            option(PredictionText.yes, value: true)
            option(PredictionText.no, value: false)
        }
    }

    private func option(_ title: String, value: Bool) -> some View {
        let lit = selected == value
        return Button {
            onPick(value)
        } label: {
            Text(title)
                .font(.subheadline.bold())
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(
                    lit ? Theme.accent.opacity(0.35) : Theme.raised,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(lit ? .isSelected : AccessibilityTraits())
    }
}
