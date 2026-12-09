import LiveTiming
import SwiftUI

/// The Atlas's circuits (spec feature 5, Q9): a search field, then a section per country (A-Z)
/// with a tile per circuit, its drawing and its name, in the app's colours. A circuit without a
/// drawing is a plain row in its section. "Pick a circuit" until one is picked; the picked one has
/// a red edge. F1DB's credit closes the page. No pictures from F1 TV.
struct CircuitGrid: View {
    let atlas: AtlasController
    let onPick: @MainActor (AtlasCircuit) -> Void

    private static let columns = [GridItem(.adaptive(minimum: 116), spacing: 12)]

    var body: some View {
        @Bindable var atlas = atlas
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                if atlas.selected == nil {
                    Text(AtlasText.pickCircuit)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                ForEach(atlas.countries) { country in
                    section(country)
                }
                Text(ClassicText.credit)
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding()
        }
        .searchable(text: $atlas.query)
    }

    private func section(_ country: AtlasCountry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(country.name)
                .sectionLabel()
                .accessibilityAddTraits(.isHeader)
            let drawn = country.circuits.filter { $0.drawing != nil }
            if !drawn.isEmpty {
                LazyVGrid(columns: Self.columns, spacing: 12) {
                    ForEach(drawn) { circuit in
                        CircuitTile(circuit: circuit, picked: circuit.id == atlas.selected?.id) { onPick(circuit) }
                    }
                }
            }
            ForEach(country.circuits.filter { $0.drawing == nil }) { circuit in
                CircuitPlainRow(circuit: circuit, picked: circuit.id == atlas.selected?.id) { onPick(circuit) }
            }
        }
    }
}

/// A circuit's tile: its newest drawing over its name.
private struct CircuitTile: View {
    let circuit: AtlasCircuit
    let picked: Bool
    let onPick: @MainActor () -> Void

    var body: some View {
        Button {
            onPick()
        } label: {
            VStack(spacing: 8) {
                if let drawing = circuit.drawing {
                    CircuitDrawing(points: drawing.points, colour: picked ? Theme.accent : Theme.textPrimary)
                        .frame(height: 72)
                }
                Text(circuit.circuit.name)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous).fill(Theme.surface))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(picked ? Theme.accent : Theme.hairline, lineWidth: picked ? 2 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(picked ? .isSelected : [])
    }
}

/// A circuit F1DB has no drawing of: its name as a row.
private struct CircuitPlainRow: View {
    let circuit: AtlasCircuit
    let picked: Bool
    let onPick: @MainActor () -> Void

    var body: some View {
        Button {
            onPick()
        } label: {
            HStack(spacing: 12) {
                Capsule()
                    .fill(picked ? Theme.accent : Color.clear)
                    .frame(width: 3)
                Text(circuit.circuit.name)
                    .rowTitle()
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.textTertiary)
            }
            .padding(.vertical, 12)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(picked ? .isSelected : [])
    }
}
