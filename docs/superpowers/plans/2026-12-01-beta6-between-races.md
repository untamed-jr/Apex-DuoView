# v1.0-beta.6 — Between races Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the beta for the days without a race, and for the phone when it isn't in your hands:
- a **Calendar** in your own time, with **reminders** that fire;
- the phone stood on a table as a **Kitchen Board** that turns yellow or red with the track, or as a **Countdown Lamp**;
- an **Archive Atlas** of every race at a circuit since 1981;
- a one-minute **recap** on the outer screen when you shut the phone after the flag;
- the **Island Flag Ring** in the Dynamic Island and on the Lock Screen, plus a countdown widget;
- the last Android carry-overs: **Driver of the Day** and **Up next**.

**Architecture:**
- **Logic in DuoCore**, Foundation only, tested on Linux:
  - the season calendar, the reminder plan, the countdown and the next-sessions snapshot (`F1TV`, so the widget extension needs only `F1TV` and `LiveTiming`);
  - the Kitchen Board, the recap script, the Flag Ring state, Up next, Driver of the Day and the Atlas (`LiveTiming`);
  - the beta.6 settings store (`Multiview`, beside `CompanionSettings`).
- **Every word the app shows** comes from a DuoCore text helper (`CalendarText`, `ReminderText`, `LampText`, `BoardText`, `RecapText`, `IslandText`, `VoteText`, `UpNextText`, `AtlasText`), so the copy is tested on Linux.
- **App.** One folder per feature, each with one `@MainActor @Observable` controller:
  - `DuoApp/Calendar/`: `CalendarService` refreshes the next weekends, and `ReminderService` wraps `UNUserNotificationCenter`;
  - `DuoApp/Standing/`: `StandingController` runs the board and the lamp;
  - `DuoApp/Atlas/`: `AtlasController`;
  - `DuoApp/Island/`: `IslandController` (the Live Activity) and `WidgetShare` (the snapshot for the widget);
  - `DuoApp/Recap/`: `RecapController`;
  - `DuoApp/Vote/`: `VoteController`;
  - `DuoApp/UpNext/`: `UpNextController`.
- **The widget extension** is a new XcodeGen target, `DuoWidgets`. It holds the Flag Ring's Live Activity views and the countdown widget.
  - It compiles one app file, `DuoApp/Island/FlagRingAttributes.swift` (the `ActivityAttributes` type), and links DuoCore's `F1TV` and `LiveTiming` products.
  - Its commits are isolated (Task 9). The app builds and runs without them, and reverting them drops the extension.

**Tech Stack:**
- Swift 6 with strict concurrency, SwiftUI and UIKit;
- UserNotifications (reminders, local only);
- ActivityKit and WidgetKit (the Flag Ring and the countdown widget);
- SafariServices (the vote sheet);
- XcodeGen (a second target);
- Swift Testing in DuoCore (`/opt/swift/usr/bin/swift test` from `Packages/DuoCore`).

**Spec:** `docs/superpowers/specs/2026-11-20-beta6-between-races-design.md`. It is the authority, and every "Recommendation" in it is adopted. Read it with:
- `docs/superpowers/notes/2026-12-01-beta5-beta6-adopted-choices.md`;
- the beta.5 plan, `docs/superpowers/plans/2026-12-01-beta5-showpieces.md`. Its Task 4 defines `RaceHistory`, `HistoryCircuit`, `HistoryRace`, `HistoryLayout`, `ClassicMatch` and `ClassicText`, and its Task 10 defines `RaceHistoryLoad.bundled()`. The Atlas uses those names exactly.

## Beta.5 lands first

Beta.5 is being built in the same files right now: the top bars, `MultiviewView`, `SettingsView`, `AppModel`, `TimingController`, `Version.xcconfig` and `CHANGELOG.md`.
- This plan names beta.5 types only from that plan's Interfaces blocks.
- Where beta.5 leaves a name open, this plan says "read it at execution". For example:
  - the `AppModel` property that keeps the loaded `RaceHistory?`;
  - the `sp26-race-long` loader in the tests;
  - where beta.5's buttons sit in the top bars.
- Before each task, run `git log --oneline -20` and read the files you will touch as they are now. Use the real names. Never undo a beta.5 change.
- Beta.5's build 27 is the last before this plan's builds.

## Departures from the spec (rulings in this plan)

- **No owner checks before the end** (owner, 2026-12-01). The owner tests betas 5, 6 and 7 once, after all three are built.
  - T-S is settled by the adopted Q3: the phone stands like a book, inner screen facing the room.
  - T-I, T-B, T-C6 and T-D are not tasks. What they would check goes on the CHANGELOG's "Untested — check later" lists:
    - a Dynamic Island on either screen (O1);
    - the outer screen staying on when closed (O2);
    - Apple's limits (O5);
    - background updates (O6);
    - the vote page's sign-in (O8);
    - the live TV delay (O9).
- **The widget extension is checked by being droppable.** The spec's "checked by the owner's build before anything else depends on them" cannot happen, so:
  - nothing after Task 9 edits a Task 9 file or uses a Task 9 type;
  - the app-side Live Activity code (Task 8) compiles without the extension;
  - "After the last task" gives the revert recipe.
- **The App Group is derived, not set in `Signing.local.xcconfig`.** The spec says the owner sets it in that file, but that file is never touched. Both targets compute the same string from the bundle identifier the owner already sets:
  - app target: `DUO_APP_GROUP = group.$(PRODUCT_BUNDLE_IDENTIFIER).widgets`, which expands to `group.<app id>.widgets`;
  - extension target: `PRODUCT_BUNDLE_IDENTIFIER = $(inherited).widgets` and `DUO_APP_GROUP = group.$(PRODUCT_BUNDLE_IDENTIFIER)`, which expands to `group.<app id>.widgets`.
  - Neither setting refers to itself at its own level.
  - The extension's `$(inherited)` reads the identifier from its configuration file, `Config/Signing.xcconfig`, which includes the owner's local file.
