# v1.0-beta.8 — Before the release: design

**Status: decided by the controller on 2026-12-10 under the owner's instruction "Lets do all of it
before the release" and "dive into all of it".** The owner picked all ten ideas from the list of
2026-12-10. They have an Apple Watch, an AirPlay TV and a friend with F1 TV for SharePlay. Every
open choice is decided here and marked **(controller's call)**, with a line on what it costs if it
is wrong. The owner reviews them at the end, with the test round.

## Goal and exit test

Beta.8 adds ten features before v1.0. The test round that was planned for betas 4 to 7 now covers
betas 4 to 8: nothing in beta.8 waits for the phone, and the round checks it all at once.

**Exit test:** every beta.8 feature has a row on the test checklist with step-by-step instructions;
each is tried in the round and either works or is switched off and listed for rc.1.

## Why

The app's reason to exist is the fold and the race in step with the picture. Each feature here
extends one of those without adding a new kind of screen the owner hasn't asked for:

- **In step with the picture:** telemetry, weather, auto director, flags on the watch, moments.
- **Beyond one phone:** watch together (SharePlay), TV and Duo, the watch.
- **Out of the way:** Siri and Shortcuts, the spoiler-safe Focus, subtitles in multiview.

## Global constraints (every feature)

- **Anti-spoiler rule, unchanged:** nothing on screen, spoken, sent to the watch, shared over
  SharePlay or stored reaches past the picture's time t. After a backward seek, everything from
  after the picture clears within 250 ms (the `seekGeneration` convention). Nothing is written to a
  store before the picture reaches it.
- **Switches:** each feature registers with `FeatureGate` (`model.features`, Settings › New in
  beta 8) with its `Feature` case (DuoCore `Multiview/Features.swift`). On until turned off. With a
  feature's switch off, the app behaves exactly as beta.7 (build 47) does.
- **Removable:** every commit of a feature starts with its tag (`B8-TEL: …`). Each line a feature
  adds to a shared file ends with `// <tag> hook` and is a whole line (as the beta.7 hooks are).
  A feature's own files live in `DuoApp/Features/<Name>/`. Recipe:
  `git log --grep '^<tag>[ :]'`, revert newest first.
- **Platform:** iOS 27.1, Swift 6 strict concurrency, SwiftUI; watchOS 27 for the watch app.
  XcodeGen (`project.yml`). The bundle ID stays in `Config/Signing.local.xcconfig` only: new
  targets derive theirs from `$(PRODUCT_BUNDLE_IDENTIFIER)` as `DuoWidgets` does.
- **Formatting:** new files pass `scripts/format.sh --check`. Files in `.swift-format-skip` keep
  their current layout (hook lines go in as whole lines without reformatting the file).
- **Privacy:** no analytics, no servers of our own. SharePlay messages carry only playback state
  (time, rate, which feeds), never an account, token or URL. The repo is public: no tokens, signed
  URLs, bundle IDs or personal data in code, docs or commits.
- **Words:** plain, short, as the rest of the app. Every new string goes in a DuoCore `…Text` enum
  where the logic lives there, and in the CHANGELOG's "Words this build adds".
- **Tests:** logic lives in DuoCore with Swift Testing tests; app code is checked by the whole-app
  type-check. Each track writes its checklist rows (see "Checklist").

## The features

### 1. Car telemetry (B8-TEL) — track A

Under an onboard (a multiview tile or the single player showing an onboard), a slim strip: speed,
gear, throttle bar, brake bar, DRS. Data: `CarData.z`, already subscribed (`LiveTiming/CarData.swift`,
the tower's speed readout); replays use the archive's CarData where the archive has it.

- In step: the sample shown is the latest at or before the picture's time for that feed.
- The strip hides when no sample is within 2 s of the picture (no stale numbers).
- Units follow the app's speed setting (mph or km/h, as the tower).
- Respects the existing "Speed readouts on mobile data" setting.
- **(controller's call)** Strip, not a full trace graph: fits a tile. Cost if wrong: a graph later.

### 2. Weather (B8-WX) — track A

`WeatherData` (already parsed in `Timing.swift`): air and track temperature, humidity, wind, rain.

- A Weather panel beside Map/Strategy in the multiview's top bar, and a line on the closed phone's
  companion when rain starts.
- **Rain note:** when the picture reaches the first sample with rain after a dry one, a note
  "Rain at the track" (and a haptic if haptics are on). Never before the picture.
- Trend arrows from the last 10 minutes of picture time only.

### 3. Auto director (B8-DIR) — track A

Detects battles from timing: two cars within 1.0 s (interval) for at least 2 laps' worth of picture
time, or a gap closing by 0.3 s a lap over 3 laps.

- Offers, never switches: a chip "Battle for P4: NOR and PIA, 0.6 s. Show onboards?" Tap puts their
  onboards in the two least-recently-used tiles. Dismiss hides that pair for 5 minutes.
- One offer at a time; at most one new offer a minute; none during the first lap or under a red flag.
- Your favourite driver's battles first.
- The logic (battle detection, ranking, cool-down) is DuoCore, tested with the São Paulo fixtures.

### 4. Watch together (B8-SP) — track B

SharePlay with GroupActivities. A "Watch together" button in the player and the multiview while on a
FaceTime call.

- Each person plays from their own F1 TV account: the activity carries the content id and the
  playback state only. Someone without access sees "This needs your own F1 TV Premium".
- **Single player:** `AVPlaybackCoordinator` on the AVPlayer.
- **Multiview:** the main feed's clock is coordinated; every other tile follows the main feed as it
  does today (the multiview's own sync). Feed choices stay each person's own.
- Pause, play, seek and rate from anyone apply to all. A joiner jumps to the group's time.
- Spoiler rule: nothing is shared but time and rate.
- Needs the Group Activities entitlement (`com.apple.developer.group-session`) in
  `DuoApp.entitlements`, and `NSSupportsGroupActivities` in the Info.plist.

### 5. TV and Duo (B8-TV) — track B

With an AirPlay route, the multiview's main feed plays on the TV and the Duo keeps the rest.

- An AirPlay button (`AVRoutePickerView`) in the multiview's top bar.
- When the main feed's player goes external (`isExternalPlaybackActive`), its tile on the Duo shows
  "On your TV" with the feed's name; the other tiles, map, timing and radio stay on the Duo.
  Swapping the main feed sends the new main feed to the TV.
- Audio follows the TV for the main feed; other tiles stay muted as today.
- The single player's AirPlay keeps working as today.

### 6. Subtitles in multiview (B8-SUB) — track B

Replaces the commentary-captions idea: F1 TV's video is FairPlay-protected, so its audio can't be
transcribed. The single player already offers F1 TV's subtitles; the multiview's main feed gets the
same choice (a "Subtitles" item in the main tile's menu), kept per video as the player keeps it.
Hidden when the feed has none.

### 7. Siri and Shortcuts (B8-AI) — track C

App Intents, with App Shortcuts so they work in Siri, Spotlight, Shortcuts and the Action button:

- "Open the multiview" (the latest live session, else the latest replay).
- "Watch <driver>'s onboard" (a driver entity from the current session's driver list).
- "Open the Kitchen Board", "Show the next session" (the calendar).
- "Mark a moment" (with feature 9).
- No intent reads or speaks a result, a position or anything past the picture.

### 8. Spoiler-safe Focus (B8-FOC) — track C

A Focus filter (`SetFocusFilterIntent`): "Watching a replay". While a Focus with this filter is on:

- the app's own notifications that could carry results (Driver of the Day, reminders that name a
  session's outcome — none do today, but the filter guards the rule) are held;
- the Island and widget show only the session's name and the picture's lap, never a live state that
  is ahead of a delayed replay;
- a line in Settings explains how to add the filter to a Focus.
- **(controller's call)** The app can't silence other apps; the line says so and suggests adding
  F1's apps to the Focus's silenced list. Cost if wrong: none.

### 9. My moments (B8-MOM) — track C

- A "Mark" button (and the intent) saves the picture's time with the session, lap and an optional
  short note. Stored on the phone only.
- "My moments" list on the session's page and in the multiview's top bar: tap jumps every feed to
  that moment. Labels show lap and time into the session, never a result.
- A moment can be renamed or deleted. **(controller's call)** No export in beta.8.

### 10. Apple Watch flags (B8-WCH) — track D

A small watchOS app (`DuoWatch` target, watchOS 27) and WatchConnectivity on the phone.

- The phone sends a flag event when the **picture** reaches it: yellow, double yellow, red, safety
  car, virtual safety car, green (track clear), chequered. The watch plays a distinct haptic and
  shows the flag full-screen for 5 seconds, with the lap.
- Your driver's pit stop and fastest lap, optionally (two switches on the watch).
- The watch app also shows the session's name and the picture's lap, nothing ahead of it.
- Sent only while a player or the multiview is playing; nothing when paused.
- Reuses the events the Island and haptics already compute (no second source of truth).
- **(controller's call)** No complications in beta.8. Cost if wrong: a complication later.

## Tracks (built in parallel, each in its own worktree)

| Track         | Features | Mostly touches                                                         |
| ------------- | -------- | ---------------------------------------------------------------------- |
| A — Live data | 1, 2, 3  | DuoCore `LiveTiming`, the multiview's tiles and top bar, the companion |
| B — Playback  | 4, 5, 6  | `PlayerController`, `MultiviewController`, entitlements, Info.plist    |
| C — System    | 7, 8, 9  | App Intents, the Island and notifications, the session page            |
| D — Watch     | 10       | `project.yml`, a new `DuoWatch` target, the phone's flag events        |

Shared files (`AppModel.swift`, `SettingsView.swift`, the multiview's top bar) get hook lines only.
The controller merges the tracks, writes the CHANGELOG and the version, and resolves conflicts.

## Checklist

Each track writes its rows in its own file, `docs/testing/checklist-steps/stage5<a|b|c|d>-beta8.js`
(track A writes `stage5a-beta8.js`, and so on), as `Object.assign(window.STEPS, {...})` entries in the
format of the other step files: `before`, numbered `steps`, `expect`, `wrong`. Each track also lists
its row ids and one-line titles in its report; the controller adds them to the checklist page's
stage list and script tags at merge. The node check must load every file.

## Not in beta.8

Commentary transcription (impossible with protected audio), watch complications, moment export,
a server for watch parties, any feature that needs an F1 permission we don't have.
