<p align="center">
  <img src="Design/SocialPreview.png" alt="Apex DuoView: F1 TV multiview built for the iPhone Duo">
</p>

<h1 align="center">Apex DuoView</h1>

<p align="center">
  <b>An F1 TV app built around the iPhone Duo's fold.</b><br>
  Several feeds at once, a live track map, timing and team radio, all in sync with the picture,
  laid out for however you hold the phone.
</p>

<p align="center">
  <a href="https://github.com/untamed-jr/Apex-DuoView/actions/workflows/ci.yml"><img src="https://github.com/untamed-jr/Apex-DuoView/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/untamed-jr/Apex-DuoView/releases"><img src="Design/badges/release.svg" alt="Latest release: v1.0-beta.7.1"></a>
  <img src="Design/badges/ios.svg" alt="iOS 27.1+">
  <a href="#requirements"><img src="https://img.shields.io/badge/device-iPhone_Duo-000000" alt="Device: iPhone Duo"></a>
  <img src="https://img.shields.io/badge/Swift-6-F05138" alt="Swift 6">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
  <a href="PRIVACY.md"><img src="https://img.shields.io/badge/privacy-no_analytics-2ea44f" alt="Privacy: no analytics"></a>
  <img src="https://img.shields.io/badge/F1_TV-unofficial-lightgrey" alt="Unofficial: not made or endorsed by Formula 1">
  <a href="https://github.com/prettier/prettier"><img src="https://img.shields.io/badge/code_style-prettier-ff69b4" alt="Code style: Prettier"></a>
  <a href="https://github.com/swiftlang/swift-format"><img src="https://img.shields.io/badge/code_style-swift--format-F05138" alt="Code style: swift-format"></a>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#getting-started">Getting started</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="TESTING.md">Testing</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="PRIVACY.md">Privacy</a>
</p>

> [!IMPORTANT]
> **Unofficial.** Apex DuoView isn't made, endorsed or supported by Formula 1, Formula One
> Management or F1 TV. You need your own F1 TV subscription (Premium for several feeds at once).
> Video plays through F1 TV with your own account; nothing is downloaded or unlocked. F1 TV's terms
> don't cover third-party apps, so use it at your own risk.

## Table of contents

