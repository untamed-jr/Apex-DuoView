# v1.0-beta.7 — Real device Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build beta.7's experiments. Each is behind its own switch in Settings › Experiments, off by default, and removable on its own:

- **E24 Hinge dial:** the hinge angle steps the layout between picture and data;
- **E25 More than four feeds:** up to nine feeds, with a heat guard;
- **E26 Watch This Corner:** the main tile cuts to each car's onboard as it reaches a corner;
- **E27 Voice questions:** on-device speech, answers from the app's own data;
- **E28 Two-audience tent:** the outer screen shows the closed pager while the phone is open;
- **E12 Race Table:** flat between two people, each half turned to its viewer;
- **EKB:** the Kitchen Board starts by itself when the phone stands still.

The device checks are the owner's single test round at the end. They are not tasks.

**Architecture:**

- **Logic in DuoCore**, Foundation only, tested on Linux:
  - the switchboard, `ExperimentSettings`, is the only shared store;
  - each experiment has its own source file, test file and text enum.
- **Reuse:**
  - E24 wraps beta.4's `HingeMixer`;
  - E25 and E12 extend `LayoutEngine` from their own files, through shape helpers that one shared commit makes `internal`;
  - E26 reads Mirror Lap's `DistanceSeries` and `LapGeometry`;
  - E28 steps with beta.4's `ClosedPager`.
- **App.** Two shared pieces in `DuoApp/Experiments/`: `ExperimentGate`, with which each experiment registers its Settings row, and `ExperimentsSettingsSection`. Each experiment has its own folder, `DuoApp/Experiments/<Name>/`, with one `@MainActor` controller. Every line an experiment adds to a shared file carries `// <tag> hook` (as built).
- **Commits.** Every experiment commit's title starts with its tag (`E24 `, `E25 `, `E26 `, `E27 `, `E28 `, `E12 `, `EKB `), so `git log --grep '^E25 '` lists exactly its commits.

**Tech Stack:**

- Swift 6 with strict concurrency, SwiftUI and UIKit;
- CoreMotion (EKB);
- AVFAudio and Speech (E27);
- UIKit's scene API for an external display (E28);
- XcodeGen (no new target);
- Swift Testing in DuoCore (`/opt/swift/usr/bin/swift test` from `Packages/DuoCore`).

