import F1TV
import LiveTiming
import SwiftUI

/// The picked circuit's races (spec feature 5): "Races at {circuit}", "{n} races since 1981", the
/// "Show results" switch, then every race since 1981, newest first. Each row: the year, the Grand
/// Prix's name that year, a small drawing of that year's layout, and "Watch" (its page) or "No
/// video on F1 TV" with nothing to tap; a spinner while its season is looked up, ⟳ when that failed.
/// "Then and Now" where the row has one. With "Show results" on, the winner, pole and fastest
/// lap; this season's races say "Show result" until tapped. F1DB's credit closes the list. No
/// pictures from F1 TV.
struct AtlasRaceList: View {
    let atlas: AtlasController
    let context: RoomContext

    /// The page a row opened ("Watch", or "Then and Now"'s newer race).
    @State private var opened: CatalogItem?

    var body: some View {
        @Bindable var atlas = atlas
        Group {
            if let circuit = atlas.selected {
                List {
                    Section {
                        Toggle(AtlasText.showResults, isOn: $atlas.showResults)
                            .tint(Theme.accent)
                            .frame(minHeight: 44)
                            .listRowBackground(Theme.surface)
                        ForEach(atlas.rows) { row in
                            AtlasRaceRow(atlas: atlas, row: row) { opened = $0 }
                                .listRowBackground(Theme.surface)
                        }
                    } header: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ClassicText.racesAt(circuit.circuit))
                                .rowTitle(.headline)
                                .textCase(nil)
                            Text(AtlasText.racesSince(atlas.rows.count))
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                                .textCase(nil)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(.isHeader)
                    } footer: {
                        // F1DB's drawings and results: its credit on every screen that shows them.
                        Text(ClassicText.credit)
                            .font(.caption2)
                            .foregroundStyle(Theme.textTertiary)
                            .textCase(nil)
                    }
                }
                .scrollContentBackground(.hidden)
                .navigationDestination(item: $opened) { item in
                    DetailView(item: item, context: context)
                }
            } else {
                Text(AtlasText.pickCircuit)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // Season look-ups start only while an Atlas screen shows (this page alone on the closed phone).
        .onAppear { atlas.shown() }
        .onDisappear { atlas.hidden() }
    }
}

/// One race: "1991", "Brazilian Grand Prix", its layout, the video's state, Then and Now, and its
/// result when asked.
private struct AtlasRaceRow: View {
    let atlas: AtlasController
    let row: AtlasRow
    let onOpen: @MainActor (CatalogItem) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(String(row.race.season))
                .rowTitle()
                .monospacedDigit()
                .frame(minWidth: 48, alignment: .leading)
            VStack(alignment: .leading, spacing: 6) {
                Text(row.race.grandPrix)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                result
                HStack(spacing: 8) {
                    video
                    if atlas.showsThenAndNow(row) {
                        Button {
                            if case .detail(let item) = atlas.thenAndNow(row) { onOpen(item) }
                        } label: {
                            Text(AtlasText.thenAndNow)
                                .font(.subheadline.bold())
                                .foregroundStyle(Theme.textPrimary)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            Spacer(minLength: 8)
            if let layout = row.layout {
                CircuitDrawing(points: layout.points, colour: Theme.textSecondary, lineWidth: 1.5)
                    .frame(width: 48, height: 36)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var video: some View {
        switch atlas.videoState(row) {
        case .watch(let item):
            Button {
                onOpen(item)
            } label: {
                Text(AtlasText.watch)
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.accent)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
        case .noVideo:
            Text(AtlasText.noVideo)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .frame(minHeight: 44)
        case .checking:
            ProgressView()
                .frame(minHeight: 44)
        case .failed:
            Button {
                atlas.retry(season: row.race.season)
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.textSecondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Try again")
        }
    }

    @ViewBuilder
    private var result: some View {
        switch atlas.result(for: row) {
        case .hidden:
            EmptyView()
        case .tapToShow:
            Button {
                atlas.reveal(row)
            } label: {
                Text(ClassicText.showResult)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
        case .lines(let lines):
            VStack(alignment: .leading, spacing: 2) {
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }
}