- **The reminder title follows the chosen lead.** The spec says "{Session} starts in 15 minutes" (Android's fixed lead) and also offers 5, 15, 30 or 60 minutes. So the title is "{Session} starts in {n} minutes".
- **The lamp's circuit outline comes from F1DB only.** MultiViewer's outlines are cached by circuit key, and an upcoming meeting has none (O4). So the lamp uses the drawing of the F1DB race within ±3 days of the meeting (`RaceHistory.race(near:)`), else no outline.
- **The Atlas fallbacks:**
  - with the race history missing or unreadable, the Atlas becomes "Races by Grand Prix" (spec);
  - Q9's fallback ("a list by country if the licence doesn't allow bundling") cannot happen: F1DB's CC BY 4.0 covers the drawings. Instead, a circuit with no drawing shows as a text row in its country's group.
- **The Atlas's "Then and Now"** appears on a row with a video when the circuit's newest race before it also has a video on F1 TV. A tap stores the row's race as that circuit's classic pick (`ShowpieceSettings.setClassicPick`) and opens the newer race's page. Beta.5's `ClassicMatch.defaultPick` then starts on it.
- **The recap needs the phone to be closed after the flag.** It plays when the phone goes from open to closed after the flag. Closing before the flag, or watching the flag on the outer screen, plays none.
  - It covers races, sprints and qualifying only. Qualifying's flag is the one ending Q3. Practice gets no recap.
- **The Live Activity is started while the app is in front, not when you leave.** The spec says it "starts by itself when you leave the app", but iOS lets an app start a Live Activity only from the foreground; updates and the end work from the background. So it is requested when a session with timing starts playing (or the app comes back to it), and the system shows it as soon as you leave. Updates run from then on, throttled.
- **The single player gets the board, the recap, the Island and the vote note too.** The spec names "the player and multiview controls" for the board. The recap overlays the single player's picture when closed, since only the multiview has the closed pager.
- **The Calendar's past seasons:** from 2018, the same months built from that season's meetings, with no Upcoming. Before 2018, `SeasonView`'s video grid. Archive keeps its own season pages.
- **Up next's "Next race weekend · {dates}"** writes the dates as Android does: "Nov 20 to Nov 22" (month and day).

## File Structure

DuoCore (Foundation only):
- `Packages/DuoCore/Sources/F1TV/SeasonCalendar.swift`: months, Upcoming, the focus weekend, `CalendarText` (Task 1).
- `Packages/DuoCore/Sources/F1TV/ReminderPlan.swift`: which sessions, lead, identifiers, the test reminder, `ReminderText` (Task 1).
- `Packages/DuoCore/Sources/F1TV/Countdown.swift`: the countdown text, the five lights, `LampText` (Task 1).
- `Packages/DuoCore/Sources/F1TV/NextSessions.swift`: `NextWeekends`, the widget's `NextSessionsSnapshot` (Task 1).
- `Packages/DuoCore/Sources/Multiview/BetweenRacesSettings.swift` (Task 2).
- `Packages/DuoCore/Sources/LiveTiming/KitchenBoard.swift`: board state, flag colour, TV-delay clock, sleep rule, `SessionFlag`, `BoardText` (Task 2).
- `Packages/DuoCore/Sources/LiveTiming/Recap.swift`: the six cards, `RecapGate`, `RecapText` (Task 3).
- `Packages/DuoCore/Sources/LiveTiming/FlagRing.swift`: the Live Activity's state, the 2 s throttle, the alert rule, `IslandText` (Task 3).
- `Packages/DuoCore/Sources/LiveTiming/UpNext.swift`, `DriverOfTheDay.swift`, `Atlas.swift` (Task 4).

App:
- `DuoApp/Calendar/`: `CalendarService.swift`, `ReminderService.swift`, `CalendarView.swift`, `RemindersSheet.swift`, `CalendarSettingsSection.swift` (Task 5, build 28).
- `DuoApp/Standing/`: `StandingController.swift`, `StandingCover.swift`, `KitchenBoardView.swift`, `CountdownLampView.swift`, `ScreenProbe.swift`, `StandingSettingsSection.swift` (Task 6, build 29).
- `DuoApp/Atlas/`: `AtlasController.swift`, `AtlasView.swift`, `CircuitGrid.swift`, `AtlasRaceList.swift`, `CircuitDrawing.swift` (Task 7, build 30).
- `DuoApp/Island/`: `FlagRingAttributes.swift` (compiled into both targets), `IslandController.swift`, `WidgetShare.swift`, `IslandSettingsSection.swift` (Task 8).
- `DuoWidgets/`: `DuoWidgetsBundle.swift`, `FlagRingLiveActivity.swift`, `CountdownWidget.swift`, `Info.plist`, `DuoWidgets.entitlements`; `DuoApp/DuoApp.entitlements` (Task 9, build 31: the droppable set).
- `DuoApp/Recap/`: `RecapController.swift`, `RecapView.swift` (Task 10, build 32).
- `DuoApp/Vote/`: `VoteController.swift`, `VoteNote.swift`, `VoteSheet.swift`; `DuoApp/UpNext/`: `UpNextController.swift`, `UpNextRow.swift` (Task 11, build 33).
- Shared edits:
  - `AppModel.swift`, `DuoApp.swift`, `RootView.swift`, `RoomContext.swift` (`Route`);
  - `RaceWeekendRoom.swift`, `ArchiveRoom.swift`, `SettingsView.swift`, `ClosedSettingsSection.swift`;
  - `TimingController.swift`, `PlayerControls.swift`, `PlayerView.swift`, `MultiviewControls.swift`, `MultiviewView.swift`;
  - `DuoApp/Info.plist`, `project.yml`;
  - `Config/Version.xcconfig`, `CHANGELOG.md`, `README.md`.

## Global Constraints

**Platform and language**
- iOS 27.1 deployment target; Swift 6 language mode with `SWIFT_STRICT_CONCURRENCY: complete`.
- App types that touch UI, ActivityKit or UserNotifications are `@MainActor`.
- Callbacks from AVFoundation, URLSession and `UNUserNotificationCenterDelegate` are `nonisolated`. They copy plain values (strings, ints) out of the system object, then hop to the main actor.
- Heavy work (the recap script, Up next's inputs, the Atlas's season checks) runs off the main actor on plain `Sendable` values.

**DuoCore and dependencies**
- DuoCore imports Foundation only.
- No third-party dependencies anywhere.
- New Apple frameworks, in the app only:
  - UserNotifications, ActivityKit, WidgetKit and SafariServices;
  - in the extension: ActivityKit, WidgetKit and SwiftUI.
- All existing tests (beta.5's included) keep passing unchanged.
- Run tests with `cd Packages/DuoCore && /opt/swift/usr/bin/swift test -j 2`, with 0 warnings.

**Fixtures**
- Tests use committed fixtures or synthetic values only. The raw folder `spike/beta3-fixtures/` is never read, listed or touched. A task that needs raw data stops and reports BLOCKED.
- F1 TV fixtures: `F1TVTests/Fixtures/calendar-2026.json`, `weekend-saopaulo.json`, `home.json`, `archive-races.json`, `livenow.json`.
- Timing fixtures:
  - `sp26-race-long` (whole race: TrackStatus, SessionStatus, LapCount, reduced TimingData, TeamRadio);
  - `sp26-quali-long` (whole qualifying, no TimingData);
  - `sp26-race`.
- Assert against the fixture's own lines, never a number from the spec or from memory. For example, the board's yellows are checked against every TrackStatus 2, 4, 6 and 7 line in `sp26-race-long`, not "laps 17 and 20". Write measured values in the task report.
- Dates in tests are built from ISO strings with explicit time zones (`America/Los_Angeles`, `Europe/London`, `America/Sao_Paulo`, `Asia/Tokyo`), never `TimeZone.current`.

**Picture time and spoilers** (beta.3–beta.5 rules hold)
- The Kitchen Board, recap, Flag Ring, Lock Screen and Driver of the Day note follow picture time, never the timing as it arrives.
- DuoCore functions that take `at t: UTCms` read nothing after `t`.
  - The one exception is `SessionFlag.time(_:)`, which reads the whole session for its shape. Callers compare it with `t` and never show it before `t` reaches it.
- The Atlas hides results until "Show results" is on. Up next never names a result.

**Hosts and privacy**
- No new host for data. The only new address is `https://www.formula1.com/en/page/vote`, opened in an in-app Safari sheet only when "Vote" is tapped. The app sends it nothing and reads nothing from it.
- Notifications are local only: no push service, no server.
- The Live Activity and widget show race data only (flag, lap, codes, positions), never the account.
- Tokens, cookies, signed URLs, licence URLs, bundle identifiers and the App Group identifier are never logged, printed, put in errors, notifications or files, or committed.
  - The App Group is read at runtime from Info.plist key `DuoAppGroup`. It is never written down.
- Never touch `spike/beta3-fixtures/`, `stream_urls_PRIVATE.txt` or `Config/Signing.local.xcconfig`.
- No real bundle identifier anywhere. The repository's fallback stays `com.example.apexduoview`.

**Numbers**
- Calendar:
  - a weekend is "under way" from its `start` until `end` + 1 day;
  - the focus weekend is the one under way, else the next to start.
- Reminders:
  - off by default; "Only qualifying, sprints and races" off by default;
  - lead 5, 15 (default), 30 or 60 minutes;
  - "main" means the title contains "Race", "Qualifying" or "Sprint" (any case);
  - scope: the sessions of the weekend under way and of the next one;
  - a session is kept only if `start − lead > now`;
  - identifiers are `reminder.<contentId>`, and the test reminder's is `reminder.test`;
  - the test reminder fires 60 s after it is asked for.
- Countdown:
  - ≥ 1 day: "{d} d {h} h";
  - under a day: "H:MM:SS";
  - five red lights: none above 5:00 left; then `min(5, (300 − s) / 60 + 1)` lit for `0 < s ≤ 300` seconds left (integer division); all out and "Live now" at `s ≤ 0`;
  - "Pretend the next session is in 6 minutes" puts a made-up target 360 s ahead.
- Kitchen Board:
  - rows P1–P10, then your driver's row if lower;
  - yellow `#FFD60A` for yellow, safety car and VSC; red `#FF3B30` for a red flag; dark type on both; black otherwise;
  - dims and lets the screen sleep 10 min (600 000 ms of picture time) after the session's flag;
  - "Match my TV" delay: the saved value, else the measured live delay, else 30 s; steps ±1 s and ±5 s; clamped to 0…600 s.
- Recap:
  - six cards of 10 s each;
  - once per session (keyed by the timing session's `info.path`);
  - waits for the outer screen for at most 30 min (1 800 s).
- Island:
  - pushes only when the ring, its label, the lap, your position or "paused" changes, and at most once every 2 s;
  - `staleDate` 60 s after each push, so a suspended app reads "Paused";
  - alerts only on a step into a red flag or a safety car (not a VSC), in normal play: picture time moved forward by 0–10 s since the last reading;
  - ends when the player closes, at the flag + 10 min of picture time, or when the setting goes off.
- Driver of the Day:
  - a live Grand Prix only (`info.isRace` and the name without "Sprint");
  - offered when laps to go, `total − lap + 1`, is ≤ 6 and `lap > 0`; or once the flag is reached, if now is within 15 min of it;
  - once per race (by content ID); never while the note shows.
- Up next: at most 7 picks; "In case you missed it" under 2 days; build-up within 7 days; bookmark under 3 days; the archive pick by days since 1970 modulo the list's length.
- Atlas: races since 1981 with `date ≤ today`, newest first.

**Copy** (verbatim from the spec; beta.1–beta.5 copy stays)
- Calendar:
  - "Calendar"; "Upcoming"; "Your time";
  - "{weekday} {day} {month} · {time}" ("Fri 21 Nov · 9:30 PM");
  - "Times in your time zone ({zone})";
  - "Next season's calendar isn't on F1 TV yet".
- Reminders:
  - "Session reminders"; "Only qualifying, sprints and races"; "How early";
  - title "{Session} starts in {n} minutes"; body "{Weekend}";
  - "Notifications are off for Apex DuoView — turn them on in Settings";
  - footer "Reminders follow F1 TV's schedule when you last opened the app.".
- Kitchen Board:
  - "Kitchen Board"; "GREEN", "YELLOW", "SAFETY CAR", "VSC", "RED FLAG", "CHEQUERED"; "LAP 23/71";
  - "Match my TV"; "Timing {n} s behind live"; "Close";
  - "No live session — the board needs a session to follow".
  - Settings: "Kitchen Board", "Match my TV" with "Reset", "Keep the screen on".
- Countdown Lamp:
  - "Countdown Lamp"; "Next: {Session}"; "{Weekend}"; "Race {weekday} {day} {month}";
  - "Lights out in"; "Live now"; "Watch"; "Next season's calendar isn't on F1 TV yet";
  - "2 d 4 h", "4:12:09", "0:05:00".
- Atlas:
  - "Atlas"; "Pick a circuit"; "Races at {circuit}" (`ClassicText.racesAt`); "{n} races since 1981";
  - "Watch"; "No video on F1 TV"; "Show results"; "Races by Grand Prix"; "Then and Now";
  - About: "Race history: F1DB, CC BY 4.0" (already added by beta.5).
- Recap: "Recap"; "Podium"; "{CODE}'s race"; "P{start} → P{finish}"; "{n} stops"; "Fastest lap"; "Most places gained"; "Team radio"; "Swipe to skip". Settings: "Recap after the flag".
- Island:
  - "Lap {n}/{total}"; the board's flag words; "P{n}"; "{gap} to {CODE}"; "Paused";
  - alerts "Red flag · Lap {n}" and "Safety car · Lap {n}";
  - compact "L23/71".
  - Settings section "Dynamic Island": "Show on the Lock Screen and Dynamic Island", "Alerts for red flags and safety cars".
- Driver of the Day: "Driver of the Day"; "Vote on F1's site"; "Vote"; "Not now"; "Don't ask again"; "Driver of the Day reminder".
- Up next:
  - "Up next"; "Live now"; "Featured on F1 TV"; "In case you missed it"; "Catch up";
  - "After the {stage}" ("After the race"), or "After {stage}" when the stage contains "qualifying";
  - "Before the {Weekend}"; "Last year in {place}";
  - "Next: {Session} · {time}"; "Next race weekend · {dates}";
  - "Pick up where you left off"; "From the archive".
- Debug: "Test reminder in 1 minute"; "Pretend the next session is in 6 minutes"; "Show the Driver of the Day note"; "Play the recap now".
- README Privacy line: "Reminders, the Lock Screen and the Dynamic Island are handled on your phone. The app has no server and sends nothing to Apple's push service."
- **Words this plan adds where the spec has none** (the controller may reword them in build 34):
  - the test reminder's made-up session "Test session" and weekend "Apex DuoView";
  - "1 race since 1981" (singular);
  - "1 stop" (singular);
  - alerts without a lap (qualifying, practice): "Red flag", "Safety car";
  - the ring's label "SC" for a safety car and "VSC" for a VSC;
  - the qualifying recap's first card, "Top ten";
  - the Dynamic Island section's footer, "Race data only: flag, lap and positions. It shows on the Lock Screen.";
  - the widget with no snapshot: "Open Apex DuoView to load the calendar";
  - the widget between seasons: the spec's "Next season's calendar isn't on F1 TV yet".
  - Implementers invent no other strings.

**Screens**
- Inner screen 951 × 669 pt flat, fold at x 456–496; the outer screen is 466 × 678 pt (measured, never hard-coded).
- Nothing crosses the fold: the board's tower is on the left screen and its facts on the right (Q6). Other iPhones split the screen's longer side at the middle.
- Tap targets at least 44 pt.

**Build, commits**
- `Config/Version.xcconfig`: `BETA_LABEL = beta.6` from Task 5. `CURRENT_PROJECT_VERSION` goes 28, 29, 30, 31, 32, 33 at Tasks 5, 6, 7, 9, 10, 11. Build 34 is the controller's fixes. `MARKETING_VERSION` stays 1.0.
- DuoCore tasks: one commit each. App tasks: **one commit per change**, as each task's steps list them.
- Every commit message ends with the line `Claude-Session: https://claude.ai/code/session_01VKN68QhkDTQ8vJwPcED3CM`. No other attribution line.
- No AI model names in code, docs, CHANGELOG or commit messages.
- Push to `main` as each task lands (owner's standing instruction), tested or not.
- Each app build adds a CHANGELOG section `### v1.0-beta.6, build N — …` with an **"Untested — check later"** list. Everything in an app build is untested until the owner's single test round after beta.7.
- **Task 9's files are frozen after Task 9:** `DuoWidgets/`, `DuoApp/DuoApp.entitlements`, and the `DuoWidgets` target block plus the app target's `DUO_APP_GROUP`, `CODE_SIGN_ENTITLEMENTS` and `- target: DuoWidgets` lines in `project.yml`. No later task edits them or uses a type defined only there.

**Checking app code** (no iOS compiler here)
- `/opt/swift/usr/bin/swiftc -parse` on every new or changed `.swift` file, extension files included: syntax only.
- `python3 -I -c "import yaml,sys; yaml.safe_load(open('project.yml'))"` after any `project.yml` change.
- `python3 -I -c "import plistlib,sys; plistlib.load(open(sys.argv[1],'rb'))" <file>` on every changed plist and entitlements file.
- Then a careful read against the Interfaces blocks, for names, isolation and optionals.
- Logic and words belong in DuoCore, where tests run. App files hold views, system frameworks and wiring only.
- iOS APIs only in these stable forms:
  - **UserNotifications:**
    - `UNUserNotificationCenter.current()`, `requestAuthorization(options: [.alert, .sound])` (async), `notificationSettings()` (async) `.authorizationStatus`;
    - `pendingNotificationRequests()` (async), `removePendingNotificationRequests(withIdentifiers:)`, `add(_:)` (async throws);
    - `UNMutableNotificationContent`, `UNCalendarNotificationTrigger(dateMatching:repeats: false)`, `UNNotificationRequest(identifier:content:trigger:)`;
    - the delegate's async `userNotificationCenter(_:didReceive:)` and `userNotificationCenter(_:willPresent:) -> UNNotificationPresentationOptions` (`[.banner, .sound]`).
  - **ActivityKit:**
    - `ActivityAttributes` with a `ContentState: Codable & Hashable`;
    - `ActivityAuthorizationInfo().areActivitiesEnabled`;
    - `Activity<FlagRingAttributes>.request(attributes:content:pushType: nil)`, `Activity<…>.activities`;
    - `activity.update(_:alertConfiguration:)`, `ActivityContent(state:staleDate:)`;
    - `AlertConfiguration(title:body:sound: .default)`, with `LocalizedStringResource(String.LocalizationValue(text))`;
    - `activity.end(_:dismissalPolicy: .immediate)`.
  - **WidgetKit:**
    - `ActivityConfiguration(for:content:dynamicIsland:)`, `DynamicIsland { DynamicIslandExpandedRegion(.leading/.trailing/.center/.bottom) } compactLeading: compactTrailing: minimal:`, `context.isStale`;
    - `StaticConfiguration(kind:provider:content:)`, `TimelineProvider` (`placeholder`, `getSnapshot`, `getTimeline`), `Timeline(entries:policy: .after(_:))`;
    - `Text(timerInterval:countsDown: true)`, `.containerBackground(for: .widget)`;
    - `.supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall])`;
    - `WidgetCenter.shared.reloadTimelines(ofKind:)`.
  - **UIKit:** `UIApplication.shared.isIdleTimerDisabled`; screen brightness through a `UIViewRepresentable` probe's `view.window?.windowScene?.screen`, never `UIScreen.main`.
  - **SafariServices:** `SFSafariViewController(url:)` in a `UIViewControllerRepresentable`, shown in a `.sheet` with `.presentationDetents([.medium, .large])`.
  - Note any iOS 27 deprecation risk in the CHANGELOG's untested list.
- Apple's limits are not relied on: pending notifications (two weekends stay far under any cap), a Live Activity's longest run, and the update budget. They go on the untested list (O5), rechecked in Apple's documentation if reachable.
- The owner's Mac build at the end is the first compile. `xcodegen generate` comes first: new folders and the `DuoWidgets` target.

## Review Focus

1. **Nothing coming up: after a season's last weekend, before F1 TV lists the next season.**
   - Calendar: Upcoming is empty, with "Next season's calendar isn't on F1 TV yet".
   - Reminders: none are scheduled, and old ones are removed.
   - The lamp and the widget show the same line.
   - Up next has no build-up, no last-year pick and no schedule card.
   - Which seasons are asked for: this year's; next year's too when this year has no weekend still to come; last year's in January when this year's is empty (as `loadWeekend` does).
   - Tests: Task 1 `nothingUpcomingAfterLastWeekend`, `planEmptyBetweenSeasons`, `seasonsToAskAtYearTurn`, `snapshotWithNoSessionGivesNil`; Task 4 `upNextWithoutNextWeekend`.
2. **A seek or rewind across a flag.**
   - No Lock Screen alert from a jump or a step back.
   - No second recap for the session.
   - No second Driver of the Day note for the race.
   - The board and ring simply show the flag at the new picture time.
   - Tests: Task 3 `noAlertOnSeekForward`, `noAlertStepBack`, `gateOncePerSession`; Task 4 `voteOncePerRace`; Task 2 `boardFollowsPictureTimeBackward`.
3. **A session that moves or vanishes, and notifications turned off.**
   - A moved session replaces its own reminder (same identifier).
   - A vanished session's reminder is removed.
   - Reminders off removes every `reminder.` request except the test one.
   - Denied permission schedules nothing and shows the "Notifications are off" line.
   - Tests: Task 1 `movedSessionKeepsIdentifier`, `vanishedSessionRemoved`, `offRemovesAll`, `testReminderSurvivesRefresh`; Task 5 step 2's denied path.
4. **The Live Activity can't run:** Live Activities off in iOS, a request that throws, an activity left over from a killed app, or the extension missing.
   - The controller stays idle with no retry loop.
   - Leftovers are ended at launch.
   - Nothing else in the app changes.
   - Tests: Task 3 `throttleTwoSeconds`, `throttleChangeOnly`; Task 8 step 2's checks.
5. **The race history missing, or a circuit with no drawing.**
   - The Atlas becomes "Races by Grand Prix", grouped from F1 TV's own videos.
   - A circuit with no drawing is a text row in its country's group.
   - The lamp shows no outline.
   - Then and Now is hidden.
   - Never a crash or an alert.
   - Tests: Task 4 `circuitWithoutDrawingIsListed`, `byGrandPrixWithoutIndex`, `searchFoldsDiacritics`; Task 7 step 1 with `history == nil`.

---

## DuoCore tasks

Run them in order: Task 1, then Task 2 (its settings read `ReminderPlan.leads`), then Task 3 (it uses Task 2's `SessionFlag` and `KitchenBoard.flag`). Task 4 needs Task 1 and beta.5's Task 4 (`RaceHistory`) on `main`; if beta.5's isn't there, stop and report BLOCKED. Task 4 may run beside Tasks 2 and 3.

### Task 1: Calendar, reminder plan, countdown and next sessions

**Files:**
- Create in `Packages/DuoCore/Sources/F1TV/`: `SeasonCalendar.swift`, `ReminderPlan.swift`, `Countdown.swift`, `NextSessions.swift`
- Test in `Packages/DuoCore/Tests/F1TVTests/`: `SeasonCalendarTests.swift`, `ReminderPlanTests.swift`, `CountdownTests.swift`, `NextSessionsTests.swift`

**Interfaces:**
- Consumes: `Meeting` (`key`, `round`, `name`, `place`, `start`, `end`), `WeekendContent.sessions`, `CatalogItem` (`contentId`, `title`, `start`, `isLive`, `isUpcoming(now:)`), `Parsers.calendar`, `Parsers.weekend`.
- Produces:
  - `NextSessions.swift`:
    - `public enum NextWeekends`:
      - `static let underWayTail: TimeInterval = 86_400`;
      - `static func pick(_ meetings: [Meeting], now: Date) -> (latest: Meeting?, underWay: Meeting?, next: Meeting?)`:
        - sorted by `start`;
        - `latest` is the last with `start <= now`;
        - `underWay` has `start <= now < end + underWayTail`;
        - `next` is the first with `start > now`;
      - `static func seasonsToAsk(now: Date, calendar: Calendar, thisYearHasUpcoming: Bool?) -> [Int]`:
        - `nil` (not asked yet) gives `[Y]`;
        - `false` gives `[Y, Y + 1]`;
        - `true` gives `[Y]`.
        - The app adds `Y − 1` for "latest" when Y's calendar is empty, as `loadWeekend` already does.
    - `public struct NextSession: Codable, Sendable, Hashable { contentId: Int; title: String; weekend: String; weekendKey: String; start: Date; raceStart: Date? }`
    - `public struct NextSessionsSnapshot: Codable, Sendable, Equatable`:
      - `savedAt: Date`, `sessions: [NextSession]` (sorted by start);
      - `static let defaultsKey = "nextSessions"`;
      - `static func make(weekends: [(Meeting, WeekendContent)], now: Date) -> NextSessionsSnapshot`: every session with a start after `now − 3 h`. `raceStart` is the start of that weekend's session titled "Race" (exactly, any case);
      - `func next(after now: Date) -> NextSession?`: the first with `start > now`, or one under way (`start <= now < start + 2 h`, shown as "Live now"); nil when none.
  - `SeasonCalendar.swift`:
    - `public struct CalendarMonth: Sendable, Equatable { title: String; meetings: [Meeting] }`: `title` is the full English month name of the meeting's start in the given zone ("November").
    - `public struct SeasonCalendar: Sendable, Equatable`:
      - `months: [CalendarMonth]`, `upcoming: [Meeting]`, `focusKey: String?`;
      - `static func build(_ meetings: [Meeting], now: Date, timeZone: TimeZone, current: Bool) -> SeasonCalendar`. `upcoming` holds the meetings whose `now < end + underWayTail`, but only when `current`. `focusKey` is `underWay ?? next`.
    - `public enum CalendarText`:
      - `when(_ date: Date, timeZone: TimeZone) -> String`: "Fri 21 Nov · 9:30 PM", in `en_US_POSIX` with a 12-hour clock, as `CatalogItem.sessionTime`;
      - `zoneLine(_ timeZone: TimeZone, at date: Date) -> String`: "Times in your time zone (GMT)", from `abbreviation(for:)`, else the identifier;
      - constants `title` ("Calendar"), `upcoming`, `yourTime`, `noNextSeason`.
  - `ReminderPlan.swift`:
    - `public struct ReminderSession: Sendable, Equatable { contentId: Int; title: String; weekend: String; weekendKey: String; start: Date }`
    - `public struct PlannedReminder: Sendable, Equatable { id: String; fireAt: Date; title: String; body: String; weekendKey: String; contentId: Int }`
    - `public enum ReminderPlan`:
      - statics `leads = [5, 15, 30, 60]`, `defaultLead = 15`, `prefix = "reminder."`, `testID = "reminder.test"`, `testDelay: TimeInterval = 60`;
      - `static func isMain(_ title: String) -> Bool`;
      - `static func sessions(underWay: (Meeting, WeekendContent)?, next: (Meeting, WeekendContent)?) -> [ReminderSession]`: each `content.sessions` item with a start; duplicates by content ID dropped;
      - `static func plan(_ sessions: [ReminderSession], on: Bool, mainOnly: Bool, leadMinutes: Int, now: Date) -> [PlannedReminder]`: empty when off; `fireAt = start − lead`;
      - `static func toRemove(pending: [String], planned: [PlannedReminder]) -> [String]`: pending ids with `prefix`, not planned, and not `testID`;
      - `static func test(now: Date, leadMinutes: Int) -> PlannedReminder`: the made-up "Test session" of "Apex DuoView", starting `now + 60 + lead × 60`, so it fires at `now + 60`. `weekendKey` "", `contentId` 0.
    - `public enum ReminderText`:
      - `title(session: String, leadMinutes: Int) -> String`;
      - `minutes(_ n: Int) -> String` ("15 minutes", for the "How early" picker);
      - constants `sessionReminders`, `mainOnly`, `howEarly`, `notificationsOff`, `footer`, `testSession`, `testWeekend`.
  - `Countdown.swift`:
    - `public enum CountdownReading: Sendable, Equatable { case counting(text: String, lights: Int), live }`
    - `public enum Countdown`:
      - `static func reading(to start: Date, now: Date) -> CountdownReading`;
      - `static func text(seconds: Int) -> String`;
      - `static func lights(seconds: Int) -> Int`;
      - `static let pretendLead: TimeInterval = 360`.
    - `public enum LampText`:
      - `next(_ session: String)` ("Next: Race");
      - `race(_ date: Date, timeZone: TimeZone)` ("Race Sun 22 Nov");
      - constants `title` ("Countdown Lamp"), `lightsOutIn`, `liveNow`, `watch`, `noNextSeason` (the same words as `CalendarText.noNextSeason`), `openApp` ("Open Apex DuoView to load the calendar").

- [ ] **Step 1: Write the failing tests:**
  - `SeasonCalendarTests`:
    - `monthsFromFixture`: `Parsers.calendar(calendar-2026)` gives months in calendar order, and every meeting is in exactly one.
    - `upcomingFromMidSeason`: `now` between two meetings: `upcoming` starts with the next one, and `focusKey` is its key.
    - `underWayIsFocus`: `now` = a meeting's start + 1 h, then its end + 23 h: the focus is that meeting both times; at end + 25 h it is the next.
    - `nothingUpcomingAfterLastWeekend`: `now` = the last meeting's end + 2 days gives `upcoming` empty and `focusKey` nil.
    - `pastSeasonHasNoUpcoming` (`current: false`).
    - `dayFollowsTimeZone`: a session at 2026-11-22T06:00Z reads "Sat 21 Nov · 10:00 PM" in `America/Los_Angeles` and "Sun 22 Nov · 6:00 AM" in `Europe/London`.
    - `monthFollowsTimeZone`: a meeting starting 2026-11-01T02:00Z is "October" in `America/Los_Angeles` and "November" in `Asia/Tokyo`.
    - `zoneLine`: London in November reads "Times in your time zone (GMT)".
  - `ReminderPlanTests`:
    - `mainOnlyRule`: "Race", "Sprint Qualifying", "Qualifying", "Sprint" are main; "Practice 1" isn't; "race" lower case is.
    - `leadAndStillAhead`: lead 15, a session starting 20 min ahead is kept with `fireAt = start − 15 min`; one starting 10 min ahead is dropped.
    - `offPlansNothing`.
    - `scopeIsUnderWayAndNext`: from `weekend-saopaulo`, as both weekends with a duplicate session, gives each session once.
    - `titleFollowsLead`: lead 30 gives "Qualifying starts in 30 minutes", with body = the weekend name.
    - `movedSessionKeepsIdentifier`: the same content ID at a new time gives the same `id` and the new `fireAt`.
    - `vanishedSessionRemoved`: `toRemove(pending: ["reminder.1", "reminder.2", "other"], planned: [id 1])` is `["reminder.2"]`.
    - `offRemovesAll`: with an empty plan, every `reminder.` id goes.
    - `testReminderSurvivesRefresh`: `reminder.test` is never in `toRemove`.
    - `testReminderFiresInAMinute`: `fireAt == now + 60` and the title is "Test session starts in 15 minutes".
    - `planEmptyBetweenSeasons`: no under-way and no next weekend gives an empty plan.
    - `reminderTexts`: every constant, exact.
  - `CountdownTests`:
    - `textScales`: 2 d 4 h 10 s → "2 d 4 h"; 15 129 s → "4:12:09"; 300 s → "0:05:00"; 86 399 s → "23:59:59"; 86 400 s → "1 d 0 h".
    - `lightsOneAMinute`: 301 s → 0; 300 → 1; 241 → 1; 240 → 2; 180 → 3; 120 → 4; 60 → 5; 1 → 5.
    - `liveAtStart`: 0 s and −5 s give `.live`.
    - `lampTexts`: "Next: Race", "Race Sun 22 Nov" (`America/Sao_Paulo`, 2026-11-22T17:00Z), and each constant.
  - `NextSessionsTests`:
    - `pickLatestUnderWayNext`, as the Interfaces say.
    - `seasonsToAskAtYearTurn`: `nil` gives `[2026]`; `false` gives `[2026, 2027]`; `true` gives `[2026]`.
    - `snapshotRoundTrip`: it encodes and decodes equal, and `raceStart` is the Race's start, not the Sprint's.
    - `snapshotWithNoSessionGivesNil`.
    - `snapshotKeepsSessionUnderWay`: at start + 1 h, `next(after:)` is still that session; at + 2 h 1 s it is the next one.
- [ ] **Step 2: Run the tests.** `cd Packages/DuoCore && /opt/swift/usr/bin/swift test -j 2 --filter "SeasonCalendar|ReminderPlan|Countdown|NextSessions"`. Expected: FAIL (types missing).
- [ ] **Step 3: Implement** the four files as the Interfaces say. Dates are formatted with `Date.VerbatimFormatStyle` in `en_US_POSIX`, with the zone passed in, as `CatalogItem.sessionTime` does (no shared formatter).
- [ ] **Step 4: Run all tests.** Expected: PASS, 0 warnings.
- [ ] **Step 5: Commit** "Calendar, reminder plan, countdown and next sessions".

### Task 2: Beta.6 settings and the Kitchen Board

**Files:**
- Create: `Packages/DuoCore/Sources/Multiview/BetweenRacesSettings.swift`, `Packages/DuoCore/Sources/LiveTiming/KitchenBoard.swift`
- Test: `Packages/DuoCore/Tests/MultiviewTests/BetweenRacesSettingsTests.swift`, `Packages/DuoCore/Tests/LiveTimingTests/KitchenBoardTests.swift`

**Interfaces:**
- Consumes:
  - `KeyValueStore`, and `CompanionSettings`' locking and corrupt-value rules;
  - `Tower.rows(at:session:favourite:)` (`TowerRow`: `number`, `tla`, `teamColour`, `position`, `gap`, `tyre`);
  - `TrackFlags.at(_:)` (`FlagState.status`: `TrackStatusKind`);
  - `SessionStatusTimeline` (`status(at:)`, `started`, `changes`);
  - `HeaderTimeline.at(_:)` (`lap`, `totalLaps`, `clockRemaining`);
  - `TimingTimeline.sessionPart(at:)`;
  - `TimingSessionInfo.isRace`, `isQualifying`;
  - `PictureClock`; `ReminderPlan.defaultLead`.
- Produces:
  - `public final class BetweenRacesSettings: @unchecked Sendable` over `any KeyValueStore`, with keys prefixed `between.`. It stores:
    - `remindersOn` (false), `remindersMainOnly` (false), `reminderLead: Int` (15; anything not in `ReminderPlan.leads` reads 15);
    - `tvDelaySeconds: Int?` (nil until nudged), `tvDelayMeasured: Int?`, `keepScreenOn` (true);
    - `recapAfterFlag` (true), `recapShown(sessionKey: String) -> Bool`, `setRecapShown(sessionKey:)` (an index key keeps the last 50);
    - `islandOn` (true), `islandAlerts` (true);
    - `voteReminder` (true), `voteAskedFor: Int?`, `voteSeen` (false);
    - `atlasCircuit: String?`, `atlasShowResults` (false).
  - `KitchenBoard.swift`:
    - `public enum SessionFlag`: `static func time(_ session: LoadedSession) -> UTCms?`. Whole session, for its shape:
      - races and sprints: the first non-snapshot "Finished" after `sessionStatus.started`;
      - qualifying: the first "Finished" at which `timing.sessionPart(at:) == 3`, else nil;
      - otherwise the first "Finished".
    - `public enum BoardFlag: String, Sendable, Equatable, Codable { case green, yellow, safetyCar, vsc, red, chequered }`:
      - `var word: String`: the spec's six words;
      - `var colour: BoardColour`.
    - `public enum BoardColour: Sendable, Equatable { case black, yellow, red }`:
      - `var hex: String?`: "#FFD60A" or "#FF3B30", nil for black;
      - `var darkType: Bool`.
    - `public struct BoardRow: Sendable, Equatable { position: Int?; number: String; tla: String; teamColour: String; gap: String; tyre: Character?; isYou: Bool }`
    - `public struct BoardState: Sendable, Equatable { rows: [BoardRow]; flag: BoardFlag; lapLine: String?; clockLine: String?; leader: BoardRow?; you: BoardRow?; dimmed: Bool }`
    - `public enum KitchenBoard`:
      - statics `topRows = 10`, `sleepAfterFlagMs: Int64 = 600_000`;
      - `static func flag(at t: UTCms, session: LoadedSession) -> BoardFlag`:
        - red when `TrackStatusKind.red`;
        - else chequered while the session status at `t` is "Finished", "Finalised" or "Ends";
        - else from the track status: clear is green; yellow is yellow; safety car and "safety car in this lap" are safety car; VSC and "VSC ending" are VSC;
      - `static func state(at t: UTCms, session: LoadedSession, favourite: String?) -> BoardState`:
        - `lapLine` is `BoardText.lap` for races with a lap, else nil;
        - `clockLine` is `BoardText.clock` from `clockRemaining` outside races;
        - `dimmed` once `t ≥ SessionFlag.time + sleepAfterFlagMs`.
    - `public enum BoardClock`:
      - statics `defaultDelay = 30`, `maxDelay = 600`, `steps = [-5, -1, 1, 5]`;
      - `static func startingDelay(saved: Int?, measured: Int?) -> Int`;
      - `static func step(_ delay: Int, by: Int) -> Int`: clamped to 0…600;
      - `static func programDate(now: Date, delaySeconds: Int, offsetMs: Int64) -> Date`: the date that, through `PictureClock(offsetMs:)`, gives picture time `now − delay`;
      - `static func measuredDelay(now: Date, pictureTime: UTCms) -> Int`: whole seconds, never negative.
    - `public enum BoardText`:
      - `lap(_ n: Int, total: Int?) -> String` ("LAP 23/71", "LAP 23");
      - `clock(seconds: Int) -> String` ("12:34", "1:02:03");
      - `behind(seconds: Int) -> String` ("Timing 30 s behind live");
      - constants `title`, `matchMyTV`, `close`, `noLiveSession`, `keepScreenOn`, `reset`.

- [ ] **Step 1: Write the failing tests:**
  - `BetweenRacesSettingsTests`: `defaults`, `roundTrip`, `leadOutsideChoicesReads15`, `corruptFallsBack`, `recapShownKeepsFifty`, `delayResetToNil`.
  - `KitchenBoardTests`:
    - `raceYellowsTurnBoardYellow` (flags built from `sp26-race-long` TrackStatus and race control, as `CompanionEventsTests` builds them): 1 ms after each TrackStatus line with Status 2, 4, 6 or 7, `flag(...).colour == .yellow` (unless a red flag covers it). After the following Status 1 line, the colour is `.black` (green, or chequered once the session has finished).
    - `qualiRedFlagsTurnBoardRed` (`sp26-quali-long`): for each `flags.spans` red span, the flag is `.red` 1 ms after its start, and not red 1 ms after its end. Report the span count (the spec expects two).
    - `chequeredAfterFinished`: a session status "Finished" gives `.chequered`, and a red flag beats it.
    - `rowsTopTenThenYou`: synthetic 12 cars, your driver P12: 11 rows, the last with `isYou`; your driver P4: 10 rows.
    - `lapLineRaceOnly`: "LAP 23/71" in a race; nil plus a `clockLine` in qualifying.
    - `dimsTenMinutesAfterFlag`: not dimmed at flag + 599 999; dimmed at + 600 000.
    - `sessionFlagRaceQualiPractice`: synthetic statuses for each type; qualifying without part data gives nil.
    - `boardFollowsPictureTimeBackward`: the state at a time before a red flag, asked after one at a time inside it, is not red.
    - `programDateGivesPictureTime`: `PictureClock(offsetMs: -7000).time(programDate: programDate(now:delaySeconds: 30, offsetMs: -7000), …).t == now − 30 000`.
    - `delayStepsClamp`: 2 − 5 → 0; 598 + 5 → 600.
    - `startingDelayOrder`: saved beats measured, which beats 30.
    - `boardTexts`: every string, exact.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run all tests.** Expected: PASS, 0 warnings.
- [ ] **Step 5: Commit** "Kitchen Board: rows, flag colours, TV delay and sleep rule; beta.6 settings".

### Task 3: Recap script and the Flag Ring state

**Files:**
- Create: `Packages/DuoCore/Sources/LiveTiming/Recap.swift`, `Packages/DuoCore/Sources/LiveTiming/FlagRing.swift`
- Test: `Packages/DuoCore/Tests/LiveTimingTests/RecapTests.swift`, `Packages/DuoCore/Tests/LiveTimingTests/FlagRingTests.swift`

**Interfaces:**
- Consumes:
  - `SessionFlag.time`, `KitchenBoard.flag(at:session:)`, `BoardFlag.word` (Task 2);
  - `Tower.rows`, `TimingTimeline.state(of:at:)`;
  - `RaceEvents.list(until:session:)` (`.pit`, `.fastestLap`, `.safetyCar`, `.vsc`, `.red`, `.lightsOut`, `.chequered`, `lap`);
  - `StintTimeline.at(_:)`, `HeaderTimeline.at(_:)`, `RadioClips.visible(at:driver:)`, `LoadedSession.drivers`.
- Produces:
  - `Recap.swift`:
    - `public struct RecapPlace: Sendable, Equatable { position: Int; number: String; tla: String; teamColour: String }`
    - `public struct RecapDriver: Sendable, Equatable { number: String; tla: String; start: Int?; finish: Int?; stops: Int; compounds: [String]; bestLapMs: Int? }`
    - `public enum RecapBeat: Sendable, Equatable { case lightsOut, safetyCar(lap: Int?), vsc(lap: Int?), red(lap: Int?), chequered(lap: Int?) }`
    - `public enum RecapCard: Sendable, Equatable`, with these cases:
      - `podium(top: [RecapPlace], rest: [RecapPlace], qualifying: Bool)`;
      - `driver(RecapDriver)`;
      - `fastestLap(RecapPlace, lapMs: Int, lap: Int?)`;
      - `biggestGain(RecapPlace, from: Int, to: Int)`;
      - `story([RecapBeat])`;
      - `radio(clip: RadioClip, tla: String)`.
    - `public enum Recap`:
      - statics `cardSeconds = 10.0`, `restTo = 10`;
      - `static func eligible(_ session: LoadedSession) -> Bool`: races, sprints and qualifying;
      - `static func flagPassed(at t: UTCms, session: LoadedSession) -> Bool`;
      - `static func script(at t: UTCms, session: LoadedSession, favourite: String?, hasTranscript: (RadioClip) -> Bool) -> [RecapCard]`. It is empty unless the flag has passed, and builds the cards in the spec's order:
        - podium: positions at the flag; `rest` is P4–P10;
        - driver: skipped with no favourite. `start` is the position at lights out (`sessionStatus.started`); `stops` counts `.pit` events of that car from lights out to the flag; `compounds` come from the stints at the flag; `bestLapMs` from timing;
        - fastest lap: the last `.fastestLap` at or before the flag, with that car's `bestLapMs`. Skipped without one;
        - biggest gain: the largest `start − finish` among cars not retired or stopped at the flag. Ties go to the better finish. Skipped when no one gained;
        - story: lights out, each safety car, VSC and red span starting before the flag, then the chequered flag, with laps from `RaceEvents`;
        - radio: the winner's last clip in (flag, t] for which `hasTranscript` is true; skipped otherwise.
        - Qualifying keeps only podium (`qualifying: true`, with the top ten), fastest lap, story and radio.
    - `public struct RecapGate: Sendable`:
      - `static let waitSeconds: TimeInterval = 1_800`;
      - `init()`;
      - `mutating func step(closed: Bool, foreground: Bool, flagPassed: Bool, eligible: Bool, now: Date) -> Bool`: true means play now. It plays on a step from open to closed after the flag while in the foreground. In the background it marks the recap pending, which plays at the next closed, foreground step within 30 min. Opening the phone, `eligible == false` (switched off, or already shown) or the wait running out clears it.
    - `public enum RecapText`:
      - `driverTitle(tla:)` ("HAM's race");
      - `places(start:finish:)` ("P8 → P3");
      - `stops(_ n: Int)` ("2 stops", "1 stop");
      - constants `title`, `podium`, `topTen`, `fastestLap`, `mostPlacesGained`, `teamRadio`, `swipeToSkip`, `setting` ("Recap after the flag").
  - `FlagRing.swift`:
    - `public enum RingColour: String, Codable, Sendable, Hashable { case green, yellow, red, chequered }`
    - `public struct FlagRingState: Codable, Sendable, Hashable`:
      - fields: `ring: RingColour`, `ringLabel: String?` ("SC" or "VSC"), `flagWord: String`, `number: String`, `tla: String`, `isYou: Bool`, `position: Int?`, `lap: Int?`, `totalLaps: Int?`, `session: String`, `ahead: String?`, `behind: String?`, `paused: Bool`;
      - `var key: [String]`: the ring, its label, the lap, the position and `paused`. Only these trigger a push.
    - `public enum FlagRing`:
      - `static func state(at t: UTCms, session: LoadedSession, favourite: String?, paused: Bool) -> FlagRingState?`:
        - nil without a tower;
        - the ring comes from `KitchenBoard.flag`: green; yellow for yellow, SC and VSC; red; white for chequered;
        - the car is your driver's, else the leader;
        - `ahead` and `behind` use the tower's interval strings: "{interval} to {CODE}";
      - `static func shouldEnd(at t: UTCms, session: LoadedSession) -> Bool`: `t ≥ SessionFlag.time + 600_000`.
    - `public struct IslandThrottle: Sendable`:
      - `static let minInterval: TimeInterval = 2`;
      - `init()`;
      - `mutating func offer(_ s: FlagRingState, now: TimeInterval) -> FlagRingState?`: it returns a state to push when `key` changed since the last push and 2 s have passed. A change offered too early is kept, and returned by the first call 2 s after the last push.
    - `public enum IslandAlert`: `static func text(previous: FlagRingState?, current: FlagRingState, previousT: UTCms?, t: UTCms) -> String?`:
      - "Red flag · Lap 12" or "Safety car · Lap 12" on a step into red, or into yellow with label "SC";
      - "Red flag" or "Safety car" with no lap;
      - nil otherwise, and nil unless `0 ≤ t − previousT ≤ 10_000`.
    - `public enum IslandText`:
      - `lap(_:total:)` ("Lap 23/71");
      - `compactTrailing(_ s: FlagRingState) -> String`: "P4" when `isYou` and a position, else "L23/71", else "P{n}";
      - `position(_:)` ("P4");
      - `paused` ("Paused");
      - `settingShow`, `settingAlerts`, `footer`.

- [ ] **Step 1: Write the failing tests:**
  - `RecapTests`:
    - Fixture: `sp26-race-long`, loaded with beta.5 Task 5's long-race loader. Read its name at execution. If it is private to `PredictionsTests`, move it to `RaceFixture` as `RaceFixture.raceLong()` without changing it.
      - `podiumAtTheFlag`: the top three are the cars in P1–P3 by `TimingTimeline.state(of:at: flag)`, and `rest` holds P4–P10.
      - `storyMatchesSpans`: it starts `.lightsOut` and ends `.chequered`; between them, one beat per `flags.spans` entry starting before the flag, in order.
      - `noScriptBeforeFlag`: at flag − 1 ms the script is empty.
      - `biggestGainFromGrid`: the car and its `from` and `to` match `state(of:at: lightsOut).position` and the position at the flag. Report the car.
      - `radioNeedsTranscript`: with `hasTranscript` false the radio card is absent; with it true, the clip is the winner's last clip after the flag and at or before `t`.
    - Synthetic:
      - `driverCardSkippedWithoutDriver`;
      - `fastestLapSkippedWithoutOne`;
      - `driverStopsAndPlaces` ("P8 → P3", "2 stops");
      - `qualifyingHasFourKinds`;
      - `practiceNotEligible`.
    - Gate:
      - `gatePlaysOnCloseAfterFlag`;
      - `gateNotBeforeFlag`;
      - `gateNotWhenAlreadyClosedAtFlag`: the phone was closed before the flag, so no transition, so no play;
      - `gateWaitsInBackground`: closed while in the background, then foreground at +29 min, plays;
      - `gateExpiresAfter30Minutes` (+30 min 1 s, no play);
      - `gateOpeningClearsPending`;
      - `gateOncePerSession` (`eligible: false` never plays).
    - `recapTexts`: every string, exact.
  - `FlagRingTests`:
    - `ringFollowsBoardFlag` (synthetic statuses 1, 2, 4, 6, 5 and Finished): green; yellow; yellow "SC"; yellow "VSC"; red; chequered.
    - `yourDriverElseLeader`.
    - `aheadBehindFromIntervals`.
    - `throttleTwoSeconds`: two changes 0.5 s apart give one push now and the second at +2 s.
    - `throttleChangeOnly`: a change in `ahead` alone gives no push.
    - `alertIntoRedAndSC`: a step into red at lap 12 reads "Red flag · Lap 12"; into SC "Safety car · Lap 12"; into VSC gives nil.
    - `noAlertOnSeekForward` (+11 s), `noAlertStepBack` (−1 s).
    - `alertWithoutLap` ("Red flag").
    - `endsTenMinutesAfterFlag`.
    - `stateRoundTripsCodable`.
    - `islandTexts`.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** `script` must not read past `t`. `IslandAlert` only compares the two states and times it is given.
- [ ] **Step 4: Run all tests.** Expected: PASS, 0 warnings.
- [ ] **Step 5: Commit** "Recap script and gate; Flag Ring state, throttle and alerts".

### Task 4: Up next, Driver of the Day and the Atlas

**Files:**
- Create in `Packages/DuoCore/Sources/LiveTiming/`: `UpNext.swift`, `DriverOfTheDay.swift`, `Atlas.swift`
- Test in `Packages/DuoCore/Tests/LiveTimingTests/`: `UpNextTests.swift`, `DriverOfTheDayTests.swift`, `AtlasTests.swift`

**Interfaces:**
- Consumes:
  - `CatalogItem`, `Meeting`, `WeekendContent`, `HomePage.featured`;
  - `WatchBookmark` (`contentId`, `live`, `savedAt`);
  - `NextWeekends` (Task 1);
  - beta.5's `RaceHistory` (`circuits`, `races(at:)`, `layout(_:)`, `firstSeason`), `HistoryCircuit`, `HistoryRace`, `HistoryLayout`, `ClassicMatch.video(for:in:circuitKey:)`, `ClassicText.racesAt`;
  - `TimingSessionInfo` (`isRace`, `name`).
- Produces:
  - `UpNext.swift`:
    - `public struct UpNextInput: Sendable`:
      - fields: `now: Date`, `liveNow: [CatalogItem]`, `featured: [CatalogItem]`, `latest: Meeting?`, `latestContent: WeekendContent?`, `next: Meeting?`, `nextContent: WeekendContent?`, `nextIsUnderWay: Bool`, `lastYearRaces: [CatalogItem]`, `bookmarks: [WatchBookmark]`, `archive: [CatalogItem]`, `finished: Set<Int>`, `watched: Set<Int>`, `timeZone: TimeZone`;
      - a memberwise `public init`.
    - `public enum UpNextPick: Sendable, Equatable { case item(reason: String, CatalogItem), weekend(reason: String, Meeting), resume(reason: String, WatchBookmark) }`, with `var reason: String`.
    - `public enum UpNext`: statics `maxPicks = 7`, `missedWindow: TimeInterval = 172_800`, `buildUpWindow: TimeInterval = 604_800`, `resumeWindow: TimeInterval = 259_200`; `static func picks(_ input: UpNextInput) -> [UpNextPick]`.
    - `public enum UpNextText`: `title` ("Up next") and the reasons as functions and constants.
  - `DriverOfTheDay.swift`:
    - `public enum DriverOfTheDay`:
      - statics `lapsToGo = 6`, `openAfterFlag: TimeInterval = 900`, `url = URL(string: "https://www.formula1.com/en/page/vote")!`;
      - `static func isGrandPrix(_ info: TimingSessionInfo) -> Bool`;
      - `static func shouldOffer(isLive: Bool, isGrandPrix: Bool, lap: Int?, totalLaps: Int?, flagAt: UTCms?, pictureTime: UTCms, now: Date, settingOn: Bool, noteOpen: Bool, askedFor: Int?, contentId: Int) -> Bool`. Here `flagAt` counts only once `pictureTime ≥ flagAt`.
    - `public enum VoteText`: `note` ("Driver of the Day — vote on F1's site"), `title`, `subtitle` ("Vote on F1's site"), `vote`, `notNow`, `dontAskAgain`, `setting`.
  - `Atlas.swift`:
    - `public struct AtlasCircuit: Sendable, Equatable, Identifiable { circuit: HistoryCircuit; raceCount: Int; drawing: HistoryLayout? }`: `id` is the circuit's id; `drawing` is the layout of its newest race.
    - `public struct AtlasCountry: Sendable, Equatable, Identifiable { name: String; circuits: [AtlasCircuit] }`
    - `public struct AtlasRow: Sendable, Equatable, Identifiable { race: HistoryRace; layout: HistoryLayout?; video: CatalogItem?; thenAndNowWith: CatalogItem? }`
    - `public enum Atlas`:
      - `static func countries(_ history: RaceHistory, query: String, today: Date) -> [AtlasCountry]`: countries A–Z and circuits A–Z by name. Only circuits with at least one race since `firstSeason` and on or before `today` are kept. `query` matches the folded name, fullName, place or country (case and diacritics ignored); an empty query matches all;
      - `static func races(at circuitId: String, history: RaceHistory, today: Date) -> [HistoryRace]`: newest first, `date ≤ today`;
      - `static func rows(_ races: [HistoryRace], history: RaceHistory, videos: [Int: [CatalogItem]]) -> [AtlasRow]`, where `videos` maps a season to its F1 TV items. `video` comes from `ClassicMatch.video(for:in:circuitKey: nil)`. `thenAndNowWith` is the video of the nearest newer race in `races` that has one, for rows that have a video;
      - `static func byGrandPrix(_ items: [CatalogItem]) -> [(grandPrix: String, items: [CatalogItem])]`: the fallback. Items are grouped by `meeting` (else the title without a leading year and space), groups A–Z, items newest first by `year`.
    - `public enum AtlasText`: `racesSince(_ n: Int)` ("12 races since 1981", "1 race since 1981"); constants `title`, `pickCircuit`, `watch`, `noVideo`, `showResults`, `byGrandPrix`, `thenAndNow`.
- Up next's order is not determined by the signatures. Build it like this (Android's `suggestions`, ported):

```swift
// fresh(i): !i.isUpcoming(now) && !finished.contains(i.contentId) && i.pageId == nil && i.contentId > 0
// add(reason, i): if fresh(i) and i.contentId not used → append .item, mark used
// 1. every liveNow item with contentId > 0, not used: .item("Live now") — even if finished
// 2. featured, in order: add("Featured on F1 TV")
// 3. latest session = latestContent.sessions where !isUpcoming(now) && !isLive, max by start
//    if !watched.contains(id): add(now − start < 2 days ? "In case you missed it" : "Catch up", it)
//    else stage = title.lowercased(); rank(v) over "\(v.title) \(v.genre)".lowercased():
//      "post-\(stage)" and "show" → 0; "post-\(stage)" → 1; "\(stage) in 30" or "\(stage) highlights" → 2; else excluded
//      reason = stage contains "qualifying" ? "After \(stage)" : "After the \(stage)"
//      latestContent.videos ranked, stable by rank: add(reason, v)
// 4. if next != nil && next.start − now < 7 days:
//      nextContent.videos: add("Before the \(next.name)")
//      first lastYearRaces item with meeting == next.name: add("Last year in \(next.place)")
// 5. schedule card (always appended, not via add):
//      nextIsUnderWay and a session in nextContent with start > now (the first) →
//        .weekend("Next: \(s.title) · \(s.subtitle(now:, calendar: zone))", next)
//      else → .weekend("Next race weekend · \(MMM d of start) to \(MMM d of end)", next)
// 6. first bookmark with !live && now − savedAt < 3 days && id not used: .resume("Pick up where you left off")
// 7. archive.filter(fresh) non-empty: add("From the archive", a[Int(now / 86_400) % a.count])
// cap: if the schedule card's index >= 7 → first 6 + the card; else first 7
```

- [ ] **Step 1: Write the failing tests:**
  - `UpNextTests` (synthetic items, plus `home.json`'s featured and `archive-races.json` through `Parsers`):
    - `liveFirstEvenIfFinished`;
    - `featuredInOrder`;
    - `missedUnderTwoDaysElseCatchUp`;
    - `afterTheRaceRanked`: "Post-Race Show" before "Post-Race Press Conference" before "Race Highlights";
    - `afterQualifyingWording`;
    - `buildUpOnlyWithinSevenDays`;
    - `lastYearMatchedByMeeting`;
    - `scheduleCardUnderWayAndBefore` (a `LIVE_EVENT` session gives "Next: Race · Sun, Nov 22 · 2:00 PM" in `America/Sao_Paulo`; "Next race weekend · Nov 20 to Nov 22");
    - `resumeUnderThreeDays`;
    - `archiveRotatesDaily`;
    - `finishedAndUpcomingLeftOut`;
    - `capKeepsScheduleCard`: nine candidates give seven, the last being the schedule card;
    - `upNextWithoutNextWeekend` (no build-up, last year or schedule card);
    - `upNextTexts`.
  - `DriverOfTheDayTests`:
    - `sixLapsToGo`: lap 66 of 71 gives true; lap 65 gives false (7 to go);
    - `notSprintNotReplayNotOff`;
    - `afterFlagWithinFifteen` (true at +14 min, false at +16 min);
    - `flagNotReachedInPicture`: a `flagAt` later than picture time counts as no flag;
    - `voteOncePerRace` (`askedFor == contentId` gives false);
    - `notWhileOpen`;
    - `voteTexts`.
  - `AtlasTests` (beta.5's `race-history-sample.json`: Interlagos, Monaco, Silverstone):
    - `countriesSortedWithCounts`: three countries; Interlagos's count equals `races(at: "interlagos")` with `date ≤ today`;
    - `searchFoldsDiacritics`: "sao" finds Interlagos (São Paulo), and "BRAZIL" too;
    - `racesNewestFirstNotFuture`: a race dated after `today` is left out;
    - `circuitWithoutDrawingIsListed`: a sample copy with Monaco's layouts removed keeps Monaco with `drawing == nil`;
    - `rowsMatchVideosBySeason`: the 1991 Brazilian GP item matches; a season without items gives `video == nil`;
    - `thenAndNowPointsNewer`;
    - `byGrandPrixWithoutIndex`;
    - `atlasTexts`.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** `UpNext.picks` follows the sketch. `shouldOffer` reads only its arguments.
- [ ] **Step 4: Run all tests.** Expected: PASS, 0 warnings.
- [ ] **Step 5: Commit** "Up next, Driver of the Day and the Atlas: logic and words".

---

## App tasks (one build each; checked by `swiftc -parse` and a read)

Each app build ends with these shared steps:
- `/opt/swift/usr/bin/swiftc -parse` on every new or changed file;
- `grep` the changed files for `print(`, "token", "license", "licence", "bundleIdentifier", "DuoAppGroup" and "URL(" in log or error strings. None may carry a signed or licence URL, a bundle ID or the group ID;
- the version bump, a CHANGELOG build section with its "Untested — check later" list, and a commit for that.

### Task 5: App, build 28 — Calendar and reminders

**Files:**
- Create in `DuoApp/Calendar/`: `CalendarService.swift`, `ReminderService.swift`, `CalendarView.swift`, `RemindersSheet.swift`, `CalendarSettingsSection.swift`.
- Modify:
  - `DuoApp/Support/AppModel.swift`: owns `BetweenRacesSettings`, `CalendarService` and `ReminderService`; `func openFromReminder(weekendKey: String, contentId: Int)`;
  - `DuoApp/DuoApp.swift`: refresh the calendar on `.active`;
  - `DuoApp/Rooms/RoomContext.swift`: `Route.calendar(focus: String?)`, and its destination;
  - `DuoApp/Rooms/RaceWeekendRoom.swift`: a `path: [Route]` for its `NavigationStack`; a "Calendar" bell button in the top bar;
  - `DuoApp/Rooms/RootView.swift`: a `TabView` selection, so a reminder tap shows Race Weekend;
  - `DuoApp/Support/SettingsView.swift`: the "Calendar" section and Debug's "Test reminder in 1 minute";
  - `Config/Version.xcconfig`, `CHANGELOG.md`, `README.md`.

**Interfaces:**
- Consumes: Task 1 (all); Task 2 (`BetweenRacesSettings`); `Catalogue.calendar(season:)`, `weekend(_:)`, `liveNow()`; `UserDefaultsStore`; `SeasonView(season:context:)`; `WeekendView(meeting:context:)`.
- Produces:
  - `@MainActor @Observable final class CalendarService`:
    - `init(catalogue: Catalogue)`;
    - `private(set) var meetings: [Int: [Meeting]]`: by season, loaded on demand;
    - `private(set) var underWay: (Meeting, WeekendContent)?`, `private(set) var next: (Meeting, WeekendContent)?`, `private(set) var latest: (Meeting, WeekendContent)?`;
    - `private(set) var snapshot: NextSessionsSnapshot?`;
    - `private(set) var loadedOnce: Bool`;
    - `var onRefresh: (@MainActor () -> Void)?`: later tasks hang the reminder sync and the widget writer here;
    - `func refresh() async`: the seasons from `NextWeekends.seasonsToAsk`, then `pick`, then `weekend(_:)` for the weekend under way, the next and the latest, then `snapshot`, then `onRefresh`. A failed refresh keeps what it had;
    - `func season(_ year: Int) async -> [Meeting]?`.
  - `@MainActor final class ReminderService: NSObject, UNUserNotificationCenterDelegate`:
    - `init(settings: BetweenRacesSettings)`;
    - `var onOpen: (@MainActor (_ weekendKey: String, _ contentId: Int) -> Void)?`;
    - `func authorization() async -> UNAuthorizationStatus`;
    - `func turnOn() async -> Bool`: asks permission now, never at launch;
    - `func sync(_ calendar: CalendarService, now: Date) async`: plans with `ReminderPlan`. It removes `toRemove`, then adds each planned request: id `id`, title, body, sound default, `userInfo` `["weekendKey": key, "contentId": id]`, and a calendar-date trigger;
    - `func scheduleTest(now: Date) async`;
    - `nonisolated` async delegate methods: `didReceive` reads the two `userInfo` values as a `String` and an `Int`, then calls `onOpen` on the main actor; `willPresent` returns `[.banner, .sound]`.
  - `AppModel.openFromReminder`: selects Race Weekend. If `contentId` is in `liveNow()`, it pushes `.detail(thatItem)`; else it pushes `.calendar(focus: weekendKey)` ("" opens the Calendar unfocused).
    - `AppModel` publishes `var pendingRoute: Route?` and `var selectedTab: RoomTab` (`enum RoomTab { raceWeekend, paddock, archive }`).
    - `RaceWeekendRoom` consumes `pendingRoute` into its `path`.
- Views:
  - `CalendarView(context:focus:)`:
    - a season picker, this year back to 1981;
    - this season: "Upcoming" first, opened scrolled to it (`ScrollViewReader`). The focus weekend is marked and lists its sessions in your time: `CalendarText.when` and the title, then the months;
    - past seasons from 2018: the months;
    - before 2018: `SeasonView(season:context:)`'s content;
    - a "Your time" header with `CalendarText.zoneLine`;
    - `CalendarText.noNextSeason` when this season has no Upcoming;
    - tapping a weekend pushes `.weekend(meeting)`;
    - in book and flat (`fold.posture`), the month list on the left screen and the focused weekend's sessions on the right, split at `fold.foldFrame`;
    - it re-reads `TimeZone.current` on `.NSSystemTimeZoneDidChange` and when the app comes to the front.
  - `RemindersSheet` (the bell): "Session reminders" (off), "Only qualifying, sprints and races", "How early" (5, 15, 30, 60 as `ReminderText.minutes`), and the footer.
    - Turning on calls `turnOn()`. If refused, the switch goes back off, and the sheet shows `ReminderText.notificationsOff`.
  - `CalendarSettingsSection` repeats the three settings.

- [ ] **Step 1: `CalendarService`**, the settings store and its wiring in `AppModel`. Refresh when the app becomes `.active` and when the Calendar opens. `swiftc -parse`. Commit "Calendar service: the weekends under way and next, refreshed on opening".
- [ ] **Step 2: `ReminderService`.**
  - Set it as `UNUserNotificationCenter.current().delegate` in `AppModel.init`, where `ReminderService` is created (the model is created at launch, before any notification is handed over).
  - Hang `sync` on `CalendarService.onRefresh`.
  - Check the denied path by reading: `authorization() == .denied` schedules nothing and sets the line.
  - `swiftc -parse`. Commit "Reminders: local notifications for the sessions you chose".
- [ ] **Step 3: Views and routing:** `CalendarView`, `RemindersSheet`, the bell, `Route.calendar`, the tab selection, `openFromReminder`. `swiftc -parse`. Commit "Calendar: the season by month in your time, Upcoming first, and the bell".
- [ ] **Step 4: Settings:** the "Calendar" section and Debug's "Test reminder in 1 minute" (`scheduleTest`). `swiftc -parse`. Commit "Settings: session reminders, and a test reminder in Debug".
- [ ] **Step 5: Build 28.**
  - `Config/Version.xcconfig`: `BETA_LABEL = beta.6`, `CURRENT_PROJECT_VERSION = 28`.
  - CHANGELOG: `## v1.0-beta.6 — Between races (not released yet)` and the build 28 section. Its untested list:
    - the zero-warnings build (`xcodegen generate`; the new folder `DuoApp/Calendar`);
    - exit-test step 1 with the Debug reminder: the reminder fires while locked, and a tap opens the Calendar;
    - a real reminder at the next session F1 TV lists (O3);
    - the time-zone change in the simulator;
    - the permission prompt only on turning reminders on;
    - the pending-notification limit (O5).
  - README Status: "v1.0-beta.6 — Between races is being built".
  - Commit "Build 28: Calendar and reminders".

### Task 6: App, build 29 — Kitchen Board and Countdown Lamp

**Files:**
- Create in `DuoApp/Standing/`: `StandingController.swift`, `StandingCover.swift`, `KitchenBoardView.swift`, `CountdownLampView.swift`, `ScreenProbe.swift`, `StandingSettingsSection.swift`.
- Modify:
  - `DuoApp/Timing/TimingController.swift`: `func setExtraReader(_ name: String, _ reading: Bool)`, so a reader keeps the tick and the live rebuild going (`needsTicking`); `var liveDelaySeconds: Int?`;
  - `DuoApp/Support/AppModel.swift`: owns `StandingController`; the 60 s next-live check also stores `tvDelayMeasured`;
  - `DuoApp/Player/PlayerControls.swift` and `DuoApp/Multiview/MultiviewControls.swift`: a "Kitchen Board" button after `RadioButton`, using `MultiviewChromeLabel`. If beta.5 has moved extra buttons into a menu, it goes in that menu;
  - `DuoApp/Player/PlayerView.swift`, `DuoApp/Multiview/MultiviewView.swift`: a `.fullScreenCover` of `StandingCover` while the board follows that player;
  - `DuoApp/Rooms/RaceWeekendRoom.swift`: a "Countdown Lamp" button, and "Kitchen Board" while something is live;
  - `DuoApp/Rooms/RootView.swift`: a `.fullScreenCover` of `StandingCover` for board-only and the lamp;
  - `DuoApp/Support/SettingsView.swift`: the "Standing" section and Debug's "Pretend the next session is in 6 minutes";
  - `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**
- Consumes:
  - Task 1 (`Countdown`, `LampText`, `NextSessionsSnapshot.next(after:)`);
  - Task 2 (`KitchenBoard`, `BoardClock`, `BoardText`, `BetweenRacesSettings`);
  - Task 5 (`CalendarService.snapshot`);
  - `TimingController` (`attach(item:owner:timelineMarks:clock:)`, `detach(owner:)`, `loadedSession`, `pictureTime`, `offsetMs`, `favouriteDriverName`, `liveContentId`);
  - `Catalogue.video(contentId:)` (`timingRef`) for a live item without one;
  - beta.5's `RaceHistory.race(near:)` and `layout(_:)` for the outline (nil history gives no outline).
- Produces:
  - `TimingController.setExtraReader(_:_:)`: a `Set<String>` of reader names in `needsTicking`, then `updateTicking()`.
  - `TimingController.liveDelaySeconds`: `BoardClock.measuredDelay(now:pictureTime:)` while live content is attached; else nil.
  - `@MainActor @Observable final class StandingController`:
    - `init(settings: BetweenRacesSettings, timing: TimingController, catalogue: Catalogue, calendar: CalendarService, history: RaceHistory?)`;
    - `private(set) var outline: HistoryLayout?`: the layout of `history?.race(near: next session's start)`, nil without one;
    - `enum Mode: Equatable { case off, boardWithVideo, boardOnly(CatalogItem), lamp }` and `private(set) var mode: Mode`;
    - `private(set) var board: BoardState?`: 2 Hz while the board shows, at `timing.pictureTime`;
    - `private(set) var delaySeconds: Int`, `func nudgeDelay(by: Int)`, `func resetDelay()`;
    - `private(set) var noLiveSession: Bool`;
    - `var pretendTarget: Date?` (Debug);
    - `func openBoardWithVideo()`, `func openBoardOnly(_ live: CatalogItem)`, `func openLamp()`, `func switchToLamp()`, `func close()`.
    - Board-only attaches the timing with `owner: self` and a clock giving `BoardClock.programDate(now:delaySeconds:offsetMs:)`, and detaches on close.
      - Attaching a live item sets `liveContentId`, so the root's next-live check runs while the board shows. Its offer appears only in the players; this is accepted and noted untested.
    - With a video, the board reads the player's own attached timing and never attaches.
    - Each mode calls `setExtraReader("standing", true)` and `false` on close.
    - The idle timer: `isIdleTimerDisabled = keepScreenOn && !board.dimmed`. With a video, the player keeps the display awake by itself, so when the board dims, `preventsDisplaySleepDuringVideoPlayback` is also set to false on the player's `AVPlayer`s (read where they live at execution), and restored on close. The lamp keeps the screen awake until 10 min after the start it counts to. Both are restored on close.
- Views:
  - `StandingCover`: the board or the lamp; a tap shows the controls for 4 s.
  - `KitchenBoardView`:
    - the background is `BoardColour` (dark type on yellow and red);
    - in book, the tower on the left screen and the facts on the right, split at `fold.foldFrame`; elsewhere split at the middle of the longer side;
    - left: rows with position, team bar, code, gap in big monospaced digits, tyre letter; `isYou` highlighted;
    - right: `lapLine` or `clockLine`, `flag.word`, the leader's code, your position and gap;
    - controls: "Close", "Countdown Lamp" (board-only), and in board-only "Match my TV" with −5, −1, +1, +5 and `BoardText.behind`;
    - with no live session: `BoardText.noLiveSession`.
  - `CountdownLampView`:
    - nearly black;
    - "Next: {Session}", "{Weekend}", `LampText.race`, "Lights out in" and the countdown, redrawn by a `TimelineView(.periodic(from:by: 1))`;
    - five lights in the last 5 minutes;
    - "Live now" with "Watch", which opens the live item's page through `Route.detail`;
    - the F1DB outline as a faint `Path` through the layout's points;
    - `LampText.noNextSeason` with no next session;
    - brightness set to 0 through `ScreenProbe` while it shows, restored on close.
  - `StandingSettingsSection` ("Kitchen Board"): "Match my TV" with the delay and "Reset"; "Keep the screen on".

- [ ] **Step 1: TimingController hooks** (`setExtraReader`, `liveDelaySeconds`) and the measured delay in `AppModel`'s 60 s check. `swiftc -parse`. Commit "Timing: extra readers, and the live picture's delay behind timing".
- [ ] **Step 2: `StandingController`** and its wiring. `swiftc -parse`. Commit "Standing controller: the board with a video or by itself, and the lamp".
- [ ] **Step 3: Board views and buttons.** `swiftc -parse`. Commit "Kitchen Board: the tower left, the flag and lap right, in the track's colour".
- [ ] **Step 4: The lamp view** and the Race Weekend buttons. `swiftc -parse`. Commit "Countdown Lamp: the next session, five lights and Live now".
- [ ] **Step 5: Settings:** "Kitchen Board" and Debug's "Pretend the next session is in 6 minutes". `swiftc -parse`. Commit "Settings: Match my TV, keep the screen on, and the lamp's Debug countdown".
- [ ] **Step 6: Build 29.** Version 29. CHANGELOG. Untested list:
  - the build (new folder `DuoApp/Standing`);
  - exit-test steps 2 and 3;
  - the standing pose (Q3, adopted without T-S);
  - readability across a room;
  - the board-only live clock and the measured TV delay (O9);
  - the next-live offer while the board shows;
  - the dim level and burn-in, heat and battery (O7, beta.7).
  - Commit "Build 29: Kitchen Board and Countdown Lamp".

### Task 7: App, build 30 — Archive Atlas

**Files:**
- Create in `DuoApp/Atlas/`: `AtlasController.swift`, `AtlasView.swift`, `CircuitGrid.swift`, `AtlasRaceList.swift`, `CircuitDrawing.swift`.
- Modify: `DuoApp/Rooms/RoomContext.swift` (`Route.atlas`), `DuoApp/Rooms/ArchiveRoom.swift` (an "Atlas" row above "Popular races from the archive"), `DuoApp/Support/AppModel.swift`, `Config/Version.xcconfig`, `CHANGELOG.md`.

**Interfaces:**
- Consumes:
  - Task 4 (`Atlas`, `AtlasCountry`, `AtlasCircuit`, `AtlasRow`, `AtlasText`);
  - Task 2 (`atlasCircuit`, `atlasShowResults`);
  - beta.5:
    - the `RaceHistory?` `AppModel` loaded with `RaceHistoryLoad.bundled()` (read its name at execution; if it isn't stored, store it as `raceHistory`);
    - `ClassicText.racesAt`, `ClassicText.resultLines`;
    - `ShowpieceSettings.setClassicPick(_:circuitId:)`;
  - `Catalogue.raceReplays(season:)` (2018 on), `seasonVideos(season:)` (before 2018), `archiveRaces()`.
- Produces:
  - `@MainActor @Observable final class AtlasController`:
    - `init(history: RaceHistory?, catalogue: Catalogue, settings: BetweenRacesSettings, showpieces: ShowpieceSettings)`: `showpieces` is the `ShowpieceSettings` beta.5's `AppModel` owns (read its name at execution);
    - `var query: String`, `private(set) var countries: [AtlasCountry]`;
    - `private(set) var selected: AtlasCircuit?`, `func select(_ c: AtlasCircuit)` (remembered);
    - `private(set) var rows: [AtlasRow]`, `private(set) var checking: Set<Int>`: seasons being checked, at most 4 at a time, kept for the app's run;
    - `var showResults: Bool` (remembered);
    - `private(set) var fallback: [(grandPrix: String, items: [CatalogItem])]?`: set only when `history == nil`, from `archiveRaces()`;
    - `func thenAndNow(_ row: AtlasRow) -> Route?`: stores the classic pick, and returns `.detail(row.thenAndNowWith!)`.
- Views:
  - `AtlasView`:
    - flat or book: `CircuitGrid` on the left screen and `AtlasRaceList` on the right;
    - closed and other iPhones: the grid, then the list pushed as a page;
    - title "Atlas", or "Races by Grand Prix" in the fallback.
  - `CircuitGrid`:
    - a `.searchable` field;
    - sections by country; tiles with `CircuitDrawing` and the name in the app's colours;
    - a circuit without a drawing is a plain row in its section;
    - "Pick a circuit" until one is picked.
  - `AtlasRaceList`:
    - `ClassicText.racesAt` and `AtlasText.racesSince`;
    - rows with the year, the Grand Prix, a small `CircuitDrawing` of that race's layout, and "Watch" (`Route.detail`) or "No video on F1 TV" with nothing to tap;
    - "Then and Now" where `thenAndNowWith` is set;
    - the "Show results" switch adds `ClassicText.resultLines`.
  - `CircuitDrawing(points:)`: a `Path` through the normalised points, scaled to fit with its aspect ratio kept, and closed.

- [ ] **Step 1: `AtlasController`.** Check by reading that `history == nil` gives the fallback, never a crash or an alert. `swiftc -parse`. Commit "Atlas controller: circuits by country, races since 1981, matched to F1 TV".
- [ ] **Step 2: Views** and the Archive entry. `swiftc -parse`. Commit "Archive Atlas: a grid of track drawings, and every race at the circuit".
- [ ] **Step 3: Build 30.** Version 30. CHANGELOG. Untested list:
  - the build (new folder `DuoApp/Atlas`);
  - exit-test step 4 at Interlagos;
  - which classics F1 TV has (beta.5 O4): "No video on F1 TV" rows are expected;
  - the grid's look on the flat screen;
  - Then and Now from a row.
  - Commit "Build 30: Archive Atlas".

### Task 8: App — Island Flag Ring and the widget's data (app side; no extension yet)

Everything here compiles and runs with no `DuoWidgets` target. Without the extension the Live Activity has no views, and the snapshot is written nowhere (no App Group). Nothing breaks.

**Files:**
- Create in `DuoApp/Island/`: `FlagRingAttributes.swift`, `IslandController.swift`, `WidgetShare.swift`, `IslandSettingsSection.swift`.
- Modify:
  - `DuoApp/Info.plist`: `NSSupportsLiveActivities` true; `DuoAppGroup` `$(DUO_APP_GROUP)` (empty until Task 9 sets the setting);
  - `DuoApp/Support/AppModel.swift`, `DuoApp/DuoApp.swift` (scene phase into the controller);
  - `DuoApp/Support/SettingsView.swift` (the section).

**Interfaces:**
- Consumes: Task 3 (`FlagRing`, `FlagRingState`, `IslandThrottle`, `IslandAlert`, `IslandText`); Task 1 (`NextSessionsSnapshot`); Task 5 (`CalendarService.onRefresh`, `snapshot`); Task 6 (`TimingController.setExtraReader`); `PlayerController.isPresented`, `MultiviewController.isPresented`; `TimingController.pictureMoving`.
- Produces:
  - `FlagRingAttributes.swift` (imports ActivityKit and LiveTiming; compiled into both targets):
    - `struct FlagRingAttributes: ActivityAttributes { typealias ContentState = FlagRingState; var title: String }`.
  - `@MainActor @Observable final class IslandController`:
    - `init(settings: BetweenRacesSettings, timing: TimingController)`;
    - `func appPhase(_ phase: ScenePhase, watching: Bool)`. With `.active`, `watching`, `islandOn`, activities enabled, a loaded session and no activity yet, it requests one (catching any error; iOS starts activities only from the foreground) and starts a 1 s `Task` loop. Leaving the app keeps the loop running. The loop:
      - reads picture time;
      - builds `FlagRing.state` (`paused: !timing.pictureMoving`);
      - passes it through `IslandThrottle`;
      - updates with `staleDate` now + 60 s, plus an alert when `IslandAlert.text` gives one and `islandAlerts` is on;
      - ends on `FlagRing.shouldEnd`.
      - The loop calls `setExtraReader("island", true)` so the timing keeps ticking in the background.
    - `func stop()`: ends the activity at once; called when the player closes or the setting goes off;
    - `func endLeftovers()`: at launch, ends every `Activity<FlagRingAttributes>.activities` entry.
  - `enum WidgetShare`:
    - `static var suiteName: String?`: Info.plist `DuoAppGroup`, nil when empty or starting with "$(";
    - `static let countdownKind = "CountdownWidget"`;
    - `static func write(_ snapshot: NextSessionsSnapshot)`: JSON into `UserDefaults(suiteName:)` under `NextSessionsSnapshot.defaultsKey`, then `WidgetCenter.shared.reloadTimelines(ofKind:)`; it does nothing without a suite;
    - `static func read() -> NextSessionsSnapshot?`.
    - It is hung on `CalendarService.onRefresh`.
  - `IslandSettingsSection` ("Dynamic Island"): "Show on the Lock Screen and Dynamic Island", "Alerts for red flags and safety cars", and the footer.

- [ ] **Step 1: `FlagRingAttributes` and `WidgetShare`**, the Info.plist keys and the snapshot hook. `swiftc -parse`; the plist check. Commit "Island: the Live Activity's attributes, and the next sessions shared for a widget".
- [ ] **Step 2: `IslandController`** and its wiring. Check by reading that each of these leaves the controller idle, with no retry loop:
  - `areActivitiesEnabled == false`;
  - a `request` that throws;
  - leftovers at launch;
  - Settings off.
  - `swiftc -parse`. Commit "Island Flag Ring: started when a session plays, shown when you leave, updated at picture time".
- [ ] **Step 3: Settings** "Dynamic Island". `swiftc -parse`. Commit "Settings: the Dynamic Island and its two alerts".

### Task 9: Widget extension, build 31 (the droppable set)

**Files:**
- Create:
  - `DuoWidgets/DuoWidgetsBundle.swift`, `FlagRingLiveActivity.swift`, `CountdownWidget.swift`;
  - `DuoWidgets/Info.plist`: `NSExtension` → `NSExtensionPointIdentifier` `com.apple.widgetkit-extension`; `DuoAppGroup` `$(DUO_APP_GROUP)`;
  - `DuoWidgets/DuoWidgets.entitlements` and `DuoApp/DuoApp.entitlements`: `com.apple.security.application-groups` = [`$(DUO_APP_GROUP)`].
- Modify: `project.yml` (the target, and the app target's three lines), then `Config/Version.xcconfig` and `CHANGELOG.md` in a separate commit.

**Interfaces:**
- Consumes: Task 8 (`FlagRingAttributes`, `WidgetShare.read()`, `WidgetShare.countdownKind`); Task 3 (`IslandText`, `RingColour`); Task 1 (`NextSessionsSnapshot`, `NextSession`, `LampText`, `CalendarText.when`).
- Produces: `project.yml`:

```yaml
  DuoWidgets:
    type: app-extension
    platform: iOS
    configFiles:
      Debug: Config/Signing.xcconfig
      Release: Config/Signing.xcconfig
    sources:
      - path: DuoWidgets
        excludes:
          - Info.plist
          - DuoWidgets.entitlements
      - path: DuoApp/Island/FlagRingAttributes.swift
      - path: DuoApp/Island/WidgetShare.swift
    dependencies:
      - package: DuoCore
        product: F1TV
      - package: DuoCore
        product: LiveTiming
    settings:
      base:
        PRODUCT_NAME: DuoWidgets
        PRODUCT_BUNDLE_IDENTIFIER: "$(inherited).widgets"
        INFOPLIST_FILE: DuoWidgets/Info.plist
        GENERATE_INFOPLIST_FILE: YES
        INFOPLIST_KEY_CFBundleDisplayName: Apex DuoView
        TARGETED_DEVICE_FAMILY: "1"
        SKIP_INSTALL: YES
```

Step 3 adds the App Group:
- the extension's `settings.base` gains `DUO_APP_GROUP: "group.$(PRODUCT_BUNDLE_IDENTIFIER)"` and `CODE_SIGN_ENTITLEMENTS: DuoWidgets/DuoWidgets.entitlements`;
- the app target gains `DUO_APP_GROUP: "group.$(PRODUCT_BUNDLE_IDENTIFIER).widgets"` and `CODE_SIGN_ENTITLEMENTS: DuoApp/DuoApp.entitlements` under `settings.base`.

Step 1 adds `- target: DuoWidgets` under the app target's `dependencies`.

Expanded by hand, both targets give `group.<app id>.widgets`. `WidgetShare.swift` uses WidgetKit's `WidgetCenter`, which the extension also has.

- Views:
  - `FlagRingLiveActivity`, an `ActivityConfiguration(for: FlagRingAttributes.self)`:
    - Lock Screen: the session name, `IslandText.lap`, `flagWord`, `IslandText.position`, `ahead` and `behind`, and "Paused" when `context.isStale` or `paused`;
    - compact leading: a ring (`Circle().stroke`) in the ring colour around the car number, with `ringLabel` in small type;
    - compact trailing: `IslandText.compactTrailing`;
    - minimal: the ring alone;
    - expanded: the Lock Screen's facts across the leading, trailing and bottom regions.
    - Colours: green `#30D158`, yellow `#FFD60A`, red `#FF3B30`, chequered white.
  - `CountdownWidget`, a `StaticConfiguration(kind: WidgetShare.countdownKind)`:
    - families `.accessoryRectangular`, `.accessoryInline` and `.systemSmall` (StandBy);
    - the timeline's entries are now, each session's start − 24 h and each start, with policy `.after(the last start)`;
    - an entry shows "Next: {Session}" and "{Weekend}", then either `CalendarText.when` (more than a day away) or `Text(timerInterval: now...start, countsDown: true)`;
    - "Live now" for 2 h after a start;
    - `LampText.noNextSeason` with an empty snapshot, and `LampText.openApp` with none;
    - `.containerBackground(.black, for: .widget)`.
  - `DuoWidgetsBundle` (`@main`): both.

- [ ] **Step 1: The extension target and the Live Activity views** (`project.yml` target block and the app's `- target: DuoWidgets`, `Info.plist`, `DuoWidgetsBundle`, `FlagRingLiveActivity`). Run the YAML and plist checks and `swiftc -parse`. Commit **"Widgets extension: the Flag Ring on the Lock Screen and in the Dynamic Island"** (droppable 1).
- [ ] **Step 2: `CountdownWidget`.** `swiftc -parse`. Commit **"Widgets extension: the countdown for the Lock Screen and StandBy"** (droppable 2).
- [ ] **Step 3: The App Group:**
  - the two entitlements files;
  - the app target's `DUO_APP_GROUP` and `CODE_SIGN_ENTITLEMENTS`;
  - the extension's `DUO_APP_GROUP` and `CODE_SIGN_ENTITLEMENTS`.
  - Run the YAML and plist checks.
  - Commit **"Widgets extension: the App Group the app and the widget share"** (droppable 3).
  - The app's group entitlement lives here, so a group that fails to register drops with the extension.
- [ ] **Step 4: Build 31** (not droppable).
  - Version 31.
  - CHANGELOG: the build 31 section with the three droppable commit titles, and how to drop them (the recipe below). Its untested list:
    - the build with the second target (`xcodegen generate`);
    - automatic signing registering `group.<app id>.widgets`;
    - the extension's identifier from `$(inherited).widgets`. If either fails, drop the three commits; or put `PRODUCT_BUNDLE_IDENTIFIER` and `DUO_APP_GROUP` in the extension's settings by hand;
    - exit-test step 6 (a Dynamic Island on the Duo or another simulator, O1);
    - the Lock Screen view, the alerts, "Paused" after a long pause in the background (O6);
    - a Live Activity's longest run and the update budget (O5);
    - the countdown widget in StandBy.
  - README Privacy: the spec's line.
  - Commit "Build 31: Island Flag Ring and the countdown widget".

### Task 10: App, build 32 — The recap

**Files:**
- Create in `DuoApp/Recap/`: `RecapController.swift`, `RecapView.swift`.
- Modify:
  - `DuoApp/Multiview/MultiviewView.swift`: the recap over the closed layout;
  - `DuoApp/Player/PlayerView.swift`: the recap over the picture when `fold.posture == .closed`;
  - `DuoApp/Closed/ClosedSettingsSection.swift`: "Recap after the flag";
  - `DuoApp/Support/SettingsView.swift`: Debug's "Play the recap now";
  - `DuoApp/Support/AppModel.swift`, `Config/Version.xcconfig`, `CHANGELOG.md`.
- Never edit a Task 9 file.

**Interfaces:**
- Consumes: Task 3 (`Recap`, `RecapCard`, `RecapGate`, `RecapText`); Task 2 (`SessionFlag`, `recapAfterFlag`, `recapShown`); `FoldState.posture`; `TimingController.loadedSession`, `pictureTime`, `favouriteDriverName`; the radio transcripts (`RadioController`'s transcript lookup by clip; read the name at execution) for `hasTranscript` and the text.
- Produces:
  - `@MainActor @Observable final class RecapController`:
    - `init(settings: BetweenRacesSettings, timing: TimingController)`;
    - `private(set) var cards: [RecapCard]`, `private(set) var index: Int`, `private(set) var paused: Bool`, `var isShowing: Bool { !cards.isEmpty }`;
    - `func step(posture: Posture, foreground: Bool)`: called on posture and scene-phase changes and every 2 s while a session is loaded. It runs `RecapGate`; on true, it builds the script off the main actor and marks the session shown (`setRecapShown(info.path)`);
    - `func next()`, `func togglePause()`, `func dismiss()`, `func playNow()` (Debug: ignores the gate; nothing without a passed flag).
  - `RecapView`:
    - fills the outer screen's safe area;
    - one card at a time, advancing every `Recap.cardSeconds`; a swipe skips; a tap pauses;
    - "Swipe to skip" on the first card;
    - silent: the video and its sound play on;
    - when it ends or is dismissed, the closed Picture page shows.

- [ ] **Step 1: `RecapController`** and its wiring (scene phase from `DuoApp.swift` through `AppModel`). `swiftc -parse`. Commit "Recap controller: once per session, when you close after the flag".
- [ ] **Step 2: `RecapView`** in both players. `swiftc -parse`. Commit "Recap: six cards on the outer screen, silent, swipe to skip".
- [ ] **Step 3: Settings:** "Recap after the flag" and Debug's "Play the recap now". `swiftc -parse`. Commit "Settings: the recap after the flag, and Play the recap now".
- [ ] **Step 4: Build 32.** Version 32. CHANGELOG. Untested list:
  - the build;
  - exit-test step 5;
  - the screen-off wait (O2, beta.4 O6);
  - the cards at 466 × 678;
  - the radio card's transcript.
  - Commit "Build 32: the recap".

### Task 11: App, build 33 — Driver of the Day and Up next

**Files:**
- Create: `DuoApp/Vote/VoteController.swift`, `VoteNote.swift`, `VoteSheet.swift`; `DuoApp/UpNext/UpNextController.swift`, `UpNextRow.swift`.
- Modify:
  - `PlayerView.swift`, `MultiviewView.swift`: the note and the sheet;
  - `RaceWeekendRoom.swift`: "Up next" above Continue watching;
  - `SettingsView.swift`: "Driver of the Day reminder"; Debug's "Show the Driver of the Day note";
  - `AppModel.swift`, `Config/Version.xcconfig`, `CHANGELOG.md`, `README.md`.
- Never edit a Task 9 file.

**Interfaces:**
- Consumes:
  - Task 4 (`DriverOfTheDay`, `VoteText`, `UpNext`, `UpNextInput`, `UpNextPick`, `UpNextText`);
  - Task 2 (`voteReminder`, `voteAskedFor`, `voteSeen`, `SessionFlag`);
  - Task 5 (`CalendarService.latest`, `next`, `underWay`);
  - `Catalogue.liveNow()`, `home()`, `raceReplays(season:)` (last year's), `archiveRaces()`;
  - `WatchHistory.isFinished`, `watchedMs`; `RecentsStore.all()`; `TimingController` (`loadedSession`, `pictureTime`); `CatalogItem.isLive`.
- Produces:
  - `@MainActor @Observable final class VoteController`:
    - `init(settings: BetweenRacesSettings, timing: TimingController)`;
    - `private(set) var noteShown: Bool`, `private(set) var first: Bool`, `var sheetShown: Bool`;
    - `func tick(item: CatalogItem?)`: every 5 s while a player shows. It runs `shouldOffer` with header lap and total at picture time, `SessionFlag.time` and `Date()`. On true: `voteAskedFor = contentId`, `first = !voteSeen`, `voteSeen = true`;
    - `func vote()`, `func notNow()`, `func dontAskAgain()` (sets `voteReminder = false`), `func debugShow()`.
  - `VoteNote`: a small card with `VoteText.note`, "Vote", "Not now", and "Don't ask again" when `first`.
  - `VoteSheet`: `SFSafariViewController(url: DriverOfTheDay.url)` in a `.sheet` with `[.medium, .large]` detents. The race plays on behind it.
  - `@MainActor @Observable final class UpNextController`:
    - `init(catalogue: Catalogue, history: WatchHistory, recents: RecentsStore, calendar: CalendarService)`;
    - `private(set) var picks: [UpNextPick]`;
    - `func refresh() async`: gathers `UpNextInput` with `finished` and `watched` (`watchedMs > 0`) for the candidate IDs only, then `UpNext.picks`. A failed source is left empty.
  - `UpNextRow`: up to 7 large tiles with their reason as the subtitle. `.item` goes to `Route.forItem`, `.weekend` to `Route.weekend`, and `.resume` calls `model.resume(_:)`. The row is hidden when empty.

- [ ] **Step 1: `VoteController`**, the note and the sheet in both players. `swiftc -parse`. Commit "Driver of the Day: a note near the end of a live Grand Prix, and F1's vote in a sheet".
- [ ] **Step 2: `UpNextController` and `UpNextRow`** in Race Weekend, refreshed with the room's own refresh. `swiftc -parse`. Commit "Up next: what to watch next, with a reason for each".
- [ ] **Step 3: Settings:** "Driver of the Day reminder" and Debug's "Show the Driver of the Day note". `swiftc -parse`. Commit "Settings: the Driver of the Day reminder, and its Debug note".
- [ ] **Step 4: Build 33.**
  - Version 33.
  - README Privacy: F1's vote page is the only new address, opened only on "Vote".
  - CHANGELOG. Untested list:
    - the build;
    - Driver of the Day live at the next Grand Prix (T-C6);
    - the vote page's sign-in (O8);
    - Up next's order against Android.
  - Commit "Build 33: Driver of the Day and Up next".

## After the last task (controller)

- **Build 34**, the fixes from the beta.6 review, as beta.5's build 27: one fix round only. This includes rewording any string Global Constraints lists as added by this plan, if the review asks. Never edit a Task 9 file except to fix the extension itself.
- **Dropping the widget extension**, if the owner's build fails on it:
  - revert, newest first, the three "Widgets extension:" commits of Task 9;
  - then `xcodegen generate`.
  - The app keeps the Island's app side (inert without the extension), the empty `DuoAppGroup` key, and the snapshot writer (a no-op without a suite).
  - Record the drop in the CHANGELOG.
- **CHANGELOG:** the v1.0-beta.6 section, with its summary and one combined "Untested — check later" list. It holds in place of T-S, T-I and T-C6:
  - every device-only fact: a Dynamic Island on which screen (O1), the outer screen staying on (O2), the standing pose (Q3);
  - Apple's limits (O5), background updates (O6), the vote sign-in (O8), the TV delay (O9);
  - the derived App Group and extension identifier.
- **README:** Status; Privacy as above.
- **Roadmap:** ideas 5, 10, 14, 22 and 23 and the three Android carry-overs marked as landed.
- **A rulings note**, `docs/superpowers/notes/<date>-beta6-rulings.md`: this plan's departures, numbers and added strings.
- **The beta.6 test checklist**, for the owner's single test round after beta.7.
- **Final whole-branch review**, privacy scan (no tokens, signed or licence URLs, bundle or group IDs, personal data or model names), and release text.
