import LiveTiming
import SwiftUI

/// Then and Now's list (a sheet): "Races at {circuit}", newest first, without the session's own
/// race. Each row: the year, the Grand Prix's name then, and "Watch" or "No video on F1 TV"; a
/// spinner while its season is checked on F1 TV. The default pick (the one last picked here, else
/// the most watched, else the oldest F1 TV has) is marked once every season is checked, and the
/// list scrolls to it. A row without a video opens the classic's card. A row whose season couldn't
/// be looked up (offline) shows ⟳ instead, and a tap looks it up again.
struct ClassicListView: View {
    let thenAndNow: ThenAndNowController

    var body: some View {
        NavigationStack {
            ScrollViewReader { reader in
                List {
                    ForEach(thenAndNow.rows) { row in
                        ClassicRowView(row: row, isDefault: row.id == thenAndNow.defaultRaceId) {
                            if row.failed {
                                thenAndNow.retrySeason(row.race.season)
                            } else {
                                thenAndNow.pick(row.race)
                            }
                        }
                        .id(row.id)
                        .listRowBackground(Theme.surface)
                    }
                }
                .scrollContentBackground(.hidden)
                .themedBackground()
                .onChange(of: thenAndNow.defaultRaceId) { _, id in
                    guard let id else { return }
                    withAnimation { reader.scrollTo(id, anchor: .center) }
                }
            }
            .navigationTitle(thenAndNow.circuit.map(ClassicText.racesAt) ?? ClassicText.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        thenAndNow.close()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }
            }
        }
    }
}

/// One race: "1991", "Brazilian Grand Prix", then "Watch", "No video on F1 TV", a spinner, or ⟳
/// ("Try again") when its season couldn't be looked up.
private struct ClassicRowView: View {
    let row: ThenAndNowController.ClassicRow
    let isDefault: Bool
    let onPick: @MainActor () -> Void

    var body: some View {
        Button {
            onPick()
        } label: {
            HStack(spacing: 12) {
                Text(String(row.race.season))
                    .rowTitle()
                    .monospacedDigit()
                    .frame(minWidth: 48, alignment: .leading)
                Text(row.race.grandPrix)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                Spacer(minLength: 8)
                if !row.checked {
                    ProgressView()
                } else if row.failed {
                    Image(systemName: "arrow.clockwise")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityLabel("Try again")
                } else if row.video != nil {
                    Text(ClassicText.watch)
                        .font(.subheadline.bold())
                        .foregroundStyle(isDefault ? Theme.accent : Theme.textPrimary)
                } else {
                    Text(ClassicText.noVideo)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Until its season is checked, it isn't known whether F1 TV has it.
        .disabled(!row.checked)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isDefault ? .isSelected : AccessibilityTraits())
    }
}
