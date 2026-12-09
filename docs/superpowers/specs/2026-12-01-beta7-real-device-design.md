# v1.0-beta.7 — Real device: design

**Status: decided by the controller on 2026-12-01 under the owner's instruction to build everything and test at the end.**
See `docs/roadmap.md`, owner decision of 2026-12-01: "finish building everything we had planned in
one shot and leave the testing to everything at once in the end". This spec has no questions for
the owner. Every open choice is decided here and marked **(controller's call)**, with a line on
what it costs if it is wrong. The owner reviews them all at the end, with the test round. Features
beyond the roadmap are marked **(added)**.

## Goal and exit test

Beta.7 is the beta of the real phone. Two things happen in it:

- **The build:** the roadmap's five experiments (ideas 24 to 28), the Race Table (idea 12) and the
  Kitchen Board's automatic start are built. Each sits behind its own switch in
  Settings › Experiments, off by default.
- **The test round:** every mode of betas 1 to 7 is checked on the iPhone Duo across one live
  race weekend. Each experiment is then kept or dropped.

The owner tests only at the end, so the build is the whole of this beta's work. The device checks
are the test round. Nothing in the build waits for the phone.

**Exit test (roadmap):** "Every mode checked on the Duo across one live race weekend; experiments
24 to 28 tried, then kept or dropped".

**As steps (owner, on the iPhone Duo, one live weekend: practice, qualifying and the race):**

1. **The mode sweep.** Every row of the mode table under "Owner checks" (T-M), in the session it
   names. Each row is marked ok or problem on the test checklist. This includes the device rows
   carried from earlier betas (the Dynamic Island, the outer screen, the hinge strip, haptics, the
   standing pose).
2. **The experiments.** Each switch in Settings › Experiments is turned on, tried as its row under
   "Owner checks" (T-E) says, and marked **keep** or **drop** with one line of why.
   - Experiments 24 to 28 are the roadmap's.
   - The Race Table and the board's automatic start are tried the same way.
3. **The record.** The keep-or-drop list is written into
   `docs/superpowers/notes/<date>-beta7-keep-or-drop.md` and the CHANGELOG. Each dropped
   experiment is removed by its recipe (see "Removing an experiment") before v1.0-rc.1.

Before the weekend, every experiment except voice's microphone can also be tried in the iPhone Duo
simulator. The paths are given in each feature's **Try it** line.

## Why

The roadmap gives beta.7 the experiments 24 to 28, "tried on the real device", and moves the Race
Table (idea 12) here because "it needs the real hardware". The earlier specs leave these to beta.7:

- **Beta.2:** more than about four live feeds is "the beta.7 experiment on the Duo"; how many feeds
  the hardware handles is measured on the real device (beta.2 O3).
- **Beta.4:** voice questions "stay a beta.7 experiment"; transcripts on a real iPhone (O4); the
  hinge mixer is "experiment-grade until the Duo in beta.7" (Q6).
- **Beta.5:** the Mirror Lap hinge strip is "checked on the real hinge in beta.7" (Q3).
- **Beta.6:** the Kitchen Board's automatic start is "a beta.7 experiment" (Q4); burn-in, heat and
  battery with the board on (O7).
- **The roadmap's table:** ideas 10, 11 and 18 "need device test".

The full sweep of those items, with what is built and what is only checked, is under "What else
was marked beta.7" below.

## Goals

1. **Settings › Experiments:** one switch per experiment, all off by default. An experiment that
   is off changes nothing in the app.
2. **Hinge dial (24):** the hinge angle chooses between more picture and more data.
3. **More than four feeds (25):** up to nine feeds, with layouts for each posture and a guard that
   drops back to four when the phone gets hot.
4. **Watch This Corner (26):** the main tile cuts to each car's onboard as that car reaches the
   chosen corner.
5. **Voice questions (27):** hold a button, ask about the race, and get an answer from the app's
   own data. Speech is recognised on the phone only.
6. **Two-audience tent (28):** with the phone open, the outer screen shows the closed pager's pages
   to someone across the table while the inner screen keeps the full view.
7. **Race Table (12):** the phone lies flat between two people, and each half faces its viewer
   with its own feed.
8. **The Kitchen Board starts by itself** (beta.6 Q4) when the phone stands half-open and still
   during a session.
9. **Every one removable on its own.**

## Non-goals (this beta)

- **The ring layout** (a centre feed with up to 12 around it). The owner dropped it on 2026-11-13
  (beta.2 spec). Experiment 25 uses grids.
- **Data layouts and showpieces with more than four feeds.** Director's Desk, Strategy, the book
  data layouts, Mirror Lap, Then and Now and the laptop layouts use slots 0 to 3. Above four feeds
  only the wide layouts are offered **(controller's call; cost if wrong: a fifth feed hidden under
  a data layout, one more option list)**.
- **Voice answers spoken aloud, other languages, or any server.** Answers are text on the screen,
  in English **(controller's call; cost if wrong: add `AVSpeechSynthesizer` later)**.
- **Touch on the outer screen in the tent.** It is driven from the inner screen.
- **The Countdown Lamp starting by itself.** Only the Kitchen Board gets the automatic start (Q4
  asked about the board).
- **The automated device checks** (roadmap, "Automated device checks": an `XCUITest` target and a
  test report written by the app). Left out of this build **(controller's call)**:
  - they are not marked beta.7;
  - they run from the owner's Mac during the test round, where they can be built and checked;
  - the one reading beta.7's own work needs, the thermal state while more than four feeds play,
    is shown by experiment 25 itself.
  - Cost if wrong: one small task before the test round.
- **Moving the hinge mixer into Experiments.** It already has its own switch, off by default
  (Settings › Book, beta.4 Q6). It is tried and kept or dropped in the test round like an
  experiment (T-E8), without moving **(controller's call; cost if wrong: one row moved)**.
- **Welcome-tour tips for the experiments.** They are off by default and explained in their
  Settings rows **(controller's call; cost if wrong: one tip per kept experiment in rc.1)**.
- **The held parts of the Apple design pass (q8, q9) and the Scrub Deck tip.** They wait for the
  laptop-pose tap and drag problems, which the test round finds. Their fixes belong to rc.1.

## Anti-goals (a failure even if it technically works)

- **An experiment that changes the app while its switch is off.** With all switches off, the
  layout lists, the slot count, the audio session, the scene setup and the permissions are exactly
  beta.6's.
- **The microphone used without the switch, or audio leaving the phone.** The microphone runs
  only while the Ask button is held. Recognition is on the phone only, with no server fallback.
  Audio is never saved.
- **Spoilers.** The dial, the corner cuts, voice answers, the tent and the Race Table follow
  picture time, never the timing as it arrives.
- **A feed reloaded, a second PLAY, or the picture jumping** because of a cut, a dial step or a
  tent scene. Cuts and dial steps only move existing tiles.
- **A phone left hot.** Above the "serious" thermal state the extra feeds stop.
- **Tokens, signed URLs, licence URLs, bundle identifiers or the owner's account** in logs, files,
  errors or commits.

## Constraints

Beta.6's constraints still hold:

- Swift 6 strict concurrency, iOS 27.1, XcodeGen, no third-party dependencies;
- DuoCore Foundation-only, tested on Linux with `cd Packages/DuoCore && /opt/swift/usr/bin/swift test -j 2`;
- the layout rules (16:9 aspect-fit tiles, 6 pt margins, at least 200 pt wide, nothing in the fold);
- the privacy rules.

`BETA_LABEL = beta.7`, with build numbers following beta.6's last. Beta.6 ends at build 34, its fix
build, so beta.7's builds are 35 to 41, and build 42 is the review fixes. `MARKETING_VERSION` stays
1.0.

New:

- **Apple frameworks in the app only:**
  - CoreMotion (the board's automatic start: device motion, which needs no permission);
  - AVFAudio's `AVAudioEngine` and `AVAudioApplication` (voice);
  - Speech's live-audio request (voice; Speech is already used for transcripts);
  - UIKit's scene API for an external display (the tent).
- **No new host.** Nothing in beta.7 contacts the network beyond what betas 1 to 6 already do.
- **App code is not compiled here.** It is checked with `swiftc -parse` and by reading, so it uses
  stable API forms, listed in the plan. The owner's Mac build at the end is the first compile.
- **Beta.5 and beta.6 land first.** Their app code is being built now. Beta.7 names their types
  only from their plans' Interfaces blocks, read at execution: `StandingController`,
  `ShowpieceSettings`, `CalendarService.snapshot` and the beta.5 layout picker.

## The experiments' rules

These hold for every feature below.

1. **One switch each,** in Settings › Experiments, off by default. The switchboard is
   `ExperimentSettings` in DuoCore (keys `experiments.`). It is the only shared piece, and it
   stays when any experiment is removed.
2. **A row appears only when its experiment's app code is in the build.** Each experiment
   registers itself with the Experiments section when the app starts (`ExperimentGate`). A row
   whose code isn't there doesn't show **(controller's call; cost if wrong: none, it only hides
   rows)**.
3. **Off means untouched.** Each experiment's hooks in shared files are gated by its switch, read
   when the thing they change starts:
   - the slot count when a multiview opens;
   - the layout list when ⟳ is built;
   - the audio session only while Ask is held;
   - the outer scene only when iOS connects one.
4. **Nothing depends on an experiment.** No shared code calls into an experiment's folder or uses
   its types. An experiment may use beta.1 to beta.6 code, never the reverse. Experiments don't use
   each other, except as written here: experiment 26 cuts among whatever feeds are playing, nine
   with experiment 25 on.
5. **Removable on its own.** Each experiment is built in its own commits:
   - its commit titles start with its tag (`E24`, `E25`, `E26`, `E27`, `E28`, `E12`, `EKB`);
   - its app code is in its own folder, `DuoApp/Experiments/<Name>/`;
   - its DuoCore code is in its own files;
   - every line it adds to a shared file carries the comment `// <tag> hook` (`// E25 hook`,
     `// E12 hook`, `// EKB hook`); E26's one longer piece is a block between
     `// MARK: E26 hook` and `// MARK: E26 end`. A few lines can't carry a mark; the recipe below
     names them.
6. **Its words live in DuoCore,** in its own text enum, so the copy is tested on Linux.

### Removing an experiment

1. Revert the experiment's commits, newest first (`git log --grep '^E25[ :]'`; the colon catches commits such as "E26: spec copy…"). By hand, the app's
   part is: its folder, `DuoApp/Experiments/<Name>/`, plus every line marked with its hook in
   shared code, `grep -rn "// E25 hook" DuoApp` (the same for `// E24 hook`, `// E26 hook`,
   `// E27 hook`, `// E28 hook`, `// E12 hook` and `// EKB hook`). Each marked line is deleted
   whole; what is left compiles.
2. E26 also has one block in `MultiviewController`, from `// MARK: E26 hook` to
   `// MARK: E26 end`. It is deleted as a whole, both MARK lines included.
3. E27 also has lines no mark can carry:
   - `DuoApp/Info.plist`: `NSMicrophoneUsageDescription` goes, and
     `NSSpeechRecognitionUsageDescription` goes back to "Team radio clips are turned into text on
     this iPhone. The app never listens to you.";
   - the README's Privacy line on Voice questions;
   - `LegacySpeech` in `Transcriber.swift`: the line marked `// E27 word` is `private enum
LegacySpeech {` again, and its doc comment's sentence naming `VoiceListener` goes.
4. Where a revert stops on a line next to another experiment's line in a shared file, keep the
   other line and drop this one. The grep in step 1 lists every such line.
5. Delete its case from `Experiment`. Its Settings row and stored switch go with it; a stored
   value nobody reads is harmless.
6. `xcodegen generate`, then the DuoCore tests.
7. A line in the CHANGELOG.

The plan lists each experiment's files and commits. The shared commits stay:

- the switchboard;
- the Experiments section;
- the one that makes `LayoutEngine`'s shape helpers visible inside the Multiview module.

## Features

Each feature gives: **Sees**, **Logic**, **Reuses**, **Copy**, **Off means**, **Try it** and
**Duo** (what only the real phone can answer: these go to the Untested list).

### 0. Settings › Experiments (the switchboard)

- **Sees:** a section "Experiments" in Settings, above Debug. One switch per experiment in the
  build, each with a one-line footer. A switch with choices or a Debug helper has a "More" page.
  Under the list: "Experiments are off until you turn them on. Each is tried on the Duo, then kept
  or dropped."
- **Turning one on** may ask something first (voice asks for the microphone and speech). If that
  fails, the switch goes back off and the row says why.
- **Copy:** "Experiments"; the footer above; each experiment's title and footer (below).

### 1. Hinge dial (experiment 24)

- **Sees:** in book or laptop pose, in a multiview with timing, opening and closing the hinge
  steps the layout through three stops. More open means more picture. A small chip names the stop
  for 2 s: "Picture", "Picture and data" or "Data".
- **The stops** reuse layouts that already exist **(controller's call; cost if wrong: a different
  layout per stop)**:

  | Posture | Picture                                                   | Picture and data   | Data                  |
  | ------- | --------------------------------------------------------- | ------------------ | --------------------- |
  | Book    | `book.perScreen` (two or more feeds), `book.across` (one) | `book.dataScreen`  | `book.logbook`        |
  | Laptop  | the posture's first layout without timing                 | `laptop.scrubDeck` | `laptop.raceEngineer` |

  A stop whose layout doesn't fit the screen leaves the layout as it is. Without timing, the dial
  is idle.

- **Logic:** the hinge mixer's angle handling, unchanged. A `HingeMixer` takes every reading (its
  smoothing, 5° dead zone and `settle()` timer). Its "commentary" share is the openness: 0 at 70°,
  1 at 160°. The dial turns that share into a stop:
  - 2/3 and over is Picture;
  - 1/3 and under is Data;
  - anything between is Picture and data.
  - To leave a stop the share must pass the boundary by 0.05 (about 4.5°), so a hand resting near
    a boundary doesn't flick the layout.
- **With the hinge mixer:** both read the same angle, so they never run together. The dial works
  only while Settings' "Hinge mixer" is off. With both on, the dial's row says "Turn off the hinge
  mixer to use the hinge dial" and the dial does nothing **(controller's call; cost if wrong: the
  owner picks the other one)**. The mixer never knows about the dial.
- **A ⟳ tap** pauses the dial until the posture changes ("Dial paused") **(controller's call; cost if wrong: a pick that holds only until the next stop)**.
- **Reuses:** `HingeMixer` (beta.4), `LayoutEngine.usableOptionIDs`, the multiview's layout choice.
- **Copy:** "Hinge dial"; footer "Open the phone wider for more picture, close it for more data.
  Book and laptop, with timing."; "Picture"; "Picture and data"; "Data"; "Dial paused"; "Turn off
  the hinge mixer to use the hinge dial".
- **Off means:** no dial code runs.
- **Try it:** in the simulator, Settings › Debug › Simulate fold › Book, then move the fake
  hinge-angle slider.
- **Duo:** the hinge angle's accuracy and how often it reports; whether a stop change while
  watching feels good or jarring.

### 2. More than four feeds (experiment 25)

- **Sees:** with the switch on, a multiview opened afterwards has up to nine slots. The feed editor
  and presets take nine. Layouts for five to nine feeds **(controller's call: nine, a 3 × 3 grid
  on the flat screen; cost if wrong: one constant)**:

  | Posture | Layouts, default first                                                                                                                                                                                                                                                         |
  | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
  | Flat    | 5–6 feeds: "Main and five" (`flat.wide.mainCorner`: the main tile takes 2 × 2 cells of a 3 × 3 grid, the others the remaining cells), "Grid" (`flat.wide.grid`: 3 × 2). 7–9: "Grid" (3 × 3).                                                                                   |
  | Book    | "Grid on each screen" (`book.wide.gridEach`: the feeds split between the screens, left first, each a two-column grid of up to three rows). Up to 7 feeds also "Main left" (`book.wide.mainLeft`: the main tile alone on the left, the rest in a two-column grid on the right). |
  | Laptop  | "Main up, grid down" (`laptop.wide.mainUpGridDown`: the main tile in the top half, the rest in a grid of three columns and up to three rows below: the laptop screen is 669 pt wide, so a fourth column would be under 200 pt).                                                |
  | Closed  | Unchanged: two stacked, the rest hidden.                                                                                                                                                                                                                                       |

  Every tile is at least 200 pt wide, measured for this spec on the 951 × 669 pt flat screen: a
  3 × 3 cell is 309 × 174 pt. Book and laptop without a usable fold lay out as flat, as today.
  With more than four feeds, ⟳ offers only these layouts.

- **The heat guard:**
  - At iOS's "serious" thermal state or above, feeds 5 to 9 stop showing pictures. It uses the
    same freeze as beta.2's "only the main feed keeps its picture", applied to slots 4 and up.
  - A note shows: "The phone is warm — showing four feeds".
  - They come back once the state has been "fair" or "nominal" for 2 minutes **(controller's
    call; cost if wrong: one number)**.
  - The existing struggle rule still applies on top.
- **Quality:** a tile under 320 pt wide asks for at most 640 × 360 **(controller's call; cost if
  wrong: one number)**.
- **F1 TV:** one multiview PLAY already returns every feed of the session (26 at São Paulo), so
  nine feeds need no extra PLAY. A live multiview asks for each feed on its own (beta.4); nine
  live feeds mean nine requests (O9).
- **Reuses:** `LayoutEngine`'s shape helpers (`fit`, `tile`, `column`, `row`, `sides`, `halves`,
  `wholeRegion`, `resolve`), made visible inside the Multiview module by one shared commit with no
  behaviour change; the multiview controller's freeze and struggle monitor; `MultiviewStore`.
- **Copy:** "More than four feeds"; footer "Up to nine feeds in a multiview. Heavy on battery and
  heat; drops back to four when the phone is warm."; "Main and five"; "Grid"; "Grid on each
  screen"; "Main left"; "Main up, grid down"; "The phone is warm — showing four feeds".
- **Off means:**
  - four slots;
  - `LayoutEngine.frames` and `optionIDs` exactly as beta.6;
  - last-used picks beyond four are ignored (kept in the store, unused).
- **Try it:** in the simulator, on the São Paulo race replay, fill nine slots and play for 10
  minutes.
- **Duo:** how many feeds play before stalls or heat (beta.2 O3), the thermal states reached, and
  battery over a race. Live: nine FairPlay feeds (O9).

### 3. Watch This Corner (experiment 26)

- **Sees:** a "Watch This Corner" button in the multiview controls when the session has timing, a
  circuit map with numbered corners, and at least two onboards playing.
  - Pick a corner from the circuit's list ("Turn 1" first; remembered per circuit).
  - The main tile then cuts to the onboard of each car as it reaches that corner. A chip shows
    "HAM into Turn 3" and "Stop".
  - Stop puts the tiles back in the order they had.
- **Which cars:** only cars whose onboard is already playing. A cut only moves tiles: no PLAY and
  no feed loaded **(controller's call; cost if wrong: cars without a playing onboard are never
  shown)**. With experiment 25 on, up to eight onboards are in play. The chip's second line says
  "Only cars with an onboard playing".
- **Logic:**
  - The corner's place on the lap is `LapGeometry.fraction(of: corner.at)`.
  - At picture time `t`, each car's distance comes from Mirror Lap's `DistanceSeries.distance(at:)`.
    Its metres to the corner are the lap fraction still to go, wrapped to half a lap either side,
    times the lap's length.
  - A car is a candidate from 150 m before the corner to 60 m after it. Cars in the pits,
    retired or stopped are not candidates.
  - The director keeps the car on screen until it is 60 m past the corner, and for at least
    2.5 s. It then cuts to the candidate with an onboard that is nearest the corner and not past
    its exit **(controller's call: 150 m, 60 m, 2.5 s; cost if wrong: three numbers)**.
  - With no candidate, the last car stays. A seek, a rewind or a jump of over 10 s starts the
    director again.
  - Only distances at `t` are read, so a cut never shows a car the picture hasn't brought there.
- **Sound** stays on the feed that had it; cuts never move it **(controller's call; cost if wrong: the sound follows the cut, one line)**.
- **Cuts are instant,** with no frame animation, like a TV director's cut **(controller's call;
  cost if wrong: a 0.2 s fade)**.
- **Reuses:**
  - `DistanceSeries`, `LapGeometry.make`, `Circuit.corners` (MultiViewer's corners);
  - `TimingTimeline.state(of:at:)`, `Channel.racingNumber`;
  - the multiview's main-tile swap (the press-and-drag path, which never PLAYs).
- **Copy:** "Watch This Corner"; footer "The main picture cuts to each car's onboard as it reaches
  the corner you pick."; "Pick a corner"; "Turn {n}{letter}"; "{CODE} into Turn {n}"; "Waiting for
  a car at Turn {n}"; "Only cars with an onboard playing"; "Stop"; "Watch This Corner needs the
  circuit map and two onboards — not available for this session".
- **Off means:** no button and no director.
- **Try it:** on the São Paulo race replay with four onboards, pick Turn 1 (the Senna S).
- **Duo:** whether instant cuts feel right, how many onboards play at once (with 25), and heat.

### 4. Voice questions (experiment 27)

- **Sees:** a microphone button, "Ask", in the player and multiview controls. Hold it and ask; the
  words appear as you speak. Let go, and an answer card shows for 8 s. Examples:
  - "Where is Hamilton?" → "Hamilton is P4, 1.2 s behind Norris."
  - "Gap between Norris and Piastri?" → "Piastri is 0.8 s behind Norris."
  - "What tyres is Verstappen on?" → "Verstappen is on mediums, 12 laps on them."
  - "How many laps to go?" → "Lap 23 of 71, 48 to go."
  - "When is the next race?" → "Next: Race, Sun 22 Nov · 2:00 PM."
  - Anything else gets the help line.
- **What it answers** **(controller's call: this set; cost if wrong: one intent each)**:
  - position;
  - the gap between two drivers, or to the car ahead;
  - the leader;
  - the lap;
  - tyres;
  - stops;
  - the flag;
  - the fastest lap;
  - the next session.
  - Drivers are recognised by last name, first name, three-letter code, racing number, or "my
    driver" (the favourite).
  - Answers come from the loaded session at picture time, and from the calendar snapshot
    (beta.6) for the next session.
- **English only** **(controller's call; cost if wrong: words for another language in the parser and answers)**. On a phone whose on-device recognition has no English,
  the row says "Voice questions need on-device English speech on this iPhone" and the switch stays
  off.
- **On the phone only:**
  - Apple's Speech framework, with `requiresOnDeviceRecognition = true`, on the live microphone
    buffer;
  - there is no server path: a recogniser that can't run on the phone means no voice questions;
  - the audio is never written to a file, and the question's text is kept only until the card
    closes;
  - nothing is logged;
  - answers are built by DuoCore from the app's own loaded data, never sent anywhere.
- **Permissions:** turning the switch on asks for the microphone and speech recognition, then and
  only then; the app never asks at launch. A refusal sends the switch back off, with "Microphone
  or speech recognition is off for Apex DuoView — turn them on in Settings".
- **While you hold Ask:**
  - the audio session moves to play-and-record with the built-in microphone preferred, so
    AirPods stay in their music mode;
  - the feeds go quiet, as for a radio clip;
  - listening stops at 10 s.
  - On release, the session goes back to playback **(controller's call; cost if wrong: the route
    switching on AirPods, O5)**.
- **Privacy text:** see "Privacy". Every change there is in voice's commits, so removing the
  experiment restores beta.6's words.
- **Reuses:** beta.4's Speech permission helper (`LegacySpeech`) and its on-device check; the
  radio's way of quieting the feeds; `Tower`, `GapPair.reading`, `StintTimeline`, `RaceEvents`,
  `KitchenBoard.flag` and `NextSessionsSnapshot`.
- **Copy:** in the logic library (`VoiceText`); footer "Hold Ask and say a question about the race.
  Heard and answered on this iPhone; nothing is sent anywhere."
- **Off means:**
  - no button and no permission request;
  - the audio session stays playback;
  - the Info.plist microphone reason is present but never used. iOS shows it only when the app
    asks.
  - The one change visible with the switch off: the new speech-recognition reason (see
    "Privacy") is what iOS shows in beta.4's transcript prompt.
- **Try it:** the experiment's More page has "Type a question" (Debug), which sends typed text
  through the same parser and answers **(added)**. In the simulator, the microphone is the Mac's.
- **Duo:** on-device English recognition on the Duo (O6); the audio route with AirPods (O5);
  answers in airplane mode, which proves nothing leaves the phone (T-E4).

### 5. Two-audience tent (experiment 28)

- **Sees:** the phone open in laptop or book pose on a table. The inner screen faces you, and the
  outer screen, on the back of the upright half, faces the person across the table. With the
  switch on, the outer screen shows the closed pager's pages (Picture, Radio Scanner, Gap
  Thermometer) for them, while the inner screen keeps the full app for you.
  - A "Tent" chip in the multiview controls opens a small panel: the outer page ◀ ▶ and the
    driver ◀ ▶.
  - The outer screen has no touch here **(controller's call; cost if wrong: swipes on the outer screen, if iOS offers it as interactive)**.
  - Its Picture page shows the main feed through a second picture layer on the same player, so
    nothing more is decoded. It plays silently.
- **How it reaches the outer screen:** iOS must offer it as a second display while the phone is
  open. Nothing in the SDK the app uses today (`SystemFoldProvider` reads only the hinge and the
  fold) says it does (O1), and no Duo API is assumed.
  - The app uses UIKit's standard path: when iOS connects a scene with the non-interactive
    external-display role and the switch is on, the app shows the tent's view in it. Otherwise it
    hands iOS the default configuration, which is beta.6's behaviour.
  - If iOS never offers the outer screen while open, the experiment does nothing. Its row then
    says "The outer screen isn't offered to apps while the phone is open" after one multiview
    without it **(controller's call; cost if wrong: the experiment is dropped)**.
- **Active when:** the switch is on, the posture is book or laptop, and the outer scene is
  connected. Closed is the normal closed pager; flat lays the outer screen face down.
- **Logic:** `TentPlan` uses `ClosedPager.page(from:up:)`, `raceOrder`, `driver(after:forward:)` and
  `defaultDriver`; the tent's page and driver are remembered.
- **Reuses:** the closed pager (beta.4) and its page views, the multiview's main player.
- **Copy:** "Two-audience tent"; footer "Open on a table, the outer screen shows the race to the
  person opposite."; "Outer screen"; "Picture"; "Radio"; "Gap"; "Tent"; "The outer screen isn't
  offered to apps while the phone is open".
- **Off means:** the app delegate returns iOS's default configuration for every scene, as before.
- **Try it:** in the simulator, I/O › External Displays gives a non-interactive external display
  (the same code path) **(controller's call: the simulator's external display stands in for the
  outer screen; cost if wrong: the simulator check says nothing about the Duo, which T-E5 covers)**.
- **Duo:** whether the outer screen is offered while open (O1); which half carries it in laptop
  and book; its orientation; heat with both screens lit.

### 6. Race Table (idea 12)

- **Sees:** the phone open flat on a table between two people sitting at its two short ends. The
  left half faces the person on the left and the right half the person on the right: each half's
  picture is turned a quarter turn towards its viewer. Each half has:
  - one feed, the largest 16:9 that leaves a strip of at least 64 pt;
  - a strip with that viewer's car (code, team colour, position, gap to the other car) when there
    is timing, else the feed's name;
  - a small rotated control to change that half's feed or car (tap-a-car rules), and a speaker
    button that moves the sound to it.
  - It is offered as the last ⟳ layout in flat, "Race Table", with two or more feeds.
- **Logic** (`LayoutEngine.raceTable`):
  - The inset screen is split into two halves at a vertical fold frame if iOS gives one in flat.
    Otherwise it is split at the middle, leaving 40 pt clear there: the crease measured at x 456
    to 496 on the 951 pt screen **(controller's call; cost if wrong: content near the crease)**.
    iOS may give no fold frame when fully open; `LayoutEngine` already drops it for flat.
  - Each half's upright box is the half turned a quarter: its height is the half's width.
  - The left half turns +90° (its top towards the fold) and the right half −90°.
  - The tile and strip are laid out upright, as Rivals' pair, then mapped back to the screen.
  - The tiles' screen frames are what `TileFrame` carries; the turn is kept beside them, never in
    `TileFrame`.
  - Slots 0 and 1 are shown; the others are hidden under tile 0.
- **Reuses:** `LayoutEngine`'s shape helpers, Rivals' tile-and-strip shape, `GapPair`, the
  tap-a-car rules (`OnboardPlacement`).
- **Copy:** "Race Table"; footer "Flat on a table between two people: each half turns to face its
  viewer."; strip "{CODE} P{n} · {gap} to {CODE}".
- **With more than four feeds** (experiment 25) the Race Table is not offered: it shows two feeds,
  and above four only the wide layouts are offered **(controller's call; cost if wrong: one
  condition)**.
- **Off means:** ⟳ in flat lists exactly beta.6's options.
- **Try it:** in the simulator, Settings › Debug › Simulate fold › Flat, then the simulator turned
  to landscape.
- **Duo:** touch and gestures on a turned half (O4); whether the interface turns when the phone
  lies flat; the fold frame in flat (O8); legibility from each end.

### 7. The Kitchen Board starts by itself (beta.6 Q4)

- **Sees:** during a session in the player or multiview, stand the phone half-open like a book on a
  table (beta.6 Q3). After it has stood still for 15 s, the Kitchen Board opens by itself.
  - Picking the phone up closes a board that opened by itself. A board opened with the button
    stays.
  - It opens once per standing: closing it by hand keeps it closed until the phone is picked up
    and stood again.
- **Standing**, all for 15 s **(controller's call: these numbers; cost if wrong: numbers)**:
  - book posture, hinge between 60° and 150°, moving less than 3°;
  - gravity mostly along the screen's plane: the larger of |x| and |y| at least 0.85 g, |z| at
    most 0.5 g;
  - each gravity component moving less than 0.03 g.
  - Picked up: a component moves more than 0.15 g, or the posture changes.
  - No touch tracking: a hand can't hold a phone that still.
- **Logic:** `StandingDetector` turns the posture, hinge angle and gravity samples into "stood up"
  and "picked up" events.
- **Motion:** CoreMotion device motion at 10 Hz, only while the switch is on, a player is showing a
  session and the posture is book. Device motion needs no permission.
- **Reuses:** beta.6's `StandingController.openBoardWithVideo()` and `close()`, and `FoldState`.
- **Copy:** "Kitchen Board starts by itself"; footer "Stand the phone half-open on a table during
  a session. Pick it up to close the board."; More page (Debug) "Pretend the phone is standing".
- **Off means:** no motion updates.
- **Try it:** the More page's "Pretend the phone is standing" feeds still, upright samples for
  15 s.
- **Duo:** CoreMotion's axes on a folding phone, and which half reports them (O7); false starts
  on a stand or a dashboard; burn-in, heat and battery with the board on (beta.6 O7).

## Settings

- **Experiments** (above Debug), one switch per experiment in the build:
  - "Hinge dial";
  - "More than four feeds";
  - "Watch This Corner";
  - "Voice questions", with More › "Type a question";
  - "Two-audience tent";
  - "Race Table";
  - "Kitchen Board starts by itself", with More › "Pretend the phone is standing".
- **Remembered:** the corner per circuit, the tent's page and driver, the Race Table's two cars.

## What else was marked beta.7 (the sweep)

Every place an earlier spec, plan, note or the roadmap points at beta.7 or "experiment", and what
this beta does with it:

| Item                                                               | Where                                     | Here                                         |
| ------------------------------------------------------------------ | ----------------------------------------- | -------------------------------------------- |
| More than about four live feeds                                    | beta.2 non-goals                          | Built: experiment 25                         |
| How many feeds the hardware handles                                | beta.2 O3                                 | Checked: T-E2, with 25's heat guard          |
| The ring layout                                                    | beta.2 non-goals                          | Left out: the owner dropped it               |
| Race Table                                                         | beta.2, beta.6 non-goals, roadmap idea 12 | Built: feature 6                             |
| Voice questions                                                    | beta.4 non-goals                          | Built: experiment 27                         |
| Transcripts on a real iPhone                                       | beta.4 O4                                 | Checked: T-M                                 |
| Hinge mixer, "experiment-grade until the Duo"                      | beta.4 Q6                                 | Checked and kept or dropped: T-E8; not moved |
| Haptics' feel, the outer screen, a real unfold                     | beta.4 rulings                            | Checked: T-M                                 |
| Mirror Lap's hinge strip on the real hinge                         | beta.5 Q3                                 | Checked: T-M                                 |
| The Kitchen Board's automatic start                                | beta.6 Q4                                 | Built: feature 7                             |
| Burn-in, heat, battery with the board on                           | beta.6 O7                                 | Checked: T-M                                 |
| Island Flag Ring, Director's Desk, Then and Now "need device test" | roadmap ideas 10, 11, 18                  | Checked: T-M                                 |
| Real-device checks of betas 1 and 2                                | beta.1 and beta.2 constraints             | Checked: T-M                                 |
| Automated device checks                                            | roadmap                                   | Left out of the build (Non-goals)            |

## Logic library (DuoCore, tested on Linux)

- **Experiments:** the switch per experiment (all off), the More values, the words.
- **Hinge dial:** a `HingeMixer` inside, its share turned into a stop with hysteresis; the layout
  id per stop and posture.
- **Wide layouts:** option ids and frames for five to nine feeds per posture; the heat guard's
  feed count and its two-minute wait; the resolution cap.
- **Race Table:** the two halves, their turns, tiles and strips, mapped to screen frames.
- **Watch This Corner:** the corner's lap fraction, each car's metres to it at `t`, the director's
  cuts.
- **Voice questions:** the parser (intents, driver matching) and the answers at `t`.
- **Tent:** when it is active, its page and driver steps.
- **Standing detector:** stood up and picked up from posture, angle and gravity samples.

## App (built here, checked by the owner at the end)

- `DuoApp/Experiments/`: `ExperimentGate` and `ExperimentsSettingsSection` (shared), and one
  folder per experiment.
- Hooks, one marked line or block each, in:
  - `AppModel` and `DuoApp.swift`;
  - `SettingsView`;
  - `MultiviewController`, `MultiviewView` and `MultiviewControls`;
  - `PlayerControls` (voice);
  - `Info.plist` (voice).
- The README's Status and Privacy, and the CHANGELOG.

## Privacy

- **No new host.** Nothing in beta.7 talks to the network.
- **The microphone** (voice questions only):
  - used only while you hold Ask, with the experiment switched on;
  - recognised by iOS on the phone (`requiresOnDeviceRecognition`), with no server fallback;
  - the audio is never saved or sent;
  - the question's text lives in memory until its answer card closes;
  - answers come from the app's own loaded data.
- **Info.plist** (in voice's commits):
  - `NSMicrophoneUsageDescription`: "Only for Voice questions, an experiment you turn on in
    Settings. While you hold Ask, your question is turned into text on this iPhone. It is never
    saved or sent anywhere."
  - `NSSpeechRecognitionUsageDescription` becomes "Team radio clips are turned into text on this
    iPhone. If you turn on Voice questions, what you ask is turned into text on this iPhone too.
    Nothing is sent anywhere." It replaces "The app never listens to you.", which stops being true
    once voice exists.
- **README Privacy gains:** "Voice questions (an experiment, off until you turn it on in Settings ›
  Experiments) use the microphone only while you hold Ask. iOS turns your question into text on
  the phone, with no server; the audio is never saved or sent, and the answer comes from the race
  data the app already has." The transcripts line ("the audio is never sent anywhere") stays.
- **Earlier CHANGELOG entries** ("never the microphone", beta.4) are history and stay as written;
  they describe transcripts, which still never use the microphone.
- **Motion** (the board's automatic start) is read on the phone, only while that experiment can
  act, and never stored.
- **The tent** shows race data and the picture on the outer screen, where others can see it; its
  row says so.

## Testing

- **DuoCore:**
  - all switches off by default, and the store's round trip;
  - the dial's stops and hysteresis on a slow sweep and on jitter at each boundary;
  - the wide layouts for every posture and count from 5 to 9 on the reference screens (every tile
    at least 200 pt, inside the screen, out of the fold in book and laptop, none overlapping);
  - `LayoutEngine` unchanged for one to four feeds (every existing test passes unchanged);
  - the heat guard's wait;
  - the Race Table's halves with and without a fold frame;
  - the corner director on synthetic cars on `circuit-square.json`, and on the São Paulo slice with
    `circuit-14-2026.json` (no cut before a car reaches the approach window at `t`);
  - the voice parser on a table of phrasings, and answers on the São Paulo race slice at fixed
    times;
  - the tent's steps;
  - the standing detector on synthetic still, shaking and picked-up samples.
  - Zero warnings.
- **App:** `swiftc -parse` and reading here. Each build's "Untested — check later" list in the
  CHANGELOG. Everything is checked in the single test round.

## Work order (builds)

- **35.** Experiments (the switchboard and the Settings section), `BETA_LABEL = beta.7`, the
  hinge dial (24).
- **36.** More than four feeds (25).
- **37.** Watch This Corner (26).
- **38.** Voice questions (27), with the privacy text and README.
- **39.** Two-audience tent (28).
- **40.** Race Table (12).
- **41.** The Kitchen Board starts by itself.
- **42.** Fixes from the beta.7 review.

Each build is pushed as it lands, tested or not (owner's standing instruction). The DuoCore logic
for all of them comes first, before build 35.

## Owner checks (the test round, at the end)

All of these come after the last build, in one round, on the iPhone Duo. None of them blocks a
build.

- **T-B:** the zero-warnings Mac build of build 42 (`xcodegen generate` first).
- **T-S (simulator, before the weekend):** each experiment's **Try it** line.
- **T-M, the mode sweep (one live weekend):** each row ok or problem. Practice is enough for the
  rows marked P; qualifying (Q) and the race (R) for the rest.

  | Pose     | Modes                                                                                                                                                                    |
  | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
  | All      | Sign-in; play, close and resume (beta.1); fold and unfold keep feeds and position (beta.2); haptics on flags (beta.4, R); the Dynamic Island and Lock Screen (beta.6, R) |
  | Flat     | Every flat layout with four feeds (P); Director's Desk (P); Strategy Lab (R); Then and Now (R); Archive Atlas                                                            |
  | Book     | Every book layout (P); Onboard and Logbook, Ear-Matched Rivals (R); Mirror Lap and its hinge strip on the real hinge (R); the hinge mixer (R)                            |
  | Laptop   | Race Engineer, Scrub Deck (P); Prediction Pad (R)                                                                                                                        |
  | Closed   | Picture, Radio Scanner, Gap Thermometer, Unfold to See (R); the recap after the flag (R); the outer screen with the screen off (beta.4 O6)                               |
  | Standing | Kitchen Board (Q, R); Countdown Lamp; heat, battery and burn-in over the race (beta.6 O7)                                                                                |
  | Between  | Calendar, a real reminder, Up next, Driver of the Day (R)                                                                                                                |
  | Radio    | Clips by lap, transcripts on the Duo (beta.4 O4)                                                                                                                         |

- **T-E, the experiments:** each tried, then marked keep or drop.
  - **T-E1, Hinge dial:** in book, then laptop, open and close slowly through the three stops, then
    rest near each boundary.
  - **T-E2, More feeds:** nine feeds through a practice session; note the thermal state and battery
    each 15 minutes, and whether the heat guard fires. In the race, as many as hold.
  - **T-E3, Watch This Corner:** Turn 1 in the race with four or more onboards.
  - **T-E4, Voice questions:**
    - switch on, allow both prompts;
    - ask the six examples above during the race;
    - with a replay paused, turn on airplane mode and ask again: the answers still come;
    - with AirPods, ask once and listen for the route change.
  - **T-E5, Two-audience tent:** laptop pose on a table, someone opposite; does the outer screen
    show the tent?
  - **T-E6, Race Table:** flat between two people, each changes their own car once.
  - **T-E7, Board starts by itself:** stand the phone in qualifying; time to the board; pick it up.
  - **T-E8, Hinge mixer (beta.4):** keep or drop, as the experiments.
- **The record:** the keep-or-drop note and the CHANGELOG, then each dropped experiment's removal
  before rc.1. A kept experiment stays behind its switch, off by default, in v1.0, unless the owner
  asks for it to be on **(controller's call; cost if wrong: one default)**.

## Open items (answered on the device, never blocking)

These go to the CHANGELOG's "Untested — check later" lists, never into a task.

- **O1.** Whether iOS offers the Duo's outer screen to an app while the phone is open, with which
  scene role, on which half, and in which orientation (the tent).
- **O2.** The hinge angle's accuracy and report rate on the real hinge (the dial, the mixer, the
  standing detector).
- **O3.** How many feeds the Duo decodes before stalls, and the thermal states it reaches (25).
- **O4.** Touch and gestures on a quarter-turned half, and the interface turning while flat (Race
  Table).
- **O5.** The audio route while Ask is held: the built-in microphone with AirPods on A2DP, and the
  feeds' sound coming back.
- **O6.** Whether the Duo has on-device English recognition for live audio.
- **O7.** CoreMotion's axes on a folding phone: which half's frame device motion reports in book.
- **O8.** Whether iOS gives a fold frame when fully open (Race Table, Strategy's crease).
- **O9.** Nine live FairPlay feeds: F1 TV's limits on requests and licences.
- **O10.** Whether instant corner cuts are watchable.

## Risks

- **The tent may be impossible** if iOS doesn't offer the outer screen while open (O1). The
  experiment is then dropped; nothing else depends on it.
- **Heat with nine feeds.** The guard drops to four, the struggle rule freezes the rest, and the
  switch is off by default.
- **The microphone changes the audio route** on Bluetooth headphones (O5). Listening is held to
  10 s and the built-in microphone is preferred.
- **Rotated touch** may misbehave (O4). The Race Table's controls are large, and the experiment can
  be dropped.
- **Two hinge readers** (dial and mixer) fighting: they never run together.
- **Seven experiments touching shared files.** Marked lines, tagged commits and the removal recipe
  keep each droppable; experiment 25's slot change is the largest and is kept in its own commit.
- **Beta.5 and beta.6 still landing** in the same files: names are read at execution, and their
  changes are never undone.

## Sources

- Repo:
  - `docs/roadmap.md` (Duo ideas 12 and 24 to 28; the owner decisions of 2026-11-20 and
    2026-12-01; "Automated device checks");
  - `docs/superpowers/notes/2026-12-01-beta5-beta6-adopted-choices.md`;
  - the beta.1, beta.2, beta.4, beta.5 and beta.6 specs, and the beta.4 rulings;
  - `README.md` (Privacy); `DuoApp/Info.plist` (the speech reason);
  - `DuoApp/Fold/FoldState.swift`, `SystemFoldProvider.swift`; `DuoApp/Book/MixerBar.swift`;
    `DuoApp/Radio/Transcriber.swift` (`LegacySpeech`);
  - `DuoApp/Multiview/MultiviewController.swift` (`slotCount = 4`, the freeze, the swap);
  - `Packages/DuoCore/Sources/Multiview/` (`HingeMixer`, `ClosedPager`, `LayoutEngine`,
    `MirrorSync`, `CompanionSettings`, `BetweenRacesSettings`);
  - `Packages/DuoCore/Sources/LiveTiming/` (`MirrorLap.swift`: `LapGeometry`, `DistanceSeries`;
    `Circuit.swift`: `Corner`; `GapPair`, `Tower`, `Timing`, `RaceEvents`, `KitchenBoard`);
  - `Packages/DuoCore/Tests/LiveTimingTests/Fixtures/` (`circuit-14-2026.json`,
    `circuit-square.json`, `sp26-race`).
- The flat screen's 951 × 669 pt and the crease at x 456 to 496 are beta.6's measured figures; the
  outer screen's 466 × 678 pt is the roadmap's.
