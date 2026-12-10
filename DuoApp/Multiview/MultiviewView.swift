import F1TV
import LiveTiming
import Multiview
import SwiftUI

/// The multiview cover: the tiles laid out by the fold (flat, book, laptop, closed) with
/// `LayoutEngine`, a spinner while loading, the error with Close.
///
/// One view per feed, keyed by the feed, inside one `ForEach`, each placed with `.frame` and
/// `.position` from its `TileFrame`; a posture, layout or swap change moves the same views to new
/// frames with a glide (the beta.1 `SettingsPanel` technique), so a video layer is never rebuilt.
/// Hidden feeds keep playing, out of sight, under the main one.
///
/// Touch: a tap swaps a feed with the main one; press and hold, then drag a feed onto another to
/// trade places; on the closed layout a horizontal swipe changes the main feed; each tile's
/// speaker button moves the sound; a "Pick a feed" tile opens the feeds editor on its slot.
///
/// Feeds: the controls' "Feeds" opens the feeds editor (a sheet). With fewer than four feeds the
/// once-only "fewer feeds" question shows, never over the editor.
///
/// Timing: the controls' "Map" shows the map and tower as floating panels (`FloatingPanels`),
/// above the tiles and below the controls, inside the safe area. Only the panels take touches.
/// Once the session's timing is loaded, ⟳ also offers the posture's data layouts (Director's
/// Desk, the book data screen, Race Engineer, Scrub Deck): their map and tower are drawn in the
/// layout's own regions (`LayoutEngine.dataRegions`, `DockedMapPanel`, `DockedTowerPanel`), and
/// the floating copy of a panel the layout shows hides meanwhile. Race Engineer's console
/// (`RaceEngineerConsole`) and the Scrub Deck (`ScrubDeck`) fill the laptop's bottom screen: the
/// controller hears which shows (`setRaceViews`), puts an onboard on the top screen for Race
/// Engineer (or "Tap a car to pick an onboard" shows over the main feed), and in Race Engineer a
/// tapped car becomes the top onboard. In the book (build 21), Onboard and Logbook draws the
/// main onboard's logbook (`LogbookView`) on the right screen and follows the same top-onboard
/// rules; Rivals draws a strip under each screen's onboard (`RivalsStrip`) and its listener
/// (`RivalsListener`). Flat's Strategy (build 24) draws the Strategy Lab (`StrategyLabView`) on the
/// right half, 20 pt in from its leading edge (F9), and tells `StrategyController` it shows. Laptop's
/// Predictions (build 26) draws the Prediction Pad (`PredictionPadView`) on the bottom half and tells
/// `PredictionController` it shows (offered only for a race or sprint with Settings' "Predictions"
/// on; elsewhere the controls' "Predictions" opens it as a sheet). Regions glide with the tiles (the
/// same views, frames animated); a region the layout doesn't have is not drawn at all. Without
/// timing a remembered data layout shows the posture's default, and on the laptop with one feed
/// the bottom half says why ("Loading timing…", "No timing for this session"). Regions and that
/// line hide while an error shows, as the floating panels do. This view reads only whether
/// the timing is loaded (`hasTiming`), so the twice-a-second updates redraw only the panels.
///
/// Then and Now (build 25): while its pane shows, the posture's Then and Now layout replaces the
/// chosen one, which stays remembered (never stored): the main feed alone (the others held, paused,
/// by `holdOthers`), the classic's pane (`ThenAndNowPane`) in `classic` and, in book, the Now strip
/// under the main feed. The controls keep to the session's side (their chips scroll when they don't
/// fit), "Switch layout" hides, and closed, the pager gives way to the pane. Where that layout
/// doesn't fit, the pane is a sheet; the list ("Races at {circuit}") is always one.
///
/// Controls (`MultiviewControls`): up when the multiview opens, hidden after 4 s without use, and
/// held up while paused, loading, scrubbing or showing an error. A tap on a tile keeps its job
/// (swap, unfreeze, pick a feed), so it never shows the controls: a tap on the black background
/// shows or hides them, and while hidden the "•••" handle at the top edge brings them back. A
/// tile tap, drag or swipe while they show only restarts the 4 s.
///
/// Touches on a tile are UIKit gesture recognizers (`TileTouchSurface`); SwiftUI's tap and
/// long-press-then-drag on the same tile stopped both from firing.
///
/// Closed (build 19): the closed layout is the closed phone's pager (`ClosedPagerView`). Its Picture
/// page is the layout itself: with two or more feeds two of them stacked full width, the main one
/// on top (`closed.stack`); with one feed and timing, the tower in the space below it. The Radio
/// Scanner and Gap Thermometer pages cover the tiles, which keep playing with sound. Up and down
/// change the page (on the tiles, the black around them, a page, or the dots); left and right keep
/// their jobs. The companion (`CompanionController`) follows this multiview while it shows, makes
/// cards only while the closed layout shows, and jumps when the phone opens with one showing;
/// "Back to where you were" (`BackChip`) shows in every posture.
///
/// Coordinates: the inner reader ignores the safe area, so its space is the full screen, the same
/// space as `FoldState.foldFrame` and, on this full-screen cover, as the window coordinates the
/// drag reports. The outer reader keeps the safe area only to read its insets.
struct MultiviewView: View {
    let controller: MultiviewController
    let fold: FoldState
    /// For the next live programme's prompt.
    let model: AppModel

    /// The tile being dragged and how far it has moved. Back to nil (with `.snappy`) when the
    /// finger lifts, which glides the tile home or, after a trade, into its new place.
    @State private var drag: TileDrag?
    /// The tile dragged last stays above the others while it glides into place.
    @State private var raised: TileKey?
    /// The feeds editor, while it is asked for.
    @State private var editor: EditorRequest?
    /// True from opening the editor until its sheet has finished closing: the "fewer feeds"
    /// question waits for that, so it is never presented over the editor or during its dismissal.
    @State private var editorShowing = false
    /// The controls are up (they are also held up while `controlsPinned`).
    @State private var controlsShown = true
    /// Bumped by every use while the controls show: restarts the hide timer.
    @State private var controlsTouch = 0
    /// The scrubber is held.
    @State private var scrubbing = false
    /// The closed phone's page; nil until read from Settings (the page used last).
    @State private var closedPage: ClosedPage?
    /// The closed phone's first-time hint was shown (Settings' copy, read once).
    @State private var closedHintShown: Bool?
    /// Then and Now's layout doesn't fit this screen: its pane opens as a sheet.
    @State private var thenAndNowAsSheet = false
    /// Mirror Lap's and the Gap page's pickers up now: covers, as the multiview's own sheets.
    @State private var pickersShown = 0

    /// How long a press is held before the tile lifts and follows the finger.
    static let holdBeforeDrag: Double = 0.35
    /// How far a horizontal swipe on the closed layout goes before it changes the main feed.
    static let swipeDistance: CGFloat = 60
    /// The controls hide this long after the last use.
    static let controlsHideDelay: Double = 4

    private struct EditorRequest: Identifiable {
        let id = UUID()
        /// Opens straight on this slot's feed list.
        let slot: Int?
    }

    /// A tile's identity: its feed, or the empty slot it stands in for.
    private enum TileKey: Hashable {
        case feed(Int)
        case empty(Int)
    }

