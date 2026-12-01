import F1TV

/// Each season's F1 TV videos (race replays from 2018, the season's videos before; see
/// `ThenAndNowController.fetch`), shared by Then and Now and the Atlas and kept for the app's
/// run, so a season one of them looked up isn't asked for again by the other. A failed look-up is
/// never kept. Not observed: each reader rebuilds its own state when it keeps a season.
@MainActor
final class SeasonLists {
    private var lists: [Int: [CatalogItem]] = [:]

    /// Every season kept, by year.
    var all: [Int: [CatalogItem]] { lists }

    /// The seasons kept.
    var lookedUp: Set<Int> { Set(lists.keys) }

    /// The season's videos; nil until it was looked up.
    func items(_ season: Int) -> [CatalogItem]? { lists[season] }

    func keep(_ items: [CatalogItem], season: Int) {
        lists[season] = items
    }
}
