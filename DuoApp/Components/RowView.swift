import F1TV
import SwiftUI

/// A titled, horizontally scrolling row of tiles.
struct RowView: View {
    let title: String
    let items: [CatalogItem]
    var style: TileStyle = .wide
    let now: Date

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .sectionLabel()
                    .padding(.horizontal)
                    .accessibilityAddTraits(.isHeader)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 12) {
                        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                            TileView(item: item, style: style, now: now)
                        }
                    }
                }
                .tileRowMargins()
            }
        }
    }
}

extension View {
    /// A room's horizontal row of tiles (a `ScrollView(.horizontal)`): the side margins as the
    /// scroll view's content margins, and the row drawn only inside the room's safe area.
    ///
    /// Where the system keeps a strip of the screen for its own chrome (the Duo's floating tab
    /// rail and toolbar buttons at the trailing edge, phone shots of build 45), a horizontal
    /// scroll view draws its tiles on into that strip, under the controls, while the rest of the
    /// page stops at it; at rest a row's second tile sat under the rail and the gear. Clipped to
    /// its own frame, the row stops where the page does: a tile peeks at the edge of the safe
    /// area, never under a control (nor taking a tap there: the touch area is clipped too), and
    /// the scroll view's own safe-area inset plus the margin still lets the last tile scroll
    /// fully into view.
    /// The margin is the 16 pt the rows had from `.padding(.horizontal)` inside the scroll view.
    func tileRowMargins() -> some View {
        contentMargins(.horizontal, 16, for: .scrollContent)
            .clipped()
            // Touches too: a tile's hidden part beside the rail would still take a tap.
            .contentShape(Rectangle())
    }
}

/// A row from F1 TV (its title, its items, posters for shows).
struct CatalogRowView: View {
    let row: CatalogRow
    let now: Date

    var body: some View {
        RowView(title: row.title, items: row.items, style: row.posters ? .poster : .wide, now: now)
    }
}