    private struct TileEntry {
        let key: TileKey
        let slot: Int
        let channel: Channel?
    }

    private struct PlacedTile: Identifiable {
        let entry: TileEntry
        let frame: TileFrame
        var turns = 0 // E12 hook: a Race Table tile's quarter turns towards its viewer (+1 left, -1 right); 0 for every other tile
        var id: TileKey { entry.key }
    }

    /// What restarts the hide timer.
    private struct HideTimer: Equatable {
        var touch: Int
        var shown: Bool
        var pinned: Bool
    }

    private struct TileDrag: Equatable {
        var key: TileKey
        var translation: CGSize
    }

    /// What the glide animates on: every tile's frame and the data regions.
    private struct Placement: Equatable {
        var frames: [TileKey: TileFrame]
        var regions: DataRegions
        var timingNoteArea: CGRect?
    }

    private struct Arrangement {
        var input: MultiviewLayoutInput
        var feedCount: Int
        /// The session's timing is loaded: the data layouts are offered.
        var hasTiming: Bool
        /// The layouts ⟳ cycles through: those that fit this screen, less `hidden`.
        var usableOptions: [String]
        /// Showpieces not offered now (`ShowpieceOptions.hidden`).
        var hidden: Set<String>
        var tiles: [PlacedTile]
        var raceTable: RaceTableHalves? = nil // E12 hook
        /// The data layout's panels, in full-screen coordinates; all nil for other layouts.
        var regions: DataRegions
        /// Laptop with one feed and no timing: the bottom half (beta.2's placeholder area), where
        /// a quiet line says why there is no data (`LaptopTimingNote`). nil otherwise, and nil if
        /// it would touch a visible tile.
        var timingNoteArea: CGRect?
        /// Then and Now's pane shows in its own layout (`classic`, and `nowStrip` in book).
        var thenAndNow = false
        /// The posture's Then and Now layout doesn't fit this screen: its pane opens as a sheet.
        var paneAsSheet = false

        var visibleCount: Int { tiles.filter(\.frame.visible).count }

        var placement: Placement {
            var frames: [TileKey: TileFrame] = [:]
            for tile in tiles { frames[tile.id] = tile.frame }
            return Placement(frames: frames, regions: regions, timingNoteArea: timingNoteArea)
        }
    }

    private var entries: [TileEntry] {
        var result: [TileEntry] = []
        for (slot, channel) in controller.slots.enumerated() {
            if let channel, let id = channel.id {
                result.append(TileEntry(key: .feed(id), slot: slot, channel: channel))
            } else {
                result.append(TileEntry(key: .empty(slot), slot: slot, channel: nil))
            }
        }
        return result
    }

