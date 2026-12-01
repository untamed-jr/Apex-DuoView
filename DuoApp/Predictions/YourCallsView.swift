import LiveTiming
import SwiftUI

/// Settings › Predictions › "Your calls": per season, newest first, the season's "{n} points", then
/// each race's card with its points and "Replay" for a card made on a replay. Points are the
/// settled ones (`PredictionCard.settled`): only answers the picture reached while the pad or its
/// sheet showed, kept after a rewind. Read from this iPhone's storage when the page opens.
struct YourCallsView: View {
    let predictions: PredictionController

    @State private var seasons: [Season] = []

    private struct Season: Identifiable {
        let year: Int
        let points: Int
        let cards: [PredictionCard]
        var id: Int { year }
    }

    var body: some View {
        List {
            ForEach(seasons) { season in
                Section {
                    ForEach(season.cards, id: \.sessionKey) { card in
                        row(card)
                    }
                } header: {
                    HStack {
                        Text(String(season.year)).sectionLabel()
                        Spacer()
                        Text(PredictionText.points(season.points))
                            .font(.footnote.bold().monospacedDigit())
                            .foregroundStyle(Theme.textPrimary)
                            .textCase(nil)
                    }
                    .accessibilityElement(children: .combine)
                }
                .listRowBackground(Theme.surface)
            }
        }
        .scrollContentBackground(.hidden)
        .themedBackground()
        .safeAreaInset(edge: .bottom) {
            Text(PredictionText.staysOnPhone)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .padding(.vertical, 8)
        }
        .navigationTitle(PredictionText.yourCalls)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { load() }
    }

    private func row(_ card: PredictionCard) -> some View {
        HStack(spacing: 8) {
            Text(card.title.isEmpty ? card.sessionKey : card.title)
                .rowTitle(.subheadline)
                .lineLimit(2)
            Spacer(minLength: 8)
            if card.isReplay {
                Text(PredictionText.replay)
                    .font(.caption.bold())
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.raised, in: Capsule())
            }
            Text(PredictionText.points(card.settled.values.reduce(0, +)))
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(Theme.textPrimary)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }

    /// The season totals, from every card on this iPhone (`Predictions.seasonTotals`, newest
    /// season first; a card with no season is left out), newest card first within a season.
    private func load() {
        seasons = Predictions.seasonTotals(predictions.allCards()).map {
            Season(year: $0.season, points: $0.points, cards: Array($0.cards.reversed()))
        }
    }
}
