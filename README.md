<p align="center"><img src="Design/SocialPreview.png" alt="Apex DuoView: F1 TV multiview built for the iPhone Duo"></p>

# Apex DuoView

An iPhone app for watching F1 TV that is built around the iPhone Duo's fold. The official F1 TV
app looks the same on every phone. This one changes with the way you hold the phone: closed,
open flat, half-open like a book, propped like a laptop, or standing on its edges. Several feeds
at once, a live track map, timing and team radio, all kept in sync with the picture.

**Created by [untamed-jr](https://github.com/untamed-jr).** Apex DuoView is the iPhone Duo
version of Apexview: designed and built for Apple's foldable from the ground up.

> **Unofficial.** This app isn't made, endorsed or supported by Formula 1, Formula One
> Management or F1 TV. You need your own F1 TV subscription (Premium for several feeds at once).
> Video plays through F1 TV with your own account; nothing is downloaded or unlocked. F1 TV's
> terms don't cover third-party apps, so use it at your own risk.

## Highlights

Betas 1 to 3 have run in the simulator, and beta 3 on the phone. Most of what follows comes from
betas 4 to 7, which build cleanly on the Mac (0 warnings) but have not been tried on the phone
yet; see [Status](#status).

- **Layouts that follow the fold.** Closed, open flat, half-open like a book, propped like a
  laptop, or stood on a table: each has its own way of watching. Folding moves the feeds to their
  new places without restarting them. Four feeds play in sync, and up to nine as an experiment.
- **No spoilers from the data.** The track map, timing, team radio, haptics and the showpieces
  read the race at the picture's time, so nothing shows what the picture hasn't reached yet. A
  rewind clears the timing views and Mirror Lap within 250 ms.
- **Live timing recorded on the phone.** During a live session the app records F1's live timing,
  so you can rewind and the map and timing still match the picture. It catches up from F1's
  archive when you join late.
- **Team radio transcribed on the device.** On replays, each clip is turned into text by iOS's own
  speech recognition and shown only once the picture reaches it. The audio is never sent anywhere.
- **The closed phone as a companion.** The outer screen has pages for the picture, a Radio Scanner
  and a Gap Thermometer, and an event card that jumps every feed to just before the moment when
  you open the phone. Away from the app, the flag, lap and your driver's place show in the Dynamic
  Island and on the Lock Screen, and a widget counts down to the next session.
- **Showpieces only a folding phone does well.** Mirror Lap (two onboards held level by track
  position, the gap on the hinge), Strategy Lab (every car's stints and "Pit now?"), Then and Now
  (today's race beside a classic at the same circuit) and Prediction Pad (your calls, scored as
  the picture reaches each answer).
- **Experiments behind switches.** Seven ideas that need the real phone, such as the hinge as a
  picture/data dial or a table view for two people, each sit behind their own switch in Settings
  and are off by default. Each one is kept or dropped after the test round, and a dropped one comes
  out by a written recipe in the [changelog](CHANGELOG.md#removing-an-experiment).

## How it's built

```
 DuoApp (SwiftUI)                 DuoWidgets (widget extension)
   |                                |
   |  uses all four modules         |  uses F1TV, LiveTiming
   v                                v
 DuoCore (Swift package)
   F1TV        sign-in, catalogue, play requests, schedule    <-- F1 TV
   Library     bookmarks, resume, watch history
   LiveTiming  timing, map, radio, showpiece logic            <-- F1 live timing, MultiViewer circuits
               (uses F1TV, Library)
   Multiview   layouts per pose, feed sync, experiments
               (uses F1TV, Library, LiveTiming)
```

- **The app** is SwiftUI, one folder per feature under `DuoApp/` (Fold, Multiview, Closed, Radio,
  Mirror, Strategy, Atlas, Experiments and so on). A second target, `DuoWidgets`, holds the Live
  Activity and the countdown widget.
- **The logic lives in `DuoCore`**, a Swift package with four modules: `F1TV`, `Library`,
  `LiveTiming` and `Multiview`. It uses only Foundation (on Apple platforms it also imports
  CoreGraphics for the geometry types), so it builds and tests on Linux. CI runs its tests on each
  push to `main`: 1,220 tests at build 42, against recorded São Paulo race and qualifying data and
  synthetic values.
- **Swift 6** with strict concurrency checking set to complete. The Xcode project is generated
  from `project.yml` with XcodeGen. There are no third-party packages.
- **How the work is done.** Each beta starts from a written spec and plan
  ([specs](docs/superpowers/specs), [plans](docs/superpowers/plans)). It is built task by task,
  each task gets an independent review, and the whole branch is reviewed before the beta is
  released.
- For betas 4 to 7, the app code was written and reviewed without Xcode: type-checked in Swift 6
  against `DuoCore` and stand-ins for Apple's frameworks. Its first real compile, at build 43,
  found three errors, all in one file; after that fix the app builds with 0 warnings.

## Status

| Beta | Name | Builds | State |
|---|---|---|---|
| v1.0-beta.1 | Foundation | 1 | Sign-in, browsing, one feed, resume. Run in the simulator. |
| v1.0-beta.2 | Multiview and fold | 2–10 | Four feeds in step, fitted to every fold. Run in the Duo simulator. |
| v1.0-beta.3 | Live data | 11–16 | Map, timing, live timing recording. The build on the phone for the Las Vegas weekend. |
| v1.0-beta.4 | Radio and the closed phone | 17–22 | Team radio and transcripts, the closed phone, haptics. Pre-release, not yet tried. |
| v1.0-beta.5 | Showpieces | 23–27 | Mirror Lap, Strategy Lab, Then and Now, Prediction Pad. Pre-release, not yet tried. |
| v1.0-beta.6 | Between races | 28–34 | Calendar, Kitchen Board, Archive Atlas, recap, Island and widget. Pre-release, not yet tried. |
| v1.0-beta.7 | Real device | 35–42 | Seven experiments, each behind a switch. Pre-release, not yet tried. |

- **Betas 1 to 3** were built and run in the simulator, and beta 3 was the build on the phone for
  the Las Vegas weekend. Some of their checks are still open; the [changelog](CHANGELOG.md) lists
  them.
- **Betas 4 to 7** are built and published as pre-releases before testing. `main` is at build 43: a review of every
  changed app file, then the first Mac build of betas 4 to 7, which now builds with 0 warnings.
  None of it has been tried on the phone yet.
- **Next** is one test round for betas 4 to 7: the simulator, then the Duo across
  one live race weekend, with the bug fixes it turns up. Each experiment is kept or dropped there.
  The checklist is [docs/testing/beta7-test-checklist.html](docs/testing/beta7-test-checklist.html),
  and [what comes after the round](docs/testing/after-the-round.md) is v1.0-rc.1, fixes only.
- What has been checked so far, on a 2026 race replay with a Premium account: F1 TV returns all 26
  feeds of a race (world feed, F1 Live, every onboard, data channels) in a format the iPhone's own
  video player supports.

Each beta's full notes, and its "Untested — check later" list, are in the
[changelog](CHANGELOG.md). A longer summary of each beta is in [Release history](#release-history).

**Have an iPhone Duo and want to help test?** See [TESTING.md](TESTING.md): how to join through
TestFlight, what to try, and how to report a bug.

## Screenshots

*Placeholder: screenshots are coming after the device test round.*

## What it will do

Most of the modes below were built in betas 4 to 7 and haven't been tried on the phone yet.

Each pose has its own way of watching:

- **Laptop (half-open on a table):** the picture on the upright half and a race engineer's console
  on the half lying flat. Or scrub through a replay on a touch timeline of flags, overtakes, pit
  stops and radio. Or make your race calls on the Prediction Pad.
- **Book (half-open, fold upright):** two onboards side by side, kept level on track so both cars
  reach each corner together, with the gap between them on the fold (Mirror Lap). Or today's race
  beside a classic one at the same circuit (Then and Now).
- **Closed:** a glanceable companion with one driver's team radio and transcript, a gap meter,
  and an alert that jumps you to the moment when you open the phone. Close it after the flag and a
  one-minute recap plays there.
- **Open flat:** a director's desk with the main picture, a tray of feeds, the timing tower and
  the map, or the Strategy Lab with every car's tyre stints. Or the Archive Atlas: pick a circuit
  and see every race there since 1981. Or lay it between two people, with each half facing its
  viewer (an experiment).
- **Standing on its edges:** a large-type timing board you can read across the room, which turns
  yellow or red on a flag (the Kitchen Board). Or a dim Countdown Lamp to the next session.

Folding and unfolding moves you between them without losing your place. Closing the phone
bookmarks the moment. Away from the app, the flag, lap and your driver's place show in the Dynamic
Island and on the Lock Screen, and a widget counts down to the next session.

It also carries over everything from the Android app it started from:

- Multiview of up to four feeds.
- A track map with flags, timing cards on onboards, and a pit circle.
- Team radio, picking up where you left off, and picture in picture.
- The full catalogue back to 1981, and the season calendar with reminders (built in beta.6).
- Driver of the Day near the end of a live Grand Prix, and "Up next", a row of what to watch next
  (built in beta.6).

## Roadmap

Seven betas, one release candidate, then v1.0. Each beta ends with a test the owner checks on a
real phone. The full list of ideas, the order they're built in, and the standard for version
numbers and releases are in [docs/roadmap.md](docs/roadmap.md). Changes are listed in
[CHANGELOG.md](CHANGELOG.md).

## Requirements

- An iPhone running iOS 27.1 or later (confirmed: the SDK declares the fold APIs from 27.1). The
  fold features need an iPhone Duo; on other iPhones the app works like the Duo's closed screen.
- An F1 TV plan that includes video (Pro or Premium); several feeds at once needs Premium.
- To build it yourself: a Mac with Xcode 27.1 or later.

## Build it yourself

1. Install XcodeGen: `brew install xcodegen`
2. Clone the repository (the `main` branch is the iPhone app).
3. Copy `Config/Signing.local.xcconfig.example` to `Config/Signing.local.xcconfig` and set your
   own bundle ID and team in it. This file is never committed.
4. Run `xcodegen generate`.
5. Open the generated project in Xcode and run it.

To run the logic tests alone, on a Mac or on Linux: `cd Packages/DuoCore && swift test`.

## Branches

- **`main`:** this app, Apex DuoView. All iOS work happens here (called `ios` until 2026-11-16).
- **`og-android`:** a copy of the original Android app, kept in step with its author's repository
  by the "Sync og-android" action (every Monday, or by hand from the Actions tab; it only
  fast-forwards). It's the reference for porting and isn't changed here. The two branches are
  never merged.

## Privacy

The app talks to F1's servers with your own sign-in, and to MultiViewer for circuit maps. There
are no analytics, no accounts of its own and no servers in between. Your F1 TV sign-in stays on
your phone.

- **F1 TV** for the catalogue, the season calendar and the video.
- **F1's live timing** (`livetiming.formula1.com`) for the track map and the rest of the race
  data, from beta.3. It takes the same F1 TV sign-in as the video; besides F1 TV, the sign-in
  is sent only to that host, never to anyone else, and is never written into a file or a log.
  Team radio clips come from the same host. They are turned into text on your phone by iOS's own
  speech recognition; the audio is never sent anywhere. The first time, iOS may download its
  English speech model from Apple: a system download shared by all apps, not a request from this
  app.
- Voice questions (an experiment, off until you turn it on in Settings › Experiments) use the
  microphone only while you hold Ask. iOS turns your question into text on the phone, with no
  server; the audio is never saved or sent, and the answer comes from the race data the app
  already has.
- **MultiViewer's circuit data** (`api.multiviewer.app`) for each track's outline, corners and
  marshal sectors, from beta.3. Those requests carry nothing about you or your sign-in.
- **F1's Driver of the Day page** (`https://www.formula1.com/en/page/vote`), from beta.6: the only
  new address, opened only when you tap "Vote", in an in-app Safari sheet. The app sends it
  nothing and reads nothing from it.

Reminders, the Lock Screen and the Dynamic Island are handled on your phone. The app has no server
and sends nothing to Apple's push service. The next sessions are saved on your phone for the app's
own widget, in a space only the app and its widget share. The Lock Screen and the widget show race
data only (sessions, the flag, laps, codes and positions), never your account. Your reminder
choices and the Kitchen Board's TV delay are kept on the phone too.

The race history behind Then and Now and the Archive Atlas (every race since 1981, its result and
each circuit's drawing, from F1DB) is a file in the app. It is never fetched: it changes only
with an app update.

Circuit outlines are kept in the app's caches on your phone, so each track is fetched once. The
timing is loaded when you watch and holds timing only. The live timing the app records (so you
can rewind a live session) and the car data it loads for speed readouts are kept in the same
caches and deleted after 7 days; they hold F1's timing messages only, nothing about you. Team
radio clips and their transcripts (so a replay isn't transcribed twice) are kept there too and
deleted after 7 days.

## Release history

Newest first. Each beta's full notes, with its "Untested — check later" list, are in the
[changelog](CHANGELOG.md).

**v1.0-beta.7 — Real device** (builds 35 to 42) has not been compiled on a Mac or tried on the
phone yet. It holds seven experiments, each behind its own switch in Settings › Experiments and
all off until you turn them on; with them off, the app is beta.6. The hinge dial: in book or
laptop, opening the phone wider shows more picture, closing it more data. Up to nine feeds in a
multiview, dropping back to four when the phone is warm. Watch This Corner: the main picture cuts
to each car's onboard as it reaches the corner you pick. Voice questions: hold Ask and ask about
the race, heard and answered on the phone. The two-audience tent: open on a table, the outer
screen shows the race to the person opposite. The Race Table: flat between two people, each half
turned to face its viewer. And the Kitchen Board starts by itself when the phone stands half-open.

**v1.0-beta.6 — Between races** (builds 28 to 34) is released as a pre-release before testing: it
has not been compiled on a Mac or tried on the phone yet. It is for the days without a race, and
for the phone when it isn't in your hands. A Calendar in your own time, with reminders before the
sessions you choose. Stood on a table like a book, the Kitchen Board shows the timing in big type
and turns yellow or red with the track, and the Countdown Lamp counts down to the next session.
The Archive Atlas lists every race at a circuit since 1981. Close the phone after the flag and the
outer screen plays a short recap. The flag, lap and your driver's place show in the Dynamic Island
and on the Lock Screen, and a widget counts down to the next session. And the last two features
from the Android app: Driver of the Day and "Up next".

**v1.0-beta.5 — Showpieces** (builds 23 to 27) is released as a pre-release but not yet compiled
on a Mac or tried on the phone. It adds four set pieces. Mirror Lap, in book pose: two onboards
held level by track position, with the gap between them on the hinge, for two cars racing or two
laps side by side. Strategy Lab, open flat: every car's stints, a pace trend and "Pit now?". Then
and Now: today's race beside a classic one at the same circuit, from 1981 on, with the starts lined
up. Prediction Pad, half-open like a laptop: your calls for a race, locked at lights out and scored
as the picture reaches each answer, kept only on the phone.

**v1.0-beta.4 — Radio and the closed phone** (builds 17 to 22) is released as a pre-release and
waits for the single test round on the phone. It adds team radio on replays, with each clip turned
into text on the phone and shown only once the picture reaches it. The closed phone becomes a
companion: pages for the picture, a Radio Scanner and a Gap Thermometer, and an event card that,
when you open the phone, jumps every feed to just before the moment. Haptics mark flags, your
driver's stop and purple sectors as the picture reaches them. In book pose there are two new
layouts, Onboard and Logbook and Ear-Matched Rivals, and an optional hinge mixer for radio against
commentary. None of it has run on the phone yet.

**v1.0-beta.3 — Live data** (builds 11 to 16): on a replay, a track map, timing tower, driver
cards and race marks follow the picture and never run ahead of it. Half-open like a laptop, the
phone shows Race Engineer or Scrub Deck; races get a pit circle. Live sessions get F1's live
timing, recorded on the phone so you can rewind. It is the build on the phone for the Las Vegas
weekend; the changelog lists what is still to check.

**v1.0-beta.2 — Multiview and fold** (2026-11-14, pre-release): four feeds at once in step,
fitted to every fold of the phone, on top of beta.1's sign-in, browsing, one feed with your choice
of commentary and resume. Tested in the iPhone Duo simulator; the real Duo comes in beta.7.

## Credits

- **Apex DuoView, the iPhone Duo version: created, designed and built by
  [untamed-jr](https://github.com/untamed-jr)**, together with Claude
  ([Claude Code](https://claude.ai/code)).
- Started from [Apexview](https://github.com/mikeyyy0/apexview), the Android app for foldables,
  MIT licensed.
- The F1 TV API and login flow come from [eXhumer/f1tv-api](https://github.com/eXhumer/f1tv-api)
  and [eXhumer/eXViewer](https://github.com/eXhumer/eXViewer), both MIT licensed.
- How F1's timing archive and live feed are laid out follows [FastF1](https://github.com/theOehrly/Fast-F1).
- Turn numbers and circuit outlines come from [MultiViewer](https://multiviewer.app)'s public
  circuit data.
- The race history (races since 1981, their results, and the circuit drawings) comes from
  [F1DB](https://github.com/f1db/f1db), licensed under the
  [Creative Commons Attribution 4.0 International License](https://creativecommons.org/licenses/by/4.0/)
  (CC BY 4.0). Changes: the app keeps a subset of the fields, and the circuit drawings are
  resampled to normalised points.
- Thanks to Brother ADLL for helping pick the app icon.

## License

MIT; see [LICENSE](LICENSE). The projects it builds on, and their notices, are in
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md); the app shows the same texts under Settings ›
Credits and licences › Licence texts.