    var body: some View {
        GeometryReader { safe in
            let insets = safe.safeAreaInsets
            GeometryReader { proxy in
                let layout = arrangement(screen: proxy.size, insets: insets)
                let closed = layout.input.posture == .closed
                // Closed with Then and Now's pane below the picture: no pages (the pane takes
                // their place and touches).
                let pager = closed && !layout.thenAndNow
                ZStack(alignment: .topLeading) {
                    // Only the background, never the tiles above it: its tap shows or hides the
                    // controls; closed, up and down change the page.
                    Color.black
                        .onTapGesture { toggleControls() }
                        .gesture(DragGesture(minimumDistance: 24).onEnded { value in
                            if pager { swiped(value.translation) }
                        })
                        .accessibilityHidden(true)
                    // Like the floating panels, no data while an error shows.
                    if controller.errorText == nil {
                        dataRegions(layout.regions, flat: layout.input.posture == .flat)
                        if let rect = layout.timingNoteArea {
                            LaptopTimingNote(timing: controller.timing)
                                .frame(width: rect.width, height: rect.height)
                                .position(x: rect.midX, y: rect.midY)
                                .transition(.opacity)
                        }
                    }
                    ForEach(layout.tiles) { placed in
                        tile(placed, in: layout, covered: pager && page != .picture)
                    }
                    if model.experiments.isOn(.raceTable), controller.errorText == nil, let table = layout.raceTable, let raceTable = model.raceTable { RaceTableOverlays(table: table, controller: raceTable).zIndex(3) } // E12 hook: each half's strip and buttons, over the tiles
                    // Race Engineer with no onboard to put on top: over the main feed.
                    if controller.errorText == nil, layout.regions.console != nil,
                       controller.slots[0]?.isOnboard != true,
                       let main = layout.tiles.first(where: { $0.entry.slot == 0 && $0.frame.visible }) {
                        PickOnboardNote()
                            .position(x: main.frame.rect.midX, y: main.frame.rect.minY + 36)
                            .zIndex(3)
                            .transition(.opacity)
                    }
                    // Mirror Lap's own controls, under the right screen's onboard (over its foot when
                    // there is too little room).
                    if controller.errorText == nil, layout.regions.hinge != nil,
                       let right = layout.tiles.first(where: { $0.entry.slot == 1 && $0.frame.visible }) {
                        let panel = Self.mirrorPanelArea(right: right.frame.rect, input: layout.input)
                        MirrorModePanel(mirror: model.mirrorLap, timing: controller.timing, overTile: panel.overTile,
                                        onPicker: { pickerShown($0) })
                            .frame(width: panel.rect.width, height: panel.rect.height,
                                   alignment: panel.overTile ? .bottom : .top)
                            .position(x: panel.rect.midX, y: panel.rect.midY)
                            .zIndex(3)
                            .transition(.opacity)
                    }
                    // Closed with Mirror Lap on: the pill over the seam between the two stacked feeds
                    // (F14), on the Picture page only.
                    if closed, page == .picture, controller.errorText == nil, model.mirrorLap.closedOn,
                       let top = layout.tiles.first(where: { $0.entry.slot == 0 && $0.frame.visible }),
                       let bottom = layout.tiles.first(where: { $0.entry.slot == 1 && $0.frame.visible }) {
                        MirrorClosedPill(mirror: model.mirrorLap, timing: controller.timing)
                            .frame(maxWidth: max(top.frame.rect.width - 24, 0))
                            .position(x: top.frame.rect.midX, y: (top.frame.rect.maxY + bottom.frame.rect.minY) / 2)
                            .zIndex(3)
                            .transition(.opacity)
                    }
                    // Closed: the pages, the dots, the event card and the first-time hint.
                    if pager, controller.errorText == nil {
                        ClosedPagerView(
                            companion: model.companionController,
                            radio: controller.radio,
                            timing: controller.timing,
                            settings: model.companion,
                            page: page,
                            foldable: fold.posture == .closed,
                            showsHint: showsClosedHint,
                            bounds: Self.safeRect(screen: proxy.size, insets: insets),
                            onPage: { showPage($0) },
                            onPageSwipe: { swipe in
                                if let next = CompanionModels.page(after: swipe, from: page) { showPage(next) }
                            },
                            onBackground: { toggleControls() },
                            onPicker: { pickerShown($0) })
                            .zIndex(4)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .cornerCutsInstant(model.experiments.isOn(.watchThisCorner) && model.corner?.corner != nil, value: layout.placement) // E26 hook
                // Frames glide; the drag itself isn't part of this value, so it tracks the finger.
                .animation(.snappy, value: layout.placement)
                // What the layout shows, told to the controllers (its own modifier, so this body's
                // chain stays short enough to type-check in reasonable time).
                .modifier(MultiviewLayoutReports(
                    controller: controller, model: model,
                    visibleFeeds: Self.visibleFeedIDs(layout),
                    docked: Self.dockedPanels(layout.regions),
                    raceViews: RaceViews(layout.regions),
                    mirror: MirrorShown(book: layout.regions.hinge != nil,
                                        closedStack: closed && layout.visibleCount >= 2),
                    dataShown: layout.regions != DataRegions(),
                    labShown: layout.regions.lab != nil,
                    padShown: layout.regions.pad != nil,
                    paneAsSheet: layout.paneAsSheet,
                    closedState: ClosedState(posture: fold.posture, layoutClosed: closed),
                    thenAndNowAsSheet: $thenAndNowAsSheet))
                .overlay {
                    // Not over the closed phone's Radio and Gap pages: they cover the picture and
                    // take its swipes.
                    if controller.errorText == nil, !(pager && page != .picture) {
                        FloatingPanels(
                            timing: controller.timing,
                            radio: controller.radio,
                            strategy: model.strategy,
                            bounds: Self.safeRect(screen: proxy.size, insets: insets),
                            postureKey: PanelLayout.postureKey(posture: fold.posture.rawValue, size: proxy.size),
                            onCar: { number in carTapped(number) })
                    }
                }
                .overlay { if model.features.isOn(.weather), controller.errorText == nil, !(pager && page != .picture), let weather = model.weather { WeatherPanelLayer(weather: weather, timing: controller.timing, bounds: Self.safeRect(screen: proxy.size, insets: insets), postureKey: PanelLayout.postureKey(posture: fold.posture.rawValue, size: proxy.size)) } } // B8-WX hook: the Weather panel, a floating panel as Map's
                .overlay {
                    // With Then and Now's pane, the controls stay over the session's side: in book
                    // they end at the fold, never in it.
                    controls(layout)
                        .padding(insets)
                        .padding(ThenAndNowPlacement.controlsInsets(
                            classic: layout.regions.classic, foldMinX: Self.bookFoldMinX(layout.input),
                            screen: proxy.size, safe: insets))
                }
                // The hinge mixer (book and laptop, Settings' "Hinge mixer" on): its own view
                // follows the hinge, so a reading never redraws this body; its bar shows for 2 s on
                // a change, low in the main feed's half in book (never on the fold, as the controls).
                // An experiment's chip may share this place.
                .overlay(alignment: .bottom) {
                    let half = mainHalf(layout)
                    ZStack(alignment: .bottom) {
                        HingeMixerOverlay(fold: fold, radio: controller.radio, settings: model.companion)
                        if model.experiments.isOn(.hingeDial) { HingeDialOverlay(fold: fold, controller: controller, gate: model.experiments, companion: model.companion, input: layout.input, thenAndNow: layout.thenAndNow) } // E24 hook
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.leading, half.leading)
                    .padding(.trailing, half.trailing)
                    .padding(.bottom, 28)
                    .padding(insets)
                }
            }
            .ignoresSafeArea()
        }
        .overlay { status }
        // First time closed during a video: "Closed, it keeps playing" (once; tips can be off),
        // after the pager's own hint.
        .overlay(alignment: .bottom) {
            if fold.posture == .closed, !showsClosedHint {
                ClosedPhoneTipView()
            }
        }
        // One stack at the top, so none sits on another: while a live programme plays, another
        // one that went live (never in picture in picture; "Switch" opens it in multiview); after
        // Unfold to See's jump, in every posture, "Back to where you were" for 15 s; near the end
        // of a live Grand Prix, the Driver of the Day note (under the recap and the Kitchen Board).
        .overlay(alignment: .top) {
            MultiviewTopStack(model: model, inPictureInPicture: controller.isInPictureInPicture)
        }
        // Settings › Debug › "Show haptics on screen": "Haptic: Yellow flag" as one plays (its own
        // view, so this body never reads the haptics).
        .overlay(alignment: .top) {
            HapticDebugLabel(haptics: model.haptics, settings: model.companion)
                .padding(.top, 110)
        }
        // An editor reopened while the last one was still closing keeps the question waiting.
        .sheet(item: $editor, onDismiss: { editorShowing = editor != nil }) { request in
            FeedsEditor(controller: controller, startSlot: request.slot)
        }
        // Then and Now's list, and its pane where the layout has no room for it.
        .thenAndNowSheet(model.thenAndNow, host: controller, paneAsSheet: thenAndNowAsSheet)
        // The Prediction Pad outside laptop's own layout.
        .predictionsSheet(model.predictions, timing: controller.timing)
        .cornerPickerSheet(model.experiments.isOn(.watchThisCorner) ? model.corner : nil) // E26 hook
        .tentPanel(model.experiments.isOn(.tent) ? model.tent : nil, fold: fold) // E28 hook
        .momentsSheet(model.moments) // B8-MOM hook
        .fewerFeedsPrompt(controller, enabled: !editorShowing)
        .task(id: HideTimer(touch: controlsTouch, shown: controlsShown, pinned: controlsPinned)) {
            await hideControlsLater()
        }
        // Paused, loading or an error: up, and they stay up until that ends (then 4 s more).
        .onChange(of: controlsPinned) { _, pinned in
            if pinned { controlsShown = true }
        }
        // A tile's speaker answers its own taps (it isn't the touch surface): a sound move counts
        // as a tile tap, without another gesture beside it.
        .onChange(of: controller.audioChannelId) { _, _ in noteInteraction() }
        .statusBarHidden(true)
        // The companion follows this multiview while it shows (the single-feed player takes it
        // when that shows instead); so do the Strategy Lab's and the Prediction Pad's seek guards.
        .onAppear {
            model.companionController.attach(host: controller)
            model.mirrorLap.attach(controller)
            model.strategy.attach(host: controller)
            model.predictions.attach(host: controller)
            model.thenAndNow.attach(host: controller)
        }
        .onDisappear {
            model.companionController.detach(host: controller)
            model.mirrorLap.detach()
            // Its layout went with the cover: no stale "shown" places a pair at the next attach.
            model.mirrorLap.setShown(book: false, closedStack: false)
            model.strategy.show(false, owner: controller)
            model.strategy.detach(host: controller)
            model.predictions.show(false, owner: controller)
            model.predictions.hideSheet()
            model.predictions.detach(host: controller)
            // Then and Now closes with the cover (the classic stops).
            model.thenAndNow.detach(host: controller)
            if model.experiments.isOn(.watchThisCorner) { model.corner?.stop() } // E26 hook
            model.moments?.sheetShown = false // B8-MOM hook
        }
        // Driver of the Day's ticks and F1's vote page in a sheet (the race plays on behind it).
        // No note is offered, and no recap played or marked, while one of this multiview's
        // sheets, alerts or pickers is up.
        .driverOfTheDay(
            model.vote, host: controller, standing: model.standing, recap: model.recap,
            covered: editor != nil || editorShowing || controller.asksFewerFeeds || model.predictions.sheetShown
                || model.thenAndNow.sheetShown(for: controller, paneAsSheet: thenAndNowAsSheet)
                || (model.experiments.isOn(.watchThisCorner) && model.corner?.picking == true) // E26 hook: the corner picker
                || model.moments?.sheetShown == true // B8-MOM hook: the moments sheet
                || pickersShown > 0)
        // The cover reads the fold too: the root's reader sits under the cover, and may not see
        // a change while the cover is up. Both write the same full-screen values; `FoldState`
        // only publishes real changes.
        .foldTracking(fold)
        // The recap over the closed layout, and the posture it follows; it starts and ends on the
        // closed Picture page.
        .recapOverlay(model.recap, fold: fold, onShowingChange: { pictureForRecap() })
        // The Kitchen Board over the multiview while it follows its picture: last, over the other
        // overlays (an overlay, so the multiview never disappears under it).
        .kitchenBoardCover(model.standing, over: controller, fold: fold)
    }

    // MARK: Layout

    /// The data layout's regions, each drawn only when the layout has it, in a fixed place in this
    /// builder so a region the next layout keeps is the same view, gliding to its new frame.
    @ViewBuilder
    private func dataRegions(_ regions: DataRegions, flat: Bool) -> some View {
        if let rect = regions.map {
            DockedMapPanel(timing: controller.timing, onCar: { number in carTapped(number) })
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        if let rect = regions.tower {
            DockedTowerPanel(timing: controller.timing, onCar: { number in carTapped(number) })
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        if let rect = regions.console {
            RaceEngineerConsole(timing: controller.timing, radio: controller.radio, onCar: { number in carTapped(number) })
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        if let rect = regions.deck {
            ScrubDeck(controller: controller, onCar: { number in carTapped(number) })
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        if let rect = regions.logbook {
            LogbookView(controller: controller, timing: controller.timing, radio: controller.radio,
                        onCar: { number in carTapped(number) })
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        // Rivals: a strip under each screen's onboard (slot 0 left, slot 1 right), and one listener
        // for the pair (auto-play, each clip in its screen's ear).
        if let rect = regions.leftStrip {
            RivalsStrip(controller: controller, radio: controller.radio, timing: controller.timing, side: 0)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        if let rect = regions.rightStrip {
            RivalsStrip(controller: controller, radio: controller.radio, timing: controller.timing, side: 1)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        if regions.leftStrip != nil || regions.rightStrip != nil {
            RivalsListener(controller: controller, radio: controller.radio, settings: model.companion)
        }
        // Mirror Lap: a header over each onboard, and the gap on the hinge (Settings' "Gap on the
        // hinge" off: the pill alone, at the top of the right screen).
        if let rect = regions.leftHeader {
            MirrorHeader(controller: controller, mirror: model.mirrorLap, timing: controller.timing, side: 0,
                         onPicker: { pickerShown($0) })
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        if let rect = regions.rightHeader {
            MirrorHeader(controller: controller, mirror: model.mirrorLap, timing: controller.timing, side: 1,
                         onPicker: { pickerShown($0) })
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        if let rect = regions.hinge {
            if model.mirrorLap.gapOnHinge {
                MirrorHingeStrip(mirror: model.mirrorLap, timing: controller.timing)
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
                    .zIndex(1)
                    .transition(.opacity)
            } else if let header = regions.rightHeader {
                // At the top of the right screen region (the hinge's top is that region's: the
                // safe area's top plus the margin), centred over its onboard.
                MirrorPill(mirror: model.mirrorLap, timing: controller.timing)
                    .fixedSize()
                    .frame(height: 28)
                    .position(x: header.midX, y: rect.minY + 14)
                    .transition(.opacity)
            }
        }
        // Then and Now: the classic's pane, and the Now strip under the main feed (book). Without
        // a strip the Now line is in the pane's top row.
        if let rect = regions.classic {
            // Flat splits at the middle: the pane's content keeps clear of the Duo's crease (as F9).
            ThenAndNowPane(thenAndNow: model.thenAndNow, showsNowLine: regions.nowStrip == nil,
                           leadingInset: flat ? ThenAndNowPlacement.creaseInset : 0)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        if let rect = regions.nowStrip {
            ThenAndNowNowStrip(thenAndNow: model.thenAndNow)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .transition(.opacity)
        }
        // Strategy (flat): the Lab on the right half, its leading edge kept 20 pt in from the
        // region's, clear of the Duo's crease (F9).
        if let rect = regions.lab {
            DataRegionFrame {
                StrategyLabView(strategy: model.strategy, timing: controller.timing,
                                leadingInset: StrategyLabView.creaseInset)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(StrategyText.title)
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
            .transition(.opacity)
        }
        // Predictions (laptop): the pad on the bottom half, under the video.
        if let rect = regions.pad {
            DataRegionFrame {
                PredictionPadView(predictions: model.predictions, timing: controller.timing)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(PredictionText.title)
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
            .transition(.opacity)
        }
    }

    /// Whether Mirror Lap shows: `book.mirror`, or the closed phone's two stacked feeds.
    fileprivate struct MirrorShown: Equatable {
        var book: Bool
        var closedStack: Bool
    }

    /// Where Mirror Lap's controls go: under the right screen's onboard, down to the layout area's
    /// bottom margin; with less than `mirrorPanelMinHeight` there, over the onboard's foot.
    static func mirrorPanelArea(right: CGRect, input: MultiviewLayoutInput) -> (rect: CGRect, overTile: Bool) {
        let top = right.maxY + 6
        let bottom = input.origin.y + input.screen.height - 6
        if bottom - top >= mirrorPanelMinHeight {
            return (CGRect(x: right.minX, y: top, width: right.width, height: bottom - top), false)
        }
        let height = min(mirrorPanelMinHeight, right.height)
        return (CGRect(x: right.minX + 6, y: right.maxY - height - 6, width: max(right.width - 12, 0), height: height), true)
    }

    /// The room Mirror Lap's controls need under the right onboard: a line, the mode and the buttons.
    static let mirrorPanelMinHeight: CGFloat = 120

    /// What Unfold to See follows: the fold's posture, and whether the closed layout shows.
    fileprivate struct ClosedState: Equatable {
        var posture: Posture
        var layoutClosed: Bool
    }

    /// The closed phone's page: the one used last (Picture the first time).
    private var page: ClosedPage {
        closedPage ?? model.companion.lastClosedPage
    }

    /// The pager's first-time hint, until the first change of page.
    private var showsClosedHint: Bool {
        !(closedHintShown ?? model.companion.closedHintShown)
    }

    /// A picker of the Gap page or of Mirror Lap came (true) or went.
    private func pickerShown(_ shown: Bool) {
        pickersShown = max(pickersShown + (shown ? 1 : -1), 0)
    }

    private func showPage(_ next: ClosedPage) {
        noteInteraction()
        guard next != page else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            closedPage = next
            closedHintShown = true
        }
        model.companion.lastClosedPage = next
        model.companion.closedHintShown = true
    }

    /// The recap starts or ends: the closed phone's Picture page goes under it, so it ends there.
    /// Not the viewer's change of page: no hint flag, the controls stay as they are.
    private func pictureForRecap() {
        guard page != .picture else { return }
        closedPage = .picture
        model.companion.lastClosedPage = .picture
    }

    /// Which race views the layout draws.
    fileprivate struct RaceViews: Equatable {
        var console: Bool
        var deck: Bool
        var logbook: Bool
        var rivals: Bool
        var mirror: Bool

        init(_ regions: DataRegions) {
            console = regions.console != nil
            deck = regions.deck != nil
            logbook = regions.logbook != nil
            rivals = regions.leftStrip != nil || regions.rightStrip != nil
            mirror = regions.hinge != nil
        }
    }

    /// The timing panels the layout's regions show.
    private static func dockedPanels(_ regions: DataRegions) -> Set<TimingPanel> {
        var docked: Set<TimingPanel> = []
        if regions.map != nil { docked.insert(.map) }
        if regions.tower != nil { docked.insert(.tower) }
        return docked
    }

    /// A car tapped on the map or the tower (floating or in the layout), the Battle chip, Race
    /// Engineer's console or the Scrub Deck's "Open onboard": its onboard. In Race Engineer it
    /// becomes the top onboard.
    private func carTapped(_ number: String) {
        noteInteraction()
        // Racing numbers are whole numbers; anything else has no onboard.
        guard let racingNumber = Int(number) else { return }
        if controller.onboardOnTop {
            controller.showOnboardOnTop(racingNumber: racingNumber)
        } else {
            controller.showOnboard(racingNumber: racingNumber)
        }
    }

    /// The channel ids of the tiles this layout shows.
    private static func visibleFeedIDs(_ layout: Arrangement) -> Set<Int> {
        Set(layout.tiles.compactMap { tile -> Int? in
            guard tile.frame.visible, case .feed(let id) = tile.entry.key else { return nil }
            return id
        })
    }

    /// In book, the fold's leading edge in full-screen points; nil in any other posture.
    static func bookFoldMinX(_ input: MultiviewLayoutInput) -> CGFloat? {
        guard input.posture == .book, let fold = input.foldFrame else { return nil }
        return input.onScreen(fold).minX
    }

    /// The safe area in full-screen coordinates (the inner reader's space).
    static func safeRect(screen: CGSize, insets: EdgeInsets) -> CGRect {
        CGRect(
            x: insets.leading,
            y: insets.top,
            width: max(screen.width - insets.leading - insets.trailing, 0),
            height: max(screen.height - insets.top - insets.bottom, 0))
    }

    /// The tiles' frames for this screen, in full-screen coordinates. The tiles are laid out inside
    /// the safe area (spec: tiles stay out of cutouts; the optional edge-to-edge main feed is left
    /// out), and the closed check still uses the whole screen's width. With "keep four spots" (or
    /// no feed at all) the layout has four tiles (more when a slot past them has a feed) and every
    /// empty slot shows "Pick a feed" in its slot's frame (slot index = frame index; slot 0 always
    /// has a feed when any slot does); otherwise it fits the filled slots.
    private func arrangement(screen full: CGSize, insets: EdgeInsets) -> Arrangement {
        let safeRect = CGRect(
            x: insets.leading,
            y: insets.top,
            width: full.width - insets.leading - insets.trailing,
            height: full.height - insets.top - insets.bottom)
        let input = MultiviewLayout.input(
            posture: fold.posture, foldFrame: fold.foldFrame, screen: full, safeRect: safeRect)
        // The engine works in the safe area's own space; its rects are shifted back to be drawn.
        let screen = input.screen
        let all = entries
        let filled = all.filter { $0.channel != nil }
        // Closed shows feeds only (two stacked, or one): an empty "Pick a feed" spot never takes
        // the stack's second place. Spots kept are the first slots, as many as the controller says
        // (four, or up to the last filled slot beyond them).
        let keepsSpots = (controller.fewerFeeds == .keepSpots || filled.isEmpty)
            && !(input.posture == .closed && !filled.isEmpty)
        let shown = keepsSpots ? Array(all.prefix(controller.effectiveFeedCount)) : filled
        let count = shown.count
        // Read once, so the choice, the usable list and the regions agree.
        let hasTiming = controller.timing.hasTiming
        // Both showpieces are drawn: Strategy (build 24) and the Prediction Pad (build 26, F15). The
        // pad is offered for a race or sprint with Settings' "Predictions" on.
        let hidden = ShowpieceOptions.hidden(
            isRace: controller.timing.isRace, predictionsOn: model.showpieces.predictions,
            strategyBuilt: true, predictionsBuilt: true)
        // Then and Now: while its pane shows, the posture's own Then and Now layout (`input.posture`
        // is the one the tiles really use) overrides the chosen one, which stays remembered (it is
        // never stored). When that layout doesn't fit (`classic` nil), the pane is a sheet instead.
        let paneID = LayoutEngine.thenAndNowOption(posture: input.posture)
        let paneFits = count > 0 && LayoutEngine.dataRegions(
            screen: screen, foldFrame: input.foldFrame, posture: input.posture,
            feedCount: count, optionID: paneID).classic != nil
        let thenAndNow = paneFits && model.thenAndNow.showsPane(for: controller)
        let wide = controller.slotCount > MultiviewController.baseSlotCount && count > MultiviewController.baseSlotCount && !thenAndNow && input.posture != .closed // E25 hook
        let option = thenAndNow
            ? paneID
            : controller.layoutOption(for: input.posture, feedCount: count, hasTiming: hasTiming, hidden: hidden)
        let frames = LayoutEngine.frames(
            screen: screen, foldFrame: input.foldFrame, posture: input.posture,
            feedCount: count, optionID: option)
        // The same arguments as the frames, so the regions are that layout's (none for no feed).
        let regions = LayoutEngine.dataRegions(
            screen: screen, foldFrame: input.foldFrame, posture: input.posture,
            feedCount: count, optionID: option)
        var tiles = zip(shown, frames).map {
            PlacedTile(entry: $0.0, frame: TileFrame(rect: input.onScreen($0.1.rect), visible: $0.1.visible))
        }
        if wide { tiles = zip(shown, MoreFeedsLayout.frames(input: input, feedCount: count, optionID: option)).map { PlacedTile(entry: $0.0, frame: TileFrame(rect: input.onScreen($0.1.rect), visible: $0.1.visible)) } } // E25 hook
        let table = model.experiments.isOn(.raceTable) && !thenAndNow && option == LayoutEngine.raceTableID ? model.raceTable?.table(posture: fold.posture, input: input, foldFrame: fold.foldFrame, slots: shown.map(\.slot)) : nil // E12 hook: nil when it doesn't fit (the default shows)
        if let table { tiles = zip(shown, table.frames).enumerated().map { PlacedTile(entry: $1.0, frame: $1.1, turns: LayoutEngine.raceTableTurns(slot: $0)) } } // E12 hook
        // Closed with one feed and timing: the feed at the top, the tower below it, inside the safe
        // area's sides. On every page: under the Radio and Gap pages the tower stays docked (no
        // floating copy) and the tile stays where it is.
        var towerRect = regions.tower.map { input.onScreen($0) }
        if !thenAndNow, input.posture == .closed, hasTiming, count == 1, let main = frames.first,
           let split = MultiviewLayout.closedTower(main: main.rect, screen: screen) {
            tiles[0] = PlacedTile(entry: tiles[0].entry, frame: TileFrame(rect: input.onScreen(split.main)))
            let tower = input.onScreen(split.tower)
            let sides = tower.intersection(CGRect(x: safeRect.minX, y: tower.minY, width: safeRect.width, height: tower.height))
            if !sides.isNull, sides.width > 0 { towerRect = sides }
        }
        // Without timing the laptop's bottom half isn't left blank: it says why (never over a tile).
        var noteArea: CGRect?
        if !thenAndNow, !hasTiming, count > 0,
           let area = LayoutEngine.reservedArea(
               screen: screen, foldFrame: input.foldFrame, posture: input.posture, feedCount: count) {
            let rect = input.onScreen(area)
            if !tiles.contains(where: { $0.frame.visible && $0.frame.rect.intersects(rect) }) { noteArea = rect }
        }
        // Every region in full-screen coordinates, with the closed tower's own place.
        var placedRegions = regions.offsetBy(dx: input.origin.x, dy: input.origin.y)
        placedRegions.tower = towerRect
        var usable = LayoutEngine.usableOptionIDs(
            screen: screen, foldFrame: input.foldFrame, posture: input.posture, feedCount: count,
            hasTiming: hasTiming).filter { !hidden.contains($0) }
        if wide { usable = MoreFeedsLayout.usable(input: input, feedCount: count) } // E25 hook
        if model.experiments.isOn(.raceTable), !thenAndNow, let raceTable = model.raceTable { usable += raceTable.options(posture: fold.posture, feedCount: count, input: input, foldFrame: fold.foldFrame) } // E12 hook: ⟳'s last layout in flat
        if usable.isEmpty { usable = [option] }
        return Arrangement(
            input: input,
            feedCount: count,
            hasTiming: hasTiming,
            usableOptions: usable,
            hidden: hidden,
            tiles: tiles,
            raceTable: table, // E12 hook
            regions: placedRegions,
            timingNoteArea: noteArea,
            thenAndNow: thenAndNow,
            paneAsSheet: !paneFits)
    }

    /// `covered`: a closed page (Radio, Gap) is over the tiles; they keep playing, out of reach.
    private func tile(_ placed: PlacedTile, in layout: Arrangement, covered: Bool) -> some View {
        let placed = placed.turns == 0 ? placed : PlacedTile(entry: placed.entry, frame: TileFrame(rect: RaceTableHalves.upright(placed.frame.rect), visible: placed.frame.visible), turns: placed.turns) // E12 hook: a turned tile is drawn at its upright size about the same centre, then turned below
        let entry = placed.entry
        let rect = placed.frame.rect
        let visible = placed.frame.visible
        let dragging = drag?.key == entry.key
        // Nothing to drop on when only one tile shows (the closed layout, one feed, across the fold).
        let canDrag = entry.channel != nil && visible && layout.visibleCount > 1
        return FeedTile(
            controller: controller,
            channel: entry.channel,
            slot: entry.slot,
            isVisible: visible,
            showsPickPrompt: !controller.isLoading)
            // VoiceOver's activate does what a tap does (the touch surface over the tile is UIKit's
            // and not an accessibility element). On the tile itself, so the speaker button
            // above keeps its own action.
            .accessibilityAction { tapped(slot: entry.slot) }
            .frame(width: rect.width, height: rect.height)
            .overlay { if entry.slot == 0, let tv = controller.tv, let channel = entry.channel { OnYourTVNote(tv: tv, feedTitle: channel.displayTitle) } } // B8-TV hook
            .overlay {
                TileTouchSurface(
                    isActive: visible,
                    canDrag: canDrag,
                    canSwipe: visible && layout.input.posture == .closed,
                    holdDuration: Self.holdBeforeDrag,
                    onTap: { tapped(slot: entry.slot) },
                    onDrag: { event in dragged(entry, event, in: layout) },
                    onSwipe: { translation in swiped(translation) })
            }
            // The driver card sits above the touch surface too, so its long-press menu ("Hide
            // card") answers; the rest of the tile keeps its tap and hold-to-drag.
            .overlay(alignment: .topLeading) {
                if visible, let channel = entry.channel, let id = channel.id, channel.isOnboard,
                   let racingNumber = channel.racingNumber, controller.feedProblems[id] == nil {
                    FeedCardOverlay(timing: controller.timing, channelId: id, racingNumber: racingNumber)
                }
            }
            // The speaker sits above the touch surface, so it answers its own taps. It moves
            // with the tile.
            .overlay(alignment: .topTrailing) {
                if let channel = entry.channel, let id = channel.id, controller.feedProblems[id] == nil {
                    FeedSpeakerButton(controller: controller, channelId: id, title: channel.displayTitle)
                }
            }
            .overlay(alignment: .bottomTrailing) { if model.features.isOn(.telemetry), visible, let channel = entry.channel, let id = channel.id, channel.isOnboard, let number = channel.racingNumber, controller.feedProblems[id] == nil, !controller.isFrozen(channelId: id), let telemetry = model.telemetry { TelemetryTileStrip(telemetry: telemetry, number: String(number), clearsCorner: entry.slot == 0) } } // B8-TEL hook: the strip under an onboard (none on a frozen tile; on the main tile, clear of the subtitles button), over the touch surface but taking no touches
            .overlay(alignment: .bottomTrailing) { if entry.slot == 0, visible, let subtitles = controller.subtitles, let channel = entry.channel, let id = channel.id, controller.feedProblems[id] == nil { MainTileSubtitlesMenu(subtitles: subtitles, feedTitle: channel.displayTitle) } } // B8-SUB hook
            .rotationEffect(.degrees(90 * Double(placed.turns))) // E12 hook: with its overlays and touch surface, before the drag's offset
            .scaleEffect(dragging ? 1.03 : 1)
            .offset(dragging ? (drag?.translation ?? .zero) : .zero)
            .position(x: rect.midX, y: rect.midY)
            .opacity(visible ? 1 : 0)
            .allowsHitTesting(visible && !covered)
            .accessibilityHidden(!visible || covered)
            .zIndex(dragging ? 2 : (raised == entry.key ? 1 : 0))
    }

    // MARK: Gestures

    /// Press and hold, then drag: the tile lifts and follows the finger; let go over another tile
    /// and the two trade places, anywhere else (or if the system takes the touch) it glides back.
    /// The finger's window point is used as a full-screen point: on this full-screen cover, whose
    /// inner reader ignores the safe area, the two spaces are the same.
    private func dragged(_ entry: TileEntry, _ event: TileDragEvent, in layout: Arrangement) {
        let key = entry.key
        switch event {
        case .began:
            noteInteraction()
            raised = key
            drag = TileDrag(key: key, translation: .zero)
        case .moved(let translation):
            // Not animated: the tile tracks the finger.
            drag = TileDrag(key: key, translation: translation)
        case .ended(let point):
            // Hidden tiles share the main tile's frame: only the visible ones are drop targets.
            let target = layout.tiles.first { $0.frame.visible && $0.id != key && $0.frame.rect.contains(point) }
            noteInteraction()
            withAnimation(.snappy) {
                drag = nil
                if let target { controller.moveFeed(from: entry.slot, to: target.entry.slot) }
            }
        case .cancelled:
            withAnimation(.snappy) { drag = nil }
        }
    }

    /// The closed layout: a horizontal swipe makes the next (left) or previous (right) feed the
    /// main one, wrapping; up and down change the closed phone's page. The pan is only enabled on
    /// the closed layout.
    private func swiped(_ translation: CGSize) {
        noteInteraction()
        switch CompanionModels.swipe(translation, distance: Self.swipeDistance) {
        case .left?: swipeMain(forward: true)
        case .right?: swipeMain(forward: false)
        case let vertical?:
            if let next = CompanionModels.page(after: vertical, from: page) { showPage(next) }
        case nil: break
        }
    }

    private func swipeMain(forward: Bool) {
        let ids = controller.slots.map { $0?.id }
        let playable = Set(ids.compactMap { $0 }.filter { controller.canBeMain(channelId: $0) })
        guard let slot = MultiviewLayout.swipeSlot(
            slots: ids, order: controller.channels.compactMap(\.id), forward: forward, playable: playable)
        else { return }
        controller.makeMain(slot: slot)
    }

    /// A tap on a "Pick a feed" tile opens the feeds editor on that slot; any other tap brings
    /// frozen feeds back, or makes the tapped feed the main one. Play and pause are the
    /// controls' (a tap no longer resumes a paused multiview). While Mirror Lap places its own
    /// pair (book.mirror, or the closed stack with it on), a tap on its held feed (slot 1) swaps
    /// nothing: the mirror would only put the pair back, with two seeks and a step back.
    private func tapped(slot: Int) {
        noteInteraction()
        if controller.slots.indices.contains(slot), controller.slots[slot] == nil {
            openEditor(slot: slot)
        } else if controller.othersFrozen, !controller.speedHeld {
            controller.unfreezeOthers()
        } else if slot > 0, !(slot == 1 && model.mirrorLap.placesPair) {
            controller.makeMain(slot: slot)
        }
    }

    private func openEditor(slot: Int?) {
        // Not before the session's feeds are known, and not over an error.
        guard controller.errorText == nil, !controller.channels.isEmpty, editor == nil else { return }
        editorShowing = true
        editor = EditorRequest(slot: slot)
    }

    // MARK: Controls

    /// Held up: paused, loading, an error, or the scrubber in hand.
    private var controlsPinned: Bool {
        controller.isPaused || controller.isLoading || controller.errorText != nil || scrubbing
    }

    /// The controls, inside the safe area. Plain values and closures: the layout types are this
    /// view's own.
    private func controls(_ layout: Arrangement) -> some View {
        let posture = layout.input.posture
        let feedCount = layout.feedCount
        let hasTiming = layout.hasTiming
        let usable = layout.usableOptions
        let hidden = layout.hidden
        // With Then and Now's pane the controls are already cut to the session's side (the view
        // pads them clear of the pane): no half to keep to, the handle centred there.
        let noHalf: (leading: CGFloat, trailing: CGFloat) = (0, 0)
        let half = layout.thenAndNow ? noHalf : mainHalf(layout)
        let handle = layout.thenAndNow ? noHalf : handleSpan(layout, half: half)
        // Closed with two stacked feeds and timing: the "Mirror Lap" toggle.
        let mirrorToggle: MirrorLapController? = posture == .closed && hasTiming && layout.visibleCount >= 2 ? model.mirrorLap : nil
        // "Predictions" (a sheet) with Settings' "Predictions" on, outside laptop where ⟳ reaches
        // the pad's own layout.
        let padInLayouts = posture == .laptop && usable.contains("laptop.predictions")
        let predictionsButton: PredictionController? = model.showpieces.predictions && !padInLayouts ? model.predictions : nil
        return MultiviewControls(
            controller: controller,
            visible: controlsShown || controlsPinned,
            // Then and Now's layout is its own until it closes.
            canSwitchLayout: usable.count > 1 && !layout.thenAndNow,
            mainHalfLeading: half.leading,
            mainHalfTrailing: half.trailing,
            handleLeading: handle.leading,
            handleTrailing: handle.trailing,
            scrubbing: $scrubbing,
            onShow: { showControls() },
            // A control used, even from a menu that outlived the fade: the controls are up again.
            onInteraction: { showControls() },
            onSwitchLayout: {
                controller.cycleLayout(posture: posture, feedCount: feedCount, hasTiming: hasTiming, usable: usable,
                                       hidden: hidden)
            },
            onFeeds: { openEditor(slot: nil) },
            isFlat: fold.posture == .flat,
            mirror: mirrorToggle,
            strategy: model.strategy,
            thenAndNow: model.thenAndNow,
            predictions: predictionsButton,
            standing: model.standing,
            corner: model.experiments.isOn(.watchThisCorner) ? model.corner : nil, // E26 hook
            voice: model.experiments.isOn(.voiceQuestions) ? model.voice : nil, // E27 hook
            tent: model.experiments.isOn(.tent) ? model.tent : nil, // E28 hook
            weather: model.features.isOn(.weather) ? model.weather : nil, // B8-WX hook
        )
    }

    /// Book posture: how much of the controls' width (the safe area, the space the layout engine
    /// and `input.foldFrame` use) lies outside the screen half that holds the main feed, on each
    /// side. The bottom panel and the handle stay in that half, off the fold region. A main feed
    /// across the fold counts as on the side its centre is. Zero in every other posture.
    private func mainHalf(_ layout: Arrangement) -> (leading: CGFloat, trailing: CGFloat) {
        let input = layout.input
        guard input.posture == .book, let fold = input.foldFrame,
              let main = layout.tiles.first(where: { $0.entry.slot == 0 && $0.frame.visible })
        else { return (0, 0) }
        let mainMidX = main.frame.rect.midX - input.origin.x
        if mainMidX <= fold.midX {
            return (0, max(input.screen.width - fold.minX, 0))
        }
        return (max(fold.maxX, 0), 0)
    }

    /// Where the "•••" handle is centred, as leading and trailing room in the controls' space: over
    /// the main tile's x range, cut to the main half in book posture (so a main feed across the
    /// fold doesn't put it on the crease). Centring on the screen put it on the top-left tile's
    /// speaker in a 2×2 grid; on the main tile it is at least half a tile from the main tile's
    /// own speaker (top-trailing) and over no other tile's. The main half when no main tile shows
    /// or the range is narrower than the handle.
    private func handleSpan(
        _ layout: Arrangement, half: (leading: CGFloat, trailing: CGFloat)
    ) -> (leading: CGFloat, trailing: CGFloat) {
        let input = layout.input
        let width = input.screen.width
        guard let main = layout.tiles.first(where: { $0.entry.slot == 0 && $0.frame.visible }) else { return half }
        let low = max(main.frame.rect.minX - input.origin.x, half.leading)
        let high = min(main.frame.rect.maxX - input.origin.x, width - half.trailing)
        guard high - low >= 44 else { return half }
        return (low, max(width - high, 0))
    }

    /// 4 s after the last use, unless held up. A new use, or a change of state, cancels this
    /// wait and starts another.
    private func hideControlsLater() async {
        guard controlsShown, !controlsPinned else { return }
        try? await Task.sleep(for: .seconds(Self.controlsHideDelay))
        guard !Task.isCancelled, !controlsPinned else { return }
        withAnimation(.easeOut(duration: 0.2)) { controlsShown = false }
    }

    /// The handle: the controls come back for another 4 s.
    private func showControls() {
        controlsShown = true
        controlsTouch += 1
    }

    /// A tap on the background: shows the controls, or hides them unless they are held up.
    private func toggleControls() {
        if controlsShown, !controlsPinned {
            withAnimation(.easeOut(duration: 0.2)) { controlsShown = false }
        } else {
            showControls()
        }
    }

    /// A tile touch (or a speaker moving the sound) while the controls show: they stay another
    /// 4 s. Hidden, they stay hidden.
    private func noteInteraction() {
        if controlsShown { controlsTouch += 1 }
    }

    @ViewBuilder
    private var status: some View {
        if controller.isLoading {
            ProgressView().controlSize(.large).tint(.white)
        }
        if let text = controller.errorText {
            ZStack {
                Color.black.opacity(0.7).ignoresSafeArea()
                VStack(spacing: 16) {
                    Text(text)
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                    if controller.mainFeedFallback != nil {
                        // F1 TV has no multiview here: the main feed in the normal player instead.
                        Button("Watch the main feed") {
                            let model = model
                            Task { await model.watchMainFeed() }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                        Button("Close") { controller.close() }
                            .buttonStyle(.bordered)
                            .tint(.white)
                    } else {
                        Button("Close") { controller.close() }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.accent)
                    }
                }
                .padding(24)
            }
        }
    }
}

/// What the multiview's layout shows, told to the controllers as it changes (and once at first):
/// the feeds with driver cards, the docked map and tower, the race views, Mirror Lap, the Strategy
/// Lab, the Prediction Pad, Then and Now's pane as a sheet, and Unfold to See's posture. In this
/// order, as the body had them.
private struct MultiviewLayoutReports: ViewModifier {
    let controller: MultiviewController
    let model: AppModel
    let visibleFeeds: Set<Int>
    let docked: Set<TimingPanel>
    let raceViews: MultiviewView.RaceViews
    let mirror: MultiviewView.MirrorShown
    /// The layout has data regions (any: Race Engineer, the tower, Strategy, Then and Now…).
    let dataShown: Bool
    let labShown: Bool
    let padShown: Bool
    let paneAsSheet: Bool
    let closedState: MultiviewView.ClosedState
    @Binding var thenAndNowAsSheet: Bool

    func body(content: Content) -> some View {
        content
            // Only the feeds the layout shows get driver cards.
            .onChange(of: visibleFeeds, initial: true) { _, ids in
                controller.setVisibleFeeds(ids)
            }
            // The map and tower the layout shows: the timing reads them, and hides their floating
            // copies.
            .onChange(of: docked, initial: true) { _, docked in
                controller.setDockedPanels(docked)
            }
            // Race Engineer's console and the Scrub Deck: the controller puts an onboard on top for
            // the console, and the timing builds what they show.
            .onChange(of: raceViews, initial: true) { _, shown in
                controller.setRaceViews(console: shown.console, deck: shown.deck, logbook: shown.logbook,
                                        rivals: shown.rivals, mirror: shown.mirror)
            }
            // A data layout: tap-a-car and Rivals keep their feeds in its tiles.
            .onChange(of: dataShown, initial: true) { _, shown in
                controller.setDataLayoutShown(shown)
            }
            // Mirror Lap: its tick runs while book.mirror shows, or the closed stack with it on.
            .onChange(of: mirror, initial: true) { _, shown in
                model.mirrorLap.setShown(book: shown.book, closedStack: shown.closedStack)
            }
            // Strategy: the Lab is built while flat.strategy shows it (its floating panel and
            // button hide meanwhile).
            .onChange(of: labShown, initial: true) { _, labShown in
                model.strategy.show(labShown, owner: controller)
            }
            // Predictions: the pad's calls are built while laptop.predictions shows it (the sheet
            // and its button give way meanwhile).
            .onChange(of: padShown, initial: true) { _, padShown in
                model.predictions.show(padShown, owner: controller)
            }
            // Then and Now: its pane is a sheet when the posture's layout for it doesn't fit.
            .onChange(of: paneAsSheet, initial: true) { _, asSheet in
                thenAndNowAsSheet = asSheet
            }
            // Unfold to See: the posture's change first (a card showing jumps), then whether the
            // closed layout shows (cards are made only then; gone, they go).
            .onChange(of: closedState, initial: true) { old, new in
                if old.posture != new.posture {
                    model.companionController.postureChanged(from: old.posture, to: new.posture)
                }
                model.companionController.setCardsShown(new.layoutClosed)
            }
    }
}

/// Race Engineer with no onboard among the feeds: a capsule over the main feed. Not interactive:
/// a car tapped on the console's mini map (or the map and tower) picks one.
private struct PickOnboardNote: View {
    var body: some View {
        Text(ConsoleText.pickOnboard)
            .font(.footnote)
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Theme.background.opacity(0.8), in: Capsule())
            .allowsHitTesting(false)
    }
}

/// The multiview's top stack, one under the other: the next live programme's prompt, "Back to
/// where you were" (`BackChip`, after Unfold to See's jump) and the Driver of the Day note. The
/// first one showing sits under the multiview's own top controls; each next one just under it.
/// Its own view, so their coming and going never redraws the multiview's body.
private struct MultiviewTopStack: View {
    let model: AppModel
    let inPictureInPicture: Bool

    /// Under the multiview's own top controls, where the chip has always been.
    static let chipTopInset: CGFloat = 64
    /// Under the prompt.
    static let gap: CGFloat = 8

    var body: some View {
        let promptShows = !inPictureInPicture && model.nextLive.offer != nil
        let chipShows = model.companionController.backChip != nil
        VStack(spacing: 0) {
            NextLivePrompt(model: model, inPictureInPicture: inPictureInPicture)
            BackChip(companion: model.companionController, topInset: promptShows ? Self.gap : Self.chipTopInset)
            VoteNoteLayer(vote: model.vote, belowPrompt: promptShows || chipShows)
            if let moreFeeds = model.multiview.moreFeeds, model.multiview.slotCount > MultiviewController.baseSlotCount { HeatNote(moreFeeds: moreFeeds, multiview: model.multiview, topInset: promptShows || chipShows || model.vote.noteVisible ? Self.gap : Self.chipTopInset) } // E25 hook
            if model.experiments.isOn(.watchThisCorner), let corner = model.corner { CornerChip(corner: corner, topInset: promptShows || chipShows || model.vote.noteVisible ? Self.gap : Self.chipTopInset) } // E26 hook
            if model.experiments.isOn(.voiceQuestions), let voice = model.voice { AnswerCard(voice: voice, topInset: promptShows || chipShows || model.vote.noteVisible ? Self.gap : Self.chipTopInset) } // E27 hook
            if model.features.isOn(.weather), let weather = model.weather { RainNoteLayer(weather: weather, topInset: promptShows || chipShows || model.vote.noteVisible ? Self.gap : Self.chipTopInset) } // B8-WX hook: open and closed
            if model.features.isOn(.director), let director = model.director { DirectorChip(director: director, topInset: promptShows || chipShows || model.vote.noteVisible ? Self.gap : Self.chipTopInset) } // B8-DIR hook: the offer, open and closed
        }
        .animation(.snappy, value: model.nextLive.offer?.contentId)
        .animation(.snappy, value: model.companionController.backChip?.until)
    }
}
