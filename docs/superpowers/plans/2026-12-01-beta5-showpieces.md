# v1.0-beta.5 — Showpieces Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the four set pieces only a folding phone does well:

- **Mirror Lap** (book): two onboards held level by track position, the gap on the hinge;
- **Strategy Lab** (open flat): every car's stints, a pace trend and "Pit now?";
- **Then and Now** (book): today's session beside a classic race at the same circuit;
- **Prediction Pad** (laptop): your calls for the race, scored on the phone as the picture reaches each answer.

**Architecture:**

- **Logic in DuoCore**, Foundation only, tested on Linux:
  - Mirror Lap's race-distance series, gap and pause rules (`LiveTiming`), and its rate-based sync (`Multiview`);
  - Strategy Lab's stints, clean laps, pace fit and rejoin projections (`LiveTiming`);
  - the race-history index read from a bundled F1DB subset, and its match to F1 TV's catalogue (`LiveTiming`);
  - the prediction card and its store (`LiveTiming`);
  - the beta.5 layouts, the settings store, and a second PLAY beside the session (`Multiview`, `F1TV`).
- **Every word the app shows** comes from a DuoCore text helper (`MirrorText`, `StrategyText`, `ClassicText`, `PredictionText`), so the copy is tested on Linux.
- **App.** One folder and one `@MainActor @Observable` controller per showpiece, beside `TimingController`:
  - `MirrorLapController` feeds a target lag into `MultiviewController.sync()`;
  - `StrategyController` builds the Lab off the main actor;
  - `ThenAndNowController` owns a `ClassicPlayer` (a second `AVPlayer`);
  - `PredictionController` owns the card.
  - Views draw into new `DataRegions`.
- **The F1DB subset** is built once in this container by `scripts/f1db-subset.py` from a pinned F1DB commit. It is committed as one JSON resource. The app never contacts F1DB.

**Tech Stack:**

- Swift 6 with strict concurrency, SwiftUI and UIKit;
- AVFoundation (a second `AVPlayer` for the classic race);
- XcodeGen;
- Swift Testing in DuoCore (`/opt/swift/usr/bin/swift test` from `Packages/DuoCore`);
- Python 3 with PyYAML for the subset script (PyYAML 6.0.3 is installed here; checked with `python3 -I -c "import yaml"`).

**Spec:** `docs/superpowers/specs/2026-11-20-beta5-showpieces-design.md`. It is the authority, and every "Recommendation" in it is adopted. Read it with:

- `docs/superpowers/notes/2026-12-01-beta5-beta6-adopted-choices.md` (the choices and the runtime fallbacks);
- the rulings in `docs/superpowers/notes/2026-11-21-beta4-rulings.md` (they still hold).

## Departures from the spec (rulings in this plan)

- **No owner checks before the end** (owner, 2026-12-01). The owner tests betas 5, 6 and 7 once, after all three are built. So probes T-C1, T-C2 and T-F are not tasks. Instead:
  - Then and Now tries the second player at runtime and falls back to the Q9 card by itself.
  - The classic races come from F1DB and are matched to F1 TV's catalogue at runtime; a race with no match shows a card ("No video on F1 TV"), never an error.
  - All three go on the "Untested — check later" lists.
- **The F1DB subset is built here, not on the Mac.** The spec says a `spike/` script run on the Mac from F1DB's release files. Instead, `scripts/f1db-subset.py` runs in this container from F1DB's repository at pinned commit `4e06358bab6493eec219e9479283cced5f40c8e3`, because the circuit drawings are in the repository, not in the release files. F1DB is CC BY 4.0, which covers its drawings. The script and the JSON are committed; the clone is not.
- **The drawings' path.** They are files, `src/assets/circuits/black-outline/<layoutId>.svg` (for example `interlagos-2.svg`), not one folder per circuit.
- **The subset's fields.** The spec lists winners, pole, fastest lap, pit-stop counts and Driver of the Day. The subset keeps:
  - the podium, pole and fastest lap, which "Show result" and beta.6's Atlas show;
  - the winner's time and laps, which "About lap {n}" needs.
  - Pit-stop counts and Driver of the Day are dropped: no beta.5 or beta.6 screen reads them.
- **Lap against lap uses two different cars.** The spec also allows "one driver's lap 10 and lap 50", but that needs the same onboard twice. A multiview holds one player per feed, so the second lap is picked from another car. The cost is one case the spec named; it can come back with a second player per feed.
- **`flat.strategy` splits at the middle.** In flat the app passes no fold, and `LayoutEngine` drops one for flat. So the feeds take the left half and the Lab the right half, split at the screen's middle with the 6 pt gap: 466.5 pt each on the 951 pt screen. If that is wrong, the Duo's crease (x 456–496) crosses the first 30 pt of the Lab. That goes on the untested list.
- **Then and Now outside book uses its posture's own split.** The spec says "the two stacked, closed-layout style" for other iPhones and closed. A stack is kept only for the closed (portrait) layout:
  - on laptop it would cross the fold;
  - on the flat inner screen it leaves 123 pt;
  - on a landscape iPhone it leaves nothing.
  - So laptop uses its two halves, and flat and landscape split side by side at the middle.
  - When a layout still doesn't fit, the pane opens as a sheet.
- **The race-history index lives in `LiveTiming`**, not in a new SwiftPM product. `LiveTiming` already depends on `F1TV` (for `CatalogItem`) and `Library`, and the app imports it everywhere, so `project.yml` needs no change. Beta.6's Archive Atlas imports the same types.

## File Structure

DuoCore (Foundation only):

- `Packages/DuoCore/Sources/LiveTiming/MirrorLap.swift`: lap geometry, distance series, racing and lap-against-lap readings, roles, text (Task 1).
- `Packages/DuoCore/Sources/Multiview/MirrorSync.swift`: lag smoother, rate-based sync action, gap trend (Task 1).
- `Packages/DuoCore/Sources/LiveTiming/Strategy.swift`: stints, clean laps, pace, pit now, pit loss, text (Task 2).
- `Packages/DuoCore/Sources/LiveTiming/PitCircle.swift`, `Flags.swift`, `Drivers.swift`: small internal additions (Task 2).
- `Packages/DuoCore/Sources/LiveTiming/RaceHistory.swift`: the index types, loader, lookups, catalogue match, text (Task 4).
- `Packages/DuoCore/Sources/LiveTiming/Predictions.swift`, `PredictionStore.swift` (Task 5).
- `Packages/DuoCore/Sources/Multiview/LayoutEngine.swift`: five new layouts, new regions, `offsetBy` (Task 6).
- `Packages/DuoCore/Sources/Multiview/ShowpieceSettings.swift`, `BesideCheck.swift`; `Packages/DuoCore/Sources/F1TV/PlayCoordinator.swift` (Task 7).

Script and data:

- `scripts/f1db-subset.py`, `scripts/test_f1db_subset.py` (Task 3).
- `DuoApp/Resources/RaceHistory.json`: the bundled subset (Task 3).
- `Packages/DuoCore/Tests/LiveTimingTests/Fixtures/race-history-sample.json`: three circuits (Task 3).

App (one folder per showpiece; `xcodegen generate` picks up new folders):

- `DuoApp/Mirror/`: `MirrorLapController.swift`, `MirrorHingeStrip.swift`, `MirrorHeader.swift`, `MirrorPickers.swift` (Task 8, build 23).
- `DuoApp/Strategy/`: `StrategyController.swift`, `StrategyLabView.swift`, `StintRowsCanvas.swift` (Task 9, build 24).
- `DuoApp/ThenAndNow/`: `ThenAndNowController.swift`, `ClassicPlayer.swift`, `ThenAndNowPane.swift`, `ClassicListView.swift`, `ClassicCard.swift` (Task 10, build 25).
- `DuoApp/Predictions/`: `PredictionController.swift`, `PredictionPadView.swift`, `CallGrid.swift`, `YourCallsView.swift` (Task 11, build 26).
- Shared edits: `MultiviewController.swift`, `MultiviewView.swift`, `MultiviewControls.swift`, `PlayerControls.swift`, `PlayerView.swift`, `PlayerController.swift`, `FloatingPanels.swift`, `SettingsView.swift`, `AppModel.swift`, `MultiviewLayout.swift` (`LayoutChoice`), `Config/Version.xcconfig`, `CHANGELOG.md`, `README.md`.

## Global Constraints

**Platform and language**

