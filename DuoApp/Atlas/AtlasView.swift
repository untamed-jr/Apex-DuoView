import F1TV
import LiveTiming
import SwiftUI

/// Archive › Atlas (spec feature 5). Open flat or like a book, the circuits are on the left screen
/// and the picked circuit's races on the right; nothing crosses the fold. Closed, and on other
/// iPhones, the circuits, then the races as a page of their own. Until the race history is read, a
/// spinner; without it, "Races by Grand Prix": F1 TV's most watched races by Grand Prix name, as
/// text rows. Nothing is asked of F1 TV until this shows.
struct AtlasView: View {
    let context: RoomContext

    @Environment(FoldState.self) private var fold
    /// Closed (or another iPhone): the races' page is pushed.
    @State private var racesShown = false

    /// Each side of the fold needs this much room for the two-screen layout.
    private static let minimumPaneWidth: CGFloat = 280

    private var atlas: AtlasController { context.model.atlas }

    var body: some View {
        content
            .themedBackground()
            .navigationTitle(atlas.isFallback ? AtlasText.byGrandPrix : AtlasText.title)
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $racesShown) {
                AtlasRaceList(atlas: atlas, context: context)
                    .themedBackground()
                    .navigationTitle(atlas.selected?.circuit.name ?? AtlasText.title)
                    .navigationBarTitleDisplayMode(.inline)
            }
            .task(id: atlas.historyRead) {
                atlas.appear()
                await atlas.loadFallbackIfNeeded()
            }
    }

    @ViewBuilder
    private var content: some View {
        if !atlas.historyRead {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if atlas.isFallback {
            AtlasFallbackList(atlas: atlas)
        } else {
            GeometryReader { proxy in
                if let split = split(proxy.frame(in: .global)) {
                    HStack(spacing: 0) {
                        CircuitGrid(atlas: atlas) { atlas.select($0) }
                            .frame(width: split.left)
                        Color.clear
                            .frame(width: split.gap)
                        AtlasRaceList(atlas: atlas, context: context)
                            .frame(width: split.right)
                    }
                } else {
                    CircuitGrid(atlas: atlas) { circuit in
                        atlas.select(circuit)
                        racesShown = true
                    }
                }
            }
        }
    }

    // MARK: Two screens

    private struct Split {
        var left: CGFloat
        var gap: CGFloat
        var right: CGFloat
    }

    /// Book or flat with an upright fold that leaves room on both sides: the widths to its left,
    /// of the fold, and to its right, in this view's frame (`frame` and the fold are both in
    /// full-screen coordinates), as the Calendar splits.
    private func split(_ frame: CGRect) -> Split? {
        guard fold.posture == .book || fold.posture == .flat, let foldFrame = fold.foldFrame,
              foldFrame.height > foldFrame.width else { return nil }
        let left = foldFrame.minX - frame.minX
        let right = frame.maxX - foldFrame.maxX
        guard left >= Self.minimumPaneWidth, right >= Self.minimumPaneWidth else { return nil }
        return Split(left: left, gap: foldFrame.width, right: right)
    }
}

/// "Races by Grand Prix": without the race history, F1 TV's most watched races grouped by Grand
/// Prix name (A-Z), each newest first, as text rows that open the race's page. No pictures.
private struct AtlasFallbackList: View {
    let atlas: AtlasController

    var body: some View {
        if let groups = atlas.fallback {
            List {
                ForEach(groups, id: \.grandPrix) { group in
                    Section {
                        ForEach(group.items) { item in
                            NavigationLink(value: Route.detail(item)) {
                                HStack(spacing: 12) {
                                    Text(item.year.map { String($0) } ?? "")
                                        .rowTitle()
                                        .monospacedDigit()
                                        .frame(minWidth: 48, alignment: .leading)
                                    Text(item.title)
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textPrimary)
                                        .lineLimit(2)
                                }
                                .frame(minHeight: 44)
                            }
                            .listRowBackground(Theme.surface)
                        }
                    } header: {
                        Text(group.grandPrix)
                            .sectionLabel()
                            .accessibilityAddTraits(.isHeader)
                    }
                }
            }
            .scrollContentBackground(.hidden)
        } else if let message = atlas.fallbackError {
            LoadFailedView(message: message) {
                Task { await atlas.loadFallbackIfNeeded() }
            }
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