**Spec:** `docs/superpowers/specs/2026-12-01-beta7-real-device-design.md`. It is the authority: every **(controller's call)** in it is decided. Read it with the beta.6 plan, `docs/superpowers/plans/2026-12-01-beta6-between-races.md`. EKB uses its `StandingController`, and E27 uses its `CalendarService.snapshot` and `CalendarText.when`.

## Beta.5 and beta.6 land first

Their app tasks are being built in the same files now, and `Config/Version.xcconfig` still reads build 22. Those files are the top bars, `MultiviewController`, `MultiviewView`, `MultiviewControls`, `SettingsView`, `AppModel`, `Version.xcconfig` and `CHANGELOG.md`.

- This plan names beta.5 and beta.6 app types only from their plans' Interfaces blocks. Examples:
  - `StandingController.openBoardWithVideo()`, `close()`, `mode`;
  - `CalendarService.snapshot`;
  - beta.5's Mirror Lap controller, the model for building `DistanceSeries` per car in the app.
- Where a name is not fixed, this plan says "read it at execution". Examples:
  - the multiview's layout setter that ⟳ calls;
  - its swap-to-main path;
  - its "freeze the others" path;
  - the radio's path for quieting the feeds;
  - the circuit the timing controller loaded.
- Before each task, run `git log --oneline -20` and read the files you touch as they are now. Use the real names. Never undo a beta.5 or beta.6 change.
- App Task 5 starts only once beta.6's build 34 is on `main`: `CURRENT_PROJECT_VERSION = 34` in `Config/Version.xcconfig`. If it isn't, stop and report BLOCKED. DuoCore Tasks 1–4 may run before then, except that Task 4's voice answers need beta.6's `NextSession` (`F1TV/NextSessions.swift`, already on `main`).

## Departures from the spec (rulings in this plan)

- **No owner checks before the end.** T-B, T-S, T-M and T-E are not tasks. Everything they would check goes on the CHANGELOG's "Untested — check later" lists, with O1–O10.
- **"More" pages carry the Debug helpers.** The spec names "Type a question" and "Pretend the phone is standing". This plan adds one more for the simulator, E25's "Pretend the phone is warm", which feeds `.serious` to the heat guard for 3 minutes.
- **The dial is idle above four feeds.** Its stops are four-feed layouts. So `HingeDialLayouts.optionID` gives nil when `feedCount > 4`, and E24 never fights E25's wide layouts.
- **The tent's "not offered" line** is shown after one multiview presented for at least 60 s in book or laptop with the switch on and no external scene connected. It is stored as `tentOuterSeen == false`. One connection sets it to true for good.
- **E26 restores the order on Stop** only if nothing else changed the slots meanwhile (a feed edit, a swap, a layout that places onboards). If something did, Stop just ends the cuts.

## File Structure

DuoCore (Foundation only):

- Shared:
  - `Packages/DuoCore/Sources/Multiview/Experiments.swift`: `Experiment`, `ExperimentSettings`, `ExperimentText` (Task 1);
  - `Packages/DuoCore/Sources/Multiview/LayoutEngine.swift`: shape helpers from `private` to `internal`, no other change (Task 2, step 1).
- E24: `Multiview/HingeDial.swift` (Task 1).
- EKB: `Multiview/BoardAutoStart.swift` (Task 1).
- E25: `Multiview/WideLayouts.swift`: layouts, `DeviceHeat`, `WideFeedGuard`, `WideText` (Task 2).
- E12: `Multiview/RaceTableLayout.swift`: `TableHalf`, the halves, frames and turns, `RaceTableText`, the pair accessor (Task 2).
- E26: `LiveTiming/CornerWatch.swift` (Task 3) and `Multiview/CornerSettings.swift`, the remembered corner (Task 3).
- E27: `LiveTiming/VoiceQuestions.swift` (Task 4).
- E28: `Multiview/TentPlan.swift` (Task 4).
- Tests, each in the matching `Tests/<Target>Tests/` folder:
  - `ExperimentsTests`, `HingeDialTests`, `BoardAutoStartTests`, `WideLayoutsTests`, `RaceTableLayoutTests`, `CornerSettingsTests`, `TentPlanTests` (MultiviewTests);
  - `CornerWatchTests`, `VoiceQuestionsTests` (LiveTimingTests).

App:

- Shared: `DuoApp/Experiments/ExperimentGate.swift`, `ExperimentsSettingsSection.swift` (Task 5).
- `DuoApp/Experiments/HingeDial/`: `HingeDialOverlay.swift` (Task 5, build 35).
- `DuoApp/Experiments/MoreFeeds/`: `MoreFeedsController.swift`, `HeatNote.swift` (Task 6, build 36).
- `DuoApp/Experiments/WatchThisCorner/`: `CornerController.swift`, `CornerPicker.swift`, `CornerChip.swift` (Task 7, build 37).
- `DuoApp/Experiments/VoiceQuestions/`: `VoiceController.swift`, `VoiceListener.swift`, `AskButton.swift`, `AnswerCard.swift`, `VoiceMorePage.swift` (Task 8, build 38).
- `DuoApp/Experiments/Tent/`: `TentController.swift`, `TentAppDelegate.swift`, `TentSceneDelegate.swift`, `TentOuterView.swift`, `PlayerLayerView.swift`, `TentPanel.swift` (Task 9, build 39).
- `DuoApp/Experiments/RaceTable/`: `RaceTableController.swift`, `RaceTableHalfOverlay.swift` (Task 10, build 40).
- `DuoApp/Experiments/BoardAutoStart/`: `BoardAutoStartController.swift`, `BoardAutoMorePage.swift` (Task 11, build 41).
- Shared edits, each one marked line or block per experiment:
  - `AppModel.swift`, `DuoApp.swift`, `SettingsView.swift`;
  - `MultiviewController.swift`, `MultiviewLayout.swift`, `MultiviewView.swift`, `MultiviewControls.swift`, `FeedsEditor.swift`;
  - `PlayerControls.swift`, `PlayerView.swift`;
  - `DuoApp/Info.plist`;
  - `Config/Version.xcconfig`, `CHANGELOG.md`, `README.md`.

## Global Constraints

**Platform and language**

- iOS 27.1 deployment target; Swift 6 language mode with `SWIFT_STRICT_CONCURRENCY: complete`.
- App types that touch UI, AVFoundation, Speech, CoreMotion or UIKit scenes are `@MainActor`.
- Callbacks from Speech, `AVAudioEngine` taps, CoreMotion's handler and scene delegates are `nonisolated`. They copy plain values (strings, doubles) out of the system object, then hop to the main actor.

**DuoCore and dependencies**

- DuoCore imports Foundation only. Geometry files keep `LayoutEngine.swift`'s `#if canImport(CoreGraphics)` import.
- No third-party dependencies. New Apple frameworks only in the app: CoreMotion, Speech's live-audio request, AVFAudio's `AVAudioEngine` and `AVAudioApplication`, and the UIKit scene API.
- Every existing test passes unchanged, including `LayoutEngineTests` and `MirrorLapTests`.
- Run the tests with `cd Packages/DuoCore && /opt/swift/usr/bin/swift test -j 2`: 0 failures, 0 warnings.

**Fixtures**

- Committed fixtures or synthetic values only. `spike/beta3-fixtures/` is never read, listed or touched. A task that needs raw data stops and reports BLOCKED.
- Timing: `sp26-race`, `sp26-race-long`. Circuits: `circuit-14-2026.json` (Interlagos) and `circuit-square.json`. Load them as `MirrorLapTests` does, and read its helpers at execution.
  - If its `square` and `steady` helpers are private to that file, move them unchanged to `LiveTimingTests/SquareTrack.swift`.
- Assert against the fixture's own values, never a number from the spec or from memory. Write the measured values in the task report.

**The experiments' rules** (spec, "The experiments' rules")

- `Experiment` has all seven cases from Task 1; every switch is off by default.
- An experiment is off: none of its code runs, and the app behaves exactly as beta.6.
- Hooks in shared files read the switch when the thing they change starts:
  - the slot count when a multiview opens;
  - the option list when ⟳'s list is built;
  - the audio session only while Ask is held;
  - the outer scene only when iOS connects one;
  - motion only while EKB can act.
- No shared code calls into `DuoApp/Experiments/<Name>/` or uses a type defined only there. Experiments don't call each other.
- Every line or block an experiment adds to a shared file carries the comment `// <tag> hook` (`// E25 hook`).
- An experiment's words come from its DuoCore text enum.

**Picture time and spoilers** (beta.3–beta.6 rules hold)

- The dial, cuts, answers, tent and Race Table follow picture time.
- DuoCore functions that take `at t: UTCms` read nothing after `t`. `DistanceSeries.distance(at:)` interpolates to the first sample after `t` (at most 5 s on), as Mirror Lap accepts.

**Hosts and privacy**

- No new host. Nothing in beta.7 opens a network connection.
- The microphone:
  - runs only while Ask is held, with E27 on;
  - recognition only with `requiresOnDeviceRecognition = true`, and no recogniser that can't run on the phone;
  - audio never written to a file;
  - the question's text kept only until its answer card closes;
  - nothing about questions or answers logged.
- Tokens, cookies, signed URLs, licence URLs and bundle identifiers are never logged, printed, put in errors or files, or committed.
- Never touch `spike/beta3-fixtures/`, `stream_urls_PRIVATE.txt` or `Config/Signing.local.xcconfig`.
- No model names in code, docs, CHANGELOG or commit messages.

**Numbers**

- Hinge dial:
  - the share is `HingeMixer.levels(angle:).commentary`: 0 at 70°, 1 at 160°;
  - Picture at share ≥ 2/3, Data at ≤ 1/3, Picture and data between;
  - hysteresis 0.05 to leave a stop;
  - the chip shows for 2 s.
- More feeds:
  - `wideMaxFeeds = 9`;
  - the heat guard allows 4 picture feeds at `.serious` or `.critical`, back to 9 after 120 s at `.nominal` or `.fair`;
  - tiles under 320 pt wide ask for at most 640 × 360.
- Watch This Corner:
  - approach 150 m, exit 60 m, hold 2 500 ms;
  - a jump over 10 000 ms or any step back resets the director;
  - metres = lap fraction × `LapGeometry.length / 10`;
  - the director ticks at 5 Hz.
- Voice:
  - listening ends at 10 s;
  - the answer card shows for 8 s;
  - English only (`en-US`, through `LegacySpeech.onDeviceLocale`).
- Tent: the "not offered" check after 60 s of a multiview in book or laptop.
- Race Table:
  - with no fold frame, the crease gap is 40 pt at the middle;
  - the strip is at least 64 pt;
  - the left half turns +1 quarter (top towards +x), the right half −1.
- Board auto start:
  - still 15 s;
  - each gravity component's range at most 0.03 g;
  - upright: `max(|x|, |y|) ≥ 0.85` and `|z| ≤ 0.5`;
  - hinge 60°–150°, with its range at most 3°;
  - picked up: a component more than 0.15 g from the reading at the stand, or the posture changing;
  - motion at 10 Hz.

**Copy** (verbatim from the spec; `ExperimentText` and each experiment's text enum)

- The section:
  - "Experiments";
  - footer "Experiments are off until you turn them on. Each is tried on the Duo, then kept or dropped.";
  - "More".
- Titles and row footers:
  - hingeDial: "Hinge dial" / "Open the phone wider for more picture, close it for more data. Book and laptop, with timing.";
  - moreFeeds: "More than four feeds" / "Up to nine feeds in a multiview. Heavy on battery and heat; drops back to four when the phone is warm.";
  - watchThisCorner: "Watch This Corner" / "The main picture cuts to each car's onboard as it reaches the corner you pick.";
  - voiceQuestions: "Voice questions" / "Hold Ask and say a question about the race. Heard and answered on this iPhone; nothing is sent anywhere.";
  - tent: "Two-audience tent" / "Open on a table, the outer screen shows the race to the person opposite.";
  - raceTable: "Race Table" / "Flat on a table between two people: each half turns to face its viewer.";
  - boardAutoStart: "Kitchen Board starts by itself" / "Stand the phone half-open on a table during a session. Pick it up to close the board.".
- E24: "Picture"; "Picture and data"; "Data"; "Dial paused"; "Turn off the hinge mixer to use the hinge dial".
- E25:
  - "Main and five"; "Grid"; "Grid on each screen"; "Main left"; "Main up, grid down";
  - "The phone is warm — showing four feeds".
- E26:
  - "Pick a corner"; "Turn {n}{letter}"; "{CODE} into Turn {n}{letter}"; "Waiting for a car at Turn {n}{letter}";
  - "Only cars with an onboard playing"; "Stop";
  - "Watch This Corner needs the circuit map and two onboards — not available for this session".
- E27:
  - "Ask"; "Microphone or speech recognition is off for Apex DuoView — turn them on in Settings"; "Voice questions need on-device English speech on this iPhone";
  - "Type a question";
  - the answer patterns in Task 4.
- E28: "Outer screen"; "Picture"; "Radio"; "Gap"; "Tent"; "The outer screen isn't offered to apps while the phone is open".
- E12:
  - "Race Table";
  - strip "{CODE} P{n} · {gap} to {CODE}".
- EKB: "Pretend the phone is standing".
- Info.plist (Task 8):
  - `NSMicrophoneUsageDescription` "Only for Voice questions, an experiment you turn on in Settings. While you hold Ask, your question is turned into text on this iPhone. It is never saved or sent anywhere.";
  - `NSSpeechRecognitionUsageDescription` "Team radio clips are turned into text on this iPhone. If you turn on Voice questions, what you ask is turned into text on this iPhone too. Nothing is sent anywhere.".
- README Privacy (Task 8): the spec's paragraph, verbatim.
- **Words this plan adds where the spec has none.** The controller may reword them in build 42; implementers invent no other strings.
  - E25: "Pretend the phone is warm".
  - E27:
    - "Hold to ask"; "Listening…";
    - "Which driver? Say a name, like Hamilton.";
    - "Play a session to ask about the race.";
    - the answer sentences in Task 4.
  - E28: "Driver" (the panel's second stepper).
  - E12: "Change car"; "Sound here"; and the strip without timing, which shows the feed's own name.

**Screens** (reference sizes for tests)

- Flat: 951 × 669 pt, no fold frame; when one is given, `CGRect(x: 456, y: 0, width: 40, height: 669)`.
- Book: 951 × 669 pt, fold `CGRect(x: 456, y: 0, width: 40, height: 669)`.
- Laptop: 669 × 951 pt, fold `CGRect(x: 0, y: 456, width: 669, height: 40)`.
- Closed: 466 × 678 pt.
- Tiles are 16:9 and at least 200 pt wide, with 6 pt margins and gaps. Nothing is in the fold in book or laptop. Tap targets are at least 44 pt.

**Build, commits**

- `Config/Version.xcconfig`:
  - `BETA_LABEL = beta.7` from Task 5;
  - `CURRENT_PROJECT_VERSION` goes 35, 36, 37, 38, 39, 40, 41 at Tasks 5 to 11;
  - build 42 is the controller's fixes;
  - `MARKETING_VERSION` stays 1.0.
- **Commit titles.** Shared commits (switchboard, gate, section, `LayoutEngine` helpers) have plain titles. Every experiment commit starts with its tag and a space. Build commits read "Build N: …" and are not tagged.
- Every commit message ends with the line `Claude-Session: https://claude.ai/code/session_01VKN68QhkDTQ8vJwPcED3CM`, and has no other attribution line.
- `git add` only the files the step names; other agents commit to `main`.
- Push to `main` as each task lands (owner's standing instruction), tested or not.
- Each app build adds a CHANGELOG section `### v1.0-beta.7, build N — …` with an **"Untested — check later"** list. Everything in an app build is untested until the owner's single round.

**Checking app code** (no iOS compiler here)

- `/opt/swift/usr/bin/swiftc -parse` on every new or changed `.swift` file.
- `python3 -I -c "import plistlib,sys; plistlib.load(open(sys.argv[1],'rb'))" DuoApp/Info.plist` after a plist change.
- A careful read against the Interfaces blocks, for names, isolation and optionals, and for the off path: with the switch off, nothing runs.
- `grep -n "// E[0-9KB]* hook" <changed shared files>`: every added line in a shared file is marked.
- iOS APIs only in these stable forms:
  - **Speech:**
    - `SFSpeechRecognizer(locale:)`, `supportsOnDeviceRecognition`;
    - `SFSpeechAudioBufferRecognitionRequest` with `requiresOnDeviceRecognition = true` and `shouldReportPartialResults = true`, `append(_:)`, `endAudio()`;
    - `recognizer.recognitionTask(with:resultHandler:)`, `task.cancel()`;
    - permission through beta.4's `LegacySpeech.askPermission()` and `LegacySpeech.onDeviceLocale("en-US")` (made internal by Task 8).
  - **AVFAudio:**
    - `AVAudioApplication.shared.recordPermission`, `AVAudioApplication.requestRecordPermission()` (async);
    - `AVAudioSession.sharedInstance()`:
      - `setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothA2DP, .defaultToSpeaker])`;
      - `availableInputs`, `setPreferredInput(_:)` with `portType == .builtInMic`, `setActive(true)`;
      - back to the app's own playback setup, read where the app sets it at execution;
    - `AVAudioEngine()`, `inputNode.outputFormat(forBus: 0)`, `installTap(onBus: 0, bufferSize: 1024, format:)`, `removeTap(onBus: 0)`, `prepare()`, `start()`, `stop()`.
  - **CoreMotion:**
    - `CMMotionManager()`, `isDeviceMotionAvailable`, `deviceMotionUpdateInterval = 0.1`;
    - `startDeviceMotionUpdates(to: OperationQueue(), withHandler:)`, reading `motion.gravity.x/y/z` and `motion.timestamp`;
    - `stopDeviceMotionUpdates()`.
  - **UIKit scenes:**
    - `@UIApplicationDelegateAdaptor`;
    - `application(_:configurationForConnecting:options:)`, returning `connectingSceneSession.configuration` unless the role is `.windowExternalDisplayNonInteractive` and E28 is on. Then it returns `UISceneConfiguration(name: "Tent", sessionRole: role)` with `delegateClass = TentSceneDelegate.self`;
    - `UIWindowSceneDelegate`'s `scene(_:willConnectTo:options:)` and `sceneDidDisconnect(_:)`;
    - `UIWindow(windowScene:)`, `UIHostingController(rootView:)`, `makeKeyAndVisible()`.
  - **AVFoundation:** `AVPlayerLayer(player:)` in a `UIViewRepresentable` whose `layerClass` is `AVPlayerLayer`; `ProcessInfo.processInfo.thermalState`, `ProcessInfo.thermalStateDidChangeNotification`; `AVPlayerItem.preferredMaximumResolution`.
  - **SwiftUI:** `.rotationEffect(.degrees(_:))` on a view framed to its upright size; `TimelineView`; `.sheet`.
  - Note any iOS 27 deprecation risk in the CHANGELOG's untested list.
- The owner's Mac build at the end is the first compile. `xcodegen generate` comes first, for the new folders. There is no new target.

## Review Focus

1. **Every switch off.** With all switches off, the app must be beta.6's:
   - the four slots;
   - ⟳'s lists;
   - `LayoutEngine.frames` for one to four feeds;
   - no audio-session change;
   - no microphone prompt;
   - no motion updates;
   - iOS's own scene configuration.
   - A corrupt stored switch reads off.
   - Tests: Task 1 `allOffByDefault`, `corruptSwitchReadsOff`; Task 2 `oneToFourUnchanged`, `wideIDsNotInOptionIDs`, `raceTableNotInOptionIDs`. Each app task's step "off path" is checked by reading.
2. **Two experiments on at once.**
   - The dial with the hinge mixer on: the dial is idle.
   - The dial above four feeds: idle.
   - The tent or the dial in flat: inactive.
   - The board starting while the dial is on: the board covers, the dial keeps its stop.
   - Corner cuts with nine feeds: cut among eight onboards.
   - Tests: Task 1 `dialIdleAboveFourFeeds`, `layoutsPerPosture` (flat gives nil); Task 4 `tentInactiveFlatAndClosed`; Task 3 `cutsAmongNineFeeds`.
3. **A seek, rewind or jump while an experiment runs.**
   - The director starts again and never cuts to a car on stale distance.
   - The standing detector starts again when time steps back.
   - The heat guard's wait starts again when it reheats.
   - Tests: Task 3 `seekResetsDirector`, `stepBackResetsDirector`; Task 1 `timeBackwardsResets`; Task 2 `reheatingRestartsWait`.
4. **A capability missing or refused.** Each must leave the switch off or the experiment idle, never a crash or a retry loop:
   - no microphone or speech permission;
   - no on-device English;
   - no circuit, no corners, or fewer than two onboards;
   - no outer scene;
   - no device motion;
   - no fold frame in flat.
   - Tests: Task 3 `noCornersNoDefault`, `noLapGeometryNoApproaches`; Task 2 `middleSplitWithoutFold`, `portraitScreenGivesNil`; Task 4 `answersWithoutSession`. The read checks in Task 8 Steps 1 and 2 (including permission revoked later), Task 9 Step 1 and Task 11 Step 1.
5. **Questions the data can't answer at picture time.**
   - no driver named;
   - an unknown name;
   - a car in the pits or out;
   - before lights out;
   - a gap outside a race;
   - qualifying's lap question;
   - no fastest lap yet;
   - nothing coming up on the calendar.
   - Each gets a plain sentence, never a number from after `t`.
   - Tests: Task 4 `needsDriverWhenNoneNamed`, `unknownNameIsHelp`, `positionInPitAndOut`, `gapOutsideRace`, `lapInQualifying`, `noFastestLapYet`, `nothingComingUp`, `answersReadNothingAfterT`.

---

## DuoCore tasks

Run them in order: Task 1, then Task 2, then Task 3, then Task 4. Tasks 3 and 4 need only Task 1. Each step's commit is its own; experiment commits carry their tag.

### Task 1: The switchboard, the hinge dial (E24) and the standing detector (EKB)

**Files:**

- Create: `Packages/DuoCore/Sources/Multiview/Experiments.swift`, `HingeDial.swift`, `BoardAutoStart.swift`
- Test: `Packages/DuoCore/Tests/MultiviewTests/ExperimentsTests.swift`, `HingeDialTests.swift`, `BoardAutoStartTests.swift`

**Interfaces:**

- Consumes:
  - `KeyValueStore`, and `CompanionSettings`' locking and corrupt-value rules;
  - `HingeMixer` (`init()`, `update(angle:)`, `settle()`, `isSettled`, `levels(angle:)`);
  - `Posture`, `LayoutEngine.optionIDs(posture:feedCount:)`.
- Produces:
  - `Experiments.swift`:
    - `public enum Experiment: String, CaseIterable, Codable, Sendable { case hingeDial, moreFeeds, watchThisCorner, voiceQuestions, tent, raceTable, boardAutoStart }`, with `var tag: String`: "E24", "E25", "E26", "E27", "E28", "E12", "EKB".
    - `public final class ExperimentSettings: @unchecked Sendable`:
      - `init(store: any KeyValueStore)`;
      - switches under `experiments.on.<rawValue>`; values under `experiments.value.<key>`;
      - `func isOn(_ e: Experiment) -> Bool`: false when unset or unreadable;
      - `func set(_ e: Experiment, on: Bool)`;
      - `func value<T: Codable>(_ key: String, as: T.Type) -> T?`;
      - `func setValue<T: Codable>(_ value: T?, forKey key: String)`: nil removes it.
    - `public enum ExperimentText`:
      - `title` ("Experiments"), `footer`, `more` ("More");
      - `static func title(_ e: Experiment) -> String`;
      - `static func footer(_ e: Experiment) -> String`: Global Constraints' titles and footers.
  - `HingeDial.swift` (E24):
    - `public enum DialStop: String, Codable, Sendable, CaseIterable { case picture, both, data }`
    - `public struct HingeDial: Sendable`:
      - statics `pictureFrom = 2.0 / 3.0`, `dataTo = 1.0 / 3.0`, `hysteresis = 0.05`, `chipSeconds = 2.0`;
      - `init()`;
      - `private(set) var stop: DialStop?`;
      - `var isSettled: Bool` (the inner mixer's);
      - `mutating func update(angle: Double) -> DialStop?`;
      - `mutating func settle() -> DialStop?`.
      - Both pass the reading to an inner `HingeMixer`. When it returns levels, its `commentary` is the share. They return the new stop only when it differs from `stop`; the first stop always returns.
      - `static func stop(share: Double, current: DialStop?) -> DialStop`:
        - with no current, the plain thresholds;
        - leaving `.picture` needs `share < pictureFrom − hysteresis`;
        - entering `.picture` from `.both` needs `share ≥ pictureFrom + hysteresis`;
        - the same around `dataTo`;
        - `.picture` to `.data` directly when the share is under `dataTo − hysteresis`.
    - `public enum HingeDialLayouts`: `static func optionID(stop: DialStop, posture: Posture, feedCount: Int, hasTiming: Bool) -> String?`. It is nil when `!hasTiming`, `feedCount > 4`, or the posture is not book or laptop. Otherwise:
      - book: picture is `"book.perScreen"` (`feedCount ≥ 2`) or `"book.across"`; both is `"book.dataScreen"`; data is `"book.logbook"`;
      - laptop: picture is `LayoutEngine.optionIDs(posture: .laptop, feedCount: feedCount)[0]`; both is `"laptop.scrubDeck"`; data is `"laptop.raceEngineer"`.
    - `public enum HingeDialText`: `name(_ s: DialStop) -> String`; constants `paused`, `mixerOn`.
  - `BoardAutoStart.swift` (EKB):
    - `public struct MotionSample: Sendable, Equatable { at: TimeInterval; x: Double; y: Double; z: Double }`
    - `public enum StandingEvent: Sendable, Equatable { case stoodUp, pickedUp }`
    - `public struct StandingDetector: Sendable`:
      - statics `stillSeconds = 15.0`, `stillRange = 0.03`, `pickedUpDelta = 0.15`, `minAngle = 60.0`, `maxAngle = 150.0`, `angleRange = 3.0`, `uprightMin = 0.85`, `maxZ = 0.5`;
      - `init()`;
      - `mutating func step(posture: Posture, hingeAngle: Double?, sample: MotionSample) -> StandingEvent?`;
      - `mutating func reset()`.
      - A window of samples is kept while every condition holds: book posture; an angle in range, whose range over the window is ≤ 3°; upright; each component's max − min ≤ 0.03.
      - Any break starts the window again from the current sample.
      - `.stoodUp` fires once, when the window spans ≥ 15 s. The sample then is the reference.
      - After it, `.pickedUp` fires when a component is more than 0.15 from the reference, or the posture is not book. The detector then starts again.
      - A sample older than the last one resets it.
    - `public enum BoardAutoText`: `pretendStanding` ("Pretend the phone is standing").

- [ ] **Step 1: Write the failing tests:**
  - `ExperimentsTests`:
    - `allOffByDefault`: every case is off on a fresh `MemoryStore`;
    - `roundTrip`;
    - `corruptSwitchReadsOff`: garbage bytes under `experiments.on.moreFeeds` read false;
    - `valuesRoundTripAndRemove`;
    - `tagsAreUnique`;
    - `experimentTexts`: every title and footer, exact.
  - `HingeDialTests`:
    - `firstReadingGivesStop`: a fresh dial at 160° gives `.picture`; at 70° `.data`; at 115° `.both`.
    - `slowSweepStepsThrough`: from 160° down to 70° in 1° steps, each followed by `settle()` until settled. The stops returned are exactly `[.picture, .both, .data]`, and back up gives `[.both, .picture]` after the first.
    - `jitterAtBoundaryHolds`: settle at 127° (`.both`), then alternate 127° and 133° twenty times with settling. No stop is returned.
    - `hysteresisNeedsPointZeroFive`:
      - `stop(share: 0.64, current: .picture) == .picture`;
      - `stop(share: 0.61, current: .picture) == .both`;
      - `stop(share: 0.70, current: .both) == .both`;
      - `stop(share: 0.72, current: .both) == .picture`;
      - the mirror pair at 1/3.
    - `layoutsPerPosture`: the table in the Interfaces; flat, closed and unknown give nil.
    - `noTimingNoLayout`.
    - `dialIdleAboveFourFeeds`: `feedCount: 5` gives nil for every stop.
    - `dialTexts`.
  - `BoardAutoStartTests` (10 Hz synthetic samples, gravity `(0, −1, 0)`, angle 100°, book):
    - `stillFifteenSecondsStandsUp`: `.stoodUp` at the sample 15.0 s after the first, nothing at 14.9 s;
    - `shakingNeverStands`: y jitters ±0.03 (range 0.06): nothing in 60 s;
    - `flatOnTableNotStanding`: `(0, 0, −1)`;
    - `laptopPostureNotStanding`;
    - `angleOutOfRange` (55° and 155°), and `angleDriftOver3Degrees`;
    - `oncePerStanding`: 60 s still gives one `.stoodUp`;
    - `pickedUpAfterStanding`: then y −0.80 gives `.pickedUp`; 15 s still again gives a second `.stoodUp`;
    - `postureChangeIsPickedUp`;
    - `notPickedUpBeforeStanding`: movement before the stand gives nil;
    - `timeBackwardsResets`;
    - `boardAutoTexts`.
- [ ] **Step 2: Run the tests.** `cd Packages/DuoCore && /opt/swift/usr/bin/swift test -j 2 --filter "Experiments|HingeDial|BoardAutoStart"`. Expected: FAIL (types missing).
- [ ] **Step 3: Implement `Experiments.swift`.** Run `--filter Experiments`: PASS. Commit "Experiments: the switchboard, every switch off" (`Experiments.swift`, `ExperimentsTests.swift`).
- [ ] **Step 4: Implement `HingeDial.swift`.** It holds a `HingeMixer` and adds no angle handling of its own. Run `--filter HingeDial`: PASS. Commit "E24 Hinge dial: three stops from the hinge mixer's angle handling".
- [ ] **Step 5: Implement `BoardAutoStart.swift`.** Run `--filter BoardAutoStart`: PASS. Commit "EKB Kitchen Board auto start: the standing detector".
- [ ] **Step 6: Run all tests.** Expected: PASS, 0 warnings.

### Task 2: Wide layouts and the heat guard (E25); the Race Table layout (E12)

**Files:**

- Modify: `Packages/DuoCore/Sources/Multiview/LayoutEngine.swift`: visibility only.
- Create: `Packages/DuoCore/Sources/Multiview/WideLayouts.swift`, `RaceTableLayout.swift`
- Test: `Packages/DuoCore/Tests/MultiviewTests/WideLayoutsTests.swift`, `RaceTableLayoutTests.swift`

**Interfaces:**

- Consumes:
  - `LayoutEngine`'s `Region`, `Layout`, `margin`, `gap`, `minWidth`, `aspect`, `minStripHeight`;
  - its helpers once internal: `fit`, `tile`, `one`, `column`, `row`, `gridCells`, `wholeRegion`, `clamp`, `sides`, `halves`, `middleSplit`, `resolve`, `fits`, `compute`;
  - `frames(...)`, `optionIDs(...)`, `usableOptionIDs(...)`;
  - `ExperimentSettings.value/setValue` (Task 1).
- Produces:
  - `WideLayouts.swift` (E25), `extension LayoutEngine`:
    - `public static let wideMaxFeeds = 9`;
    - `public static let wideIDs: Set<String> = ["flat.wide.mainCorner", "flat.wide.grid", "book.wide.gridEach", "book.wide.mainLeft", "laptop.wide.mainUpGridDown"]`;
    - `public static func wideOptionIDs(posture: Posture, feedCount: Int) -> [String]`:
      - `feedCount ≤ 4` gives `optionIDs(posture:feedCount:)`;
      - 5–9 (more counts as 9) give:
        - flat and unknown: n ≤ 6 `["flat.wide.mainCorner", "flat.wide.grid"]`, else `["flat.wide.grid"]`;
        - book: n ≤ 7 `["book.wide.gridEach", "book.wide.mainLeft"]`, else `["book.wide.gridEach"]`;
        - laptop: `["laptop.wide.mainUpGridDown"]`;
        - closed: `optionIDs(posture: .closed, feedCount: 4)`;
    - `public static func wideUsableOptionIDs(screen: CGSize, foldFrame: CGRect?, posture: Posture, feedCount: Int) -> [String]`: those that fit, in order, after `resolve`; never empty;
    - `public static func wideFrames(screen: CGSize, foldFrame: CGRect?, posture: Posture, feedCount: Int, optionID: String?) -> [TileFrame]`:
      - `feedCount ≤ 4` returns `frames(...)` exactly;
      - otherwise exactly `feedCount` frames: up to 9 visible, the rest hidden under tile 0;
      - an id that doesn't fit falls back through `wideOptionIDs` in order;
      - if none fits, `frames(... feedCount: 4 ...)` with the extras hidden under tile 0;
      - closed uses the closed path with `n` feeds (two stacked, the rest hidden).
    - `public enum DeviceHeat: Int, Comparable, Sendable { case nominal, fair, serious, critical }`
    - `public struct WideFeedGuard: Sendable`:
      - statics `coolSeconds: TimeInterval = 120`, `warmCap = 4`;
      - `init()`;
      - `mutating func step(heat: DeviceHeat, now: TimeInterval) -> Int`: `wideMaxFeeds`, or 4 from the first `.serious`/`.critical` reading until 120 s of continuous `.nominal`/`.fair`;
      - `static func maxResolution(tileWidth: Double) -> (width: Int, height: Int)?`: `(640, 360)` under 320, else nil.
    - `public enum WideText`: `name(_ id: String) -> String?` (the five names); `warm`; `pretendWarm`.
  - `RaceTableLayout.swift` (E12):
    - `public struct TableHalf: Sendable, Equatable`:
      - `screenRect: CGRect`;
      - `quarterTurns: Int`;
      - `upright: CGSize` (`screenRect.height` × `screenRect.width`);
      - `tile: CGRect`, `strip: CGRect` (upright space, origin at the upright box's top-left);
      - `func toScreen(_ r: CGRect) -> CGRect`.
    - `extension LayoutEngine`:
      - `public static let raceTableID = "flat.raceTable"`;
      - `public static let raceTableCreaseGap: CGFloat = 40`;
      - `public static func raceTable(screen: CGSize, foldFrame: CGRect?) -> (left: TableHalf, right: TableHalf)?`;
      - `public static func raceTableFrames(screen: CGSize, foldFrame: CGRect?, feedCount: Int) -> [TileFrame]`: tiles 0 and 1 as `toScreen(tile)` of the left and right halves; the rest hidden under tile 0; empty when `raceTable` is nil or `feedCount < 2`;
      - `public static func raceTableTurns(slot: Int) -> Int`: 0 gives +1, 1 gives −1, else 0.
    - `extension ExperimentSettings { var raceTablePair: [String]? }`: key `raceTable.pair`.
    - `public enum RaceTableText`: `strip(tla:position:gap:otherTla:) -> String`; constants `changeCar`, `soundHere`.
- Wide geometry (not determined by the signatures):
  - A grid of `c × r` cells is `fit((w − gap·(c−1))/c, (h − gap·(r−1))/r)`, centred in its region and filled row by row.
  - `flat.wide.grid`: c 3, r = n ≤ 6 ? 2 : 3.
  - `flat.wide.mainCorner`: the 3 × 3 grid. The main tile is `tile` of width `2·cell + gap` at cell (0,0). The others go at (0,2), (1,2), (2,0), (2,1), (2,2).
  - `book.wide.gridEach`: the left screen takes ⌈n/2⌉ and the right ⌊n/2⌋. Each is a 2-column grid; both sides use the cell size of ⌈⌈n/2⌉/2⌉ rows (at most 3).
  - `book.wide.mainLeft`: `one(left)`; the right is a 2-column grid of ⌈(n−1)/2⌉ rows.
  - `laptop.wide.mainUpGridDown`: `one(top)`; the bottom is a 3-column grid of ⌈(n−1)/3⌉ rows.
- Race Table geometry:
  - The inset screen (`wholeRegion`). Nil when the screen is not wider than tall.
  - The halves:
    - `sides(whole, fold)` when the fold is taller than wide and inside the screen;
    - else each half is `(whole.w − raceTableCreaseGap)/2` wide, the left at `whole.x` and the right at `whole.x + w + raceTableCreaseGap`.
  - Upright box `W = half.height`, `H = half.width`:
    - the tile is the largest 16:9 of width ≤ W and height ≤ H − gap − `minStripHeight`, centred across at v 0;
    - the strip goes from `tile.maxY + gap` to H, as wide as the tile.
  - Nil if a tile is under 200 pt wide.
  - The left half has `quarterTurns +1` and the right `−1`. `toScreen` maps:

```swift
// left (+1): upright (u, v, w, h) → CGRect(x: s.maxX - v - h, y: s.minY + u, width: h, height: w)
// right (-1): upright (u, v, w, h) → CGRect(x: s.minX + v, y: s.maxY - u - w, width: h, height: w)
```

- [ ] **Step 1: Make the helpers visible.**
  - In `LayoutEngine.swift`, change `private static` to `static` on the helpers listed under Consumes.
  - Change nothing else: no renames, no bodies, no doc changes.
  - Run all tests: PASS, unchanged.
  - Commit "LayoutEngine: shape helpers visible inside Multiview (no change in behaviour)".
- [ ] **Step 2: Write the failing tests:**
  - `WideLayoutsTests`:
    - `oneToFourUnchanged`: for every posture and n 1–4 on the reference screens, `wideFrames == frames` and `wideOptionIDs == optionIDs`.
    - `everyWideTileFits`: for flat, book and laptop, n 5–9 and each id of `wideOptionIDs`:
      - visible tiles = `min(n, 9)`;
      - each ≥ 200 pt wide, 16:9, inside the screen;
      - no two overlap;
      - in book and laptop none intersects the fold.
      - Report the cell sizes.
    - `flatNineIsThreeByThree`: cells 309 pt wide (±0.5) on 951 × 669.
    - `mainCornerMainIsTwoCells`.
    - `bookGridEachSplitsLeftFirst`: n 5 gives 3 left and 2 right.
    - `laptopGridUnderTheFold`.
    - `overNineHidden`: n 11 gives 9 visible and 2 hidden at tile 0's rect.
    - `closedUnchanged`: two stacked, the rest hidden.
    - `noFoldLaysOutAsFlat`: book with a nil fold gives the flat ids.
    - `wideIDsNotInOptionIDs`: no wide id in any `optionIDs`, with or without timing.
    - `warmDropsToFour`.
    - `coolAfterTwoMinutes`: `.fair` from t: still 4 at t + 119.9, 9 at t + 120.
    - `reheatingRestartsWait`.
    - `resolutionCap`: 319 gives 640 × 360; 320 gives nil.
    - `wideTexts`.
  - `RaceTableLayoutTests`:
    - `middleSplitWithoutFold`: left `screenRect.maxX` = 455.5, right `minX` = 495.5 on 951 × 669;
    - `foldFrameSplit`: the book fold gives `sides`;
    - `turnsOppositeTowardFold`: left +1, right −1; `raceTableTurns(slot:)` for 0, 1, 2;
    - `uprightIsSwapped`;
    - `toScreenStaysInHalf`: tile and strip on screen are inside `screenRect` and don't overlap;
    - `tileAtLeast200AndStrip64`;
    - `toScreenMapsTopTowardFold`: the upright top edge of the left half maps to its `maxX`, and the right half's to its `minX`;
    - `framesTwoVisibleRestHidden` (n 4);
    - `portraitScreenGivesNil`: 669 × 951 gives nil and `raceTableFrames` empty;
    - `raceTableNotInOptionIDs`;
    - `pairRoundTrip`;
    - `raceTableTexts`: "HAM P4 · 1.2 to NOR".
- [ ] **Step 3: Run the tests.** Expected: FAIL.
- [ ] **Step 4: Implement `WideLayouts.swift`.** Run `--filter WideLayouts`: PASS. Commit "E25 More feeds: layouts for five to nine feeds and the heat guard".
- [ ] **Step 5: Implement `RaceTableLayout.swift`.** Run `--filter RaceTableLayout`: PASS. Commit "E12 Race Table: two halves, each turned to its viewer".
- [ ] **Step 6: Run all tests.** Expected: PASS, 0 warnings; `LayoutEngineTests` unchanged.

### Task 3: Watch This Corner (E26)

**Files:**

- Create: `Packages/DuoCore/Sources/LiveTiming/CornerWatch.swift`, `Packages/DuoCore/Sources/Multiview/CornerSettings.swift`
- Test: `Packages/DuoCore/Tests/LiveTimingTests/CornerWatchTests.swift`, `Packages/DuoCore/Tests/MultiviewTests/CornerSettingsTests.swift`

**Interfaces:**

- Consumes:
  - `Corner` (`number`, `letter`, `at`) and `Circuit.corners`;
  - `LapGeometry` (`fraction(of:)`, `length`, `make(outline:session:)`);
  - `DistanceSeries` (`build`, `extend`, `distance(at:)`);
  - `TimingTimeline.state(of:at:)` (`inPit`, `pitOut`, `retired`, `stopped`);
  - `ExperimentSettings` (Task 1).
- Produces:
  - `CornerWatch.swift`:
    - `public struct CornerChoice: Codable, Sendable, Hashable { number: Int; letter: String }`: `init(_ c: Corner)`, `func matches(_ c: Corner) -> Bool`.
    - `public struct CornerApproach: Sendable, Equatable { car: String; metres: Double }`: + before the corner, − past it.
    - `public enum CornerWatch`:
      - statics `approachMetres = 150.0`, `exitMetres = 60.0`, `minHoldMs: Int64 = 2_500`, `jumpMs: Int64 = 10_000`, `tickHz = 5.0`;
      - `static func corners(_ circuit: Circuit) -> [Corner]`: by number, then letter;
      - `static func defaultCorner(_ circuit: Circuit, remembered: CornerChoice?) -> Corner?`: the remembered one if present, else the first; nil without corners;
      - `static func fraction(of corner: Corner, lap: LapGeometry) -> Double`;
      - `static func approaches(at t: UTCms, corner: Double, lap: LapGeometry, series: [String: DistanceSeries], session: LoadedSession) -> [CornerApproach]`:
        - for each car with `distance(at: t)`: `ahead = corner − frac(d)`, wrapped to [−0.5, 0.5), and `metres = ahead × length / 10`;
        - kept when `−exitMetres ≤ metres ≤ approachMetres` and the car's state at `t` is not in pit, pit out, retired or stopped;
        - sorted by `metres` ascending.
    - `public struct CornerDirector: Sendable`:
      - `init()`;
      - `private(set) var current: String?`;
      - `mutating func step(at t: UTCms, approaches: [CornerApproach], onboards: Set<String>) -> String?`: returns a car only when it cuts.

```swift
// if let last, t < last || t - last > jumpMs { current = nil; since = nil }
// last = t
// if let current, let since {
//     let stillThere = approaches.first { $0.car == current }.map { $0.metres >= -exitMetres } ?? false
//     if stillThere || t - since < minHoldMs { return nil }
// }
// guard let next = approaches.filter({ onboards.contains($0.car) && $0.car != current && $0.metres >= -exitMetres })
//                            .min(by: { $0.metres < $1.metres }) else { return nil }
// current = next.car; since = t; return next.car
```

    - `public enum CornerText`:
      - `turn(_ c: CornerChoice) -> String` ("Turn 6A");
      - `into(tla: String, corner: CornerChoice) -> String`;
      - `waiting(_ c: CornerChoice) -> String`;
      - constants `pickCorner`, `onboardsOnly`, `stop`, `notAvailable`.

- `CornerSettings.swift`: `extension ExperimentSettings { func corner(circuitKey: Int) -> CornerChoice?; func setCorner(_ c: CornerChoice?, circuitKey: Int) }`, with keys `corner.<circuitKey>`.

- [ ] **Step 1: Write the failing tests:**
  - `CornerWatchTests`, synthetic, on `circuit-square.json` with the `square`/`steady` helpers:
    - `fractionOfCornersRisesInDrivingDirection`;
    - `approachWindowEdges`: a car 151 m before is absent; 150 m present; 60 m past present; 61 m absent;
    - `pitAndRetiredExcluded`;
    - `cutsInArrivalOrder`: three cars 3 s apart with all onboards cut A, B, C in order. Each cut happens when that car's `metres ≤ 150` at the cut time;
    - `holdsTwoAndAHalfSeconds`: cars 1 s apart: no two cuts closer than 2 500 ms;
    - `skipsCarsWithoutOnboard`;
    - `cutsAmongNineFeeds`: eight onboards in `onboards`; every cut's car is one of them;
    - `seekResetsDirector` (a jump of 11 s), `stepBackResetsDirector`;
    - `noCornersNoDefault`; `defaultIsRememberedElseFirst`;
    - `noLapGeometryNoApproaches`: an outline under 4 points gives a nil `LapGeometry`, and the caller has nothing to pass. Assert `LapGeometry.make` is nil;
    - `cornerTexts`.
  - `CornerWatchTests` on fixtures (`sp26-race` with `circuit-14-2026.json`):
    - `saoPauloTurnOneCuts`: with every car as an onboard, run the director over the slice every 200 ms on Turn 1. Every cut's car had `metres` in [−60, 150] at its cut, and no two cuts are closer than 2 500 ms. Report the number of cuts.
    - `approachesReadNothingAfterT`: as `MirrorLapTests.racingReadsNothingAfterT` does (read it at execution), approaches at `t` from series built to `t + 5 s` equal those from the full series.
  - `CornerSettingsTests`: `cornerRememberedPerCircuit`; nil removes it.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement** both files. `approaches` reads only `distance(at: t)` and `state(of:at: t)`.
- [ ] **Step 4: Run all tests.** Expected: PASS, 0 warnings.
- [ ] **Step 5: Commit** "E26 Watch This Corner: each car's metres to the corner, and the director's cuts".

### Task 4: Voice questions (E27) and the tent plan (E28)

**Files:**

- Create: `Packages/DuoCore/Sources/LiveTiming/VoiceQuestions.swift`, `Packages/DuoCore/Sources/Multiview/TentPlan.swift`
- Test: `Packages/DuoCore/Tests/LiveTimingTests/VoiceQuestionsTests.swift`, `Packages/DuoCore/Tests/MultiviewTests/TentPlanTests.swift`

**Interfaces:**

- Consumes:
  - `LoadedSession` (`drivers: [String: DriverInfo]`, `info.isRace`, `timing`, `stints`, `header`);
  - `TimingTimeline.at(_:)`, `state(of:at:)` (`position`, `interval`, `inPit`, `retired`, `stopped`, `bestLapMs`);
  - `Tower.rows(at:session:favourite:)` for the car ahead;
  - `GapPair.reading(_:_:at:session:)` (`GapReading`);
  - `StintTimeline.at(_:)` (`Stint.compound`, `isNew`, `totalLaps`);
  - `HeaderTimeline.at(_:)` (`lap`, `totalLaps`, `clockRemaining`);
  - `RaceEvents.list(until:session:)` (`.pit(car:)`, `.fastestLap(car:)`, `lap`);
  - `KitchenBoard.flag(at:session:)`, `BoardText.clock(seconds:)`;
  - `NextSession` (`title`, `start`), `CalendarText.when(_:timeZone:)`;
  - `ClosedPage`, `ClosedPager.page(from:up:)`, `driver(after:forward:order:)`, `defaultDriver(favourite:order:)`;
  - `ExperimentSettings` (Task 1).
- Produces:
  - `VoiceQuestions.swift`:
    - `public enum VoiceIntent: Sendable, Equatable { case position(car: String), gap(car: String, other: String?), leader, lap, tyres(car: String), stops(car: String), flag, fastestLap, nextSession, needsDriver, help }`
    - `public enum VoiceQuestion`:
      - statics `maxListenSeconds = 10.0`, `answerSeconds = 8.0`, `locale = "en-US"`;
      - `static func words(_ text: String) -> [String]`: lowercased, diacritics folded, anything not a letter or digit is a space, split;
      - `static func drivers(in words: [String], drivers: [String: DriverInfo], favourite: String?) -> [String]`: racing numbers in spoken order, unique. A driver matches by:
        - last name (one or two words);
        - `tla`;
        - the number's digits;
        - first name, only when no other driver shares it;
        - "my driver" or "my guy", for `favourite`;
      - `static func parse(_ text: String, drivers: [String: DriverInfo], favourite: String?) -> VoiceIntent`.
    - `public enum VoiceAnswer`: `static func answer(_ intent: VoiceIntent, at t: UTCms?, session: LoadedSession?, next: NextSession?, now: Date, timeZone: TimeZone) -> String`.
    - `public enum VoiceText`: every sentence below, as functions and constants. Also `ask`, `holdToAsk`, `listening`, `permissionsOff`, `notEnglish`, `typeAQuestion`.
  - `TentPlan.swift`:
    - `public struct TentState: Codable, Sendable, Equatable { page: ClosedPage; driver: String? }`, with `static let start = TentState(page: .picture, driver: nil)`.
    - `public enum TentPlan`:
      - `static let notOfferedAfterSeconds = 60.0`;
      - `static func isActive(switchOn: Bool, posture: Posture, outerConnected: Bool) -> Bool`: on, book or laptop, connected;
      - `static func page(_ s: TentState, up: Bool) -> TentState`: `ClosedPager.page`; it stays put at either end;
      - `static func driver(_ s: TentState, forward: Bool, order: [String]) -> TentState`;
      - `static func shownDriver(_ s: TentState, favourite: String?, order: [String]) -> String?`: `s.driver` if in `order`, else `ClosedPager.defaultDriver`.
    - `extension ExperimentSettings { var tentState: TentState; var tentOuterSeen: Bool? }`: keys `tent.state` and `tent.outerSeen`.
    - `public enum TentText`: `outerScreen`, `picture`, `radio`, `gap`, `tent`, `driver`, `notOffered`; `page(_ p: ClosedPage) -> String`.
- `parse`, first rule that matches. `w` is the word set, and `d` the drivers found:

```swift
// "next" and any of session race qualifying practice sprint, or "when" and "start"  → .nextSession
// any of gap behind ahead between                       → d.isEmpty ? .needsDriver : .gap(car: d[0], other: d.dropFirst().first)
// any of tyre tyres tire tires compound soft softs medium mediums hard hards → d.isEmpty ? .needsDriver : .tyres(car: d[0])
// any of stop stops stopped pit pits pitted             → d.isEmpty ? .needsDriver : .stops(car: d[0])
// "fastest"                                              → .fastestLap
// any of flag safety vsc yellow red                      → .flag
// "lap" or "laps", and d.isEmpty                         → .lap
// any of lead leads leading leader winning first p1      → .leader
// d non-empty                                            → .position(car: d[0])
// any of where position place                            → .needsDriver
// else                                                   → .help
```

- Answers ("{Last}" is `DriverInfo.lastName`; times with `CalendarText.when`):
  - Without a session, any race intent gives "Play a session to ask about the race."; `nextSession` and `help` still answer.
  - **Position:**
    - P1: "{Last} leads.";
    - else "{Last} is P{n}, {interval} behind {CODE}." (the car ahead from the tower at `t`), or "{Last} is P{n}." with no interval;
    - in pit: "{Last} is in the pits, P{n}.";
    - out: "{Last} is out.";
    - no position: "{Last} has no position yet.".
  - **Gap** with two cars, from `GapReading`:
    - `.gap`: "{LastBehind} is {s.s} s behind {LastAhead}.", one decimal;
    - `.lapped`: "{LastBehind} is {text} behind {LastAhead}.";
    - `.inPit` and `.out` as Position;
    - `.beforeFirstLap`: "Gaps start after the first lap.";
    - `.notRace`: "Gaps are lap-time differences outside a race.";
    - `.sameCar`: the help line.
    - With one car: Position's second sentence.
  - **Leader:** "{Last} leads, lap {lap} of {total}." or "{Last} leads.".
  - **Lap:**
    - a race with a lap: "Lap {lap} of {total}, {total − lap} to go.";
    - else with a clock: "{clock} left." (`BoardText.clock`);
    - else "No lap count yet.".
  - **Tyres:** "{Last} is on {new }{softs|mediums|hards|intermediates|wets}, {n} laps on them." (`n` = `totalLaps`; "new " only when `isNew` and `n` = 0), or "{Last} has no tyre data yet.".
  - **Stops:** "{Last} hasn't stopped yet."; "{Last} has stopped once, on lap {L}."; "{Last} has stopped {k} times, last on lap {L}.". ", on lap {L}" and ", last on lap {L}" are dropped when the lap is nil.
  - **Flag:** green "The track is clear."; yellow "Yellow flag."; safetyCar "Safety car."; vsc "Virtual safety car."; red "Red flag."; chequered "Chequered flag.".
  - **Fastest lap:** "{Last} has the fastest lap, {m:ss.mmm}." from that car's `bestLapMs` at `t`, or "No fastest lap yet.".
  - **Next session:** "Next: {title}, {when}." when `start > now`; "Live now: {title}." when under way; "Nothing coming up on F1 TV's calendar yet." for nil.
  - **needsDriver:** "Which driver? Say a name, like Hamilton."
  - **help:** "Ask about positions, gaps, tyres, stops, the lap, the flag, the fastest lap or the next session."

- [ ] **Step 1: Write the failing tests:**
  - `VoiceQuestionsTests`, with the parser on a table of phrasings and the drivers from `sp26-race`'s DriverList:
    - `parsesTheSpecExamples`: "Where is Hamilton?" → `.position(car: "44")`; "Gap between Norris and Piastri?" → `.gap(car: "1", other: "81")`; "What tyres is Verstappen on?" → `.tyres(car: "3")`; "How many laps to go?" → `.lap`; "When is the next race?" → `.nextSession`. (Numbers as in the fixture's DriverList, checked for this plan: Norris 1, Verstappen 3, Perez 11, Hamilton 44, Piastri 81.)
    - `driverByCodeNumberAndFirstName`: "VER", "3" and a first name the DriverList holds once (read at execution) all give "3"; a first name shared by two synthetic drivers gives none.
    - `myDriverIsFavourite`.
    - `diacriticsFolded`: "Camara" and "Câmara" both match the fixture's Câmara; "Pérez" matches its "Perez".
    - `needsDriverWhenNoneNamed`: "What's the gap?".
    - `unknownNameIsHelp`: "Where is Senna?" → `.needsDriver`; "Make me a sandwich" → `.help`.
    - Answers on `sp26-race` at three fixed times inside the slice (read them at execution), each asserted against `TimingTimeline` and `Tower` at that time:
      - `positionMatchesTiming`;
      - `gapMatchesGapPair`;
      - `tyresMatchStints`;
      - `leaderMatchesTower`.
    - Synthetic:
      - `positionInPitAndOut`;
      - `gapOutsideRace` ("Gaps are lap-time differences outside a race.");
      - `lapInQualifying` (a clock of 754 s gives "12:34 left.");
      - `stopsCounts` (0, 1 and 2, with and without laps);
      - `noFastestLapYet`;
      - `flagWords` (each `BoardFlag`).
    - `nothingComingUp`, `nextSessionAndLiveNow` (`America/Sao_Paulo`).
    - `answersWithoutSession`.
    - `answersReadNothingAfterT`: the answers at `t` from a session cut at `t` equal those from the full session, for every intent.
    - `voiceTexts`.
  - `TentPlanTests`:
    - `activeOnlyBookOrLaptop`, `tentInactiveFlatAndClosed`, `inactiveWithoutOuter`;
    - `pageStepsStopAtEnds`;
    - `driverWraps`;
    - `shownDriverFallsBackToFavouriteThenLeader`;
    - `stateRoundTrip`, `outerSeenRoundTrip`;
    - `tentTexts`.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement `VoiceQuestions.swift`.** Run `--filter VoiceQuestions`: PASS. Commit "E27 Voice questions: the parser and answers from the loaded session".
- [ ] **Step 4: Implement `TentPlan.swift`.** Run `--filter TentPlan`: PASS. Commit "E28 Two-audience tent: when it is on, and its page and driver".
- [ ] **Step 5: Run all tests.** Expected: PASS, 0 warnings.

---

## App tasks (one build each; checked by `swiftc -parse` and a read)

Each app build ends with these shared steps:

- `/opt/swift/usr/bin/swiftc -parse` on every new or changed file;
- `grep` the changed files for `print(`, "token", "licence", "license" and "bundleIdentifier". None may log a question, an answer, a URL or an identifier;
- `grep -n "// E[0-9KB]* hook"` on the changed shared files: every addition is marked;
- **the off path, read:** with this experiment's switch off, none of its code runs;
- the version bump, a CHANGELOG build section with its "Untested — check later" list, and a commit for that.

### Task 5: App, build 35 — Experiments and the hinge dial (E24)

**Files:**

- Create: `DuoApp/Experiments/ExperimentGate.swift`, `DuoApp/Experiments/ExperimentsSettingsSection.swift`, `DuoApp/Experiments/HingeDial/HingeDialOverlay.swift`
- Modify:
  - `DuoApp/Support/AppModel.swift`: owns `ExperimentSettings` and `ExperimentGate`;
  - `DuoApp/Support/SettingsView.swift`: the section above Debug;
  - `DuoApp/Multiview/MultiviewView.swift`: the dial's overlay beside `HingeMixerOverlay`, marked E24;
  - `Config/Version.xcconfig`, `CHANGELOG.md`, `README.md`.

**Interfaces:**

- Consumes: Task 1 (`Experiment`, `ExperimentSettings`, `ExperimentText`, `HingeDial`, `DialStop`, `HingeDialLayouts`, `HingeDialText`); `UserDefaultsStore`; `FoldState` (`posture`, `hingeAngle`); `CompanionSettings.hingeMixer`; `MultiviewController`: its feed count, whether timing is in, and the layout setter ⟳ calls (read it at execution); `LayoutEngine.usableOptionIDs(...hasTiming:)`; `HingeMixerOverlay`'s structure, the model to follow.
- Produces:
  - `@MainActor @Observable final class ExperimentGate`:
    - `init(settings: ExperimentSettings)`;
    - `let settings: ExperimentSettings`;
    - `private(set) var registered: [Experiment]`, in `Experiment.allCases` order;
    - `private(set) var notes: [Experiment: String]`;
    - `func register(_ e: Experiment, turnOn: (@MainActor () async -> String?)? = nil, more: (@MainActor () -> AnyView)? = nil)`: `turnOn` returns nil to allow, or the line to show;
    - `func isOn(_ e: Experiment) -> Bool`: false unless registered and on;
    - `func setOn(_ e: Experiment, _ on: Bool) async`: when turning on, it runs `turnOn`; on a line it stores the note and stays off;
    - `func setNote(_ note: String?, for e: Experiment)`;
    - `private(set) var revision: Int`: bumped on every change.
  - `ExperimentsSettingsSection(gate:)`: a `Section` titled "Experiments" with `ExperimentText.footer`. Each registered experiment has a `Toggle` titled `ExperimentText.title`, its footer and note as captions, and a "More" `NavigationLink` when `more` is set. Nothing shows when none is registered.
  - `HingeDialOverlay(fold:controller:gate:companion:)`, a leaf view as `HingeMixerOverlay`:
    - active when E24 is on, the posture is book or laptop, `companion.hingeMixer == false`, and `HingeDialLayouts.optionID` is non-nil;
    - a fresh `HingeDial` takes `fold.hingeAngle` on each change, settling on a 100 ms timer as the mixer does;
    - a new stop sets the multiview's layout to its id if `usableOptionIDs` contains it, and shows `HingeDialText.name` for 2 s;
    - a ⟳ tap while active pauses it until the posture changes, with the chip `paused`;
    - with the mixer on and E24 on: `gate.setNote(HingeDialText.mixerOn, for: .hingeDial)`.
  - Registration: `gate.register(.hingeDial)`, in `AppModel.init`, marked E24.

- [ ] **Step 1: The gate and the section.**
  - `AppModel` creates `ExperimentSettings(store:)` and `ExperimentGate`.
  - `SettingsView` shows `ExperimentsSettingsSection(gate: model.experiments)` above `debugSection`.
  - Neither is marked: they are shared.
  - `swiftc -parse`. Commit "Experiments: the gate and the Settings section".
- [ ] **Step 2: `HingeDialOverlay`**, its marked line in `MultiviewView`, and `register(.hingeDial)`.
  - Check by reading:
    - the mixer never reads the dial;
    - with E24 off, the overlay's body is empty and has no timer.
  - `swiftc -parse`. Commit "E24 Hinge dial: the layout follows the hinge, more open for more picture".
- [ ] **Step 3: Build 35.**
  - `Config/Version.xcconfig`: `BETA_LABEL = beta.7`, `CURRENT_PROJECT_VERSION = 35`.
  - CHANGELOG: `## v1.0-beta.7 — Real device (not released yet)` and the build 35 section. Its untested list:
    - the build (`xcodegen generate`; new folder `DuoApp/Experiments`);
    - the dial on the fake hinge slider;
    - the hinge's accuracy and report rate (O2);
    - the stops' feel.
  - README Status: "v1.0-beta.7 — Real device is being built: experiments behind switches in Settings › Experiments, all off; the device checks come in one round at the end".
  - Commit "Build 35: Experiments and the hinge dial".

### Task 6: App, build 36 — More than four feeds (E25)

**Files:**

- Create: `DuoApp/Experiments/MoreFeeds/MoreFeedsController.swift`, `HeatNote.swift`
- Modify, every change marked E25:
  - `DuoApp/Multiview/MultiviewController.swift`: the slot count per multiview;
  - `MultiviewLayout.swift`: frames and options above four feeds;
  - `FeedsEditor.swift`: up to the slot count;
  - `MultiviewView.swift`: the heat note;
  - `AppModel.swift`: create and register;
  - `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**

- Consumes: Task 2 (`wideOptionIDs`, `wideUsableOptionIDs`, `wideFrames`, `wideMaxFeeds`, `DeviceHeat`, `WideFeedGuard`, `WideText`); Task 5 (`ExperimentGate`); `MultiviewController`'s `slots`, `picks`, `slotCount`, its open path, and its "freeze the others" path (read its name at execution; beta.2's struggle freeze).
- Produces:
  - `MultiviewController`:
    - `static let slotCount = 4` becomes `static let baseSlotCount = 4` plus `private(set) var slotCount = MultiviewController.baseSlotCount`;
    - the open path sets `slotCount = moreFeeds?.slotCount ?? Self.baseSlotCount` before filling;
    - every `Self.slotCount` and the four-element literals use it;
    - `var moreFeeds: MoreFeedsController?`, set by `AppModel` (the controller never creates it);
    - `func freezeExtra(from index: Int?)`: slots at or after `index` stop showing pictures through the same freeze as the struggle rule; nil unfreezes.
  - `@MainActor @Observable final class MoreFeedsController`:
    - `init(gate: ExperimentGate)`;
    - `var slotCount: Int`: `wideMaxFeeds` when E25 is on, else 4;
    - `private(set) var warm: Bool`;
    - `var pretendWarmUntil: Date?` (Debug);
    - `func start(_ multiview: MultiviewController)`, `func stop()`: they observe `ProcessInfo.thermalStateDidChangeNotification` and run `WideFeedGuard` each 10 s, calling `freezeExtra(from: allowed < slotCount ? allowed : nil)`;
    - `func maxResolution(tileWidth: Double) -> CGSize?`: from `WideFeedGuard.maxResolution`.
    - Registers `.moreFeeds` with a More page holding "Pretend the phone is warm" (3 minutes).
  - Where ⟳'s options and the frames are built: `MultiviewController` (its option list, about line 620), `MultiviewLayout` (about line 135) and `MultiviewView` (`LayoutEngine.frames` and `usableOptionIDs`, about lines 501 and 534). Each gets the hook below; read them at execution.
  - When `controller.slotCount > 4` and the feed count is over four:
    - `wideFrames` and `wideUsableOptionIDs`, with the names from `WideText.name`;
    - otherwise unchanged.
    - The tile's `preferredMaximumResolution` uses `maxResolution` for feeds 5–9.

- [ ] **Step 1: The slot count.**
  - `MultiviewController`'s instance `slotCount`, and the literals.
  - `FeedsEditor` up to `slotCount`.
  - Check by reading: with E25 off, every path sees 4, and `lastUsed.prefix(4)` ignores stored picks beyond four.
  - `swiftc -parse`. Commit "E25 More feeds: a multiview's slot count, nine when switched on".
- [ ] **Step 2: Layouts above four feeds** in `MultiviewLayout`, and the resolution cap. `swiftc -parse`. Commit "E25 More feeds: grids for five to nine feeds in every pose".
- [ ] **Step 3: The heat guard.** `MoreFeedsController`, `freezeExtra`, `HeatNote` ("The phone is warm — showing four feeds"), the More page, registration. `swiftc -parse`. Commit "E25 More feeds: back to four when the phone is warm".
- [ ] **Step 4: Build 36.** Version 36. CHANGELOG. Untested list:
  - the build;
  - nine replay feeds for 10 minutes in the simulator;
  - the guard with "Pretend the phone is warm";
  - feeds and heat on the Duo (O3), battery;
  - nine live FairPlay feeds (O9);
  - `preferredMaximumResolution` on small tiles.
  - Commit "Build 36: more than four feeds".

### Task 7: App, build 37 — Watch This Corner (E26)

**Files:**

- Create: `DuoApp/Experiments/WatchThisCorner/CornerController.swift`, `CornerPicker.swift`, `CornerChip.swift`
- Modify, marked E26:
  - `MultiviewController.swift`: `cornerCut(toChannel:)` and `cornerRestore(_:)`;
  - `MultiviewControls.swift`: the button;
  - `MultiviewView.swift`: the chip and the picker sheet;
  - `AppModel.swift`;
  - `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**

- Consumes:
  - Task 3 (`CornerWatch`, `CornerDirector`, `CornerChoice`, `CornerText`, `ExperimentSettings.corner/setCorner`);
  - `LapGeometry.make`, `DistanceSeries` built and extended per car as beta.5's Mirror Lap controller does (read it at execution);
  - the timing controller's loaded circuit (`Circuit`; read its name at execution), `loadedSession`, `pictureTime`, `circuitKey`;
  - `Channel.racingNumber`; `MultiviewController.slots`, the swap-to-main path (read at execution; it never PLAYs).
- Produces:
  - `MultiviewController.cornerCut(toChannel id: Int)`: moves the slot holding `id` to slot 0 with no frame animation and no PLAY, leaving the sound channel unchanged. It does not save the last-used picks (if the swap path saves them, `cornerCut` skips that part), so a kill mid-mode leaves the user's own order stored.
  - `MultiviewController.cornerRestore(_ order: [Int?])`: puts the slots back in that order, only if the set of channels is unchanged.
  - `@MainActor @Observable final class CornerController`:
    - `init(gate: ExperimentGate, timing: TimingController, multiview: MultiviewController)`;
    - `var available: Bool`: E26 on, timing loaded, `LapGeometry` and at least one corner, and at least two onboards in the slots;
    - `private(set) var corner: Corner?`, `private(set) var line: String?`;
    - `func start(_ c: Corner)`: remembers it per circuit key, saves the slot order, and runs a 5 Hz task;
    - `func stop()`: cancels, then `cornerRestore`.
    - The task:
      - reads picture time;
      - extends the series to the data's reach;
      - takes the approaches;
      - steps the director with the onboards in the slots;
      - on a car, calls `cornerCut` and sets `line = CornerText.into`;
      - with none, `line = waiting` until the first cut.
    - Leaving the multiview stops it. Registers `.watchThisCorner`.
  - `CornerPicker`: the corners as "Turn {n}{letter}", the default first.
  - `CornerChip`: `line`, `CornerText.onboardsOnly` and "Stop".

- [ ] **Step 1: The two controller hooks.**
  - Check by reading:
    - `cornerCut` issues no PLAY;
    - it doesn't move the sound;
    - `cornerRestore` does nothing after a feed edit.
  - `swiftc -parse`. Commit "E26 Watch This Corner: instant cuts to the main tile, and putting the order back".
- [ ] **Step 2: `CornerController`**, the picker, the chip, the button (shown when `available`), and registration. `swiftc -parse`. Commit "E26 Watch This Corner: the main picture follows the cars through your corner".
- [ ] **Step 3: Build 37.** Version 37. CHANGELOG. Untested list:
  - the build;
  - Turn 1 on the São Paulo replay;
  - how instant cuts feel (O10);
  - cuts with nine feeds;
  - Stop after a feed edit.
  - Commit "Build 37: Watch This Corner".

### Task 8: App, build 38 — Voice questions (E27)

**Files:**

- Create: `DuoApp/Experiments/VoiceQuestions/VoiceController.swift`, `VoiceListener.swift`, `AskButton.swift`, `AnswerCard.swift`, `VoiceMorePage.swift`
- Modify, marked E27 (in the plist, the changes are listed in the commit message):
  - `DuoApp/Info.plist`: `NSMicrophoneUsageDescription` and the new `NSSpeechRecognitionUsageDescription`;
  - `DuoApp/Radio/Transcriber.swift`: `private enum LegacySpeech` becomes `enum LegacySpeech` (internal), so voice can use it. That one word, marked E27; nothing else in the file changes;
  - `PlayerControls.swift`, `MultiviewControls.swift`: the Ask button;
  - `PlayerView.swift`, `MultiviewView.swift`: the answer card;
  - `AppModel.swift`;
  - `README.md` (Privacy);
  - `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**

- Consumes:
  - Task 4 (`VoiceQuestion`, `VoiceAnswer`, `VoiceText`);
  - beta.4's `LegacySpeech.askPermission() async -> Permission` and `LegacySpeech.onDeviceLocale(_:) -> Locale?` (`DuoApp/Radio/Transcriber.swift`; `private` today, made internal in Step 1; read `Permission`'s cases at execution);
  - the radio's way of quieting the feeds during a clip (read its name at execution);
  - `TimingController.loadedSession`, `pictureTime`, `favouriteDriverName`;
  - beta.6's `CalendarService.snapshot` (`next(after:)`).
- Produces:
  - `final class VoiceListener: @unchecked Sendable`. It is the only file that imports Speech and AVFAudio for voice.
    - `init?(locale: Locale)`: nil unless `SFSpeechRecognizer(locale:)?.supportsOnDeviceRecognition == true`;
    - `func start(onText: @escaping @Sendable (String) -> Void) throws`: the session setup and engine tap from Global Constraints, with `requiresOnDeviceRecognition = true`. Partial text is passed through `onText`;
    - `func finish() async -> String`: `endAudio()`, waits up to 1.5 s for the final text, stops the engine and removes the tap;
    - `func cancel()`.
    - It never writes audio, and never keeps text after `finish` returns.
  - `@MainActor @Observable final class VoiceController`:
    - `init(gate: ExperimentGate, timing: TimingController, calendar: CalendarService)`;
    - `private(set) var listening: Bool`, `private(set) var heard: String`, `private(set) var answer: String?`;
    - `func turnOn() async -> String?`, passed to `register(.voiceQuestions, turnOn:more:)`. It returns:
      - `VoiceText.notEnglish` when `LegacySpeech.onDeviceLocale(VoiceQuestion.locale)` is nil;
      - `VoiceText.permissionsOff` when `AVAudioApplication.requestRecordPermission()` is false or `LegacySpeech.askPermission()` isn't its allowed case;
      - else nil.
    - `func begin()`: first checks `AVAudioApplication.shared.recordPermission` and speech permission; if either was taken away in iOS Settings, it turns E27 off with `VoiceText.permissionsOff` and returns. Then it quiets the feeds, starts the listener, and stops at `maxListenSeconds`;
    - `func end() async`: finishes, restores the session and the feeds' sound, parses and answers at picture time, and shows the card for `answerSeconds`;
    - `func ask(typed: String)` (the More page);
    - `func clear()`: drops `heard` and `answer`.
  - `AskButton`: a 44 pt microphone, "Ask", held with a `DragGesture(minimumDistance: 0)`; "Listening…" while held. Shown only when E27 is on.
  - `AnswerCard`: `heard` in quotes over `answer`, glass, 8 s.
  - `VoiceMorePage`: "Type a question", a text field that calls `ask(typed:)`.

- [ ] **Step 1: `VoiceListener`**, and `LegacySpeech` made internal (marked E27).
  - Check by reading:
    - no file write;
    - no `print`;
    - `requiresOnDeviceRecognition = true` before the task starts;
    - nil when on-device isn't supported, and then no fallback;
    - the tap removed and the engine stopped on every path (`finish`, `cancel`, an error).
  - `swiftc -parse`. Commit "E27 Voice questions: listen on the phone only, while Ask is held".
- [ ] **Step 2: `VoiceController`**, registration with `turnOn`, the button, the card and the More page.
  - Check by reading:
    - permissions are asked only in `turnOn`;
    - a refusal leaves the switch off with the line;
    - E27 off means no button and no session change.
  - `swiftc -parse`. Commit "E27 Voice questions: ask about the race, answered from the app's own data".
- [ ] **Step 3: Privacy text.**
  - `Info.plist`: both strings verbatim; the plist check.
  - README Privacy: the spec's paragraph, after the transcripts line.
  - Commit "E27 Voice questions: the microphone and speech reasons, and the README's privacy line".
- [ ] **Step 4: Build 38.** Version 38. CHANGELOG. Untested list:
  - the build;
  - both permission prompts on turning it on;
  - on-device English on the Duo (O6);
  - answers in airplane mode;
  - the route with AirPods (O5) and the feeds' sound coming back;
  - `AVAudioApplication` and the Speech buffer request on iOS 27.
  - Commit "Build 38: voice questions".

### Task 9: App, build 39 — Two-audience tent (E28)

**Files:**

- Create: `DuoApp/Experiments/Tent/TentController.swift`, `TentAppDelegate.swift`, `TentSceneDelegate.swift`, `TentOuterView.swift`, `PlayerLayerView.swift`, `TentPanel.swift`
- Modify, marked E28:
  - `DuoApp/DuoApp.swift`: `@UIApplicationDelegateAdaptor(TentAppDelegate.self)`;
  - `MultiviewControls.swift`: the Tent chip;
  - `AppModel.swift`;
  - `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**

- Consumes:
  - Task 4 (`TentPlan`, `TentState`, `TentText`, `tentState`, `tentOuterSeen`);
  - `FoldState.posture`;
  - `MultiviewController`: the main slot's `AVPlayer` (read where tiles get it at execution), `isPresented`;
  - `ClosedPager.raceOrder(at:session:)`;
  - the closed pager's Radio Scanner and Gap Thermometer views (`RadioScannerView`, `GapThermometerView`; read their inits at execution and pass the tent's driver where they take one, never changing `CompanionSettings`).
- Produces:
  - `@MainActor @Observable final class TentController`:
    - `static weak var current: TentController?`, set at init (the scene delegate's only way in);
    - `init(gate: ExperimentGate, fold: FoldState, multiview: MultiviewController, timing: TimingController)`;
    - `private(set) var outerConnected: Bool`;
    - `var state: TentState` (saved);
    - `var active: Bool`: `TentPlan.isActive`;
    - `func connected()`, `func disconnected()`;
    - `func step(page up: Bool)`, `func step(driver forward: Bool)`;
    - the 60 s "not offered" check: sets `tentOuterSeen` and the gate's note.
    - Registers `.tent`.
  - `TentAppDelegate: NSObject, UIApplicationDelegate`: `application(_:configurationForConnecting:options:)` returns `connectingSceneSession.configuration` unless the role is `.windowExternalDisplayNonInteractive` and `TentController.current?.gate.isOn(.tent) == true`.
  - `TentSceneDelegate: UIResponder, UIWindowSceneDelegate`: on connect it makes a window with `TentOuterView`, calling `connected()`; on disconnect, `disconnected()`.
  - `TentOuterView`: black when not `active`. Otherwise, by `state.page`:
    - Picture: `PlayerLayerView(player:)` on the main player, silent, aspect-fit;
    - Radio: the Radio Scanner for `TentPlan.shownDriver`;
    - Gap: the Gap Thermometer for that driver and the car next to it.
  - `TentPanel`: "Outer screen", the page ◀ ▶ (`TentText.page`) and "Driver" ◀ ▶.

- [ ] **Step 1: The delegate and scene.**
  - Check by reading: with E28 off, every scene gets `connectingSceneSession.configuration`, as without a delegate.
  - `swiftc -parse`. Commit "E28 Two-audience tent: take the outer screen when iOS offers it".
- [ ] **Step 2: `TentController`**, the outer view, the panel, the chip, and registration. `swiftc -parse`. Commit "E28 Two-audience tent: the closed pager's pages for the person opposite".
- [ ] **Step 3: Build 39.** Version 39. CHANGELOG. Untested list:
  - the build;
  - the tent on the simulator's external display;
  - whether the Duo offers its outer screen while open (O1), and which half and orientation;
  - SwiftUI with an app delegate's scene configuration;
  - heat with both screens.
  - Commit "Build 39: the two-audience tent".

### Task 10: App, build 40 — Race Table (E12)

**Files:**

- Create: `DuoApp/Experiments/RaceTable/RaceTableController.swift`, `RaceTableHalfOverlay.swift`
- Modify, marked E12:
  - `MultiviewLayout.swift`: `raceTableID` frames and ⟳'s extra option in flat;
  - `MultiviewView.swift`: tiles 0 and 1 framed to their upright size and turned; the two overlays;
  - `AppModel.swift`;
  - `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**

- Consumes:
  - Task 2 (`raceTable`, `raceTableFrames`, `raceTableTurns`, `raceTableID`, `TableHalf`, `RaceTableText`, `raceTablePair`);
  - `GapPair.reading`, `Tower.rows`;
  - beta.3's tap-a-car placement (`OnboardPlacement`; read the app's call at execution);
  - the multiview's move-sound-to-tile path;
  - `FoldState.foldFrame`.
- Produces:
  - `@MainActor @Observable final class RaceTableController`:
    - `init(gate: ExperimentGate, timing: TimingController, multiview: MultiviewController)`;
    - `func options(posture: Posture, feedCount: Int) -> [String]`: `[raceTableID]` when E12 is on, the posture is flat and `2 ≤ feedCount ≤ 4`, else `[]` (above four feeds only the wide layouts are offered);
    - `func strip(slot: Int) -> String`: `RaceTableText.strip` at picture time, or the feed's name without timing;
    - `func changeCar(slot: Int)`, `func soundHere(slot: Int)`.
    - Registers `.raceTable`.
  - In the same places as Task 6's hooks (`MultiviewController`'s option list, `MultiviewLayout`, `MultiviewView`), for `raceTableID`:
    - frames from `raceTableFrames`;
    - each turned tile drawn at its upright size (the frame's width and height swapped), centred on the frame, with `.rotationEffect(.degrees(90 · raceTableTurns(slot:)))`;
    - ⟳'s list in flat is `usableOptionIDs + raceTable.options(...)`, named "Race Table".
  - `RaceTableHalfOverlay(half:slot:)`: the strip and the two 44 pt buttons ("Change car", "Sound here") in the half's upright space, turned with it.

- [ ] **Step 1: Layout and turning.**
  - Check by reading:
    - with E12 off, ⟳'s flat list and every tile's frame and rotation are beta.6's;
    - a stored `raceTableID` with E12 off falls back to the default.
  - `swiftc -parse`. Commit "E12 Race Table: two feeds, each half turned to face its viewer".
- [ ] **Step 2: The strips and controls**, and registration. `swiftc -parse`. Commit "E12 Race Table: each viewer's car, and the sound on either half".
- [ ] **Step 3: Build 40.** Version 40. CHANGELOG. Untested list:
  - the build;
  - simulated flat in landscape;
  - touch on a turned half (O4);
  - the interface turning while flat;
  - a fold frame in flat (O8);
  - legibility from each end.
  - Commit "Build 40: the Race Table".

### Task 11: App, build 41 — The Kitchen Board starts by itself (EKB)

**Files:**

- Create: `DuoApp/Experiments/BoardAutoStart/BoardAutoStartController.swift`, `BoardAutoMorePage.swift`
- Modify, marked EKB: `AppModel.swift`, `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**

- Consumes:
  - Task 1 (`StandingDetector`, `MotionSample`, `StandingEvent`, `BoardAutoText`);
  - beta.6's `StandingController` (`mode`, `openBoardWithVideo()`, `close()`);
  - `PlayerController.isPresented`, `MultiviewController.isPresented`;
  - `TimingController.loadedSession`;
  - `FoldState` (`posture`, `hingeAngle`).
- Produces:
  - `@MainActor @Observable final class BoardAutoStartController`:
    - `init(gate: ExperimentGate, fold: FoldState, standing: StandingController, timing: TimingController, playback: PlayerController, multiview: MultiviewController)`;
    - `func evaluate()`: called on posture, presentation and switch changes. Motion runs only while EKB is on, a player is presented with a loaded session, and the posture is book. Otherwise motion stops and the detector resets;
    - motion at 10 Hz through `CMMotionManager`: the handler copies gravity and timestamp, then hops to the main actor and steps the detector;
    - `.stoodUp`: `openBoardWithVideo()` when `standing.mode == .off`, and remembers `openedByMe`;
    - `.pickedUp`: `close()` only when `openedByMe` and the board is still showing with the video;
    - `var pretendUntil: Date?`: for 16 s, feeds still upright samples `(0, −1, 0)` in place of motion (the More page);
    - with no device motion available: nothing, and no note.
    - Registers `.boardAutoStart` with `BoardAutoMorePage`.

- [ ] **Step 1: The controller**, the More page and registration.
  - Check by reading:
    - with EKB off, `startDeviceMotionUpdates` is never called;
    - a board opened by the button is never closed by it.
  - `swiftc -parse`. Commit "EKB Kitchen Board auto start: opens when the phone stands still, closes when picked up".
- [ ] **Step 2: Build 41.** Version 41. CHANGELOG. Untested list:
  - the build;
  - "Pretend the phone is standing" in the simulator;
  - CoreMotion's axes on the Duo (O7);
  - false starts on a stand;
  - device motion without a permission prompt;
  - burn-in, heat and battery with the board (beta.6 O7).
  - Commit "Build 41: the Kitchen Board starts by itself".

## After the last task (controller)

- **Build 42**, the fixes from the beta.7 review, as beta.6's build 34: one fix round only. It includes rewording any string Global Constraints lists as added by this plan, if the review asks. A fix inside an experiment carries its tag, so the experiment stays removable.
- **The removal recipe** in the CHANGELOG's beta.7 section, one line per experiment:
  - `git log --grep '^<tag> '` lists the commits; revert them newest first;
  - where a revert stops in a shared file, keep the other experiments' marked lines (`grep -rn "// <tag> hook"`);
  - delete the case from `Experiment` and its title and footer in `ExperimentText`;
  - `xcodegen generate`, then the DuoCore tests;
  - removing E27 restores beta.6's Info.plist reason and README.
  - The shared commits stay: the switchboard, the gate and section, and the `LayoutEngine` helpers.
- **CHANGELOG:** the v1.0-beta.7 section, with its summary and one combined "Untested — check later" list: O1–O10, every build's list, and every device item carried from betas 1–6 that the spec's T-M table names.
- **README:** Status; Privacy as in Task 8.
- **Roadmap:** ideas 12 and 24–28 marked "built, behind a switch, waits for the test round"; the beta.6 Q4 automatic start the same.
- **A rulings note**, `docs/superpowers/notes/<date>-beta7-rulings.md`: this plan's departures, numbers and added strings.
- **The beta.7 test checklist**, for the owner's single round: the spec's T-B, T-S, T-M and T-E rows, with a keep-or-drop column, merged with the beta.4–beta.6 checklists.
- **The keep-or-drop note** template, `docs/superpowers/notes/<date>-beta7-keep-or-drop.md`: one row per experiment and the hinge mixer (T-E8): keep or drop, why, and the removal commit.
- **Final whole-branch review**, privacy scan (no tokens, signed or licence URLs, bundle identifiers, personal data or model names; no microphone use outside `VoiceListener`), and release text.
