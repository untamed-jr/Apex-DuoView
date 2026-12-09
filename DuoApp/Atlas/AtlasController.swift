import F1TV
import Foundation
import LiveTiming
import Multiview
import Observation

/// The Archive Atlas (build 30): F1DB's race history by country and circuit, every race at the
/// picked circuit since 1981, and F1 TV's video of each where it has one.
///
/// - The race history arrives once the model's one load finishes (`history`, F12); until then the
///   Atlas waits. Read and missing (or unreadable), the Atlas is "Races by Grand Prix": F1 TV's
///   most watched races (`archiveRaces()`) grouped by `Atlas.byGrandPrix`. Never a crash or an
///   alert.
/// - Nothing is asked of F1 TV until the Atlas shows (`appear()`): then the last circuit comes back
///   and its seasons are looked up (`raceReplays` from 2018, `seasonVideos` before), newest first,
///   at most 4 at a time, and kept for the app's run in `SeasonLists`, shared with Then and Now.
///   New look-ups start only while an Atlas screen shows (`shown()` / `hidden()`); those under way
///   finish. A failed look-up is not kept: its rows offer to look it up again (`retry(season:)`),
///   never "No video on F1 TV".
/// - Results: none until "Show results" is on. Even then, the season of the newest race held
///   (`Atlas.tapToShowSeason`) shows "Show result" on each of its rows, revealed by a tap and not
///   remembered, so a race not watched yet is never spoiled.
/// - Then and Now (F18): on a row with a video, once every newer season at the circuit is looked
///   up, the nearest newer race with a video (`AtlasRow.thenAndNowWith`). A tap stores the row's
///   race as the circuit's classic pick and opens the newer race's page; `ClassicMatch.defaultPick`
///   then starts on it.
///
/// Every word comes from `AtlasText` and `ClassicText`.
@MainActor
@Observable
final class AtlasController {
    /// What a row says about its video.
    enum VideoState: Equatable {
        case watch(CatalogItem)
        case noVideo
        /// Its season is being (or waits to be) looked up.
        case checking
        /// Its season's look-up failed (offline, an error): not known to have no video.
        case failed
    }

    /// Seasons looked up at once.
    static let seasonsAtOnce = 4

    /// F1DB's race history: set by the model when its one load finishes (F12). nil before that,
    /// and for good when the app's file is missing or unreadable (then `historyRead` says so).
    @ObservationIgnored var history: RaceHistory? {
        didSet {
            historyRead = true
            updateCountries()
            rebuildRows()
        }
    }

    /// The model's load has finished (with or without a history).
    private(set) var historyRead: Bool
    /// The search field: name, full name, place or country, case and accents ignored.
    var query: String = "" {
        didSet { if query != oldValue { updateCountries() } }
    }
    /// Countries A-Z, their circuits A-Z.
    private(set) var countries: [AtlasCountry] = []
    /// The circuit picked; remembered (`atlasCircuit`).
    private(set) var selected: AtlasCircuit? = nil
    /// Its races since 1981, newest first, matched to F1 TV as far as their seasons are looked up.
    private(set) var rows: [AtlasRow] = []
    /// Seasons being looked up now, at most `seasonsAtOnce`.
    private(set) var checking: Set<Int> = []
    /// Seasons whose look-up failed (not kept).
    private(set) var failed: Set<Int> = []
    /// "Show results", remembered (`atlasShowResults`). Off until switched on.
    var showResults: Bool {
        didSet { if showResults != oldValue { settings.atlasShowResults = showResults } }
    }
    /// "Races by Grand Prix": set only when the history was read and is missing.
    private(set) var fallback: [(grandPrix: String, items: [CatalogItem])]? = nil
    /// Why the fallback couldn't load ("Couldn't load F1 TV: …" with "Try again").
    private(set) var fallbackError: String? = nil
    /// Rows whose "Show result" was tapped; forgotten with another circuit.
    private(set) var revealed: Set<String> = []
    /// Results of this season and later show only on a tap (`Atlas.tapToShowSeason`).
    private(set) var tapToShowSeason: Int? = nil

    @ObservationIgnored private let catalogue: Catalogue
    @ObservationIgnored private let settings: BetweenRacesSettings
    @ObservationIgnored private let showpieces: ShowpieceSettings
    /// Each season's F1 TV videos, kept for the app's run and shared with Then and Now (a failed
    /// look-up is not kept).
    @ObservationIgnored private let seasons: SeasonLists
    /// Atlas screens showing now (the circuits and the races each count): look-ups start only
    /// while there is one.
    @ObservationIgnored private var visible = 0
    /// Seasons waiting to be looked up, newest first.
    @ObservationIgnored private var pending: [Int] = []
    @ObservationIgnored private var loadingFallback = false

    init(
        history: RaceHistory?, catalogue: Catalogue, settings: BetweenRacesSettings, showpieces: ShowpieceSettings,
        seasons: SeasonLists
    ) {
        self.history = history
        self.seasons = seasons
        self.catalogue = catalogue
        self.settings = settings
        self.showpieces = showpieces
        historyRead = history != nil
        showResults = settings.atlasShowResults
        updateCountries()
    }

    /// The fallback is on show: the history was read and is missing.
    var isFallback: Bool { historyRead && history == nil }

    // MARK: Showing