- iOS 27.1 deployment target; Swift 6 language mode with `SWIFT_STRICT_CONCURRENCY: complete`.
- App types that touch UI or AVFoundation are `@MainActor`. Callbacks from AVFoundation or URLSession are `@Sendable` and hop to the main actor with plain values.
- Heavy work (distance series, Strategy's stop measurement, the race-history load) runs off the main actor on plain `Sendable` values, as `TimingController` builds the console and deck.

**DuoCore and dependencies**

- DuoCore imports Foundation only. The existing conditional `import CoreGraphics` in `LayoutEngine.swift` stays.
- No third-party dependencies anywhere. No new Apple framework.
- All 706 existing tests keep passing. The only existing tests that change are the `LayoutEngineTests` named in Task 6.
- Run tests with `cd Packages/DuoCore && /opt/swift/usr/bin/swift test -j 2`, with 0 warnings.

**Fixtures**

- Tests use committed fixtures or synthetic lines only. The raw folder `spike/beta3-fixtures/` is never read, listed or touched. A task that needs raw data stops and reports BLOCKED.
- What each slice holds (per `Packages/DuoCore/Tests/LiveTimingTests/Fixtures/README.md`):
  - `sp26-race`: 2 min before lights out to 12 min after, with positions, lap times and stints. Use it for Mirror Lap, clean laps and pace.
  - `sp26-race-long`: the whole race, but TimingData has only laps, position, pit and retired flags; there are no positions and no TimingAppData. Use it for winner, podium, pit entries and the safety car.
  - Fastest lap, a second stint, and stops under a safety car need synthetic lines.
- Never write a fixture number from memory. Assert properties (for example, "the gap at the line equals the difference of the two crossing times"). Put measured values (the Mirror pair, the fuel check) in the task report.
- Synthetic `.z` lines use the existing `zLine(_:_:)` helper; the session with positions is built as `RaceFixture.load` builds it, plus `positions:`.

**Picture time and spoilers** (beta.3 and beta.4 rules hold)

- Nothing shows what the picture hasn't reached. That covers:
  - a stint bar, a pace dot, a pit estimate;
  - a prediction's tick or cross, and its score;
  - a gap;
  - the classic race's winner, pole or fastest lap (only on "Show result").
- DuoCore functions take `at t: UTCms` and read nothing after `t`. The one exception is `CarTrack.at`, which reads the next sample, at most 5 s on, to interpolate, as the map does.
- Mirror Lap: the car behind keeps the real moment, and it is the main feed (slot 0, the sound, the picture time). The car ahead is held back by a lag ≥ 0, never ahead.
- Prediction results are a pure function of picture time, so rewinding hides them again. Locks never undo. Points settled at picture time are kept for the season total.

**Hosts and privacy**

- No new hosts. Then and Now plays both videos from F1 TV. The race history is a file in the app, never fetched.
- Calls stay in the app's own storage (`KeyValueStore`, keys `predictions.`), cleared by "Clear my calls".
- Tokens, cookies, signed URLs and licence URLs are never logged, printed, put in errors or files, or committed. The classic's PLAY answer is never written down.
- Never touch `spike/beta3-fixtures/`, `stream_urls_PRIVATE.txt` or `Config/Signing.local.xcconfig`.

**Numbers**

- Mirror Lap:
  - the lag is smoothed with a 1 s time constant;
  - a seek is used only for the first alignment or an error over 1 s; otherwise the rate is corrected within ±10 %, closing the error over 2 s;
  - tolerance 0.05 s;
  - the pair's order must hold 1 s of picture time before the roles swap;
  - "too far apart" means more than 1 lap;
  - no position data means a gap over 5 s (`CarTrack.maxGapMs`);
  - lap against lap: the main feed starts 3 s before the later lap's start, and the mirror ends 2 s after that lap's line;
  - the trend is ▼ or ▲ when the gap moved more than 50 ms over the last 3 s of picture time.
- Gap colours: `GapPair.heat(gapMs:)` with `CompanionModels.heatColour` (blue at 3 s or more, amber at 2 s, red at 1 s or less; beta.4 ruling).
- Strategy:
  - clean laps: not lap 1, not an in or out lap, clear track (`TrackStatus` 1) for the whole lap, the previous lap not under a safety car or VSC, all three sectors set, and within 107 % of the stint's median lap;
  - the trend needs 5 clean laps;
  - fuel allowance 51.2 ms a lap (0.032 s/kg × 1.6 kg; checked against `sp26-race` in Task 2);
  - pit loss: this session's clean stops, else the circuit's stored value, else 22 s (`PitCircle`).
- Predictions:
  - points: winner 5; each podium place 3 exact, 1 on the podium in the wrong place; fastest lap 3; safety car 2; your driver 3 exact, 1 within two places; next to pit 2; safety car in the next 10 laps 2;
  - pre-start calls lock at lights out (`SessionStatusTimeline.started`);
  - finishing positions, fastest lap and "your driver" resolve at the chequered flag (the first `Finished`), as timing shows them then;
  - a VSC is not a safety car.
- Then and Now:
  - the second player counts as refused if its PLAY fails, or if either video stops within 30 s of the second one starting;
  - "About lap {n}" = ⌊elapsed since the mark ÷ (winner's time ÷ winner's laps)⌋ + 1, clamped to the winner's laps.
- Race history: since 1981. A session's circuit comes from an F1DB race within ±3 days of the session's date, else from its circuit name. The subset file is at most 1 MB.

**Copy** (verbatim from the spec; beta.1–beta.4 copy stays)

- Mirror Lap:
  - "Mirror Lap"; "Racing" · "Lap against lap"; "Pick two cars"; "Pick two laps"; "Fastest laps";
  - "{CODE} is {gap} behind here"; "Mirror paused — {CODE} in the pits"; "{CODE} is out — pick another car";
  - "Too far apart to mirror — pick a closer car";
  - "Mirror Lap needs two onboards and timing — not available for this race";
  - first time only: "Both cars reach each corner together. The gap on the hinge is the time between them.";
  - Settings: "Gap on the hinge".
- Strategy:
  - "Strategy"; "Stints"; "Pace"; "Pit now?"; "Out P{n}"; "{gap} behind {CODE}"; "{gap} ahead of {CODE}";
  - "In 1 lap" / "In {n} laps"; "A free stop"; "A stop now costs less (safety car)"; "estimate";
  - "Not enough clean laps yet"; "Pit now? works in races and sprints.";
  - "Strategy needs timing — not available for this session";
  - "Pit loss 21.8 s (this race, 6 stops)" / "Pit loss 21.8 s (Interlagos, stored)"; trend "+0.07 s a lap (estimate)"; Settings: "Pit loss", "Reset".
- Then and Now:
  - "Then and Now"; "Races at {circuit}"; "Watch"; "No video on F1 TV"; "Show result";
  - "Mark lights out"; "Line up the starts"; "About lap {n} (estimate)";
  - "F1 TV won't play two races at once on this account";
  - strips "2026 · Lap 23/71" and "1991 · Brazilian Grand Prix";
  - Settings: "Forget lights-out marks";
  - About: "Race history: F1DB, CC BY 4.0".
- Predictions:
  - "Predictions"; "Your calls"; "Winner"; "Podium"; "Fastest lap"; "Safety car?"; "{CODE} finishes"; "Next to pit";
  - "Safety car in the next 10 laps?"; "Locks at lights out"; "Locked"; "{n} points"; "Replay";
  - "Your calls stay on this iPhone."; "Clear my calls"; the finish grid's "Out".
- **Words this plan adds where the spec has none** (the controller may reword them in build 27):
  - "Mirror paused" alone (no position data for over 5 s);
  - "Pit loss 22.0 s (typical)" (no stop measured and none stored);
  - "Yes" / "No" on the yes/no calls;
  - "Show result"'s lines: "Winner {name} · {team}", "Pole {name}", "Fastest lap {name} {time}";
  - the Credits entry's detail, "CC BY 4.0 · race history and circuit drawings".
  - Implementers invent no other strings.

**Screens**

- Inner screen 951 × 669 pt flat, fold at x 456–496; 669 × 951 turned for laptop; the outer screen is 466 × 678 pt (measured, never hard-coded).
- 16:9 aspect-fit tiles, 6 pt margins and gaps, regions at least 200 pt wide.
- Nothing in the fold, with one exception: Mirror Lap's hinge strip (Q3).
- Tap targets at least 44 pt.

**Build, commits**

- `Config/Version.xcconfig`: `BETA_LABEL = beta.5` from Task 8. `CURRENT_PROJECT_VERSION` goes 23, 24, 25, 26 at Tasks 8, 9, 10, 11. Build 27 is the controller's fixes. `MARKETING_VERSION` stays 1.0.
- DuoCore and script tasks: one commit each. App tasks: **one commit per change**, as each task's steps list them.
- Every commit message ends with the line `Claude-Session: https://claude.ai/code/session_01VKN68QhkDTQ8vJwPcED3CM`. No other attribution line.
- No AI model names in code, docs, CHANGELOG or commit messages.
- Push to `main` as each task lands (owner's standing instruction), tested or not.
- Each app build adds a CHANGELOG section `### v1.0-beta.5, build N — …` with an **"Untested — check later"** list (beta.3's format). Everything in an app build is untested until the owner's single test round after beta.7.

**Checking app code** (no iOS compiler here)

- `/opt/swift/usr/bin/swiftc -parse` on every new or changed app file: syntax only.
- Then a careful read against the Interfaces blocks, for names, isolation and optionals.
- Logic and words belong in DuoCore, where tests run. App files hold views, AVFoundation and wiring only.
- iOS APIs only in well-known, stable forms (SwiftUI `Canvas`, `Path`, `GeometryReader`, `AVPlayer`, `AVPlayerLayer`, `AVURLAsset`, `addPeriodicTimeObserver`). Note any iOS 27 deprecation risk in the CHANGELOG's untested list.
- The owner's Mac build at the end is the first compile. `xcodegen generate` comes first: new folders `DuoApp/Mirror`, `DuoApp/Strategy`, `DuoApp/ThenAndNow` and `DuoApp/Predictions`, and the resource `DuoApp/Resources/RaceHistory.json`.

## Review Focus

1. **A rewind, seek or scrub across an answer.**
   - Stints, pace dots, Pit now?, the gap and prediction ticks show only what picture time has reached.
   - Rewinding before the flag turns ticks back to "Locked"; rewinding before lights out never unlocks a call.
   - Tests: Task 2 `nothingAfterT`; Task 5 `rewindHidesResultsKeepsLocks`, `rewindBeforeLightsOutKeepsLocks`; Task 1 `heldNeverAhead`.
2. **The race history missing, corrupt, or with no match.**
   - A missing or unreadable `RaceHistory.json`, a session at a circuit F1DB doesn't know, or a classic F1 TV doesn't have:
     - hides the "Then and Now" button, or shows "No video on F1 TV" or the card;
     - never crashes, and never shows an error alert.
   - Tests: Task 4 `corruptDataThrows`, `unknownCircuitGivesNil`, `noVideoMatchGivesNil`; Task 10 step 1's `RaceHistoryLoad.bundled()` returns nil, and the button stays hidden.
3. **F1 TV refuses the second video.**
   - The classic's PLAY fails, or either video stops within 30 s of the classic starting.
   - The classic stops, the session's own video carries on (asked again once if it stopped), and the right screen shows the card with "F1 TV won't play two races at once on this account". This is remembered for the app's run.
   - Tests: Task 7 `refusedWhenSecondFails`, `refusedWhenEitherStopsWithin30s`, `laterStopIsNotRefusal`, `besideKeepsSession`.
4. **The mirror pair changing under it.**
   - An overtake swaps the roles only after 1 s.
   - A pit stop, retirement, a 5 s gap in positions, more than a lap apart, or before both cars cross the line after the start each pause with the spec's line. The held feed then plays in plain step.
   - Tests: Task 1 `swapAfterOneSecond`, `pausesInPit`, `pausesWhenOut`, `pausesWithoutPositions`, `tooFarApartOverOneLap`, `waitsUntilBothCrossedAfterStart`.
5. **Thin or unusual data in Strategy and Predictions.**
   - Under 5 clean laps: no trend number ("Not enough clean laps yet").
   - Under a safety car: no number unless this session measured a stop under one.
   - Qualifying and practice: stints only.
   - Predictions in a non-race session are not offered; with no driver picked, the "{CODE} finishes" call is hidden.
   - Tests: Task 2 `trendHiddenUnderFiveCleanLaps`, `safetyCarNoteWithoutNumber`, `qualifyingHasStintsOnly`; Task 5 `onlyRacesAndSprints`, `noDriverNoFinishCall`.

---

## DuoCore and data tasks

Tasks 1, 2, 3, 5 and 6 need nothing from each other and can run in parallel, in separate worktrees. Task 4 needs Task 3's sample fixture. Task 7 needs Task 1's `MirrorMode` and `LapPick`.

### Task 1: Mirror Lap engine

**Files:**

- Create: `Packages/DuoCore/Sources/LiveTiming/MirrorLap.swift`, `Packages/DuoCore/Sources/Multiview/MirrorSync.swift`
- Test: `Packages/DuoCore/Tests/LiveTimingTests/MirrorLapTests.swift`, `Packages/DuoCore/Tests/MultiviewTests/MirrorSyncTests.swift`

**Interfaces:**

- Consumes:
  - `CarTrack` (`times`, `at(_:)`, `mapPoint(at:)`, `maxGapMs`), `PositionSeries`;
  - `TrackGeometry(outline:)` and `progress(of:)`, `OutlineTracer.startFinish(outline:crossings:tracks:)`, `OutlineTracer.outline(_:startingAt:)`;
  - `TimingTimeline.completedLaps(of:upTo:)`, `state(of:at:)`, `lineCrossings(upTo:)`;
  - `SessionStatusTimeline.started`, `GapPair.defaultPair(favourite:at:session:)`, `GapTrend`, `SyncAction`.
- Produces (`LiveTiming`):
  - `public struct LapGeometry: Sendable`:
    - `init?(outline: [TrackPoint], startIndex: Int, forward: Bool)`: nil under 4 points;
    - `func fraction(of p: TrackPoint) -> Double`: 0..<1 from the line, in driving direction;
    - `static func drivesForward(_ geometry: TrackGeometry, positions: PositionSeries) -> Bool`: a port of the app's `TrackMap.drivesForward`, unchanged;
    - `static func make(outline: [TrackPoint], session: LoadedSession) -> LapGeometry?`: the start from `OutlineTracer.startFinish` over the whole session's crossings, and the direction from `drivesForward`. Geometry only, never shown as data.
  - `public struct DistanceSeries: Sendable, Equatable`:
    - `times: [UTCms]`, `distance: [Double]`: race distance in laps, never decreasing;
    - `static func build(car: String, session: LoadedSession, lap: LapGeometry, upTo t: UTCms) -> DistanceSeries`;
    - `mutating func extend(car: String, session: LoadedSession, lap: LapGeometry, upTo t: UTCms)`: appends samples after the last one (live);
    - `func distance(at t: UTCms) -> Double?` and `func time(atDistance d: Double) -> UTCms?`: interpolated; nil outside the series or across samples more than `CarTrack.maxGapMs` apart.
  - `public enum MirrorMode: String, Codable, Sendable, CaseIterable { case racing, lapAgainstLap }`
  - `public struct LapPick: Codable, Sendable, Hashable { public var car: String; public var lap: Int }`
  - `public enum MirrorPause: Sendable, Equatable { case beforeStart, inPit(car: String), out(car: String), noPosition(car: String), tooFarApart, lapDone, unavailable }`
  - `public struct MirrorReading: Sendable, Equatable`:
    - `main: String`, the car that keeps the real moment;
    - `held: String`;
    - `lagMs: Int64`, ≥ 0: how far behind the main feed the held feed runs;
    - `gapMs: Int`: racing, the time between them (≥ 0); lap against lap, the running lap-time difference (+ when the main car's lap is slower so far).
  - `public enum MirrorState: Sendable, Equatable { case mirroring(MirrorReading), paused(MirrorPause) }`
  - `public enum MirrorLap`:
    - statics: `maxApartLaps = 1.0`, `swapHoldMs: Int64 = 1_000`, `leadInMs: Int64 = 3_000`, `lapTailMs: Int64 = 2_000`;
    - `static func racing(_ a: String, _ b: String, at t: UTCms, session: LoadedSession, series: [String: DistanceSeries]) -> MirrorState`;
    - `static func lapAgainstLap(_ x: LapPick, _ y: LapPick, at t: UTCms, session: LoadedSession, series: [String: DistanceSeries]) -> MirrorState`;
    - `static func lapWindow(_ pick: LapPick, at t: UTCms, session: LoadedSession) -> (start: UTCms, end: UTCms)?`: from the car's previous crossing to this lap's crossing, both ≤ t; nil without a previous crossing;
    - `static func pickableLaps(of car: String, at t: UTCms, session: LoadedSession) -> [CompletedLap]`: laps with a window at `t`;
    - `static func fastestLaps(_ a: String, _ b: String, at t: UTCms, session: LoadedSession) -> (LapPick, LapPick)?`: each car's quickest pickable lap with a time;
    - `static func defaultPair(favourite: String?, at t: UTCms, session: LoadedSession) -> (String, String)?`: `GapPair.defaultPair`.
  - `public struct MirrorRoles: Sendable`: `init()`; `mutating func settle(_ state: MirrorState, at t: UTCms) -> MirrorState`. It keeps the previous `main` until the other order has held `swapHoldMs`; while it holds, the lag reads 0. A `.paused` state or a backward step resets it.
  - `public enum MirrorText`:
    - `pill(gapMs: Int, mode: MirrorMode) -> String`: racing "+0.84"; lap against lap "+0.21" or "−0.21" (U+2212); two decimals;
    - `behindHere(tla: String, gapMs: Int) -> String`: "HAM is 0.84 s behind here";
    - `pause(_ p: MirrorPause, session: LoadedSession) -> String?`: the spec's lines, "Mirror paused" for `.noPosition`, nil for `.beforeStart` and `.lapDone`;
    - `notAvailable`, `firstTimeHint`, `title`, `racing`, `lapAgainstLap`, `pickTwoCars`, `pickTwoLaps`, `fastestLaps`, `gapOnHinge`: the Global Constraints copy.
- Produces (`Multiview`, `MirrorSync.swift`):
  - `public struct MirrorSmoother: Sendable`:
    - `static let timeConstant = 1.0`;
    - `init()`;
    - `mutating func update(lagSeconds: Double, at clock: TimeInterval) -> (lag: Double, rate: Double)`: exponential smoothing with α = min(dt / 1 s, 1), and the rate of the smoothed lag (s per s). The first update, or one more than 1 s after the last, resets to the raw lag with rate 0;
    - `mutating func reset()`.
  - `public enum MirrorSync`: statics `tolerance = 0.05`, `seekThreshold = 1.0`, `correctionSeconds = 2.0`, `maxRateChange = 0.1`; `static func action(error: Double?, lagRate: Double, baseRate: Double, aligned: Bool) -> SyncAction`.
  - `public struct MirrorTrend: Sendable`: `init()`; `mutating func update(gapMs: Int, at t: UTCms) -> GapTrend?`. It compares with the gap 3 s earlier: `.closing` or `.growing` beyond 50 ms, else `.steady`; nil until 3 s of history; reset on a backward step.

The distance series and readings are not determined by the signatures. Build them like this:

```swift
// DistanceSeries.build: one car, samples in time order, (0,0) samples skipped.
// k(u) = laps completed at u: the last CompletedLap with crossedAt <= u (0 if none).
// Race: start at lights out; a car whose first fraction is > 0.5 with k == 0 sits on the grid
// behind the line, so base = -1. Otherwise base = k(first sample).
for sample (u, p = lap.fraction(of: point)) {
    if p - prev < -0.5 { base += 1 } else if p - prev > 0.5 { base -= 1 }   // wrap at the line
    var d = Double(base) + p
    if let c = nextCrossing, u >= c.crossedAt {                 // re-anchor once per crossing
        if abs(d - Double(c.lap)) > 0.5 { let fix = (Double(c.lap) - d).rounded(); base += Int(fix); d += fix }
        advance nextCrossing
    }
    prev = p
    append(u, max(d, distance.last ?? d))                       // never decreasing
}
// time(atDistance:): binary search for the last index with distance <= d; interpolate to the
// next sample; nil when d is outside the series or the bracket spans > CarTrack.maxGapMs.

// racing(a, b, t):
//   either car retired or stopped → .out(car); in the pit lane (inPit or pitOut) → .inPit(car);
//   da, db = distance(at: t) else → .noPosition(car);
//   race and either < 0 → .beforeStart;
//   ahead = the larger (a on a tie), behind = the other;
//   max - min > maxApartLaps → .tooFarApart;
//   tAhead = series[ahead].time(atDistance: min(da, db)) else → .noPosition(ahead);
//   lag = t - tAhead → .mirroring(main: behind, held: ahead, lagMs: lag, gapMs: lag).

// lapAgainstLap(x, y, t): windows wx, wy else .unavailable; x.car == y.car → .unavailable.
//   later = the window that starts later (main); earlier = held.
//   t < later.start → lag = later.start - earlier.start, gap 0.
//   t > later.end + lapTailMs → .lapDone.
//   f = dLater(t) - dLater(later.start); te = sEarlier.time(atDistance: dEarlier(earlier.start) + f).
//   lag = t - te; gap = (t - later.start) - (te - earlier.start).
```

```swift
// MirrorSync.action: the held feed follows a lag that keeps changing, mostly by rate.
guard let error, error.isFinite else { return .none }          // error: + = held feed ahead
if !aligned || abs(error) > seekThreshold { return .seek(by: -error) }
if abs(error) <= tolerance && abs(lagRate) < 0.005 { return .none }
let follow = 1 - min(max(lagRate, -maxRateChange), maxRateChange)
let factor = min(max(follow - error / correctionSeconds, 1 - maxRateChange), 1 + maxRateChange)
return .nudge(rate: baseRate * factor)
```

- [ ] **Step 1: Write the failing fixture tests** (`MirrorLapTests`; a `MirrorFixture.race()` helper loads `sp26-race` as `RaceFixture.load` does, plus `PositionSeries.parse` of `Position.z.jsonStream` and `LapGeometry.make` from `circuit-14-2026.json`):
  - `fractionNearZeroAtTheLine`: at ≥ 90 % of the slice's line crossings, the crossing car's fraction is within 0.02 of 0 (or above 0.98).
  - `distanceRisesOneLapPerCrossing`: each car's distance at successive crossings differs by 1 ± 0.03.
  - `distanceNeverDecreases`.
  - `timeAtDistanceInvertsDistance`: for every 10th sample time `u` whose distance differs from both neighbours' (the never-decreasing clamp makes flat stretches, which can't invert), `time(atDistance: distance(at: u)!)` is within 50 ms of `u` for at least 95 % of them.
  - `gapAtLineEqualsCrossingDifference`:
    - find the pair: two cars running within 2 s of each other at every crossing for at least 4 laps of the slice, with the smallest mean gap;
    - at the behind car's crossings of lap k, compare `racing(...)`'s `gapMs` with `cB(k) − cA(k)`. Timing lines arrive with jitter, so assert the median error ≤ 150 ms and the largest ≤ 400 ms;
    - if either fails, don't loosen it: stop and report the errors (O1);
    - write the pair's codes, the gaps and the errors in the task report; build 23's CHANGELOG names the pair.
  - `heldNeverAhead`: stepping the pair at 500 ms through the slice, every `.mirroring` has `lagMs >= 0` and `main` is the car behind.
  - `drivesForwardOnInterlagos`: over 90 % of 2 s steps, a car's fraction increases.
- [ ] **Step 2: Write the failing synthetic tests** (two cars on `circuit-square.json`, positions from `zLine`, TimingData lines for crossings, pits and retirements):
  - `swapAfterOneSecond`: B passes A; `MirrorRoles` keeps `main == B` (lag 0) until 1 000 ms after the pass, then `main == A`.
  - `pausesInPit`, `pausesWhenOut`, `pausesWithoutPositions` (a 6 s hole in B's samples), `tooFarApartOverOneLap`, `waitsUntilBothCrossedAfterStart`.
  - `lapAgainstLapStartsLevel`: before and at the later lap's start, the lag is `later.start − earlier.start` and the gap is 0.
  - `lapAgainstLapDeltaSigned`: the later lap is 0.3 s slower to the half-lap point, so the gap is +300 ± 20 there; `lapDone` 2 s after its line.
  - `sameCarLapsUnavailable`, `lapWindowNeedsPreviousCrossing`, `lapsAfterTNotPickable`, `fastestLapsPicksEachBest`.
  - `pillTexts`: 840 → "+0.84"; −210 lap against lap → "−0.21"; 0 → "+0.00".
  - `pauseTexts`: the exact copy for each pause; `behindHere`.
- [ ] **Step 3: Write the failing `MirrorSyncTests`:**
  - `firstAlignmentSeeks`, `beyondOneSecondSeeks`, `noneWithinTolerance`;
  - `followsLagDrift`: error 0, lagRate 0.05 → nudge 0.95 × base;
  - `correctsErrorOverTwoSeconds`: error +0.1, lagRate 0 → 0.95 × base; +0.4 → clamped 0.9 × base;
  - `smootherHalvesAStep`: a 1 s step at 0.5 s updates reads 0.5, then 0.75;
  - `smootherResetsAfterGap`;
  - `trendOverThreeSeconds`.
- [ ] **Step 4: Run the tests.** `cd Packages/DuoCore && /opt/swift/usr/bin/swift test -j 2 --filter "Mirror"`. Expected: FAIL (types missing).
- [ ] **Step 5: Implement** `MirrorLap.swift` and `MirrorSync.swift` as the Interfaces and the sketches say.
- [ ] **Step 6: Run all tests.** Expected: PASS (706 + new), 0 warnings.
- [ ] **Step 7: Commit** "Mirror Lap: race-distance series, gap, pauses and rate-based sync".

### Task 2: Strategy logic

**Files:**

- Create: `Packages/DuoCore/Sources/LiveTiming/Strategy.swift`
- Modify:
  - `PitCircle.swift`: extract the body of `rejoin(car:at:session:pitLossMs:)` into an internal `rejoin(car: String, gaps: [String: Int], inPit: Set<String>, leader: String?, pitLossMs: Int) -> Rejoin?`; the public one calls it.
  - `Flags.swift`: an internal `func clearThroughout(from: UTCms, to: UTCms) -> Bool`, true when no red flag overlaps and every TrackStatus code in force during [from, to] is 1.
  - `Drivers.swift`: `TimingSessionInfo.circuitShortName: String` (SessionInfo `Meeting.Circuit.ShortName`, "" when missing), a defaulted last init parameter.
- Test: `Packages/DuoCore/Tests/LiveTimingTests/StrategyTests.swift`

**Interfaces:**

- Consumes: `StintTimeline.at(_:)` (`Stint`), `TimingTimeline` (`completedLaps(of:upTo:)`, `at(_:)`), `PitCircle` internals (`gapsToLeader`, `pitStops(of:upTo:timing:)`, `crossings`, `typicalLapMs(of:at:session:)`, `sessionStops(until:session:)`, `pitLossMs(sessionStops:storedMs:)`, `secondsText`), `TrackFlags.spans`, `HeaderTimeline.at(_:).totalLaps`, `Tower.numberOrder`.
- Produces:
  - `public struct StintBar: Sendable, Equatable { compound: String; isNew: Bool; fromLap: Int; toLap: Int; running: Bool }`. Each stint's laps run are `totalLaps − startLaps`; `fromLap` is 1 + the laps run on earlier stints.
  - `public struct StintRow: Sendable, Equatable { number: String; tla: String; teamColour: String; position: Int?; bars: [StintBar] }`.
  - `public struct PaceLap: Sendable, Equatable { lap: Int; ms: Int; clean: Bool }`.
  - `public struct PaceTrend: Sendable, Equatable { laps: [PaceLap]; slopeMsPerLap: Double?; interceptMs: Double? }`: the fitted line's value at the stint's first lap. The slope and intercept are nil under 5 clean laps.
  - `public struct RejoinLine: Sendable, Equatable { position: Int; behind: String?; behindMs: Int; ahead: String?; aheadMs: Int }`: `ahead` is the next car on track behind the rejoin point (the "ahead of {CODE}" car).
  - `public struct PitNow: Sendable, Equatable { now: RejoinLine; inLaps: [RejoinLine]; free: Bool; safetyCar: Bool; safetyCarLossMs: Int? }`: `inLaps` holds in 1, 2 and 3 laps.
  - `public enum PitLossSource: Sendable, Equatable { case session(stops: Int), stored, typical }` and `public struct PitLossInUse: Sendable, Equatable { ms: Int; source: PitLossSource }`.
  - `public enum Strategy`:
    - statics: `fuelMsPerLap = 51.2`, `minCleanLaps = 5`, `cleanFactor = 1.07`, `projectedLaps = [1, 2, 3]`;
    - `static func stints(at t: UTCms, session: LoadedSession) -> [StintRow]`: in race order; cars without a position follow by number;
    - `static func cleanLaps(of car: String, at t: UTCms, session: LoadedSession) -> [PaceLap]`: the running stint's timed laps, each marked clean or not;
    - `static func pace(of car: String, at t: UTCms, session: LoadedSession) -> PaceTrend?`: nil outside races and sprints. The fit is least squares of `ms + fuelMsPerLap × (lap − firstLap)` over the clean laps;
    - `static func pitNow(car: String, at t: UTCms, session: LoadedSession, pitLossMs: Int) -> PitNow?`: nil outside races, and for a car in the pits, retired or stopped;
    - `static func pitLoss(at t: UTCms, session: LoadedSession, storedMs: Int?) -> PitLossInUse`;
    - `static func safetyCarLossMs(until t: UTCms, session: LoadedSession) -> Int?`: the median cost of the stops whose pit entry falls in a safety car or VSC span, measured as `sessionStops` measures, in 5–45 s; nil with none.
  - `public enum StrategyText`: `out(_ position: Int)`, `behind(ms:tla:)`, `ahead(ms:tla:)`, `inLaps(_ n: Int)`, `trend(slopeMsPerLap:)` ("+0.07 s a lap (estimate)"; "−0.02 …" with U+2212), `pitLoss(_ loss: PitLossInUse, circuit: String) -> String`, and the constants (`title`, `stints`, `pace`, `pitNowTitle`, `freeStop`, `safetyCarNote`, `notEnoughCleanLaps`, `racesOnly`, `noTiming`).
- Projection rule (not determined by the signatures):
  - For each car on track, `lapMs(c, k)` is its predicted **raw** lap time k laps ahead, for lap L + k:
    - with a trend: `interceptMs + (slopeMsPerLap − fuelMsPerLap) × (L + k − firstLap)`. The fuel allowance comes back out, so stints that began on different laps compare fairly;
    - without one: `PitCircle.typicalLapMs`, flat.
  - `gap(c, n) = gap(c) + Σ_{k=1…n} (lapMs(c, k) − lapMs(leader, k))`, where `gap(c)` comes from `PitCircle.gapsToLeader`.
  - Cars with neither keep their gap.
  - "In n laps" is the internal `rejoin` over these projected gaps.
  - "A free stop": the gap to the next car behind on track is more than the pit loss.
  - Under a safety car or VSC at `t`, `safetyCar` is true, and the lines use `safetyCarLossMs` when it exists (else the app shows only the note).

- [ ] **Step 1: Write the failing fixture tests** (`RaceFixture.race()`, `sp26-race`):
  - `stintsMatchTimingAppData`: at the slice's last line, each car's running bar has the compound of its last `Stint`, and `toLap − fromLap + 1 == totalLaps − startLaps`.
  - `stintRowsInRaceOrder`.
  - `nothingAfterT`: at three cuts, `stints`, `cleanLaps` and `pitNow` from `RaceFixture.load(…, cutAt:)` equal the full session's at the same `t`.
  - `rejoinNowMatchesPitCircle`: for every car at the slice end, `pitNow.now`'s position, `behind` and `behindMs` equal `PitCircle.rejoin`'s.
  - `fuelCheckOnSlice`:
    - at least one car has a trend at the slice's end (≥ 5 clean laps), so the Lab can show one on this replay;
    - the median corrected slope over those cars is within ±300 ms a lap. If it isn't, stop and report: the allowance is wrong for this data;
    - report the median raw and corrected slopes and the count of cars (corrected is always raw + 51.2, so it is the size that is checked, not the direction).
- [ ] **Step 2: Write the failing synthetic tests:**
  - `cleanLapRules`: lap 1, an in lap, an out lap, a lap under a yellow TrackStatus, the lap after a safety car, a lap with an empty sector and a lap over 107 % are each not clean.
  - `trendHiddenUnderFiveCleanLaps`.
  - `trendSlopeWithFuel`: laps 2–7 all at 90 000 ms give a slope of +51.2 and the text "+0.05 s a lap (estimate)".
  - `projectionWithEqualPaceEqualsNow`, `projectionFasterCarBehindCloses`.
  - `projectionIgnoresStintStart`: equal raw laps, but stints that began 19 laps apart; "In 3 laps" equals now.
  - `freeStopWhenGapBehindOverLoss`.
  - `safetyCarNoteWithoutNumber`, `safetyCarLossFromStopsUnderOne`.
  - `secondStintStartsAfterFirst`: synthetic TimingAppData with two stints gives bars 1–20 and 21–(running).
  - `qualifyingHasStintsOnly`: `pace` and `pitNow` are nil, and `stints` is not empty.
  - `pitLossSources`: session (with its stop count), stored, typical (22 000).
  - `strategyTexts`: every constant, `out(7)` "Out P7", `behind(ms: 1400, tla: "ALO")` "1.4 s behind ALO", `ahead(ms: 2000, tla: "GAS")` "2.0 s ahead of GAS", `inLaps(1)` "In 1 lap", `inLaps(2)` "In 2 laps", and the three `pitLoss` forms.
  - `circuitShortNameParsed`: "Interlagos" from `sp26-race/SessionInfo.json`; "" when missing.
- [ ] **Step 3: Run the tests.** Expected: FAIL.
- [ ] **Step 4: Implement.** `PitCircle.rejoin`'s refactor keeps every `PitCircleTests` passing unchanged.
- [ ] **Step 5: Run all tests.** Expected: PASS, 0 warnings.
- [ ] **Step 6: Commit** "Strategy: stints, clean laps, pace trend and pit-now projections".

### Task 3: F1DB subset script and the bundled race history

**Files:**

- Create:
  - `scripts/f1db-subset.py`
  - `scripts/test_f1db_subset.py`
  - `DuoApp/Resources/RaceHistory.json` (generated)
  - `Packages/DuoCore/Tests/LiveTimingTests/Fixtures/race-history-sample.json` (generated, three circuits)
- Modify: `Packages/DuoCore/Tests/LiveTimingTests/Fixtures/README.md` (one paragraph on the sample).

**Interfaces:**

- Consumes: the F1DB clone at `/tmp/claude-0/-home-user/40221f04-24fc-5e68-a3d0-460899d59c25/scratchpad/f1db-src`.
  - It is a `blob:none` partial clone with a sparse checkout. Its HEAD must be `4e06358bab6493eec219e9479283cced5f40c8e3`.
  - It needs these sparse paths: `src/data/circuits`, `src/data/countries`, `src/data/drivers`, `src/data/constructors`, `src/data/grands-prix`, `src/data/seasons`, `src/assets/circuits/black-outline`. The plan's author added `src/data/countries` and `src/assets/circuits/black-outline` to the checkout; check that all seven are there.
  - The clone is downloaded data, so run the script with `python3 -I`, from the repository root, never from inside the clone.
  - If the scratchpad was cleared, recreate the clone:
    ```bash
    git clone --filter=blob:none --no-checkout https://github.com/f1db/f1db.git <dir>
    git -C <dir> sparse-checkout set src/data/circuits src/data/countries src/data/drivers \
        src/data/constructors src/data/grands-prix src/data/seasons src/assets/circuits/black-outline
    git -C <dir> checkout 4e06358bab6493eec219e9479283cced5f40c8e3
    ```
- Produces:
  - `python3 -I scripts/f1db-subset.py --f1db <clone> --out <file> [--circuits id,id,…]`. It:
    - refuses unless `git -C <clone> rev-parse HEAD` is the pinned commit (`PINNED_COMMIT` at the top of the script, with the licence and source URL in a comment);
    - reads YAML with `yaml.load(f, Loader=yaml.BaseLoader)`, so every scalar stays a string: `date: 1991-03-24` and `time: 17:00` would otherwise become a date and the number 1020. Numbers are converted on purpose. Without PyYAML it exits with "needs PyYAML";
    - prints `size: <bytes>`, `races: <n>`, `layouts: <n>`, `circuits: <n>`, and refuses over 1 048 576 bytes.
  - **The JSON** (format 1): sorted keys, `separators=(",", ":")`, `ensure_ascii=False`, the same bytes on every run.
    ```json
    {
      "format": 1,
      "source": {
        "name": "F1DB",
        "licence": "CC BY 4.0",
        "url": "https://github.com/f1db/f1db",
        "commit": "4e06358bab6493eec219e9479283cced5f40c8e3"
      },
      "firstSeason": 1981,
      "drivers": { "ayrton-senna": { "name": "Ayrton Senna", "code": "SEN" } },
      "constructors": { "mclaren": "McLaren" },
      "circuits": [
        {
          "id": "interlagos",
          "name": "José Carlos Pace",
          "fullName": "Autódromo José Carlos Pace",
          "previousNames": ["Autódromo de Interlagos"],
          "place": "São Paulo",
          "country": "Brazil",
          "layouts": [{ "id": "interlagos-2", "points": [[0.123, 0.456]] }]
        }
      ],
      "races": [
        {
          "season": 1991,
          "round": 2,
          "date": "1991-03-24",
          "grandPrix": "Brazilian Grand Prix",
          "circuit": "interlagos",
          "layout": "interlagos-2",
          "laps": 71,
          "result": {
            "podium": [{ "driver": "ayrton-senna", "constructor": "mclaren" }],
            "winnerTime": "1:38:28.128",
            "winnerLaps": 71,
            "pole": "ayrton-senna",
            "fastestLap": { "driver": "nigel-mansell", "time": "1:20.436" }
          }
        }
      ]
    }
    ```
    - `races`: every race from 1981 on, including ones scheduled but not yet run, sorted by season and round. `result` is absent until `race-results.yml` has a winner.
    - `grandPrix` is the grand prix's `fullName`, so "São Paulo Grand Prix" and "Brazilian Grand Prix" stay apart.
    - `pole` is qualifying P1, else starting-grid P1; `fastestLap` is `fastest-laps.yml` P1.
    - `country` is `countries/<id>.yml`'s `name`.
    - `drivers` and `constructors` hold only the ids the races use. `circuits` holds only circuits with a race in the file, sorted by id. `layouts` holds only those races' layouts.
  - **Drawings:** for each layout, take `black-outline/<layoutId>.svg`'s path whose style has `stroke: #000`:
    - flatten every command (`M L H V C S Q T A Z`, absolute and relative): curves into 8 segments; arcs by the W3C endpoint-to-centre conversion, 8 segments each;
    - keep the **longest subpath** only (`buenos-aires-1` has 9 and `zeltweg-1` has 2);
    - simplify with Ramer–Douglas–Peucker at ε = 0.5 SVG units, at most 200 points (raise ε until it fits);
    - normalise: subtract the minimum, divide by the larger side, so the larger side spans 0–1; keep SVG's y-down; round to 3 decimals; drop a closing point equal to the first.
    - A `translate` transform is ignored (normalising removes it). Any other transform stops the script. Today only `ain-diab-1`, from before 1981, has one.

- [ ] **Step 1: Check the clone** (HEAD, the sparse paths, `ls src/assets/circuits/black-outline | wc -l` = 160). Re-add the sparse paths if any is missing.
- [ ] **Step 2: Write the failing `scripts/test_f1db_subset.py`** (`unittest`; it inserts its own directory into `sys.path` because `-I` leaves it out):
  - `test_relative_and_absolute_moves`;
  - `test_arc_endpoint_reached` (an `a` arc ends at its endpoint within 1e-6);
  - `test_cubic_and_smooth_cubic`;
  - `test_longest_subpath_kept`;
  - `test_rdp_caps_points`;
  - `test_normalised_into_unit_box`;
  - `test_lap_time_kept_verbatim` ("1:38:28.128" stays a string; turning it into ms is Task 4's job);
  - `test_strings_loader_keeps_dates_and_times` (`date: 1991-03-24` and `time: 17:00` read back as those strings);
  - `test_refuses_other_commit`.
  - Run `python3 -I scripts/test_f1db_subset.py`. Expected: FAIL.
- [ ] **Step 3: Write the script.**
- [ ] **Step 4: Run the tests** (expected PASS), then build both files:
  ```bash
  python3 -I scripts/f1db-subset.py --f1db <clone> --out DuoApp/Resources/RaceHistory.json
  python3 -I scripts/f1db-subset.py --f1db <clone> --circuits interlagos,monaco,silverstone \
      --out Packages/DuoCore/Tests/LiveTimingTests/Fixtures/race-history-sample.json
  ```
  - Run the first command twice; `cmp` the outputs (deterministic).
  - Check 1991 Brazil by eye: round 2, 1991-03-24, `interlagos-2`, 71 laps, podium Senna / Patrese / Berger, winner time 1:38:28.128, fastest lap Mansell 1:20.436.
  - Report the printed size and counts.
- [ ] **Step 5: Privacy scan** of both JSON files and the script: no token, URL other than F1DB's repository, or personal data.
- [ ] **Step 6: Commit** "Race history: F1DB subset script and the bundled index (CC BY 4.0, F1DB 4e06358)". The commit contains the script, its test, the two JSON files and the README paragraph, never the clone.

### Task 4: Race-history index in DuoCore

**Files:**

- Create: `Packages/DuoCore/Sources/LiveTiming/RaceHistory.swift`
- Test: `Packages/DuoCore/Tests/LiveTimingTests/RaceHistoryTests.swift`

**Interfaces:**

- Consumes: Task 3's JSON format 1 and its sample fixture; `CatalogItem` (`contentId`, `title`, `year`, `durationSeconds`, `genre`, `subtype`, `timingRef?.circuitKey`); `TrackPoint`.
- Produces (**the stable interface beta.6's Archive Atlas reuses**):
  - `public enum RaceHistoryError: Error, Sendable { case unreadable, unknownFormat(Int) }`
  - `public struct HistoryPerson: Sendable, Equatable { id: String; name: String; code: String }`
  - `public struct HistoryPodiumPlace: Sendable, Equatable { driver: HistoryPerson; constructor: String }`
  - `public struct HistoryLayout: Sendable, Equatable { id: String; points: [TrackPoint] }`: normalised 0–1, y down.
  - `public struct HistoryCircuit: Sendable, Equatable, Identifiable { id; name; fullName; previousNames: [String]; place; country; layouts: [HistoryLayout] }`
  - `public struct HistoryResult: Sendable, Equatable { podium: [HistoryPodiumPlace]; winnerTimeMs: Int?; winnerLaps: Int?; pole: HistoryPerson?; fastestLap: HistoryPerson?; fastestLapTime: String? }`
  - `public struct HistoryRace: Sendable, Equatable, Identifiable { id: String; season: Int; round: Int; date: String; grandPrix: String; circuitId: String; layoutId: String; laps: Int; result: HistoryResult? }`: `id` is "1991-02".
  - `public struct RaceHistory: Sendable`:
    - `static let resourceName = "RaceHistory"`, `resourceExtension = "json"`;
    - `let commit: String`, `firstSeason: Int`, `circuits: [HistoryCircuit]`, `races: [HistoryRace]`;
    - `init(data: Data) throws`: throws on bad JSON, a format other than 1, or a race naming an unknown circuit, driver or constructor;
    - `func circuit(_ id: String) -> HistoryCircuit?`, `func layout(_ id: String) -> HistoryLayout?`;
    - `func races(at circuitId: String) -> [HistoryRace]`: newest first;
    - `func race(near date: Date, days: Int = 3) -> HistoryRace?`;
    - `func circuitId(sessionDate: Date?, circuitName: String) -> String?`: the race near the date, else a match of the folded name (case and diacritics ignored) to a circuit's id, name, fullName, previousNames or place; nil otherwise.
  - `public enum ClassicMatch`:
    - `static func video(for race: HistoryRace, in items: [CatalogItem], circuitKey: Int?) -> CatalogItem?`:
      - candidates have the race's season (`year`, else the title's first four digits), no ":" in the title, no "highlight" (any case), and are at least an hour long (or have no duration);
      - first the folded title contains the folded `grandPrix` (or its "Grand Prix" → "GP" form); else an item whose `timingRef?.circuitKey == circuitKey`;
      - the longest wins, then the lowest `contentId`.
    - `static func aboutLap(elapsedMs: Int64, race: HistoryRace) -> Int?`: nil without a result, winner time or laps, and for a negative elapsed time.
    - `static func defaultPick(races: [HistoryRace], videos: [String: CatalogItem], lastPicked: String?, mostWatched: [CatalogItem]) -> HistoryRace?`: last picked if it has a video; else the first of `mostWatched` (in `archiveRaces()` order) that is one of the races' videos; else the oldest race with a video.
  - `public enum ClassicText`:
    - `racesAt(_ circuit: HistoryCircuit) -> String` ("Races at Autódromo José Carlos Pace");
    - `nowLine(year: Int, lap: Int?, total: Int?) -> String` ("2026 · Lap 23/71", "2026" without a lap);
    - `thenLine(_ race: HistoryRace) -> String` ("1991 · Brazilian Grand Prix");
    - `aboutLap(_ n: Int) -> String`;
    - `resultLines(_ result: HistoryResult) -> [String]` ("Winner Ayrton Senna · McLaren", "Pole Ayrton Senna", "Fastest lap Nigel Mansell 1:20.436");
    - constants: `title`, `watch`, `noVideo`, `showResult`, `markLightsOut`, `lineUp`, `refused`, `forgetMarks`, `credit` ("Race history: F1DB, CC BY 4.0").

- [ ] **Step 1: Write the failing tests:**
  - `loadsSample`: the three circuits and their races.
  - `bundledFileHas1991Brazil`: reads `DuoApp/Resources/RaceHistory.json` by `#filePath` and checks:
    - commit `4e06358bab6493eec219e9479283cced5f40c8e3`, `firstSeason` 1981;
    - race "1991-02": date "1991-03-24", layout `interlagos-2`, 71 laps, podium `ayrton-senna`, `riccardo-patrese`, `gerhard-berger`;
    - `winnerTimeMs` 5 908 128, fastest lap Nigel Mansell "1:20.436";
    - every layout's points lie in 0…1, and the larger side spans 1 ± 0.001.
  - `racesAtNewestFirst`.
  - `circuitByDate`: 2026-11-08 and 2026-11-06 both give `interlagos`.
  - `circuitByName`: no race near 1970-01-01, and the name "Interlagos" gives `interlagos`.
  - `unknownCircuitGivesNil`, `corruptDataThrows`, `unknownFormatThrows`.
  - `matchByName`, `matchByShortGP`, `skipsHighlightsAndReviews`, `matchByCircuitKey`, `noVideoMatchGivesNil`, `prefersLongest`.
  - `aboutLap`: 1991 Brazil at 0 ms → 1; at 83 213 ms → 1 (a lap is 83 213.07 ms); at 83 214 ms → 2; at 10 h → 71; −1 → nil; a race without a result → nil.
  - `defaultPickOrder`.
  - `classicTexts`: each string above, exact.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement** with `JSONDecoder` over private `Decodable` mirrors of format 1. Lap times parse as `h:mm:ss.fff` or `m:ss.fff`.
- [ ] **Step 4: Run all tests.** Expected: PASS, 0 warnings.
- [ ] **Step 5: Commit** "Race history: index, circuit lookup and F1 TV match".

### Task 5: Prediction card and store

**Files:**

- Create: `Packages/DuoCore/Sources/LiveTiming/Predictions.swift`, `PredictionStore.swift`
- Test: `Packages/DuoCore/Tests/LiveTimingTests/PredictionsTests.swift`

**Interfaces:**

- Consumes: `SessionStatusTimeline.started` and `changes` (the first `Finished` after lights out), `TimingTimeline.at(_:)` (position, retired, stopped), `RaceEvents.list(until:session:)` (`.pit(car:)`, `.fastestLap(car:)`, lap of an event), `TrackFlags.spans` (`.safetyCar` only), `TimingSessionInfo.isRace`, `year`, `KeyValueStore`.
- Produces:
  - `public enum CallKind: String, Codable, Sendable, CaseIterable { case winner, podium, fastestLap, safetyCar, myDriverFinish, nextToPit, safetyCarInTen }`: the first five are made before the start, the last two during the race.
  - `public enum CallPick: Codable, Sendable, Equatable { case car(String), podium([String]), yesNo(Bool), finish(Int?) }`: `finish(nil)` is "Out".
  - `public struct Call: Codable, Sendable, Equatable, Identifiable { id: String; kind: CallKind; pick: CallPick; madeAt: UTCms; lockedAt: UTCms?; startLap: Int?; driver: String? }`: `startLap` is set for `safetyCarInTen`, `driver` for `myDriverFinish`.
  - `public enum CallOutcome: Sendable, Equatable { case open, locked, right(points: Int), partly(points: Int), wrong, void }`
  - `public struct PredictionCard: Codable, Sendable, Equatable { sessionKey: String; season: Int?; title: String; isReplay: Bool; calls: [Call]; settled: [String: Int] }`: `settled` is points by call id, kept once reached.
  - `public enum Predictions`:
    - point statics: `winnerPoints = 5`, `podiumExact = 3`, `podiumNear = 1`, `fastestLapPoints = 3`, `safetyCarPoints = 2`, `finishExact = 3`, `finishNear = 1`, `nextToPitPoints = 2`, `safetyCarInTenPoints = 2`, `tenLaps = 10`;
    - `static func lightsOut(_ session: LoadedSession) -> UTCms?`, `static func flag(_ session: LoadedSession) -> UTCms?`;
    - `static func make(_ kind: CallKind, pick: CallPick, driver: String?, card: inout PredictionCard, at t: UTCms, session: LoadedSession) -> Bool`:
      - false outside races and sprints;
      - a pre-start kind only before lights out and before it locks; making it again replaces it until then;
      - `myDriverFinish` needs a driver;
      - an in-race kind only between lights out and the flag, one open of each kind at a time; it locks on tap;
    - `static func lock(_ card: inout PredictionCard, at t: UTCms, session: LoadedSession)`: at or after lights out, pre-start calls get `lockedAt = lightsOut`. Nothing ever unlocks;
    - `static func outcome(_ call: Call, at t: UTCms, session: LoadedSession) -> CallOutcome`: the rules below, read only up to `t`;
    - `static func settle(_ card: inout PredictionCard, at t: UTCms, session: LoadedSession)`: records each call resolved at `t` in `settled`;
    - `static func score(_ card: PredictionCard, at t: UTCms, session: LoadedSession) -> Int`: shown at picture time;
    - `static func seasonTotals(_ cards: [PredictionCard]) -> [(season: Int, points: Int, cards: [PredictionCard])]`: newest season first, from `settled`.
  - Resolution, all at picture time:
    - winner, podium, fastest lap and `myDriverFinish` resolve at the flag (timing positions then; the fastest-lap holder is the last `.fastestLap` at or before the flag);
    - podium: 3 per exact place, 1 per podium car in the wrong place; 9 is `.right`, 1–8 `.partly`, 0 `.wrong`;
    - `myDriverFinish`: 3 exact (retired or stopped at the flag counts as "Out"), 1 within two places;
    - `safetyCar`: "yes" is right at the first safety car span after lights out; otherwise it resolves at the flag;
    - `nextToPit`: resolves at the first pit entry after `madeAt`, right if that car; `.void` when none before the flag;
    - `safetyCarInTen`: right or wrong at the first safety car after `madeAt`, if it comes before the leader finishes lap `startLap + 9`; otherwise at that point (or the flag).
  - `public final class PredictionStore: @unchecked Sendable` over `any KeyValueStore`:
    - keys `predictions.card.<sessionKey>` and `predictions.index`; locking and corrupt-value rules as `CompanionSettings`;
    - `func card(sessionKey: String) -> PredictionCard?`, `func save(_ card: PredictionCard)`, `func all() -> [PredictionCard]`, `func clear()`.
  - `public enum PredictionText`:
    - `points(_ n: Int)`: "{n} points" for every n, verbatim from the spec;
    - `finishes(tla:)` ("{CODE} finishes");
    - constants `title`, `yourCalls`, `winner`, `podium`, `fastestLap`, `safetyCar`, `nextToPit`, `safetyCarInTen`, `locksAtLightsOut`, `locked`, `replay`, `staysOnPhone`, `clear`, `out`, `yes`, `no`.

- [ ] **Step 1: Write the failing tests:**
  - On `sp26-race-long`: load it with a helper like `RaceFixture.load` that treats TimingAppData as optional.
    - `winnerRightAtTheFlag`: the P1 car at the flag is `.locked` 1 ms before it and `.right(points: 5)` at it.
    - `safetyCarCallMatchesSpans`: "yes" and "no" resolve to what `flags.spans` (safety car only) says.
    - `nextToPitRightAndWrong`: from real pit entries.
  - Synthetic:
    - `locksAtLightsOut`, `noChangeAfterLock`;
    - `rewindBeforeLightsOutKeepsLocks`;
    - `rewindHidesResultsKeepsLocks`: the outcome at a time before the flag is `.locked` again; `settled` keeps the points;
    - `podiumPartialPoints`: exact, exact, swapped → 3 + 3 + 1 = 7 `.partly`;
    - `fastestLapAtTheFlag`;
    - `myDriverExactWithinTwoAndOut`;
    - `vscIsNotSafetyCar`;
    - `nextToPitVoidWithoutPit`;
    - `oneOpenNextToPitAtATime`;
    - `safetyCarInTenWindow`;
    - `onlyRacesAndSprints`, `noDriverNoFinishCall`;
    - `seasonTotals`;
    - `storeRoundTripAndClear`, `corruptStoreReadsEmpty`;
    - `replayFlagKept`;
    - `predictionTexts`: every string, exact.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** `outcome` must not read past `t`. `settle` only adds.
- [ ] **Step 4: Run all tests.** Expected: PASS, 0 warnings.
- [ ] **Step 5: Commit** "Predictions: calls, locking, scoring at picture time, and the store".

### Task 6: Layouts for the showpieces

**Files:**

- Modify: `Packages/DuoCore/Sources/Multiview/LayoutEngine.swift`
- Create: `Packages/DuoCore/Sources/Multiview/ShowpieceOptions.swift`
- Test: `Packages/DuoCore/Tests/MultiviewTests/LayoutEngineTests.swift`, `ShowpieceOptionsTests.swift`

**Interfaces:**

- Produces:
  - `DataRegions` gains `hinge`, `leftHeader`, `rightHeader`, `lab`, `classic`, `nowStrip` and `pad` (`CGRect?`, init defaults nil), and `public func offsetBy(dx: CGFloat, dy: CGFloat) -> DataRegions`, which shifts every region.
    - `rects` includes every new region except `hinge`.
    - `hinge` is checked separately: it is inside the screen and between the two tiles. It is the one region allowed in the fold and under 200 pt wide (Q3).
  - `optionIDs(…, hasTiming: true)`:
    - book: `book.mirror` after `book.rivals` (two feeds or more);
    - flat and unknown: `flat.strategy` after `flat.director`;
    - laptop: `laptop.predictions` last, so one feed gives `["laptop.scrubDeck", "laptop.raceEngineer", "laptop.predictions"]`.
    - Lists without timing are unchanged.
  - Four Then and Now ids, one per posture: `book.thenAndNow`, `laptop.thenAndNow`, `flat.thenAndNow` (flat and unknown) and `closed.thenAndNow`.
    - `public static let thenAndNowIDs: Set<String>` holds them, and `public static func thenAndNowOption(posture: Posture) -> String` gives the posture's id.
    - None is ever in `optionIDs`: Then and Now picks them.
    - `frames` and `dataRegions` honour each in its own posture (`closed.thenAndNow` in closed too), with or without timing.
    - When one doesn't fit and the layout falls back, `classic` is nil. The app then shows the pane in a sheet over the session (Task 10).
  - Shapes:
    - **`book.mirror`:**
      - on each screen, a 28 pt header, a 6 pt gap, then the largest 16:9 tile, as one block centred vertically;
      - tile 0 left, tile 1 right, other tiles hidden under tile 0;
      - `leftHeader` and `rightHeader` are as wide as their tile;
      - `hinge` runs from the left screen region's right edge to the right one's left edge (the fold and both gaps), the whole inset height.
    - **`flat.strategy`:** the inset screen split at its middle with a 6 pt gap. The left half holds the feeds as `book.dataScreen`'s left screen does (one alone, two stacked, 3–4 in a 2 × 2 grid); `lab` is the right half.
    - **`book.thenAndNow`:** on the left screen, tile 0 the largest 16:9 that leaves a `nowStrip` of at least 64 pt under it (as Rivals' `pair`); `classic` is the whole right screen; other tiles hidden under tile 0.
    - **`laptop.thenAndNow`:** tile 0 in the top half, as `laptopData`; `classic` is the bottom half. Nothing crosses the fold.
    - **`flat.thenAndNow`:** split at the middle as `flat.strategy`: tile 0 is the largest 16:9 in the left half, and `classic` is the right half. This also serves a landscape iPhone.
    - **`closed.thenAndNow`** (portrait): tile 0 the full width at the top, no side margin, as `closedStack`; `classic` is everything below it after a 6 pt gap. It falls back when `classic` would be under 200 pt tall.
    - **`laptop.predictions`:** as `laptopData`, with `pad` the bottom half.
  - `public enum ShowpieceOptions`: `static func hidden(isRace: Bool, predictionsOn: Bool) -> Set<String>`, which holds `laptop.predictions` unless both are true.
- Existing tests that change (and only these): `laptopOneFeedDefaultsToScrubDeck` and `raceEngineerConsoleIsBottomHalf` (their exact laptop lists), `noDataOptionsWithoutTiming` (the extras per posture and the three usable lists), and `dataIDs` (gains the seven new ids).

- [ ] **Step 1: Write the failing tests** (reference screens: 951 × 669 with the fold 456–496; laptop 669 × 951):
  - `mirrorOneOnboardPerScreen`: tiles 0 and 1 are one per screen, each header sits 6 pt above its tile, `hinge == CGRect(x: 450, y: 6, width: 52, height: 657)`.
  - `mirrorNeedsTwoFeeds`.
  - `hingeExemptWithSimulatedFold`: with a 1 pt fold, `usableOptionIDs` includes `book.mirror`.
  - `onlyHingeInTheFold`.
  - `strategyFeedsLeftLabRight`: `lab == CGRect(x: 478.5, y: 6, width: 466.5, height: 657)`; feeds inside the left half.
  - `thenAndNowPerPosture`: none is in `optionIDs`; each id's shape on its reference screen (closed on 466 × 678: full width, `classic` about 410 pt tall); each honoured without timing.
  - `thenAndNowLaptopKeepsFold`: on the laptop reference, `classic` lies wholly below the fold (y ≥ 502).
  - `thenAndNowFallbackHasNoClassic`: on a screen too short for `closed.thenAndNow`, `classic` is nil.
  - `predictionsBottomHalf`: `pad == CGRect(x: 6, y: 502, width: 657, height: 443)`.
  - `regionsOffsetMovesEveryRegion`: every field moves (a new field missed by `offsetBy` fails).
  - `newRegionsNeverOverlapTiles` (extends `dataRegionsNeverOverlapTiles` to the new ids).
  - `showpieceOptionsHidePredictions`.
  - Update the four existing tests named above.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** In `candidates`, `compute` and `usableOptionIDs`, a Then and Now id for the posture is looked up before the posture's lists; `compute` checks `closed.thenAndNow` before its closed branch.
- [ ] **Step 4: Run all tests.** Expected: PASS; `layouts-reference.json` checks unchanged; 0 warnings.
- [ ] **Step 5: Commit** "LayoutEngine: Mirror Lap, Strategy, Then and Now and Prediction Pad layouts".

### Task 7: Beta.5 settings, and a second video beside the session

**Files:**

- Create: `Packages/DuoCore/Sources/Multiview/ShowpieceSettings.swift`, `Packages/DuoCore/Sources/Multiview/BesideCheck.swift`
- Modify: `Packages/DuoCore/Sources/F1TV/PlayCoordinator.swift`
- Test: `Packages/DuoCore/Tests/MultiviewTests/ShowpieceSettingsTests.swift`, `BesideCheckTests.swift`; `Packages/DuoCore/Tests/F1TVTests/PlayCoordinatorTests.swift`

**Interfaces:**

- Consumes: `KeyValueStore`; `MirrorMode`, `LapPick` (Task 1); `FakeHTTPClient`; `Parsers.play`.
- Produces:
  - `public final class ShowpieceSettings: @unchecked Sendable` over `any KeyValueStore`, with keys prefixed `showpieces.` and `CompanionSettings`' locking and corrupt-value rules:
    - `mirrorGapOnHinge` (true), `mirrorMode: MirrorMode` (`.racing`), `mirrorPair: [String]?` (exactly two numbers, else nil), `mirrorLaps: [LapPick]?` (exactly two, else nil), `mirrorHintShown` (false);
    - `classicPick(circuitId:) -> String?`, `setClassicPick(_ raceId: String?, circuitId: String)`;
    - `lightsOutMark(contentId: Int) -> Double?` (player seconds, ≥ 0), `setLightsOutMark(_ seconds: Double?, contentId: Int)`, `forgetLightsOutMarks()` (an index key lists the marked ids);
    - `predictions` (true).
  - `PlayCoordinator`:
    - `public func playBeside(contentId: Int) async throws -> PlayInfo`: one Safari-style single PLAY (`player_bm`, `webHLS`, no `channelId`) kept in its own slot. It never touches `playing`, `pending` or the live feeds; asking again returns the kept answer. A DRM answer of any kind throws `.protectedContent`: Then and Now is for clear replays.
    - `public func stopBeside()`; `stop()` also clears it; `play`, `playMultiview` and `playLiveFeed` leave it alone.
  - `public struct BesideCheck: Sendable`: `static let watchSeconds: TimeInterval = 30`; `init(startedAt: TimeInterval)`; `mutating func secondFailed() -> Bool`; `mutating func stopped(at now: TimeInterval) -> Bool`, true (refused) when either video stops within 30 s of the start; `var refused: Bool`.

- [ ] **Step 1: Write the failing tests:**
  - Settings: `defaults`, `roundTrip`, `pairNeedsTwo`, `corruptFallsBack`, `forgetMarksClearsAll`, `marksPerVideo`.
  - Coordinator: `besideAsksSafariStyle`, `besideKeepsSession` (no new request for the session after; `active` unchanged), `besideAgainSendsNoRequest`, `besideDRMRejected`, `stopBesideClears`, `stopEndsBeside`, `multiviewRefreshKeepsBeside`.
  - Check: `refusedWhenSecondFails`, `refusedWhenEitherStopsWithin30s`, `laterStopIsNotRefusal`.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run all tests.** Expected: PASS, 0 warnings.
- [ ] **Step 5: Commit** "Beta.5 settings; a second video beside the session".

---

## App tasks (one build each; checked by `swiftc -parse` and a read)

Each app task ends with these shared steps:

- `/opt/swift/usr/bin/swiftc -parse` on every new or changed file;
- `grep` the changed files for `print(`, "token", "license", "licence" and "URL(" in log or error strings: none may carry a signed or licence URL;
- the version bump, a CHANGELOG build section with its "Untested — check later" list, and a commit for that.

### Task 8: App, build 23 — Mirror Lap

**Files:**

- Create in `DuoApp/Mirror/`: `MirrorLapController.swift`, `MirrorHingeStrip.swift`, `MirrorHeader.swift`, `MirrorPickers.swift`.
- Modify:
  - `DuoApp/Multiview/MultiviewController.swift`;
  - `DuoApp/Multiview/MultiviewView.swift`;
  - `DuoApp/Multiview/MultiviewControls.swift`;
  - `DuoApp/Multiview/MultiviewLayout.swift` (`LayoutChoice.option` gains `hidden: Set<String> = []`);
  - `DuoApp/Support/AppModel.swift` (owns `ShowpieceSettings` and `MirrorLapController`);
  - `DuoApp/Support/SettingsView.swift` (a "Mirror Lap" section: "Gap on the hinge");
  - `Config/Version.xcconfig` (`BETA_LABEL = beta.5`, build 23);
  - `CHANGELOG.md` (Unreleased → `## v1.0-beta.5 — Showpieces (not released yet)` and the build 23 section);
  - `README.md` Status ("v1.0-beta.5 — Showpieces is being built").

**Interfaces:**

- Consumes: Task 1 (`LapGeometry.make`, `DistanceSeries`, `MirrorLap`, `MirrorRoles`, `MirrorText`, `MirrorSmoother`, `MirrorSync`, `MirrorTrend`); Task 6 (`book.mirror`, `hinge`, `leftHeader`, `rightHeader`, `DataRegions.offsetBy`); Task 7 (`ShowpieceSettings`); `TimingController.loadedSession`, `pictureTime`, `map` (`TrackMap.geometry`, `startIndex`, `forward`), `favouriteDriverName`; `Tower.carNumber(forDriver:in:)`; `GapPairPicker`; `CompanionModels.heatColour`; `GapPair.heat(gapMs:)`.
- Produces:
  - `MultiviewController`, in the places found while planning:
    - `struct MirrorHold: Equatable { var channelId: Int; var lagSeconds: Double; var lagRate: Double }` and `var mirrorHold: MirrorHold?`. Setting a hold for a new channel, or nil, clears an `aligned` flag kept per feed.
    - `trackerLag(_:)` adds `mirrorHold.lagSeconds` for the held feed, so `syncError(of:from:)`, joining and the parked release all see the lag.
    - In `sync()`, the held feed uses `MirrorSync.action(error:lagRate:baseRate:aligned:)` in place of `SyncPolicy.action`, and a `.seek` marks it aligned. Every other feed is unchanged.
    - `setRaceViews(console:deck:logbook:rivals:mirror:)` (`mirror` defaults to false), reported by the view as for Rivals.
    - `@discardableResult func placeMirrorPair(main: Int, held: Int) -> String?`: `main` in slot 0 and `held` in slot 1 through the same `RivalsSlots.step` path Rivals uses (factor the shared part out of `putRival`); then `setAudio` to slot 0's channel. It returns the notice, as `setRival` does.
  - `@MainActor @Observable final class MirrorLapController`:
    - `init(settings: ShowpieceSettings, timing: TimingController)`; `func attach(_ multiview: MultiviewController)`, `func detach()`;
    - `private(set) var state: MirrorState?`, `private(set) var trend: GapTrend?`;
    - `var mode: MirrorMode`, `var pair: (String, String)?`, `var laps: (LapPick, LapPick)?`, all remembered in settings;
    - `private(set) var unavailable: Bool`: no circuit start, no positions, or fewer than two onboards;
    - a 2 Hz tick while `book.mirror` shows, or while the closed stack shows with Mirror on:
      - build or extend both cars' `DistanceSeries` off the main actor, again when the session's revision changes and at most every 5 s live;
      - `MirrorLap.racing` or `lapAgainstLap`, then `MirrorRoles.settle`;
      - smooth the lag with `MirrorSmoother` and set `multiview.mirrorHold`;
      - a role swap calls `placeMirrorPair` with the new main;
      - a pause sets `mirrorHold = nil`, so the held feed plays in plain step.
    - Lap against lap on pick: `multiview.jump(toPictureTime: later.start − 3 000)`, then the hold. At `.lapDone` the hold clears and "Pick two laps" shows.
    - `func setPair(_ a: String, _ b: String)`, `func setLaps(_ x: LapPick, _ y: LapPick)`, `func useFastestLaps()`, `func setMode(_ m: MirrorMode)`, `func toggleClosed()`.
- Views:
  - `MirrorHingeStrip` fills the `hinge` region with the heat colour from top to bottom, and puts a pill at its top: `MirrorText.pill` plus ▼ or ▲. The pill may be wider than the strip; it sits above the tiles, never over one. VoiceOver reads `MirrorText.behindHere`.
  - With "Gap on the hinge" off, the pill moves to the top of the right screen and there is no strip.
  - `MirrorHeader` (in `leftHeader` and `rightHeader`): code, team colour, position and lap; a tap opens `GapPairPicker` (racing) or the lap picker.
  - The mode control: "Racing" · "Lap against lap"; "Pick two cars"; "Pick two laps"; "Fastest laps".
  - The pause line and the first-time hint (once, then `mirrorHintShown`).
  - Closed: with Mirror on and two stacked tiles, the pill sits centred between them. The closed controls get a "Mirror Lap" toggle.
- `MultiviewView.arrangement` switches its field-by-field `DataRegions` copy to `regions.offsetBy(dx: input.origin.x, dy: input.origin.y)`, keeping its closed-tower override. `dataRegions(_:)` draws the new regions.

- [ ] **Step 1: The sync hook** in `MultiviewController`: `MirrorHold`, `trackerLag`, `sync()`, `setRaceViews(mirror:)` and `placeMirrorPair`. `swiftc -parse`. Commit "Multiview: hold one feed a changing time behind (Mirror Lap's sync hook)".
- [ ] **Step 2: `MirrorLapController`** and its wiring in `AppModel`. `swiftc -parse`. Commit "Mirror Lap controller: pair, lag and pauses".
- [ ] **Step 3: Views:** the strip, headers, pickers, `MultiviewView`'s regions (with `offsetBy`), `LayoutChoice.option(hidden:)`, and the closed pill and toggle. `swiftc -parse`. Commit "Mirror Lap: the hinge strip, headers and pickers; the closed pill".
- [ ] **Step 4: Settings** "Gap on the hinge". `swiftc -parse`. Commit "Settings: Mirror Lap's gap on the hinge".
- [ ] **Step 5: Build 23.**
  - `Config/Version.xcconfig`: `BETA_LABEL = beta.5`, `CURRENT_PROJECT_VERSION = 23`.
  - CHANGELOG: the beta.5 heading, and build 23's section naming Task 1's pair from `sp26-race`. Its untested list:
    - the zero-warnings build (`xcodegen generate`; the new folder `DuoApp/Mirror`);
    - exit-test step 1 at Turn 1 (O1, by eye);
    - the onboards' timing offset (O2);
    - jitter of the held feed under rate changes;
    - lap against lap's seek;
    - the closed pill;
    - the strip on the real hinge (Q3);
    - two onboards decoding in book (O7);
    - live Mirror Lap at the first live weekend.
  - README Status.
  - Commit "Build 23: Mirror Lap".

### Task 9: App, build 24 — Strategy Lab

**Files:**

- Create in `DuoApp/Strategy/`: `StrategyController.swift`, `StrategyLabView.swift`, `StintRowsCanvas.swift`.
- Modify: `MultiviewView.swift` (the `lab` region), `FloatingPanels.swift` (a "strategy" panel), `MultiviewControls.swift` and `DuoApp/Player/PlayerControls.swift` (a "Strategy" button beside Map), `DuoApp/Timing/TimingController.swift`, `DuoApp/Timing/TimingSettingsSection.swift` ("Pit loss" with "Reset"), `AppModel.swift`, `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**

- Consumes: Task 2 (`Strategy`, `StrategyText`, `StintRow`, `PaceTrend`, `PitNow`, `PitLossInUse`, `TimingSessionInfo.circuitShortName`); Task 6 (`lab`); `TimingSettings.setPitLossMs(_:circuitKey:)`; `FloatingPanel(name:defaultFrame:title:closeLabel:settings:bounds:postureKey:onClose:)`.
- Produces:
  - `TimingController`:
    - `var storedPitLossForStrategy: Int?`: the private `storedPitLossMs`, exposed;
    - `var circuitKeyForSettings: Int?`;
    - `func resetPitLoss()`, which calls `settings.setPitLossMs(nil, circuitKey:)`.
  - `@MainActor @Observable final class StrategyController`:
    - `init(timing: TimingController)`;
    - `var car: String?`: your driver's number by default, else the leader;
    - `private(set) var state: StrategyState?`, where `struct StrategyState: Sendable { rows: [StintRow]; totalLaps: Int?; lap: Int?; pace: PaceTrend?; pitNow: PitNow?; pitLoss: PitLossInUse; isRace: Bool }` is built in a detached task once a second while the Lab or its panel shows, keyed on picture time (the cut), the car and the session's revision, as `TimingController` builds the console;
    - `func show(_ on: Bool, owner: AnyObject)`.
- Views:
  - The Lab, top to bottom:
    - **Stints:** one `Canvas` row per car (P, code, bars in S red, M yellow, H white, I green, W blue; solid when new, hatched when used; the lap number at each stop; fog after the picture's lap to `totalLaps`);
    - **Pace:** dots, clean ones filled, the trend line, and `StrategyText.trend`, or "Not enough clean laps yet";
    - **Pit now?:** the now line ("Out P7 · 1.4 s behind ALO · 2.0 s ahead of GAS"), "In 1 lap" to "In 3 laps", "A free stop", and the safety-car note;
    - the pit-loss line.
  - Outside races, only Stints, then "Pit now? works in races and sprints.". Without timing: "Strategy needs timing — not available for this session".
  - A row tap sets `car`. Rows scale with `@ScaledMetric`; the leading edge gets 12 pt of inset (see the `flat.strategy` ruling).

- [ ] **Step 1: `StrategyController`** and the `TimingController` accessors. `swiftc -parse`. Commit "Strategy controller: the Lab's state off the main actor".
- [ ] **Step 2: Views:** the Lab, the stint canvas, the `lab` region, the floating panel and the buttons. `swiftc -parse`. Commit "Strategy Lab: stints, pace and Pit now?, open flat and as a panel".
- [ ] **Step 3: Settings** "Pit loss" with "Reset". `swiftc -parse`. Commit "Settings: the pit loss in use, and Reset".
- [ ] **Step 4: Build 24.** Version 24. CHANGELOG with Task 2's fuel-check numbers. Untested list:
  - the build;
  - exit-test step 2 (stints match the tower; Pit now? equals the pit circle's line);
  - 22 rows readable at about 455 pt;
  - the crease over the Lab in flat on the Duo;
  - the panel on other iPhones.
  - Commit "Build 24: Strategy Lab".

### Task 10: App, build 25 — Then and Now

**Files:**

- Create in `DuoApp/ThenAndNow/`: `ThenAndNowController.swift`, `ClassicPlayer.swift`, `ThenAndNowPane.swift`, `ClassicListView.swift`, `ClassicCard.swift`.
- Modify:
  - `MultiviewView.swift` (`classic` and `nowStrip`; Then and Now's option overrides the remembered choice while it is on);
  - `MultiviewController.swift` (`func holdOthers(_ on: Bool)` through the existing freeze path; a silence factor for Then and Now's sound, applied with the radio's ducking, never replacing it);
  - `PlayerController.swift` (`func jump(toPictureTime:) -> Bool` as the multiview's, and the same silence factor);
  - `PlayerView.swift` (`PlayerCover` lays out the picture and the pane with `LayoutEngine.frames` and `dataRegions` for one feed and `thenAndNowOption`);
  - `MultiviewControls.swift` and `PlayerControls.swift` (a "Then and Now" button, shown only when the session has a circuit);
  - `AppModel.swift` (loads `RaceHistory` once, off the main actor);
  - `SettingsView.swift`: About gets a "Race history: F1DB, CC BY 4.0" link to `https://github.com/f1db/f1db`; Credits gets an "F1DB" entry, "CC BY 4.0 · race history and circuit drawings"; the "Then and Now" section gets "Forget lights-out marks";
  - `README.md` (a Credits line for F1DB with its licence; Privacy: the race history is a file in the app, never fetched);
  - `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**

- Consumes: Task 4 (`RaceHistory`, `ClassicMatch`, `ClassicText`, `HistoryRace`); Task 6 (`thenAndNowOption`, `classic`, `nowStrip`); Task 7 (`PlayCoordinator.playBeside`, `stopBeside`, `BesideCheck`, `ShowpieceSettings`); `Catalogue.raceReplays(season:)` (2018 on), `seasonVideos(season:)` (before 2018), `archiveRaces()`; `CompanionModels.seekSeconds`; `MultiviewController.jump(toPictureTime:)`; `SessionStatusTimeline.started`; `HeaderTimeline.at(_:)`.
- Produces:
  - `enum RaceHistoryLoad { static func bundled() -> RaceHistory? }`: nil on a missing or unreadable resource, never a crash or an alert.
  - `@MainActor @Observable final class ThenAndNowController`:
    - `init(history: RaceHistory?, catalogue: Catalogue, coordinator: PlayCoordinator, settings: ShowpieceSettings, timing: TimingController)`;
    - `func circuit(for item: CatalogItem) -> HistoryCircuit?`, from `circuitId(sessionDate:circuitName:)` with the item's start date or the timing session's, and its `circuitShortName` or meeting name. The button shows only when it is non-nil;
    - `private(set) var rows: [ClassicRow]`, with `struct ClassicRow { race: HistoryRace; video: CatalogItem?; checked: Bool }`, newest first, leaving out the session's own race. Seasons are checked at most 4 at a time and kept for the app's run;
    - `private(set) var picked: HistoryRace?`, `private(set) var phase: Phase`, where `enum Phase { case off, list, playing, card(refused: Bool) }`;
    - `var besideRefused: Bool`: kept for the app's run;
    - `var soundOnClassic: Bool`, `var resultShown: Bool`;
    - `func open()`, `func pick(_ race: HistoryRace)`, `func close()`, `func markLightsOut()`, `func lineUpStarts()`, `func moveSound()`.
    - **How it learns the session's video stopped:** `MultiviewController` and `PlayerController` each gain `var sessionStopped: Bool`.
      - Multiview: true when the main feed has a problem (`feedProblems[slot 0's id] != nil`) or `errorText != nil`.
      - Player: true when `errorText != nil`.
      - The controller reads it on a 1 s tick while the classic plays, and passes a change to true to `BesideCheck.stopped(at:)`.
    - A pick is remembered for the circuit (`setClassicPick`). Picking with no video, or after a refusal, gives `.card`. Otherwise `playBeside`, then `ClassicPlayer`, watched by `BesideCheck`:
      - on refusal: stop the classic, show the card with `ClassicText.refused`, and if the session's video stopped, ask for it again once (`MultiviewController`'s link refresh, or `PlayerController`'s restart at the same place).
  - `@MainActor final class ClassicPlayer`:
    - `AVPlayer(playerItem: AVPlayerItem(url:))` (clear HLS only), shown through a `PlayerSurfaceView`-style layer;
    - `var seconds: Double`, `func seek(toSeconds:)`, `func setMuted(_:)`, `func stop()`;
    - a stall or failure is reported to `BesideCheck`.
  - "Line up the starts": Now jumps to lights out (`started`; the multiview's `jump(toPictureTime:)` or the player's new one). Then seeks to its stored mark. Both play at normal speed from there. Without a mark, the button is replaced by "Mark lights out".
- Views:
  - `ClassicListView` (a sheet): "Races at {circuit}"; rows with the year, the Grand Prix and "Watch" or "No video on F1 TV"; a spinner while a season is checked.
  - `ThenAndNowPane` (`classic`): the classic picture or `ClassicCard`, the Then strip ("1991 · Brazilian Grand Prix", "About lap {n} (estimate)"), "Show result" (then `resultLines`), the layout drawing for that race's `layoutId` (a `Path` through the normalised points), "Mark lights out" / "Line up the starts", and a speaker button.
  - The Now strip (`nowStrip`): `ClassicText.nowLine` and a speaker button. With no `nowStrip`, the Now line shows in the pane's top row.
  - With no `classic` region (the posture's Then and Now layout didn't fit and fell back), the pane opens in a `.sheet` over the session.
  - The default pick: `ClassicMatch.defaultPick` with `classicPick(circuitId:)` and `archiveRaces()`.

- [ ] **Step 1: `RaceHistoryLoad`**, its wiring in `AppModel`, and the Settings and README credits. `swiftc -parse`. Commit "Race history in the app: the bundled F1DB file, credited in About and the README".
- [ ] **Step 2: `ThenAndNowController` and `ClassicPlayer`**, with the refusal path. `swiftc -parse`. Commit "Then and Now: the classic list, a second player, and the card fallback".
- [ ] **Step 3: Host hooks:** `holdOthers`, the silence factor, `PlayerController.jump(toPictureTime:)`. `swiftc -parse`. Commit "Multiview and player: hold the others and hand the sound to the classic".
- [ ] **Step 4: Views and buttons** in multiview and the single player, using the layout ids. `swiftc -parse`. Commit "Then and Now: the pane, the strips and line up the starts".
- [ ] **Step 5: Build 25.** Version 25. CHANGELOG. Untested list:
  - the build (new folder; the resource `RaceHistory.json` in Copy Bundle Resources);
  - **two videos at once on one account (O3, was T-C1): the card fallback is the only check here**;
  - **which classic races F1 TV has, and their titles (O4, was T-C2): matched at runtime; rows with "No video on F1 TV" are expected**;
  - the subset's size on the phone;
  - the drawings' look;
  - "Line up the starts";
  - the sound hand-over;
  - two videos decoding in book;
  - a live "Now" with FairPlay beside a clear classic.
  - Commit "Build 25: Then and Now".

### Task 11: App, build 26 — Prediction Pad

**Files:**

- Create in `DuoApp/Predictions/`: `PredictionController.swift`, `PredictionPadView.swift`, `CallGrid.swift`, `YourCallsView.swift`.
- Modify: `MultiviewView.swift` (the `pad` region; `ShowpieceOptions.hidden` removed from the usable list it passes on), `MultiviewController.swift` (`layoutOption(for:feedCount:hasTiming:hidden:)` passes `hidden` to `LayoutChoice.option(saved:posture:feedCount:hasTiming:hidden:)`, from Task 8; `cycleLayout` uses the filtered usable list), `MultiviewControls.swift` and `PlayerControls.swift` (a "Predictions" sheet outside laptop), `AppModel.swift` (owns `PredictionStore`), `SettingsView.swift` ("Predictions" switch, "Your calls", "Clear my calls" with a confirmation), `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**

- Consumes: Task 5 (`Predictions`, `PredictionCard`, `PredictionStore`, `PredictionText`, `CallKind`, `CallPick`, `CallOutcome`); Task 6 (`pad`, `ShowpieceOptions`); Task 7 (`ShowpieceSettings.predictions`); `Tower.rows` order and team colours; `TimingController.favouriteDriverName`; `CatalogItem.isLive`.
- Produces:
  - `@MainActor @Observable final class PredictionController`:
    - `init(store: PredictionStore, timing: TimingController)`;
    - `private(set) var card: PredictionCard?`, created on first use for the session: key `info.path`, title the meeting and session name, `isReplay = !item.isLive`, season `info.year`;
    - `private(set) var outcomes: [String: CallOutcome]`, `private(set) var score: Int`;
    - a 1 s tick while the pad or sheet shows:
      - a detached task, given the card, the session and picture time as plain values, runs `lock`, `settle`, the outcomes and the score. `RaceEvents.list` is too heavy for the main actor at 1 Hz;
      - the result is applied on the main actor only if the card and picture time are still the ones sent;
      - then `save`, only when the card changed;
    - `func make(_ kind: CallKind, pick: CallPick)`.
- Views:
  - The pad: the five pre-start calls, then the two in-race calls.
  - Each shows its pick, "Locks at lights out" or "Locked", then ✓ or ✗ and "{n} points" once resolved.
  - `CallGrid`: driver codes in team colours in tower order, at least 44 pt each. The finish grid has positions and "Out".
  - The header: "{n} points", with "Replay" on replays.
  - The footer: "Your calls stay on this iPhone.".
  - "{CODE} finishes" is hidden with no driver picked.
  - `YourCallsView`: per season, "{n} points" and each race's card with its score and "Replay".

- [ ] **Step 1: `PredictionController`** and the store in `AppModel`. `swiftc -parse`. Commit "Prediction Pad controller: calls locked and scored at picture time".
- [ ] **Step 2: Views:** the pad, the grid, the `pad` region, the sheet, and the options filter. `swiftc -parse`. Commit "Prediction Pad: the calls, laptop and as a sheet".
- [ ] **Step 3: Settings:** "Predictions", "Your calls" and "Clear my calls". `swiftc -parse`. Commit "Settings: your calls, season totals, and clear".
- [ ] **Step 4: Build 26.** Version 26. CHANGELOG. Untested list:
  - the build;
  - exit-test step 4 (calls, lock at lights out, ticks as the picture passes, still there after a restart);
  - laptop pose on the real hinge;
  - 44 pt targets;
  - live calls at the first live weekend.
  - Commit "Build 26: Prediction Pad".

## After the last task (controller)

- Build 27, the fixes from the beta.5 review, as beta.3's build 16 and beta.4's build 22: one fix round only. This includes rewording any of the strings Global Constraints lists as added by this plan, if the review asks.
- CHANGELOG: the v1.0-beta.5 section with its summary and one combined "Untested — check later" list. It names the three runtime fallbacks (two videos, F1 TV's classic list, the subset) as untested in place of T-C1, T-C2 and T-F.
- README Status; roadmap ideas 13, 15, 18 and 21 marked as landed.
- A rulings note, `docs/superpowers/notes/<date>-beta5-rulings.md`. It holds this plan's departures and numbers, and the strings it added.
- The beta.5 test checklist, for the owner's single test round after beta.7.
- Final whole-branch review, privacy scan (no tokens, signed or licence URLs, personal data or model names), release text.
