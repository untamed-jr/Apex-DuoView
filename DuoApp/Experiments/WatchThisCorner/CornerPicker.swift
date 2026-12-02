import LiveTiming
import SwiftUI

/// E26 Watch This Corner's "Pick a corner": the circuit's corners as "Turn {n}{letter}", the default
/// first (the one remembered for this circuit, else Turn 1), the one being watched ticked. A pick
/// starts the cuts (or moves them to that corner) and closes the sheet. When the session no
/// longer has what the cuts need, it says so instead.
struct CornerPicker: View {
    let corner: CornerController

    private struct Row: Identifiable {
        let id: CornerChoice
        let corner: Corner
    }

    var body: some View {
        NavigationStack {
            List {
                if corner.available {
                    Section {
                        ForEach(corner.choices.map { Row(id: CornerChoice($0), corner: $0) }) { row in
                            Button {
                                corner.start(row.corner)
                                corner.picking = false
                            } label: {
                                HStack {
                                    Text(CornerText.turn(row.id))
                                        .foregroundStyle(Theme.textPrimary)
                                    Spacer(minLength: 8)
                                    if let watched = corner.corner, CornerChoice(watched) == row.id {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Theme.accent)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    } footer: {
                        Text(CornerText.onboardsOnly)
                    }
                    .listRowBackground(Theme.surface)
                } else {
                    Section {
                        Text(CornerText.notAvailable)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .listRowBackground(Theme.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .themedBackground()
            .navigationTitle(CornerText.pickCorner)
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }
}

extension View {
    /// E26 Watch This Corner's picker, as a sheet while `corner.picking`; nothing with nil.
    func cornerPickerSheet(_ corner: CornerController?) -> some View {
        modifier(CornerPickerSheet(corner: corner))
    }
}

private struct CornerPickerSheet: ViewModifier {
    let corner: CornerController?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let corner {
            let shown = corner.picking
            content.sheet(isPresented: Binding(
                get: { shown },
                set: { presented in
                    if !presented { corner.picking = false }
                })
            ) {
                CornerPicker(corner: corner)
            }
        } else {
            content
        }
    }
}