    /// The Atlas shows: today's countries, the last circuit back (its seasons looked up), and any
    /// season left waiting looked up again. Nothing is asked of F1 TV before this.
    func appear() {
        guard history != nil else { return }
        updateCountries()
        if selected == nil, let id = settings.atlasCircuit,
            let circuit = allCircuits().first(where: { $0.id == id })
        {
            select(circuit)
        } else {
            rebuildRows()
            checkSeasons()
        }
    }

    /// An Atlas screen appeared: the rows take in any season kept meanwhile (Then and Now shares
    /// the cache), and look-ups still needed go ahead.
    func shown() {
        visible += 1
        rebuildRows()
        pending.removeAll { seasons.items($0) != nil }
        pump()
    }

    /// An Atlas screen went: no new look-up starts while none shows.
    func hidden() {
        visible = max(visible - 1, 0)
    }

    /// Without a history: F1 TV's most watched races by Grand Prix, read once.
    func loadFallbackIfNeeded() async {
        guard isFallback, fallback == nil, !loadingFallback else { return }
        loadingFallback = true
        defer { loadingFallback = false }
        fallbackError = nil
        do {
            let items = try await catalogue.archiveRaces()
            fallback = Atlas.byGrandPrix(items)
        } catch is CancellationError {
            return
        } catch {
            if Task.isCancelled { return }
            fallbackError = loadMessage(error)
        }
    }

    // MARK: The circuit

    /// A circuit picked: remembered, its races listed, its seasons looked up.
    func select(_ c: AtlasCircuit) {
        if selected?.id != c.id { revealed = [] }
        selected = c
        settings.atlasCircuit = c.id
        rebuildRows()
        checkSeasons()
    }

    /// Every circuit with a race, whatever the search says.
    private func allCircuits() -> [AtlasCircuit] {
        guard let history else { return [] }
        return Atlas.countries(history, query: "", today: Date()).flatMap(\.circuits)
    }

    private func updateCountries() {
        guard let history else {
            countries = []
            tapToShowSeason = nil
            return
        }
        let today = Date()
        countries = Atlas.countries(history, query: query, today: today)
        tapToShowSeason = Atlas.tapToShowSeason(history, today: today)
    }

    /// The picked circuit's rows from the seasons looked up so far.
    private func rebuildRows() {
        guard let history, let selected else {
            rows = []
            return
        }
        let races = Atlas.races(at: selected.id, history: history, today: Date())
        rows = Atlas.rows(races, history: history, videos: seasons.all)
    }

    // MARK: Seasons

    /// Looks up the picked circuit's seasons that aren't kept or being looked up, newest first.
    private func checkSeasons() {
        let wanted = Set(rows.map(\.race.season))
        pending = wanted.filter { seasons.items($0) == nil && !checking.contains($0) }.sorted(by: >)
        failed.subtract(pending)
        pump()
    }

    private func pump() {
        while visible > 0, checking.count < Self.seasonsAtOnce, !pending.isEmpty {
            let season = pending.removeFirst()
            // Kept meanwhile (by Then and Now): never asked for again.
            if seasons.items(season) != nil { continue }
            checking.insert(season)
            let catalogue = catalogue
            Task { [weak self] in
                // Off the main actor: the fetch is nonisolated.
                let items = await ThenAndNowController.fetch(season: season, catalogue)
                self?.seasonChecked(season, items: items)
            }
        }
    }

    private func seasonChecked(_ season: Int, items: [CatalogItem]?) {
        checking.remove(season)
        if let items {
            seasons.keep(items, season: season)
        } else {
            failed.insert(season)
        }
        if rows.contains(where: { $0.race.season == season }) { rebuildRows() }
        pump()
    }

    /// A row whose season's look-up failed was tapped: it is looked up again.
    func retry(season: Int) {
        guard failed.remove(season) != nil, !pending.contains(season), !checking.contains(season) else { return }
        pending.insert(season, at: 0)
        pump()
    }

    // MARK: A row

    func videoState(_ row: AtlasRow) -> VideoState {
        if let video = row.video { return .watch(video) }
        if seasons.items(row.race.season) != nil { return .noVideo }
        if failed.contains(row.race.season) { return .failed }
        return .checking
    }

    /// The result lines when "Show results" is on; "Show result" for this season's races until
    /// tapped; nothing otherwise (or without a result). The rule is `Atlas.result`.
    func result(for row: AtlasRow) -> AtlasResult {
        Atlas.result(
            row.race, showResults: showResults, tapToShowSeason: tapToShowSeason,
            revealed: revealed.contains(row.id))
    }

    /// "Show result" tapped on a row: its result shows until another circuit is picked.
    func reveal(_ row: AtlasRow) {
        revealed.insert(row.id)
    }

    /// "Then and Now" shows on a row with a video once every newer season at the circuit has been
    /// looked up: before that the nearest newer video may not be known (`Atlas.thenAndNowReady`).
    func showsThenAndNow(_ row: AtlasRow) -> Bool {
        Atlas.thenAndNowReady(row, rows: rows, lookedUp: seasons.lookedUp)
    }

    /// "Then and Now" tapped: the row's race becomes the circuit's classic pick, and the newer
    /// race's page opens. nil when the row has nothing to compare with.
    func thenAndNow(_ row: AtlasRow) -> Route? {
        guard let newer = row.thenAndNowWith, showsThenAndNow(row) else { return nil }
        showpieces.setClassicPick(row.race.id, circuitId: row.race.circuitId)
        return .detail(newer)
    }
}