- [About](#about)
- [Features](#features)
- [Screenshots](#screenshots)
- [Project status](#project-status)
- [Requirements](#requirements)
- [Getting started](#getting-started)
- [Architecture](#architecture)
- [Contributing and testing](#contributing-and-testing)
- [Roadmap](#roadmap)
- [Privacy](#privacy)
- [Acknowledgements](#acknowledgements)
- [License](#license)

## About

The official F1 TV app looks the same on every phone. Apex DuoView changes with the way you hold
an iPhone Duo: closed, open flat, half-open like a book, propped like a laptop, or stood on a table.
Folding moves the feeds to their new places without restarting them, and nothing on screen ever
runs ahead of the picture.

It is the iPhone Duo version of [Apexview](https://github.com/mikeyyy0/apexview), the Android app
for foldables, designed and built for Apple's foldable from the ground up by
[untamed-jr](https://github.com/untamed-jr).

## Features

**A layout for every pose**

| Pose                               | What it shows                                                                                                                                                                                     |
| ---------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Open flat**                      | A director's desk: the main picture, a tray of feeds, the timing tower and the map. Or the Strategy Lab with every car's tyre stints, or the Archive Atlas of every race at a circuit since 1981. |
| **Book** (half-open, fold upright) | Mirror Lap: two onboards held level on track, the gap between them on the fold. Or Then and Now: today's race beside a classic at the same circuit.                                               |
| **Laptop** (half-open on a table)  | The picture on the upright half and a race engineer's console, a touch timeline to scrub a replay, or the Prediction Pad, on the flat half.                                                       |
| **Closed**                         | A glanceable companion: your driver's team radio and transcript, a gap meter, and an alert that jumps every feed to the moment when you open the phone. A short recap plays after the flag.       |
| **Stood on a table**               | The Kitchen Board, a large-type timing board that turns yellow or red with the track, or a dim Countdown Lamp to the next session.                                                                |

**Throughout the app**

- **Multiview:** up to four feeds in sync, and up to nine as an experiment.
- **No spoilers from the data:** the map, timing, radio, haptics and showpieces read the race at
  the picture's time. A rewind clears them within 250 ms.
- **Live timing recorded on the phone,** so a live session can be rewound with everything still in
  step, and caught up from F1's archive when you join late.
- **Team radio transcribed on the device** by iOS's own speech recognition, shown only once the
  picture reaches each clip.
- **Dynamic Island, Lock Screen and a widget** for the flag, the lap, your driver's place and the
  next session.
- **A calendar with reminders**, Driver of the Day, "Up next", picture in picture and resume.
- **Experiments behind switches:** seven ideas that need the real phone (the hinge as a
  picture/data dial, a two-person Race Table, voice questions and more), all off by default.

**New in beta 8** (each on until turned off in Settings › New in beta 8)

- **Car telemetry:** speed, gear, throttle and brake under each onboard.
- **Weather:** air and track temperature, wind and rain, and a note when rain starts.
- **Auto director:** offers to show a close battle's two onboards; you tap to accept.
- **Watch together:** a replay in step with friends on FaceTime, each on their own F1 TV.
- **TV and Duo:** the main feed on your TV with AirPlay, the rest on the Duo.
- **Subtitles in multiview:** F1 TV's subtitles on the main feed.
- **Siri and Shortcuts:** open the multiview, an onboard, the Kitchen Board or the calendar.
- **Spoiler-safe Focus:** a Focus filter that keeps the app's alerts and the Island quiet.
- **My moments:** mark a moment while you watch, and jump back to it later.
- **Apple Watch flags:** a tap on your wrist for each flag, timed to the picture.

## Screenshots

_Coming after the device test round._

## Project status

> [!NOTE]
> Apex DuoView is in **pre-release**. Betas 1–3 have run in the simulator, and beta 3 on the phone. Betas
> 4–7 build cleanly on the Mac (0 warnings). Beta 8 is checked on a computer only and not yet built on
> the Mac. Betas 4–8 are waiting for one test round on the iPhone Duo.

| Release       | Name                       | Highlights                                                                     |
| ------------- | -------------------------- | ------------------------------------------------------------------------------ |
| v1.0-beta.8   | Before the release         | Ten new features, from car telemetry and SharePlay to Apple Watch flags        |
| v1.0-beta.7.1 | First Mac build            | Beta 7 fixed so it builds (0 warnings), licence texts in the app               |
| v1.0-beta.7   | Real device                | Seven experiments behind switches                                              |
| v1.0-beta.6   | Between races              | Calendar and reminders, Kitchen Board, Archive Atlas, recap, Island and widget |
| v1.0-beta.5   | Showpieces                 | Mirror Lap, Strategy Lab, Then and Now, Prediction Pad                         |
| v1.0-beta.4   | Radio and the closed phone | Team radio and transcripts, the closed-phone companion, haptics                |
| v1.0-beta.3   | Live data                  | Track map, timing, live timing recording                                       |
| v1.0-beta.2   | Multiview and fold         | Four feeds in step, fitted to every fold                                       |
| v1.0-beta.1   | Foundation                 | Sign-in, browsing, one feed, resume                                            |

Next is a single test round for betas 4–8, then **v1.0-rc.1** (fixes only) and **v1.0**. Every
release is on the [Releases](https://github.com/untamed-jr/Apex-DuoView/releases) page, with full
notes in the [changelog](CHANGELOG.md).

## Requirements

|              |                                                                                                                                                        |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Phone**    | iPhone running iOS 27.1 or later. The fold features need an iPhone Duo; on other iPhones the app works like the Duo's closed screen.                   |
| **F1 TV**    | A plan with video (Pro or Premium). Several feeds at once needs Premium.                                                                               |
| **Watch**    | Optional: an Apple Watch with watchOS 27, paired with the phone, for Apple Watch flags.                                                                |
| **To build** | A Mac with Xcode 27.1 or later, and [XcodeGen](https://github.com/yonaskolb/XcodeGen). For the watch app, watchOS 27 in Xcode › Settings › Components. |

## Getting started

### Build and run

```bash
brew install xcodegen
git clone https://github.com/untamed-jr/Apex-DuoView.git
cd Apex-DuoView
cp Config/Signing.local.xcconfig.example Config/Signing.local.xcconfig
```

Set your own bundle ID and team in `Config/Signing.local.xcconfig` (it is git-ignored and never
committed), then:

```bash
xcodegen generate
open DuoApp.xcodeproj
```

Pick the **iPhone Duo** simulator or your phone in Xcode and press **⌘R**.

Watch together (SharePlay) needs a paid Apple developer account, because a free "Personal Team" can't
sign the Group Activities capability. It is off at build time by default: with a paid account, put
`DUO_SHAREPLAY = YES` in `Config/Signing.local.xcconfig` or install with
`bash scripts/install-on-duo.sh --shareplay`.

### Scripts

| Script                      | What it does                                                                                                                            |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `scripts/check-build.sh`    | Builds for the simulator and reports errors and warnings (`--shots` also saves screenshots; `--watch` also builds the Apple Watch app). |
| `scripts/install-on-duo.sh` | Builds and installs on an iPhone plugged into the Mac (`--watch` puts the Apple Watch app inside it).                                   |
| `scripts/format.sh`         | Formats the Swift (swift-format) and the docs, checklist scripts and YAML (Prettier); `--check` only reports.                           |

### Run the tests

The app's logic lives in a Swift package that builds and tests on macOS and Linux:

```bash
cd Packages/DuoCore && swift test
```

## Architecture

```
DuoApp (SwiftUI app)      DuoWidgets (widget extension)      DuoWatch (watch app)
  │                         │                                  │
  └─────────────┬───────────┴──────────────────────────────────┘
                ▼
DuoCore (Swift package)
  F1TV        sign-in, catalogue, playback, schedule       ← F1 TV
  Library     bookmarks, resume, watch history
  LiveTiming  timing, map, radio, showpiece logic          ← F1 live timing, MultiViewer
  Multiview   layouts per pose, feed sync, experiments
```

- **SwiftUI app** with one folder per feature under `DuoApp/`, plus a widget extension for the Live
  Activity and the countdown widget, and a small Apple Watch app for flags (built with `--watch`).
- **Logic in `DuoCore`**, Foundation only, so it builds and tests on Linux. CI runs its 1,358 tests
  on every push to `main`, against recorded race data and synthetic values.
- **Swift 6** with complete strict concurrency checking. No third-party packages. The Xcode project
  is generated from `project.yml`.

### Repository layout

```
DuoApp/            the iPhone app, one folder per feature
DuoWidgets/        Live Activity and countdown widget
DuoWatch/          the Apple Watch app (in a build made with --watch)
Packages/DuoCore/  the logic, as a Swift package, with its tests
Config/            build settings (version, signing template)
Design/            app icon, logo and artwork
scripts/           build, install and data helpers
docs/              roadmap, release notes, test checklists, specs and plans
```

| Branch       | Contents                                                                                            |
| ------------ | --------------------------------------------------------------------------------------------------- |
| `main`       | Apex DuoView, the iPhone app. All work happens here.                                                |
| `og-android` | A read-only copy of the original Android app, synced weekly by an action. Never merged into `main`. |

## Contributing and testing

- **Testers with an iPhone Duo:** see [TESTING.md](TESTING.md) to join through TestFlight, what to
  try, and how to report a problem.
- **Bugs:** open an issue with the **Bug report** form.
- **Test checklist:** [docs/testing/beta7-test-checklist.html](docs/testing/beta7-test-checklist.html),
  with step-by-step instructions for every check.
- **How the work is done:** each beta starts from a written spec and plan
  ([specs](docs/superpowers/specs), [plans](docs/superpowers/plans)), is built task by task with an
  independent review of each task, and gets a whole-branch review before release.

## Roadmap

Eight betas, one release candidate, then v1.0. The ideas, their order and the versioning standard
are in [docs/roadmap.md](docs/roadmap.md); what happens after the test round is in
[docs/testing/after-the-round.md](docs/testing/after-the-round.md).

## Privacy

No analytics, no accounts of its own and no servers in between. The app talks only to F1 TV and
F1's live timing (with your own sign-in), MultiViewer's public circuit data, and F1's Driver of the
Day page when you tap **Vote**. Your sign-in, history and settings stay on your phone, and team
radio and voice questions are turned into text on the device. Watch together shares only the
video's F1 TV id, the moment and the speed through SharePlay, and the Apple Watch gets flags and the
lap from your iPhone. Every detail is in [PRIVACY.md](PRIVACY.md).

## Acknowledgements

- **Created, designed and built by [untamed-jr](https://github.com/untamed-jr)**, together with
  Claude ([Claude Code](https://claude.ai/code)).
- [Apexview](https://github.com/mikeyyy0/apexview), the Android app this started from (MIT).
- [eXhumer/f1tv-api](https://github.com/eXhumer/f1tv-api) and
  [eXhumer/eXViewer](https://github.com/eXhumer/eXViewer) for the F1 TV API and sign-in flow (MIT).
- [FastF1](https://github.com/theOehrly/Fast-F1) for how F1's timing archive and live feed are laid
  out (MIT).
- [MultiViewer](https://multiviewer.app) for turn numbers and circuit outlines.
- [F1DB](https://github.com/f1db/f1db) for the race history and circuit drawings, under
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Changed: the app keeps a subset of the
  fields, and the circuit drawings are resampled to normalised points.
- Thanks to Brother ADLL for helping pick the app icon.

## License

Released under the [MIT License](LICENSE). Third-party notices are in
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), and the app shows the same texts under
**Settings › Credits and licences › Licence texts**.

F1, FORMULA ONE and related marks are trade marks of Formula One Licensing B.V., used here only to
describe what the app works with.
