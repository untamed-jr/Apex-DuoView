# Changelog

Versions follow the standard in [docs/roadmap.md](docs/roadmap.md).

## Unreleased

Next is v1.0-rc.1: the single test round for betas 4 to 8 (the Mac build, the simulator, the phone
and a live weekend) and only the fixes it turns up.

- **Show pictures in Up next** (owner request, after beta 8 was published): a switch in Settings ›
  Watching, **off** by default. Off, Up next's tiles for races you haven't watched keep the plain
  "Picture hidden · no spoilers" block. On, they show F1 TV's picture, as does the video's page
  opened from them; titles stay plain either way, and a Spoiler-safe Focus holding spoilers hides
  the pictures again (a `B8-FOC hook` line in `UpNextRow`). Untested: not compiled yet (the change
  is three files, `UpNextRow`, `DetailView` and `SettingsView`); check on the phone that the switch
  turns the tiles' pictures on and off.

## v1.0-beta.8 — Before the release (pre-release, not tested yet)

Beta 8 is built (build 48, with builds 46 and 47 from before it) and has not been tried on the
phone or compiled on a Mac. It adds ten features before v1.0, picked by the owner on 2026-12-10
("Lets do all of it before the release"): five that keep in step with the picture (car telemetry,
weather, the auto director, flags on an Apple Watch, my moments), two that reach beyond one phone
(watch together with SharePlay, the TV and the Duo) and three that stay out of the way (Siri and
Shortcuts, a spoiler-safe Focus, subtitles in the multiview). Unlike beta 7's
experiments, each is **on** until you turn it off in Settings › New in beta 8; with one switched
off, that part of the app is as in build 47. Nothing in them reaches past the picture: a scrub back
clears what came later within 250 ms, and nothing is stored before the picture reaches it.

Everything here was checked on a computer only, in four tracks built side by side and each reviewed
until approved: the syntax of every changed Swift file; the whole app type-checked in Swift 6
against DuoCore and stand-ins for Apple's frameworks (0 errors; new stand-ins for GroupActivities,
AppIntents, WatchConnectivity, coordinated playback and the watch app, written from Apple's
documentation); DuoCore's tests (1,358 on main after the merge, four full runs per track); the
formatting; a privacy scan of every diff; and the removal recipes, tried for each track on a
scratch copy. The owner's Mac build is the first real compile of beta 8. Like betas 4 to 7, it is
published as a pre-release before testing, and the one test round now covers betas 4 to 8.

- **New in beta 8** (Settings, just above Experiments): one switch per feature, each with a line
  under it: Car telemetry, Weather, Auto director, Watch together, TV and Duo, Subtitles in
  multiview, Siri and Shortcuts, Spoiler-safe Focus, My moments and Apple Watch flags. All on until
  turned off, so a feature that misbehaves in the test round can be turned off without a new build.
  Words this build adds: "New in beta 8", "New features are on. Turn one off here if it gets in the
  way.", "More", the ten titles above, and their lines: "Speed, gear, throttle and brake under an
  onboard, in step with the picture." · "Track and air temperature, wind and rain, with a note when
  rain starts." · "Offers to show a close battle when two cars are within a second. You tap to
  accept." · "Watch a replay in step with friends on FaceTime, each with their own F1 TV." · "The
  main feed on your TV with AirPlay; the Duo keeps the map, timing and other feeds." · "F1 TV's
  subtitles on the main feed of a multiview, where F1 TV has them." · "Ask Siri, use Shortcuts or
  the Action button to open a feed or a multiview." · "A Focus filter that keeps this app's alerts
  and the Island quiet while you watch a replay." · "Mark a moment while you watch, then jump back
  to it later." · "A tap on your wrist for flags and the safety car, timed to the picture."
- Version: 1.0-beta.8 (build 48).

### B8-TEL Car telemetry

- **Car telemetry:** a slim strip under each onboard, at the bottom right of a multiview tile and
  under the single player's driver card.
  - It shows the speed (km/h or mph, following the phone's region as the tower does), the gear,
    throttle and brake bars, and the DRS light when the data has one. 2026's data has none, so
    there is no light.
  - It reads the car's CarData at picture time and never ahead of it, and hides when no sample is
    within 2 s of the picture.
  - Each strip follows its own tile's picture: Mirror Lap's held onboard reads its own, earlier
    moment, and a frozen tile shows no strip.
  - A narrow tile shows only the speed and gear.
  - A hidden driver card keeps its strip.
  - A scrub back removes the strips at once, with no fade.
  - The car data still follows "Speed readouts on mobile data".
  - Off: the tiles and the player are as in build 47, and car data downloads only for the cards
    that show.
- Words this build adds: "—" for a channel F1 leaves out, and VoiceOver's
  "{speed}, gear {n} / neutral, throttle {n} %, brake {n} %, DRS open / closed (Aero on / off)".

**Untested — check later (B8-TEL)**

- The strip's size and place on real tiles (narrow tiles, the closed stack, rotated Race Table
  tiles), and its compact form.
- The strip keeping step with the picture by eye, and going at once on a scrub back.
- A hidden card's strip getting car data.
- The mobile data setting on the phone.

### B8-WX Weather

- **Weather:** "Weather" in the multiview's top bar, beside Map and Strategy, opens a floating
  panel.
  - Rows: air and track temperature, humidity, wind (km/h or mph, with where it blows from), and
    rain.
  - Arrows compare picture time with the readings of the 10 minutes before it; nothing later is
    read.
- **"Rain at the track":** shows at the top of the multiview (open and closed, every page) and of
  the single player.
  - It comes when the picture plays into the first wet reading after a dry one.
  - With Haptics on, the yellow flag's two soft taps play with it.
  - It never comes on a scrub that lands in the rain, and goes on a seek back at once (with no
    fade), on a tap, or 12 s later.
- The readings come from the same WeatherData as the tower's header, for replays and live alike.
- Off: no button, no panel and no note, as in build 47.
- Words this build adds: "Weather", "Air", "Track", "Humidity", "Wind", "Rain", "Raining", "Dry",
  "{n}°", "{n} %", "{n} km/h from {N/NE/…}" (or mph), "Arrows: the last 10 minutes", "Close
  Weather", "Rain at the track", VoiceOver's "rising", "falling", "steady", and the note's hint
  "Dismisses this note".

**Untested — check later (B8-WX)**

- The panel's look, its default place, and moving and resizing it.
- The note under the top bar on the open and closed phone, and next to the closed pages' event card.
- The rain haptic on the phone.
- The panel and note during a live wet session.

### B8-DIR Auto director

- **Auto director:** in a race in the multiview, a chip at the top offers a close battle: "Battle
  for P4: NOR and PIA, 0.6 s. Show onboards?".
  - **What counts as a battle:** two cars next to each other within 1.0 s for two laps' worth of
    picture time, or a gap at the line shrinking by 0.3 s a lap over 3 laps (now within 3 s).
  - **Tap and ✕:** a tap puts their onboards in the two least-recently-used tiles, never the main
    tile or the one with the sound. ✕ rests that pair for 5 minutes.
  - **When offers come:** one offer at a time, at most one new one a minute, none in the first lap
    or under a red flag, a safety car or a virtual safety car (and after a restart only once a pair
    has raced close for two green laps), your driver's battles first. An untouched offer goes after
    30 s. A pass inside the pair is the same battle: the chip follows it, and a dismissed pair stays
    resting. Opening Rivals or Mirror Lap and coming back keeps the rests and the minute.
  - It never switches by itself.
  - Read at picture time only: a scrub back takes the offer away at once, with no fade.
  - Not offered with Mirror Lap, Rivals, Race Engineer's console or the Logbook, in picture in
    picture, or for a pair without both onboards.
- Off: no chip, as in build 47.
- Words this build adds: "Battle for P{n}: {CODE} and {CODE}, {gap} s. Show onboards?",
  "Dismiss", and the hint "Puts both onboards in the multiview".

**Untested — check later (B8-DIR)**

- The chip on a narrow, closed screen.
- Two onboards placed at once, and a laptop data layout after the tap.
- How often offers come in a full race, and that none come behind a safety car or a VSC (São
  Paulo's race has neither).
- That F1 TV has the offered pairs' onboards.

### B8-SUB Subtitles in multiview

- **Subtitles in multiview:** the multiview's main feed now offers F1 TV's subtitles, as the single
  player does. A small speech-bubble button at the main tile's bottom right opens the menu: Off, or
  a language. The bubble is filled while subtitles are on.
  - The choice follows whichever feed is main while the multiview stays open: a swap, a drag or a
    change in Feeds keeps the language. It is forgotten when the multiview closes, as in the single
    player.
  - The other tiles never show subtitles. There is no button when the main feed has none.
  - The multiview has no tile menu, so the choice is a button on the main tile rather than "an item
    in the main tile's menu" (a change from the spec, for the owner to approve).
- Off: no button, and every feed picks its subtitles as in build 47.
- Words this build adds: "Subtitles on {feed}", "Off", "Subtitles {n}" (an unnamed track), and
  VoiceOver's "Subtitles, off" and "Subtitles, {language}".

**Untested — check later (B8-SUB)**

- The subtitles drawing in a multiview tile, and which F1 TV sessions carry them, on the phone.
- The button's place against the bottom panel in each pose.

### B8-TV TV and Duo

- **TV and Duo:** with an AirPlay TV, the multiview's new **AirPlay** button sends the main feed to
  the TV while the Duo keeps the other feeds, the map, the timing and the radio.
  - The main tile reads "On your TV" with the feed's name, and still takes taps, swaps and drags.
  - Swapping the main feed sends the new one to the TV.
  - The sound goes to the TV with the main feed, once per handover, and the other tiles stay
    muted. Moving the sound to a tile afterwards is kept, and the TV goes quiet.
  - The timing keeps the picture's own date while the main feed is on the TV, so the tower stays
    with the TV's picture.
  - Using the AirPlay button keeps the top bar up.
- The single player's AirPlay is unchanged.
- Off: no button, and every feed may go to AirPlay as in build 47.
- Words this build adds: "AirPlay" (the multiview's button), "On your TV", and VoiceOver's
  "{feed}, on your TV".

**Untested — check later (B8-TV)**

- Everything with a real TV.
- Whether the multiview pauses or freezes its other feeds at the handover.
- The tower against the TV's picture, before and after a seek back, and whether AirPlay passes the
  picture's date at all.
- A live session's main feed on the TV (FairPlay over AirPlay): picture, black or an error.
- The sound with it moved to a smaller tile, and where radio clips are heard.
- Picture in picture while on AirPlay.
- Whether the whole chip answers a tap.

### B8-SP Watch together

- **Watch together:** on a FaceTime call, **Watch together** in the player or the multiview shares
  the replay with SharePlay.
  - Everyone plays from their own F1 TV account and their own feeds. Joiners open the same race by
    themselves and jump to the same moment of the race, even on another feed. A joiner already in
    a multiview of it stays in the multiview.
  - Play, pause, seek and speed from anyone apply to all, and someone who falls behind catches up.
    Coming back to the app follows the group (a friend's pause holds; a playing group plays on),
    and moving between the single player and the multiview keeps the session.
  - Only the video's F1 TV id, the moment and the speed are shared: no account, no link, no feed
    choice, not even the session's name. A speed the app doesn't offer is ignored.
  - **A timed session's replay only:** never live, highlights or shows. A shared video that isn't
    one is left, with a note.
  - Someone whose account can't play it sees "This needs your own F1 TV Premium".
  - The group's clock is the picture's program date, so people on different feeds stay at the same
    moment of the race. The single player is coordinated the same way as the multiview, not with
    its player's own coordinator (a change from the spec, for the owner to approve).
- Needs a paid Apple developer account: a free "Personal Team" can't sign the Group Activities
  capability. So SharePlay is opt-in at build time: `DUO_SHAREPLAY = YES` in the git-ignored
  `Signing.local.xcconfig`, or `bash scripts/install-on-duo.sh --shareplay`. Without it the build uses
  `DuoApp.entitlements` (no Group Activities), the feature stays quiet and its Settings row says why.
- Off: no button, and a friend's share does nothing.
- Words this build adds: "Watch together", "Together", "Stop watching together", "Watching
  together", "Watching with 1 other", "Watching with {n} others", "F1 TV, watched together" (what
  FaceTime shows), "This needs your own F1 TV Premium", "Watch together only plays a session's
  replay", "Couldn't open what your friends are watching".

**Untested — check later (B8-SP)**

- All of it, on two iPhones with different Apple IDs on a FaceTime call, each with its own F1 TV
  Premium. The simulator can't test SharePlay.
- That a joiner lands at the group's moment, and that the one who shared isn't paused or moved.
- That F1 TV's replays carry program dates, so people on different feeds are at the same moment.
- The 1 s tolerance and the 2 s catch-up on real streams.
- Coming back from FaceTime while together.
- The Mac build against the real SDK: `GroupSession`'s isolation, its sessions loop and
  `GroupStateObserver`, and whether the coordinator's completion blocks are `@Sendable`.
- The button can lag a call by about a second.

### B8-AI Siri and Shortcuts

- **Siri and Shortcuts:** ask Siri, or use Shortcuts, Spotlight or the Action button, to:
  - open the multiview (the session live now, else the latest);
  - watch a driver's onboard;
  - open the Kitchen Board;
  - show the next session;
  - mark a moment (with My moments).
- They work as soon as the app is installed. Nothing Siri says names a result, a position or
  anything past the picture, and every reply says what really happened (a driver with no onboard,
  an onboard already on screen, a video that can't change feeds right now).
- Siri knows the drivers of the last session whose timing loaded.
- Off: they stay listed, because iOS can't hide them, but they do nothing: Siri says they are off,
  and the app doesn't open.
- Words this build adds:
  - **Intents:** "Open the multiview", "Watch a driver's onboard", "Open the Kitchen Board", "Show
    the next session", "Mark a moment".
  - **Descriptions:** "Opens the latest live session in multiview, or the latest replay when
    nothing is live." · "Shows a driver's onboard camera in the session you're watching, or in the
    latest session." · "Opens the Kitchen Board, in step with what you're watching or on the live
    session." · "Opens the calendar on the weekend under way or the next one." · "Keeps the moment
    you're watching in My moments, to jump back to later."
  - **Parameter and entity:** "Driver", "Which driver?", "Car {n}".
  - **Tiles:** "Multiview", "Onboard", "Kitchen Board", "Next session", "Mark a moment".
  - **Phrases:** "Open the multiview in Apex DuoView", "Watch the multiview in Apex DuoView", "Open
    Apex DuoView multiview" · "Watch {driver}'s onboard in Apex DuoView", "Show {driver}'s onboard
    in Apex DuoView", "Watch an onboard in Apex DuoView" · "Open the Kitchen Board in Apex
    DuoView", "Show the Kitchen Board in Apex DuoView" · "Show the next session in Apex DuoView",
    "Open the calendar in Apex DuoView" · "Mark a moment in Apex DuoView", "Mark this moment in
    Apex DuoView".
  - **Replies:** "Opening the multiview.", "Opening the session.", "Opening the onboard.", "Opening
    the Kitchen Board.", "Opening the calendar.", "Moment marked." · "There's no session to open
    yet." · "Open Apex DuoView and sign in to F1 TV first." · "That driver has no onboard in this
    session." · "That onboard is already on screen." · "The video can't change feeds right now.
    Try again in a moment." · "Couldn't put that onboard on screen. Change a feed with Feeds." ·
    "Bring the video back from picture in picture to open the Kitchen Board." · "Nothing is live.
    Opening the Countdown Lamp." · "The calendar is open behind the video. Close the video to see
    it." · "Nothing is playing. Mark a moment while you watch." · "Nothing to mark yet. Try again
    once the picture plays." · "This session has 100 moments. Delete one in the app first." · "My
    moments is off in Apex DuoView's Settings." · "Siri and Shortcuts are off in Apex DuoView's
    Settings, under New in beta 8."

**Untested — check later (B8-AI)**

- Every phrase, on the phone; driver names; the Action button.
- The tiles in Shortcuts and Spotlight before the first launch, and the Mac build's extraction of
  the titles and phrases.
- A cold launch, and whether the longer ones stay inside Siri's time limit.
- Switched off: Siri answers without opening the app.
- A background Mark while the app plays in picture in picture.

### B8-FOC Spoiler-safe Focus

- **Spoiler-safe Focus:** a Focus filter, **Watching a replay**. Add it to a Focus (Settings ›
  Focus › Add Filter › Apex DuoView) and turn on **Hold spoilers**. While that Focus is on:
  - the app's alerts that could name a result are held (none do today; session reminders still
    come);
  - the Driver of the Day note doesn't come up;
  - the Dynamic Island and the Lock Screen show only the session's name and the lap, with a grey
    ring and no alert. When the Focus ends, no old flag's alert fires.
- The app can't silence other apps. Settings › New in beta 8 › Spoiler-safe Focus › More says how
  to add the filter, and suggests adding F1's apps to the same Focus.
- Hold spoilers is off until turned on in the filter: that is how iOS turns a filter's effect on
  and off.
- The countdown widget is unchanged: it shows only the schedule.
- Off: the Focus changes nothing, as in build 47.
- Words this build adds:
  - **The filter:** "Watching a replay", "Hold spoilers", "Spoilers held", "Spoilers not held".
  - **Its description:** "Keeps Apex DuoView's alerts that could name a result, the Driver of the
    Day note and the Dynamic Island quiet while this Focus is on."
  - **The Settings row:** "On now: a Focus is holding spoilers."
  - **The More page:** "Spoiler-safe Focus", "Add the filter to a Focus", "While that Focus is
    on", "Other apps" · "Open the iPhone's Settings and tap Focus." · "Pick the Focus you turn on
    to watch (or tap + to make one)." · "Under Focus Filters, tap Add Filter, then Apex DuoView."
    · "Choose Watching a replay, turn on Hold spoilers, and tap Add." · "Apex DuoView's alerts that
    could name a result are held." · "The Driver of the Day note doesn't come up." · "The Dynamic
    Island and the Lock Screen show only the session's name and the lap." · "Apex DuoView can't
    silence other apps. In the same Focus, add F1's own apps (and any news or sports app) to the
    apps it silences."

**Untested — check later (B8-FOC)**

- All of it, on the phone (Focus filters need a real iPhone): the filter in Settings › Focus, the
  Focus turning on and off, the filter read at launch, a reminder still coming, and the Island
  turning quiet (within about 3 s of the change).
- Whether iOS holds the app's alerts while the app isn't running.
- The widget extension's two lines, checked by parsing only.

### B8-MOM My moments

- **My moments:** mark the picture's moment while you watch, then jump back to it.
  - In the multiview's top bar, the **Moments** chip has **Mark this moment**. It keeps the
    picture's time, with the lap and the time into the session, and an optional one-line note.
  - Tap a moment to jump every feed there. Swipe it, or touch and hold it, to rename or delete it.
  - The session's page lists its moments under the feeds. A tap opens the session at that moment,
    or jumps the player that already shows it.
  - Moments are kept on this iPhone only, at most 100 a session. Labels show the lap and the time
    into the session, never a result.
  - **A moment the picture hasn't reached** (one marked later on, then rewound past) shows its lap
    and time only: its note is hidden and Rename isn't offered until the picture reaches it.
    Jumping to it is allowed. On the session's page, "reached" means up to where you left off; a
    moment marked live counts by the picture's time only.
- Off: no chip, no sheet, no list and no mark. The moments stay stored and come back when it is
  turned on.
- Words this build adds: "My moments", "Moments", "Mark this moment", "Moment marked", "No moments
  yet. Tap Mark while you watch to keep one.", "This session has 100 moments. Delete one to mark
  another.", "Nothing to mark yet: wait for the picture to start.", "Rename", "Delete", "Note
  (optional)", "Save", "Cancel", "Done", "Before the start", "Lap {n} · {time}", "{time} in",
  "{time} into the video", "Tap a moment to watch from there. Kept on this iPhone only."

**Untested — check later (B8-MOM)**

- The chip's place in the top bar, the sheet over the multiview, and Rename's text field.
- The jump with every tile.
- Opening a moment from the session's page, and the jump once the timing loads.
- A note hidden after a rewind and shown again as the picture passes it.
- A session without timing.
- The switch off.

### B8-WCH Apple Watch flags

- **Apple Watch flags:** a small Apple Watch app (watchOS 27) comes with the iPhone app.
  - While a video or the multiview plays, the watch shows the event, the session and the picture's
    lap. When the picture reaches a yellow, a double yellow, the safety car, the virtual safety car,
    a red flag, the track clearing or the chequered flag, the watch taps your wrist (a different
    tap for each) and fills its screen with the flag and the lap for 5 seconds.
  - Your driver's pit stop and fastest lap too, each with its own switch on the watch (on until
    turned off). Your driver is the one set in Settings › Multiview › My driver.
  - In step with the picture: the flags are the ones the haptics already feel, and nothing is sent
    ahead of the picture or while it is paused. Dragging back clears the watch at once.
  - Flags reach the watch only while Apex DuoView is open on it (set Return to Clock to After 1
    hour for it on the watch).
  - The watch app is in a build made with `--watch` only (`scripts/install-on-duo.sh --watch` or
    `scripts/check-build.sh --watch`), which needs Xcode › Settings › Components › watchOS 27.
    Without it the iPhone app builds as before, and Settings › New in beta 8 › Apple Watch flags
    says how to get it.
  - No complications in this build.
- Off: nothing goes to the watch.
- Words this build adds:
  - **Settings:** "No Apple Watch is paired with this iPhone." · "Install Apex DuoView on your
    watch from the Watch app on this iPhone." · "Keep Apex DuoView open on your watch while you
    watch: flags reach it only then." · "This build has no watch app. Install watchOS 27 in Xcode ›
    Settings › Components, then build with scripts/install-on-duo.sh --watch."
  - **Watch:** "Apex DuoView" · "Nothing playing" · "Play a session on your iPhone. Flags show
    here when the picture reaches them." · "Paused" · "Your driver" · "Pit stops" · "Fastest laps"
    · "Choose your driver on your iPhone: Settings › Multiview › My driver." · "Lap 23/57" / "Lap
    23".
  - **Flag words (big):** "YELLOW" · "DOUBLE YELLOW" · "SAFETY CAR" · "VSC" · "RED FLAG" · "GREEN"
    · "CHEQUERED" · "PIT STOP" · "FASTEST LAP".
  - **Flag lines:** "Yellow flag" · "Double yellow flag" · "Safety car" · "Virtual safety car" ·
    "Red flag" · "Track clear" · "Chequered flag" · "Your driver pits" · "Your driver's fastest
    lap".

**Untested — check later (B8-WCH)**

- Everything on the watch.
- The build with the watch app in Xcode: the watchOS 27 platform, the companion ID
  (`$(PRODUCT_BUNDLE_IDENTIFIER:base)`), the embedding, and Swift 6 against the real
  WatchConnectivity.
- Signing the watch app through `install-on-duo.sh --watch`, on a free team especially, and whether
  the watch gets registered.
- Installing through the Watch app, and WatchConnectivity between the Duo and the watch.
- The haptics and colours, and whether flags still arrive with the wrist down.
- How far the watch lags the picture, and how long after a seek it clears: 125 ms on the phone plus
  WatchConnectivity's delivery.

### Final fixes (from the whole-beta review)

- **TV and Duo:** while the TV has the main feed, Watch This Corner (beta 7's experiment) makes no
  cuts; it waits until the main feed is back on the phone, so the TV keeps a steady picture and
  the sound stays put.
- **My moments:** the single player has its own Mark: a bookmark button in its top bar marks with
  one tap and shows the same line under it for 3 seconds.
- **Auto director:** no offers while Watch This Corner runs, so the two never move the tiles at
  once.
- **Car telemetry:** on the main tile the strip stands clear of the subtitles button's corner.

**Untested — check later (final fixes)**

- Watch This Corner running while the main feed is on the TV.
- The single player's bookmark button and its line, on the closed phone too (does the top bar
  still fit?).
- Watch This Corner started while a battle chip shows.

### What the owner must do (once)

- **The Mac build:** run `xcodegen generate` first (new folders under `DuoApp/Features`), then the
  build. Done: beta 8 (build 48) builds on the Mac and installs and opens on the iPhone Duo.
- **Group Activities (Watch together), paid account only:** a free "Personal Team" can't sign it
  (found on the first phone install), so it is off by default. With a paid account, install with
  `bash scripts/install-on-duo.sh --shareplay` (or put `DUO_SHAREPLAY = YES` in
  `Signing.local.xcconfig`); automatic signing adds Group Activities to the App ID. With manual
  signing: developer.apple.com › Certificates, Identifiers & Profiles › Identifiers › the app's ID,
  tick **Group Activities**, save, then download the profile again.
- **The Apple Watch app:**
  1. Xcode › Settings › Components › **watchOS 27** › Get.
  2. On the watch: Settings › Privacy & Security › **Developer Mode** on (it restarts).
  3. `bash scripts/install-on-duo.sh --watch` (`scripts/check-build.sh --watch` for the simulator;
     by hand, `DUO_WATCH=YES xcodegen generate`). If signing stops on the watch: open
     `DuoApp.xcodeproj`, choose the DuoWatch scheme and the watch, run it once, then run the script
     again.
  4. On the iPhone: the Watch app › My Watch › Apex DuoView › **Install** (it installs by itself
     with Automatic App Install).
  5. On the watch: Settings › General › Return to Clock › Apex DuoView › **After 1 hour**.
  - A later install without `--watch` takes the watch app off again.
  - If the watch app never shows under Available Apps, check DuoWatch › Build Settings ›
    `WKCompanionAppBundleIdentifier`: it must be the phone app's ID. If not, put a line
    `DUO_PHONE_BUNDLE_ID = <your id>` in the git-ignored `Signing.local.xcconfig` and set the key to
    `$(DUO_PHONE_BUNDLE_ID)`.
- **The Focus filter:** on the iPhone, Settings › Focus › the Focus you watch with › Focus Filters ›
  Add Filter › Apex DuoView › **Watching a replay**, turn on **Hold spoilers**, tap Add.
- **For the SharePlay rows:** a friend with an iPhone, their own Apple ID, this build and their own
  F1 TV Premium, on a FaceTime call, and both copies built with `--shareplay` (a paid account).
  Without one, mark those rows "skipped: no paid account".
- **Install once before the test round:** run `bash scripts/install-on-duo.sh` once, before the
  round starts. The script picks the iPhone Duo when several phones are paired
  (`DUO_DEVICE=<id>` picks one exactly) and stops with the phone's own status when Xcode can't
  build for it yet.

### Parked for rc.1

Every item left open by the reviews and the controller's rulings. None blocks the test round; each
is checked there and fixed in rc.1 if it shows.

- **Car telemetry:** a tile frozen for a moment by Mirror Lap's own align seek keeps its strip
  meanwhile. Picture in picture ends the strips.
- **Weather:** picture in picture ends a showing rain note. "A line on the closed phone's
  companion" is the rain note at the top of the closed multiview (ruled), not a row inside the
  companion's pages. The rain rows depend on São Paulo qualifying's video starting before the rain.
- **Weather and the auto director:** with the rain note and the battle chip (or beta 7's corner
  chip and answer card) showing at once, they leave a 64 pt gap between them (accepted, to keep
  each tag removable).
- **Auto director:** the rules stay as built and are tuned at rc.1: "closing" is a gap shrinking
  on each of 3 laps and by at least 0.9 s in all, now within 3.0 s; an untouched offer goes after
  30 s and then rests like a dismissed one; the minute between offers and the 5-minute rest are
  picture time, so a rewind forgets them.
- **Watch together:**
  - The coordinator's contract (m4): completion called before a seek lands, the play command's
    host time unused, no suspension while a player stalls. Parked until the first two-phone run;
    if wrong, the group drifts by up to about 2 s, which the catch-up corrects.
  - A pause the app makes itself (an interruption, the background) isn't told to the group.
  - Moving from the single player to the multiview leaves the session if F1 TV's stop request
    takes longer than about 3 s.
  - The button can lag a call by about a second.
  - For the owner to approve: replays of a timed session only; the single player coordinated like
    the multiview, in program-date time; the sound moving to the TV once per handover.
- **TV and Duo:**
  - A multiview opened with the TV already chosen has no dated reading for its first main feed: if
    AirPlay passes no dates, the timing falls back to its estimate, which can run ahead of the TV.
    A cheap guard was proposed, not built: if another tile of the same video has a date, show no
    picture time rather than the estimate.
  - N5: a refreshed live main feed on the TV with no dates could take the old stream's date offset
    if iOS reuses the old item's memory (four rare conditions at once). Fix: hold the item weakly
    and compare it.
  - At the handover the multiview may pause itself or freeze its other tiles; picture in picture
    on AirPlay may be black.
- **Subtitles:** the button on the main tile, in place of a tile menu, is for the owner to approve.
- **Siri and Shortcuts:** switched off, the shortcuts stay listed (iOS can't hide them). Siri's
  driver list is the last loaded session's, and is empty until a session's timing has loaded once.
  A cold launch's waits may approach Siri's time limit.
- **Spoiler-safe Focus:** Hold spoilers is off by default (iOS's own on/off for a filter; for the
  owner). There is no App Intents extension, so whether the alerts are held while the app isn't
  running is for the phone. The watch isn't quieted by the Focus. The countdown widget stays as it
  is: during a delayed replay it can say "Live now" or move on to the next session, which tells the
  session's state but not its outcome; quieting it needs an App Group flag.
- **My moments:** without timing, a replay moment marked on an onboard is compared with a main
  feed's bookmark (and the reverse); the fix is to keep each moment's feed and match it with the
  bookmark's. Rare: if wrong, one note shows early. A moment marked live always hides its note on
  the session's page. The page's 0.25 s redraw keeps running under a player's cover (a small read).
- **Apple Watch flags:**
  - After a seek back, the watch can clear later than 250 ms by WatchConnectivity's delivery time
    (the phone checks every 125 ms); it shows a lap, never a result (ruled).
  - A "Paused" status, and the lap scrubbed to while paused, go to the watch; flags never do
    (ruled).
  - Switched off, WatchConnectivity stays activated until the app quits (iOS has no way to
    deactivate it).
  - The watch project keeps a `copy:` line XcodeGen may not need.
  - The companion ID (`:base`) and signing on a free team are unproven until the Mac build.
  - A double yellow shown while the track is already yellow is never sent.
  - For the owner: the watch's two switches start on; green follows any flag but the chequered
    flag; your driver's pit stops and fastest laps go to the watch even with its switches off (it
    filters them); the fastest lap trusts F1's mark.
- **Keep or switch off:** each feature is marked in the round. One that doesn't work is switched
  off for v1.0 or removed by the recipe below, and listed for rc.1.

### Removing a beta 8 feature

A feature that is dropped comes out on its own, as the spec's "Removable" rule says. Its commits
are found by their titles, never by a hash: `git log --oneline --grep '^<tag>[ :]'` (every beta 8
commit is the tag and a colon, as in "B8-TEL: …") lists them. Revert them newest first. The shared
commit "Beta 8: Settings › New in beta 8, one switch per feature, on until turned off" stays, and so
do the untagged docs and version commits. Where a revert stops on a line in a shared file, keep the
other features' marked lines and drop this one's: in `AppModel.swift` the features' hook lines sit
next to each other (as beta 7's do), and each track's step file was created by its first tag and
added to by the others (`stage5a-beta8.js` by B8-TEL, `stage5b-beta8.js` by B8-SUB,
`stage5c-beta8.js` by B8-MOM, `stage5d-beta8.js` by B8-WCH), so keep the other tags' rows. Then
check that the feature's folder under `DuoApp/Features/` is gone and
`grep -rn "<tag> hook" DuoApp DuoWidgets Packages scripts project.yml` finds nothing; delete its
case from `Feature`, with its tag, title and footer in `FeatureText` (DuoCore `Multiview/Features.swift`:
its Settings row goes, and its stored switch is ignored); take its rows off the checklist page; run
`xcodegen generate`, then the DuoCore tests; and add a line here. To keep a feature in the app but
switched off for v1.0 instead, its default in `FeatureSettings` changes (every switch reads on
when unset): a small change for rc.1.

Three caveats from the final review, each checked on a scratch clone of `main`:

- **Revert; on a conflict, delete only that tag's lines.** Never take a feature out by deleting its
  marked lines alone. Two shared lines were changed rather than added: B8-TEL's `cardCars` in
  `TimingController.swift`, and B8-WX's `return HeaderTimeline(` call in DuoCore's `Timing.swift`.
  `git revert` gives build 47's lines back; deleting the marked lines by hand removes `cardCars`'
  body and the call's last argument, and the build breaks.
- **B8-MOM needs an order.** Revert B8-AI's two Mark commits first, newest first: `23ec752` ("B8-AI:
  the Shortcuts row counts the Mark a moment tile…") and then `c51e2ca` ("B8-AI: "Mark a moment" for
  Siri…"). `--grep '^B8-MOM[ :]'` alone leaves `MarkMomentIntent.swift` naming
  `MomentsController`. The hashes in track C's report are its worktree's and none of them is on
  `main` (the merge rebased): find commits by their titles, as above, or by these two hashes.
- **Lines no mark can carry.** B8-SP's `NSSupportsGroupActivities` and `DuoSharePlay` (two lines
  each in `DuoApp/Info.plist`), the `DUO_SHAREPLAY` block in `Config/Signing.xcconfig` and the file
  `DuoApp/DuoApp-SharePlay.entitlements` have no tag. B8-SP's revert takes them out; a removal by
  hand must delete them too, and set `CODE_SIGN_ENTITLEMENTS` in `project.yml` back to
  `DuoApp/DuoApp.entitlements`.

Two hook lines from the final fixes name beta 7's Watch This Corner (E26), so dropping E26 at rc.1
touches them:

- B8-TV's line in `MultiviewController.canCornerCut` sits inside E26's own block ("E26 hook: Watch
  This Corner's cut and restore") and goes with it, harmlessly.
- B8-DIR's second line in `AppModel.swift` (`director?.otherDirectorRuns = …`, quiet while Watch
  This Corner runs) names E26's `corner` and `.watchThisCorner`. Removing E26 must delete that line
  by hand; `otherDirectorRuns` then stays `false` and nothing else changes.

- **B8-TEL, Car telemetry:** `git log --oneline --grep '^B8-TEL[ :]'`; the folder
  `DuoApp/Features/Telemetry/`; the `// B8-TEL hook` lines in `AppModel`, `MultiviewView`'s tile,
  `PlayerControls`, `PlayerView` and `TimingController` (one of them, `cardCars`, is a changed line:
  the revert gives build 47's back); DuoCore's `Telemetry.swift` and `TelemetryTests`.
- **B8-WX, Weather:** `--grep '^B8-WX[ :]'`; `DuoApp/Features/Weather/`; the hook lines in
  `AppModel`, `MultiviewControls`, `MultiviewView` and `PlayerView`, and in DuoCore's `Timing.swift`
  (`HeaderTimeline`'s conditions, with one changed argument line: the revert gives the old one
  back); `Weather.swift` and `WeatherTests`.
- **B8-DIR, Auto director:** `--grep '^B8-DIR[ :]'`; `DuoApp/Features/Director/`; the hook lines in
  `AppModel` (two: the registration, and `otherDirectorRuns`, which names E26) and `MultiviewView`'s
  top stack; DuoCore's `AutoDirector.swift`,
  `DirectorPlacement.swift` and their tests.
- **B8-SUB, Subtitles in multiview:** `--grep '^B8-SUB[ :]'`; `DuoApp/Features/Subtitles/`; the hook
  lines in `MultiviewController`, `MultiviewView`'s tile and `AppModel`; DuoCore's
  `MultiviewSubtitles.swift` and its tests.
- **B8-TV, TV and Duo:** `--grep '^B8-TV[ :]'`; `DuoApp/Features/TVAndDuo/`; the hook lines in
  `MultiviewController` (the property, `applyRole`, `timingClock()` and `canCornerCut`, inside
  E26's block), `MultiviewControls`' top
  bar, `MultiviewView`'s tile and `AppModel`; DuoCore's `TVAndDuo.swift` and its tests. The newest,
  "B8-TV: merge fix: one AirPlay chip in the top bar", goes first: it puts back a line a later
  revert takes out.
- **B8-SP, Watch together:** `--grep '^B8-SP[ :]'`; `DuoApp/Features/WatchTogether/`; the hook lines
  in `MultiviewController`, `PlayerController`, `MultiviewControls`, `PlayerControls` and
  `AppModel`; DuoCore's `WatchTogether.swift` and its tests. Also the lines no mark can carry, which
  the revert takes out: `com.apple.developer.group-session` in `DuoApp/DuoApp.entitlements` and
  `NSSupportsGroupActivities` in `DuoApp/Info.plist`, two lines each. The Group Activities capability can then come
  off the App ID.
- **B8-AI, Siri and Shortcuts:** `--grep '^B8-AI[ :]'`; `DuoApp/Features/Shortcuts/`; the hook
  lines in `AppModel`; DuoCore's `Shortcuts.swift` and its tests. It comes out on its own.
- **B8-FOC, Spoiler-safe Focus:** `--grep '^B8-FOC[ :]'`; `DuoApp/Features/SpoilerFocus/`; the hook
  lines in `AppModel`, `IslandController`, `VoteController`, `ReminderService`,
  `DuoWidgets/FlagRingLiveActivity.swift` (two added `.grayscale` lines) and DuoCore's
  `FlagRing.swift` (`quiet`); `SpoilerFocus.swift` and its tests. It reverts with no conflict.
- **B8-MOM, My moments:** first revert B8-AI's two Mark commits, newest first: "B8-AI: the
  Shortcuts row counts the Mark a moment tile (revert with the Mark commit); drop an unused line"
  (on its conflict, keep HEAD's `Shortcuts.swift` and its test), then "B8-AI: "Mark a moment" for
  Siri, Shortcuts and the Action button (with B8-MOM; revert this before B8-MOM)". Then
  `--grep '^B8-MOM[ :]'`, newest first; `DuoApp/Features/Moments/`; the hook lines in `AppModel`,
  `MultiviewView` (three), `MultiviewControls`, `PlayerControls` (the single player's Mark) and
  `DetailView`; DuoCore's `Moments.swift` and its
  tests. Moments already kept stay in the phone's settings under `moments.`: harmless.
- **B8-WCH, Apple Watch flags:** `--grep '^B8-WCH[ :]'`; the folders `DuoApp/Features/WatchFlags/`
  and `DuoWatch/`, and `project-watch.yml`; the hook lines in `AppModel`, `project.yml` (the
  include line), DuoCore's `Package.swift` (the line that adds watchOS), and
  `scripts/check-build.sh` and `scripts/install-on-duo.sh` (`# B8-WCH hook`); DuoCore's `WatchLink.swift`, `WatchFeed.swift`
  and their tests.

**Order notes from the tracks**, each tried with `git revert --no-commit` on a scratch copy:

- Track A: reverting B8-DIR, then B8-WX, then B8-TEL, newest first, gave the tree before beta 8
  exactly. Reverting B8-TEL alone, with the other two kept, conflicts in `AppModel.swift` and in
  `stage5a-beta8.js`.
- Track B: the B8-SP commits, then B8-TV's, then B8-SUB's, newest first, each revert cleanly in
  turn. Reverting one in the middle alone conflicts only on neighbouring hook lines and the shared
  step file.
- Track C: B8-FOC and B8-AI each come out on their own; B8-MOM only after B8-AI's two Mark commits.
  Each trial type-checked with 0 errors.
- Track D: B8-WCH's shared lines are all whole hook lines (two in `AppModel.swift`, one each in
  `project.yml` and `Package.swift`, and the scripts' lines); the review checked that deleting
  `project.yml`'s line gives the file from before beta 8 exactly.
- The tracks' trials were run before the merge. On `main` the hook lines of all four tracks sit
  together in `AppModel.swift`, `MultiviewView.swift`, `MultiviewControls.swift` and
  `MultiviewController.swift`, so expect the same neighbouring-line conflicts there.

### Repository — Prettier and swift-format

- The docs, the test checklist's scripts and pages, and the YAML are formatted with Prettier
  (`scripts/format.sh`), and CI checks it. Swift is not Prettier's. The README shows a Prettier
  badge. The formatting commit is listed in `.git-blame-ignore-revs`.
- The Swift is formatted with swift-format (`.swift-format`: 4 spaces, lines up to 120), by the same
  script, and CI checks it. 53 files every beta 7 experiment touched wait in `.swift-format-skip`
  until rc.1's keep or drop, so each experiment can still be removed by reverting its commits. The
  formatting changes layout only: the whole app type-checks as before and all 1,221 DuoCore tests
  pass.

### Build 47 — layout fixes from the phone

- Up next: a picture left out on purpose (no spoilers) no longer looks like one that failed to
  load. The block is a calm dark gradient with a symbol for the kind of video, chosen from F1 TV's
  subtype and genre only, never a title (a chequered flag for a session, a microphone for a show,
  analysis or press conference, a camera for other videos, a calendar for the weekend card) and
  "Picture hidden · no spoilers". A video page shown plainly has the same
  block. VoiceOver says once, on Up next's heading, that pictures are hidden to avoid spoilers.
  Words this build adds: "Picture hidden · no spoilers", "Pictures are hidden to avoid
  spoilers", "Picture hidden to avoid spoilers".
- Race Weekend, Paddock and Archive: rows of tiles stop at the edge of the safe area, so on the
  Duo no tile sits under the tab rail or the bell and gear, and a tap in the strip beside them
  opens nothing; the last tile still scrolls fully into view.
- Multiview's top bar: Close is always first and whole (it could be pushed off screen). Every
  chip shows its name in every pose, Mirror Lap included. When the chips don't fit, they scroll
  sideways and fade at the edge that has more. A toggle that is on lights its icon red: Mirror
  Lap, and Then and Now while its pane shows (in every pose; before, only on the closed phone).
- Scrub Deck: the legend sits further in from the edge and never truncates; the hint beside it
  keeps its full width where there is room.
- Team radio panel: its resize handle has a row of its own under the clips, off the newest
  clip's play button, and each clip's row is at least 44 pt tall.

**Untested — check later (build 47)**

- Up next on the phone: hidden tiles show the symbol and "Picture hidden · no spoilers", and the
  line drops out at the largest text sizes; a loading or missing picture is still a plain block.
- Race Weekend on the closed Duo: no tile under the rail, the bell or the gear; scrolled to the
  end, the last tile is whole with a 16 pt margin. The same in Paddock and Archive.
- Multiview closed and in laptop with the Scrub Deck: Close shows, the chips scroll with a fade,
  Feeds can be reached; flat and book look as before, title included; the Switch layout and Map
  tips still point at their chips.
- Team radio panel: the handle resizes from its own row; the newest clip's play button is clear.
- Scrub Deck: "Radio" in the legend is clear of the edge, and in the laptop pose the hint "Drag to
  move every feed · tap a marker or a line" is whole beside the legend.
- Race Weekend on the closed Duo: a tap on the blank strip beside the gear and the rail opens
  nothing.

### Build 46 — a floating fold control, and two fixes

- **A floating fold control, for the simulator:** while Settings › Debug › Simulate fold is on, a
  small chip floats over everything, the multiview, the single player, the Kitchen Board, sheets
  and Settings included: "Fold: Book 95°", the simulated posture and hinge angle. It can be
  dragged anywhere; tapped, it opens the same Posture choices and Hinge angle slider as Settings
  (the same `FakeFoldProvider` calls), and its ✕ folds it back into the chip. Its place is kept
  for the app's run. It is a window of its own above the app's window, on the app's own scene: a
  SwiftUI overlay on the root sits under a full-screen cover, a window above covers them all.
  Touches outside the chip go through to the app, it never becomes the key window, and it leaves
  the status bar, the home indicator and rotation to the app's own screens (the last full-screen
  presentation, so a sheet over a player doesn't bring the status bar back). It stays while a
  cover is up, even if the root's views leave the window under it. It never shows in the
  E28 tent's outer-screen scene. With Simulate fold off (always, on the phone) there is no extra
  window at all. The checklist's simulator rows that needed a pose or hinge change while a
  multiview plays now use it: the hinge dial and its pause, the dial under Then and Now, the
  Kitchen Board closing on a posture change, unfolding on a closed-phone card, the recap under a
  cover, and the Driver of the Day note under "Back to where you were". Rows that need a switch or
  a Pretend button mid-multiview still can't be done there (Settings can't open over it).
- **Watch This Corner (E26):** with no multiview open, its Settings row now says what it needs:
  "Needs a multiview with the circuit map and two onboards playing". The line it had ("… not
  available for this session") could only show while a multiview was open, which Settings never
  is. The change is in E26's own files (titled `E26 …`), so the removal recipe takes it out with
  the experiment.
- **A paused tile after a rewind:** a seek back now moves every frozen feed with the others,
  still paused: the struggle rule's (beta.6's behaviour until now, which build 42 kept), a speed
  hold's and Then and Now's hold, as well as the heat guard's. So no tile keeps a picture from
  later than the main one: the anti-spoiler rule holds for them as for the playing tiles. Forward
  seeks are as before (frozen feeds stay put and line up when they come back), and so is the
  freeze's own bookkeeping: its 30 s without a stall, a tap's bring-back and the feed with the
  sound. This changes the app with every switch off. Each feed moves from where it is or, while
  a seek is still in flight, from that seek's target (`currentTime()` can still read the old place
  then), so two seeks back in quick succession (two VoiceOver adjusts on the Scrub Deck, two
  marker taps) move every feed by the same total and leave no paused tile ahead of the picture.
  The seek's line no longer names the heat guard's set, so a revert of E25 stops on it: keep the
  build 46 line.
- Words this build adds: "Fold: {posture} {angle}°" (the chip) and "Needs a multiview with the
  circuit map and two onboards playing". The open chip reuses Settings' "Simulate fold",
  "Posture", "Hinge angle" and the posture names, and VoiceOver's "Close".
- Version: 1.0-beta.7.1 (build 46).

**Untested — check later (build 46)**

- The Mac build: the fold control's UIKit calls were type-checked here only against stand-ins
  written from Apple's documentation: the window's level (`UIWindow.Level(rawValue:)`), the
  `hitTest(_:with:)` and `canBecomeKey` overrides, `didMoveToWindow`, `UIScene.session.role`, and
  the status bar, home indicator and orientation overrides on a `UIHostingController` subclass.
- First, in the simulator with Simulate fold on: the chip stays while the multiview and the
  single player are open (it must not go as a cover comes up). Then: it shows over the rooms,
  Settings, a sheet, the single player, the multiview, the Kitchen Board and the lamp. Taps, scrubs and drags beside it
  reach the app. It drags, opens, its Posture choices and slider change the fold at once, and ✕
  folds it back. Turning Simulate fold off removes it; on again, it is where it was left.
- The status bar, the home indicator and rotation in the players and on the Kitchen Board are as
  before while the chip shows, also with a sheet up over a player (Feeds, Then and Now's list),
  and after a cover opens or closes (is the chip's window asked again?). If not, the fallback is a
  window only as big as the control, moved on drag. Typing (sign-in) still works.
- The chip never shows on the tent's outer screen (E28 with an external display).
- VoiceOver: the chip reads "Fold: Book 95°" and opens with activate; the slider reads its angle.
  Xcode's Accessibility Inspector (the simulator rows for voice questions and the tent use it)
  still reaches the app's buttons under the chip's window.
- Settings › Experiments › Watch This Corner shows "Needs a multiview with the circuit map and two
  onboards playing", switch on or off.
- A scrub back while feeds are paused to keep the main feed smooth (and under Then and Now's hold
  or a speed hold): the paused tiles go back too and stay paused; 30 s without a stall or a tap
  brings them back in step; the sound stays where it was. Two seeks back in quick succession (two
  VoiceOver adjusts or two marker taps on the Scrub Deck, two scrubber releases): no tile, paused
  or playing, ends up ahead of the main picture.
- On the phone (Simulate fold off): nothing new shows.

## v1.0-beta.7.1 — First Mac build (pre-release, not tested on the phone yet)

A fix release for beta 7 (builds 43 to 45). The published beta 7 didn't compile: its first Mac
build stopped at three errors in the Island. Beta 7.1 fixes those and the two problems a compile
sweep found, and is the first version of betas 4 to 7 that builds on the Mac, with **0 warnings**
(owner's Mac, 2026-12-02). It also ships the open-source licence texts inside the app, holds the
opening screen longer and credits its creator there and in Settings. Nothing else in the app changes; everything in beta 7's list below still
waits for the test round on the phone.

### Build 45 — the creator's credit

- The opening screen shows "Created by **untamed-jr** · github.com/untamed-jr" under the version.
- Settings › About adds "Created by untamed-jr" with github.com/untamed-jr, which opens the GitHub
  profile in Safari when tapped. Words this build adds: "Created by untamed-jr".

**Untested — check later (build 45)**

- The credit line fits on the opening in every pose, the closed outer screen included.
- Settings › About › Created by untamed-jr opens the profile in Safari.

### Build 44 — a longer opening

- The opening screen holds for 2.5 s after the small print appears (it was 1 s), so it can be
  read: about 4 s in all. With Reduce Motion it holds 2.9 s. A tap still skips it at once.

**Untested — check later (build 44)**

- The opening shows for about 4 s on the phone in every pose, and a tap skips it.

### Build 43 — the compile sweep and the first Mac build

Three reviewers read every app file changed since the owner's last Mac build and type-checked the
whole app in Swift 6 against DuoCore and stand-ins for Apple's frameworks. They found nothing that
stops the build, and two things to fix:

- Reminders: the notification request is now built outside the main actor, so the Mac build can't
  report it being sent across actors.
- Voice questions (E27): the microphone tap uses `installAudioTap`, because iOS 27 deprecates
  `installTap`, which would have been a warning.
- The Island: the first Mac build of betas 4 to 7 stopped at three errors in
  `IslandController` ("sending … risks causing data races"): in iOS 27 a Live Activity can't be
  handed between threads. Only the activity's id crosses now, and the update and end calls look
  it up where they run. After that fix the app builds for the simulator with **0 warnings**
  (owner's Mac, 2026-12-02).

- Licences: Settings › Credits and licences › **Licence texts** shows the full MIT notices of
  Apex DuoView, Apexview, eXhumer's f1tv-api and eXViewer, and FastF1, plus F1DB's CC BY 4.0
  attribution. The MIT licence asks for these in every copy, so they now ship inside the app;
  `THIRD-PARTY-NOTICES.md` holds the same texts in the repository. Words this build adds:
  "Licence texts".

**Untested — check later (build 43)**

- Settings › Credits and licences › Licence texts opens, scrolls, and its text can be selected.

- The Mac build passed (0 warnings). These were the places the sweep marked as most likely to
  fail; none did, but they are still the first to check if a later SDK complains (sweep reports
  1–3 in `.superpowers/sdd/2026-12-02-finish/`, git-ignored):
  - `installAudioTap` and `AVAudioPCMBuffer(copying:)` in `VoiceListener`, written from Apple's
    documentation, not a Mac build;
  - ActivityKit's `AlertConfiguration` being Sendable (Island);
  - `DictationTranscriber`'s initialiser, options and Sendable (radio transcripts);
  - the glass button styles and `glassEffect` (Rivals strip, Logbook, vote note);
  - SafariServices in the vote sheet; UserNotifications in reminders;
  - the `@objc` observer in `ScreenProbe`.
- Voice questions: hold Ask and speak; the words still appear (the new tap's copied buffer).
- On the phone: closing the player's Now Playing session doesn't trap (`removePlayer`).

## v1.0-beta.7 — Real device (pre-release, not tested yet)

Beta 7 is built (builds 35 to 42) and has not been tried on the phone. It is the beta of the real
phone: seven experiments to try on the Duo, each behind its own switch in Settings › Experiments.
Every switch is off by default, and with them all off the app is beta.6. Each experiment is tried
in the test round, then kept or dropped; a dropped one comes out by the recipe below. Everything
here was checked on a computer only: the syntax of every changed file, the controllers
type-checked in Swift 6 against DuoCore with stand-ins and run in small Swift 6 programs, the
removal recipe run for each experiment alone in a scratch copy of the app, and DuoCore's tests
(1,220 on main at build 42: 257 + 678 + 51 + 234, against the São Paulo race and qualifying data
and synthetic values). The owner's Mac build is the first real compile of the app changes. Like
betas 4 to 6, it is published as a pre-release before testing; the owner tests betas 4 to 7 once,
in one round: the Mac build, the simulator, then the phone across one live race weekend.

- **The switchboard** (build 35): Settings › Experiments, above Debug. One switch per experiment
  in the build, each with a one-line footer, all off until you turn them on. A switch that has to
  ask something first goes back off if that fails, and its row says why; a switch with a Debug
  helper has a "More" page.
- **E24, Hinge dial** (build 35): in book or laptop, in a multiview with timing, the hinge angle
  steps the layout through "Picture", "Picture and data" and "Data": more open, more picture. It
  works only while the hinge mixer is off.
- **E25, More than four feeds** (build 36): up to nine feeds in a multiview, with grids for each
  pose, and a heat guard that pauses feeds 5 to 9 when the phone is warm ("serious") until it has
  been cool for 2 minutes.
- **E26, Watch This Corner** (build 37): pick a corner, and the main tile cuts to each car's
  onboard as that car reaches it, among the onboards already playing. A cut only moves tiles; Stop
  puts them back.
- **E27, Voice questions** (build 38): hold Ask and ask about the race (a position, a gap, the
  leader, the lap, tyres, stops, the flag, the fastest lap, the next session). The answer comes
  from the app's own data at picture time. The microphone runs only while Ask is held, speech is
  recognised on the phone only, and nothing is saved or sent.
- **E28, Two-audience tent** (build 39): with the phone open on a table, the outer screen shows
  the closed phone's pages (Picture, Radio, Gap) to the person opposite, if iOS offers that screen
  to the app while the phone is open (O1).
- **E12, Race Table** (build 40): flat between two people, each half turned to face its viewer,
  with its own feed, a strip with that viewer's car, "Change car" and "Sound here".
- **EKB, the Kitchen Board starts by itself** (build 41): stand the phone half-open during a
  session; after 15 s still, beta.6's Kitchen Board opens, and picking the phone up closes it.
  Device motion needs no permission and nothing is stored.
- **Fixes from the review** (build 42): removing E25 no longer breaks the build; the heat guard's
  held feeds move back with a seek; a Race Table car picked before a seek never lands; with the
  tent's switch off, the outer display is let go; nothing from the radio is heard while Ask is
  held; codes that are English words ("had", "per") are the word, not a driver; and more. See the
  section for build 42.

### Untested — check later (all of beta.7)

One list for builds 35 to 42, in the order to do it: the Mac build first, then the simulator, then
the phone, then a live race weekend. It stands in place of the spec's owner checks: T-B (the Mac
build), T-S (each experiment's "Try it"), T-M (the mode sweep) and T-E (the experiments, each kept
or dropped). It holds the open items O1 to O10, every build's own list, and the device checks from
betas 1 to 6 that the mode sweep names. Where build 42 changed what an earlier line said, the line
here says what is true now. The lists under each build below stay as they were written. The same
rows, with a tick box and a keep-or-drop column, are in `docs/testing/beta7-test-checklist.html`.

**First, on the Mac (the build, T-B)**

- **The first checks, in this order** (build 42):
  - E28 off: the app launches and a window shows, also after the app is killed in the background.
    The app has an app delegate since build 39, which answers
    `application(_:configurationForConnecting:options:)` with
    `UISceneConfiguration(name: nil, sessionRole:)` for the app's window: SwiftUI should still fill
    in its own scene delegate;
  - E28 off with an external display: it behaves as in build 38 (the configuration iOS chose for
    it is handed back);
  - deprecation warnings on Speech (`SFSpeechRecognizer`, `SFSpeechAudioBufferRecognitionRequest`,
    `AVAudioApplication.recordPermission`, `requestRecordPermission()`, the engine's input tap)
    and on the scene API (`application(_:configurationForConnecting:options:)`,
    `UISceneConfiguration(name:sessionRole:)`, `.windowExternalDisplayNonInteractive` and
    `requestSceneSessionDestruction(_:options:errorHandler:)`);
  - `MultiviewView.body`'s type-check time (one more term in Driver of the Day's `covered:` since
    build 42); if it times out, move the `covered:` expression into a computed property;
  - Hinge dial (E24) with the Kitchen Board starting by itself (EKB): standing the phone like a
    book moves the hinge, so the dial may change the layout, and store it, under the board.
- `xcodegen generate` first, for the new folder `DuoApp/Experiments` and its seven experiment
  folders: `HingeDial`, `MoreFeeds`, `WatchThisCorner`, `VoiceQuestions`, `Tent`, `RaceTable` and
  `BoardAutoStart`. Then the zero-warnings build of build 42. No new target; CoreMotion is linked
  by its import (no project change).
- Not compiled here, under Swift 6's checks:
  - build 35: `ExperimentsSettingsSection` (since build 42 the row reads the gate's `revision`),
    `HingeDialOverlay`, and the multiview's and Settings' new lines;
  - build 36: `HeatNote`, the More page, and the new lines in `MultiviewController`,
    `MultiviewView`, `FeedTile`, `FeedsEditor`, `PresetsView` and `AppModel`;
  - build 37: `CornerPicker`, `CornerChip`, `CornerButton`, `cornerCutsInstant`, and the new lines
    in `MultiviewController`, `MultiviewControls`, `MultiviewView` and `AppModel`;
  - build 38: `AskButton` (since build 42 it reads the scene phase), `AnswerCard`, `VoiceMorePage`,
    and the new lines in `PlayerControls`, `PlayerView`, `MultiviewControls`, `MultiviewView` and
    `AppModel`;
  - build 39: `TentOuterView` (since build 42 its `onChange` of the switch), `TentPanel`,
    `TentButton`, `PlayerLayerView`, the `tentPanel` modifier, the `tent` symbol for the chip, and
    the new lines in `MultiviewControls`, `MultiviewView`, `AppModel`, `DuoApp`,
    `RadioScannerView` and `GapThermometerView`;
  - build 40: `RaceTableHalfOverlay`, `RaceTableOverlays`, the `.glass` button style and the two
    symbols on the strip's buttons, and the new lines in `MultiviewView`, `MultiviewController`
    and `AppModel`;
  - build 41: `BoardAutoMorePage`, and the new lines in `AppModel` and `RootView`;
  - build 42: the changed lines in `MultiviewView`, `GapThermometerView`, `RadioScannerView` and
    `PlayerControls`.

**Then, in the simulator (T-S, each experiment's "Try it")**

- **Settings › Experiments:** seven rows above Debug, each with its footer, all off, and under them
  "Experiments are off until you turn them on. Each is tried on the Duo, then kept or dropped."
- **Hinge dial (E24, build 35):** turn on Settings › Experiments › Hinge dial, then Settings ›
  Debug › Simulate fold › Book (and Laptop), open a multiview with timing, and move the fake
  hinge-angle slider: the layout steps through the three stops and the chip names each; ⟳ shows
  "Dial paused" and holds until the posture changes; with the hinge mixer on, nothing moves and
  the row says why.
- **Laptop, one feed, timing in** (left as built at build 42): opening the phone to the Picture
  stop leaves the Scrub Deck up and shows no chip; Picture and data and Data still change the
  layout with their chips.
- **The row's line with the hinge mixer on:** turn on the hinge mixer, then Hinge dial; the line
  shows under the switch at once, and goes once the mixer is off and Settings is opened again.
- **The dial under Then and Now** in book or laptop: moving the hinge changes nothing and shows no
  chip; a "Dial paused" from before still holds when the pane closes in the same posture.
- **Nine replay feeds for 10 minutes (E25, build 36):** on the São Paulo race replay, fill nine
  slots and step ⟳ through each pose's layouts. Swap, drag and give the sound to feeds 5 to 9.
- **The heat guard with "Pretend the phone is warm":** feeds 5 to 9 pause and the note shows; a
  tap on a held tile swaps it into the main spot, and the sound goes with it: four pictures;
  "sound on" a held tile plays it (five pictures) until the sound moves; they come back about 5
  minutes later (3 minutes pretending, then 2 cool). iOS's thermal-state notification itself was
  not run here.
- **Warm, scrub back** (build 42): tiles 5 to 9 show the earlier moment.
- **`preferredMaximumResolution` on small tiles:** feeds 5 to 9 ask for 640 × 360 on tiles under
  320 pt, while the main feed stays uncapped.
- **"Keep four spots" with nine slots:** one to four feeds show four spots and keep their data
  layouts; a feed added in slot 6 from the editor shows spots up to it.
- **Tap a car in Race Engineer with four feeds and nine slots:** the onboard replaces one of the
  four (or fills an empty one of them) and the console stays. The same for the tower and map in
  the Director's Desk, Rivals' strips and Mirror Lap. With an empty slot among the first four
  while a fifth slot has a feed, a tap can still fill that empty slot and bring the wide layouts.
- **Turning "More than four feeds" off with nine feeds open:** the open multiview keeps nine until
  it closes, and the guard keeps running for it.
- **Turn 1 on the São Paulo replay (E26, build 37),** with four or more onboards: the cuts follow
  the cars through the Senna S, the chip names each, Stop puts the tiles back. The no-glide
  transaction (`.transaction(value:)` inside the placement's `.animation`) is SwiftUI's and was
  not run here: the cut should not glide.
- **Cuts with nine feeds,** with "More than four feeds" on: cuts among up to eight onboards, and
  with "Pretend the phone is warm", never to a held tile.
- **Stop after a feed edit:** the tiles stay as the editor left them; after a swap by hand too.
- **Stop with the first main feed paused** (nine feeds and "Pretend the phone is warm" started
  mid-run, the sound moved off it first): the tiles stay as the cuts left them.
- **A seek, a scrub and Unfold to See's jump** while the cuts run: the chip waits, and no cut comes
  from before the seek. **Picture in picture and the struggle freeze** while they run: no cut until
  they end.
- **A feed lining up slowly** (build 42): cuts go on to the other cars meanwhile.
- **Voice questions' prompts (E27, build 38):** turning it on asks for the microphone, then speech
  recognition, with the new reasons; a refusal of each leaves the switch off with its line; turned
  on again after a refusal, the switch shows off again, also when the same refusal comes twice
  (build 42; the microphone off in iOS Settings).
- **More › "Type a question":** the spec's examples answer on the race replay ("Where is
  Hamilton?", "Gap between Norris and Piastri?", "What tyres is Verstappen on?", "How many laps to
  go?", "When is the next race?"); anything else gets the help line. In the simulator the
  microphone is the Mac's.
- **Questions with words that are codes** (build 42): "Has anyone had a pit stop?" asks which
  driver; "Where is Hadjar?" answers.
- **Holding Ask:** the press held for up to 10 s while the controls' 4 s hide timer runs (the
  button keeps them up); a press that iOS cancels (a notification, the controls hiding) still ends
  listening; VoiceOver's activate starts, then ends it.
- **Ask and the radio** (build 42): a clip playing when Ask is pressed stops; hold Ask while the
  closed Scanner would play a clip: no clip and no feed sound is heard at all while it is held;
  press Ask with "Couldn't load this clip" showing: the note stays.
- **Ask and leaving the app** (build 42): start listening with VoiceOver's activate, then lock the
  simulator or go home: listening ends at once.
- **The answer card:** its place under the top bar, and beside the corner chip or the heat note
  when those show (each keeps its own inset, with a 64 pt gap); a seek clears it, and so does any
  step back of picture time, even the small one when the multiview's main feed changes (a swap or
  a corner cut).
- **A press that ends by itself:** listening ends on any route or format change of the engine;
  whether iOS sends one just after the microphone starts, which would end each press at once.
- **Closing the player while Ask is held:** the session goes back as it was and nothing is left
  recording.
- **The Ask buttons:** the single player's is its icon alone (build 42), and VoiceOver still reads
  "Ask" or "Listening…"; in the multiview's bar, "Ask" becomes "Listening…" while held and the
  press stays on it.
- **The tent on the simulator's external display (E28, build 39)** (I/O › External Displays, the
  same scene role): the tent's scene connects with the switch on, Picture shows the main feed,
  Radio and Gap follow the panel, a seek rebuilds them; a display connected before the switch is
  turned on stays as iOS shows it, at least until it is reconnected.
- **The tent and its switch** (build 42): with the outer screen showing the tent, turn the switch
  off: the tent's window goes at once and its scene session is ended; whether iOS then shows the
  display as before. A kept tent session coming back with the switch off makes no window and is
  ended. Turn the switch on again with the display still attached: the tent comes back only after
  the display reconnects.
- **Whether iOS keeps the external display's scene session between connections:** if it does, the
  app delegate isn't asked again, and a session made with the switch off never becomes the tent.
- **SwiftUI with an app delegate's scene configuration:** the tent's `UISceneConfiguration` with
  `delegateClass = TentSceneDelegate`, its `UIWindow(windowScene:)` shown with `isHidden = false`
  (not made key, so the inner screen keeps focus), and its `UIHostingController`.
- **Two picture layers on one player — watch the inner main tile:** if only the newest layer shows
  the picture, the inner screen's main tile goes black when the outer Picture page appears.
- **The outer Radio page:** transcripts appear for the tent's driver while it shows (its own
  surface, "tent.scanner"), with no ▶ (build 42); Rivals in book keeps playing its clips by
  themselves, panned, with the outer page on Radio, through seeks.
- **The outer pages' driver and pair** (build 42): no change of driver at a change of lead; the Gap
  page's pair is found once and held, so it doesn't flip between the car ahead and the one behind;
  a driver who is out shows "{CODE} is out — swipe for another pair", never P1 and P2.
- **The tent's look:** the outer pages' colours (the app's tint is set on the tent's own root;
  check the text colour too); the panel's height, the chip beside the other buttons on a narrow
  bar, and VoiceOver's adjustable rows.
- **Simulated flat in landscape (E12, build 40):** Settings › Debug › Simulate fold › Flat, the
  simulator turned to landscape, two feeds: ⟳ reaches the Race Table last and comes back to the
  first layout; both halves face outwards, the tiles 16:9 and the strips readable from each end.
- **Watch This Corner with the Race Table:** a cut to the right half's car makes the two halves
  trade cars; cuts to a hidden feed replace the left half's. Whether a trade turns a tile half a
  turn on the way.
- **"Change car" with the sound on that half:** the old feed keeps the sound out of sight, under
  the left tile, until "Sound here" is pressed on a half.
- **"Change car", then a seek back before the car arrives** (build 42): the half keeps its car.
- **Slot 1 empty** (build 42): three feeds with slot 1 emptied in the feeds editor, then "Change
  car" on the right half: that half's feed is replaced, still three feeds.
- **Nine slots with a feed past the fourth and an empty spot among the first four:** "Change car"
  fills the spot, five feeds show and the wide layouts replace the table.
- **The strips' buttons under the multiview's bars:** the right strip's buttons end at the screen's
  top right, near ⟳, Map and Feeds, and the left strip's at the bottom left, near the bottom
  panel; while the controls show they may take those touches.
- **"Pretend the phone is standing" (EKB, build 41):** Settings › Debug › Simulate fold › Book, the
  switch on, More › "Pretend the phone is standing", then play a session with timing: the board
  opens about 15 s after the timing loads; simulating another posture closes it. An armed Pretend
  lapses after 5 minutes.

**On the phone (the real Duo)**

- **The hinge's accuracy and report rate (O2):** how close the angle is, and how often it reports
  while the phone opens and closes: for the dial, the hinge mixer and the standing detector.
- **The dial's feel:** whether a stop change while watching feels good or jarring, and whether the
  0.05 margin keeps a resting hand from flicking the layout.
- **Feeds and heat (O3):** how many feeds play before stalls or heat, which thermal states are
  reached, and battery over a race.
- **How instant cuts feel (O10):** whether a cut with no glide is watchable, and how long the new
  main feed takes to sharpen (it asks for its full picture only once it is the main one).
- **The struggle rule with frequent cuts:** whether a struggling phone stalls during a run, since
  each cut restarts the 10 s steady wait.
- **On-device English (O6):** whether the recogniser offers it for live audio on the Duo, and
  whether the check gives the same answer before speech recognition is allowed (it is made
  first).
- **Answers in airplane mode** (T-E4): with a replay paused, the examples still answer.
- **The route with AirPods (O5):** the built-in microphone while Ask is held, AirPods staying in
  their music mode, and the feeds' sound coming back on release; also after a call or Siri while
  held.
- **Ask while the picture plays on AirPlay:** whether play-and-record moves the sound off the
  AirPlay screen while Ask is held, and whether it comes back.
- **The outer screen while open (O1):** whether the Duo offers it to the app as a second display
  while the phone is open, with which scene role, on which half in laptop and in book, and in
  which orientation; and whether the "not offered" line comes after a minute when it doesn't.
- **FairPlay on the outer screen:** whether the tent's Picture page shows protected video on the
  second display, or goes black.
- **A TV or AirPlay display counts as the outer screen** with the switch on: it gets the tent
  (black unless in book or laptop with a multiview open), and its connection clears the "not
  offered" line for good, which would hide the O1 finding.
- **Heat with both screens lit,** and battery, over a race (the tent).
- **Touch on a turned half (O4):** the buttons answer where they are drawn; a tap on a turned tile
  swaps the two halves' feeds (the main feed changes, as anywhere); a drag from one turned tile
  onto the other trades them; the UIKit touch surface and the picture layer under the rotation.
- **Whether the interface turns while flat:** iOS may rotate the whole screen when the phone lies
  flat; the halves are laid out for whichever way is landscape.
- **A fold frame in flat (O8):** with one, the Race Table's halves split at the fold; without one,
  at the middle with 40 pt left clear. The same answer places Strategy's crease.
- **Legibility from each end:** the Race Table's strip at arm's length across a table.
- **The Race Table during a feed's refresh** (build 42): the car "Change car" picked waits, and
  lands once the refresh is done. A car still on its way isn't put in a slot while the struggle
  rule has feeds paused (the tap itself brings them back, as any feed pick does); one removed in
  the feeds editor meanwhile comes back once nothing is paused.
- **CoreMotion's axes (O7):** which half's frame device motion reports in book, and whether gravity
  lies along the screen (|x| or |y| near 1 g) when the phone stands on a table.
- **Device motion without a permission prompt:** no prompt appears and the readings arrive.
- **False starts on a stand:** a phone stand, a dashboard, a lap; and a stand that never counts as
  still (a table that shakes, a fan).
- **Picking the phone up after the side button, Control Center or a phone call** closes the board
  EKB opened; after a hand close, the board doesn't reopen until the phone is picked up and stood
  again.

**On a live race weekend (T-M, then T-E)**

- **The mode sweep (T-M):** every row ok or problem, in the session it names. Practice (P) is
  enough for the rows marked P; qualifying (Q) and the race (R) for the rest.
  - All poses: sign-in; play, close and resume (beta.1); fold and unfold keep the feeds and the
    position (beta.2); haptics on flags (beta.4, R); the Dynamic Island and the Lock Screen
    (beta.6, R).
  - Flat: every flat layout with four feeds (beta.2, P); Director's Desk (beta.3, P); Strategy Lab
    (beta.5, R); Then and Now (beta.5, R); the Archive Atlas (beta.6).
  - Book: every book layout (P); Onboard and Logbook and Ear-Matched Rivals (beta.4, R); Mirror Lap
    and its hinge strip on the real hinge (beta.5 Q3, R); the hinge mixer (beta.4, R).
  - Laptop: Race Engineer and the Scrub Deck (beta.3, P); the Prediction Pad (beta.5, R).
  - Closed: Picture, Radio Scanner, Gap Thermometer and Unfold to See (beta.4, R); the recap after
    the flag (beta.6, R); the outer screen with the screen off (beta.4 O6).
  - Standing: the Kitchen Board (beta.6, Q and R); the Countdown Lamp (beta.6); heat, battery and
    burn-in over the race (beta.6 O7), now that the board can open by itself and stay up for a
    whole race.
  - Between races: the Calendar, a real reminder, Up next, Driver of the Day (beta.6, R).
  - Radio: clips by lap, and transcripts on the Duo (beta.4 O4).
- **The experiments (T-E):** each switch turned on, tried as below, then marked keep or drop with
  one line of why, in `docs/superpowers/notes/2026-12-02-beta7-keep-or-drop.md`.
  - T-E1, Hinge dial: in book, then laptop, open and close slowly through the three stops, then
    rest near each boundary.
  - T-E2, More than four feeds: nine feeds through a practice session; note the thermal state and
    battery each 15 minutes, and whether the heat guard fires. In the race, as many as hold.
  - T-E3, Watch This Corner: Turn 1 in the race with four or more onboards.
  - T-E4, Voice questions: switch on, allow both prompts; ask the spec's examples during the race;
    with a replay paused, turn on airplane mode and ask again (the answers still come); with
    AirPods, ask once and listen for the route change.
  - T-E5, Two-audience tent: laptop pose on a table, someone opposite: does the outer screen show
    the tent?
  - T-E6, Race Table: flat between two people, each changes their own car once.
  - T-E7, the Kitchen Board starts by itself: stand the phone in qualifying; time to the board;
    pick it up.
  - T-E8, the hinge mixer (beta.4): keep or drop, as the experiments.
- **Nine live FairPlay feeds (O9):** nine feed PLAYs, each with its keys: F1 TV's limits on
  requests and licences.
- **The Race Table on a live session:** a car whose feed hasn't answered yet is put in place once
  it has (tried every 250 ms while the table shows, and since build 42 only while no feed is paused
  by the struggle rule), unless a seek comes first. On a live session the main feed landing and its
  own time jumps count as seeks too, so a car still on its way can be dropped: tap "Change car"
  again.

### Removing an experiment

A dropped experiment comes out on its own, before v1.0-rc.1, as the spec's "Removing an experiment"
says. Its commits are found by their titles, never by a hash: `git log --oneline --grep '^<tag> '`
(the tag, then a space) lists them, and the build's title names its CHANGELOG section. Revert them
newest first. The "Build N: …" commits are untagged (the CHANGELOG and the version only) and stay,
and so do the shared commits: the switchboard and the Experiments section and gate (titles starting
"Experiments"), and "LayoutEngine: shape helpers visible inside Multiview". Where a revert stops on
a line in a shared file, keep the other experiments' marked lines and drop this one's; a CHANGELOG
hunk inside a reverted commit is kept. Then check that the experiment's folder is gone and
`grep -rn "// <tag> hook" DuoApp` finds nothing; delete its case from `Experiment`, with its title
and footer in `ExperimentText` (its Settings row and stored switch go with it); run
`xcodegen generate`, then the DuoCore tests; and add a line here.

- **E24, Hinge dial** (build 35, "Build 35: Experiments and the hinge dial"):
  `git log --oneline --grep '^E24 '`; the folder `DuoApp/Experiments/HingeDial/`; the `// E24 hook`
  lines; DuoCore's `HingeDial.swift` and its tests. The dial's last stop may stay as a remembered
  layout: harmless.
- **E25, More than four feeds** (build 36, "Build 36: more than four feeds"):
  `git log --oneline --grep '^E25 '`; the folder `DuoApp/Experiments/MoreFeeds/`; the `// E25 hook`
  lines (`wide` among them; since build 42 no other experiment's line reads it); DuoCore's
  `WideLayouts.swift` and its tests. The multiview's unmarked changes for nine slots go with the
  reverts; deleting only the folder and the marked lines leaves them, and with four slots they
  change nothing. A revert stops on `MultiviewController.seek(toSeconds:)`'s filter: keep build
  46's line, which needs nothing from E25.
- **E26, Watch This Corner** (build 37, "Build 37: Watch This Corner"):
  `git log --oneline --grep '^E26 '`, plus one commit that grep misses because its tag ends in a
  colon, "E26: spec copy for the two corner lines, slack on the director's exit edge, F4 end to end"
  (`--grep '^E26[ :]'` finds all of them; it is reverted in its place, newest first, before the
  older commit that made `CornerWatch.swift`); the folder `DuoApp/Experiments/WatchThisCorner/`; the
  `// E26 hook` lines; and the block in `MultiviewController` from `// MARK: E26 hook` to
  `// MARK: E26 end`, deleted whole with both MARK lines; DuoCore's `CornerWatch.swift`,
  `CornerSettings.swift` and their tests. Also delete beta 8's auto director line in `AppModel.swift`
  (`director?.otherDirectorRuns = …`, marked `// B8-DIR hook`): it names Watch This Corner, and
  the app won't build with it left in.
- **E27, Voice questions** (build 38, "Build 38: voice questions"):
  `git log --oneline --grep '^E27 '`; the folder `DuoApp/Experiments/VoiceQuestions/`; the
  `// E27 hook` lines; DuoCore's `VoiceQuestions.swift` and its tests. Also the lines no mark can
  carry: in `DuoApp/Info.plist`, `NSMicrophoneUsageDescription` goes and
  `NSSpeechRecognitionUsageDescription` goes back to "Team radio clips are turned into text on this
  iPhone. The app never listens to you."; the README's Privacy line on Voice questions; and in
  `Transcriber.swift`, the line marked `// E27 word` is `private enum LegacySpeech {` again and its
  doc comment's sentence naming `VoiceListener` goes. The commit "E27 Voice questions: "Listening…"
  only while the microphone runs" also edits build 38's CHANGELOG section: keep that hunk.
- **E28, Two-audience tent** (build 39, "Build 39: the two-audience tent"):
  `git log --oneline --grep '^E28 '`; the folder `DuoApp/Experiments/Tent/`; the `// E28 hook`
  lines, among them the app delegate in `DuoApp.swift` and the lines in `RadioScannerView` and
  `GapThermometerView`; DuoCore's `TentPlan.swift` and its tests.
- **E12, Race Table** (build 40, "Build 40: the Race Table"): `git log --oneline --grep '^E12 '`;
  the folder `DuoApp/Experiments/RaceTable/`; the `// E12 hook` lines; DuoCore's
  `RaceTableLayout.swift` and its tests. The last E12 commit, "E12 Race Table: the place comment
  names the one thaw a retried swap makes; build 42 CHANGELOG: the tent coming back, one word", also
  edits the CHANGELOG (build 42's tent line and one word in build 37): reverting E12 keeps both
  hunks.
- **EKB, the Kitchen Board starts by itself** (build 41, "Build 41: the Kitchen Board starts by
  itself"): `git log --oneline --grep '^EKB '`; the folder `DuoApp/Experiments/BoardAutoStart/`; the
  `// EKB hook` lines in `AppModel` and `RootView`; DuoCore's `BoardAutoStart.swift` and its tests.
  Beta.6's Kitchen Board and its button stay.
- **The hinge mixer** (T-E8) is beta.4 code with its own switch in Settings, not an experiment: no
  recipe covers it. If it is dropped, it is taken out by hand in rc.1.

### v1.0-beta.7, build 42 — fixes from the beta.7 review

Not on the phone yet. The fixes from the beta.7 final review, in its three areas. Checked on a
computer only:

- the syntax of every changed app file; and the removal recipe, run for each experiment alone in a
  scratch copy of the app (its folder and every line with its hook mark deleted, E26's block too):
  every app file parses each time, and no name of the removed experiment is left in shared code;
- type-checked in Swift 6 against DuoCore, with stand-ins (no warnings; an injected type or
  actor-isolation error caught in each): `RaceTableController`, `TentController`,
  `TentAppDelegate` and `TentSceneDelegate` (the UIKit stand-in has the scene-destruction call as
  the SDK declares it), `VoiceController`, `BoardAutoStartController`, `CornerController` with
  the multiview's E26 block copied verbatim, the real `ExperimentGate`, and the multiview's
  changed seek, `updatePreset` and its helper, copied verbatim;
- the same files run in small Swift 6 programs on those stand-ins: a car picked before a seek or a
  step back, a feed the multiview refused or wasn't ready for, the right half in slot 2; the cuts
  with a feed mid-seek and a swap during a reading; the radio while Ask is held; the tent's scene
  with the switch off and turned off, its held driver and Gap pair over a whole race; a refusal
  given twice; the held feeds and a seek back; "Update" from four slots. Mutated copies without each
  fix failed.
- DuoCore's tests (1,220), with three new.

The views and the hook lines were read, not compiled. The first real compile is the owner's Mac
build.

- **Removing an experiment compiles:** the two Race Table hook lines in `MultiviewView` no longer
  read E25's `wide` (the table is offered for two to four feeds only), so removing E25 leaves
  nothing undefined; a parse alone didn't show it. The spec's recipe now greps the hook marks
  (`// E25 hook` and the like, not "Experiment E25"), and names E26's block in
  `MultiviewController` (deleted whole) and E27's lines no mark can carry: the Info.plist reasons,
  the README's line and `LegacySpeech`'s word and doc comment.
- **More than four feeds (E25):** a seek back moves the feeds the heat guard holds too, still
  paused, so tiles 5 to 9 never keep a picture from later in the session (a timing page from later
  in the race, with Data or Tracker there). Forward, they stay where they are and line up when
  they come back. Feeds the struggle rule pauses keep beta.6's behaviour, and with nothing held
  the seek is beta.6's. "Update" on a preset from a four-slot multiview keeps the preset's layout
  choices for five to nine feeds, as it kept its picks.
- **Settings › Experiments:** a turn-on refused with the same line as the time before still draws
  the switch off again.
- **Watch This Corner (E26):**
  - One rule for the cut and for the cars the director picks from (`canCornerCut`, in the E26
    block): a feed still lining up (placing, parked at its start or mid-seek) is left out, so the
    director never waits on a car it can't cut to while another reaches the corner.
  - A swap by hand while a reading is built is noticed: Stop leaves the tiles.
  - Settings' row gives its line only when the map or the onboards are missing; under Mirror Lap,
    Rivals, Race Engineer or the Logbook it gives none (the line would give the wrong reason).
  - No Driver of the Day note is offered while the corner picker is up.
- **Race Table (E12):**
  - A "Change car" pick still on its way (a live feed whose PLAY hasn't answered) is dropped after
    a seek, scrub or jump, or picture time going back before the tap, so a car picked from the
    running order at a later moment never lands on a half. On a live session the main feed landing
    and its own time jumps count as seeks too: a car still on its way can be dropped, and "Change
    car" is tapped again.
  - The pair is remembered only once a car is on its half, never for a car refused or dropped.
  - A car whose feed the multiview didn't put in its slot (no link for that onboard, a refresh
    under way) moves no other feed in its place; it waits, as a car whose PLAY hasn't answered
    does. The tick puts a car on its way in a slot again only while no feed is paused by the
    struggle rule, so it never brings those feeds back.
  - With slot 1 empty (a hole the feeds editor left), "Change car" on the right half replaces that
    half's feed (moved into slot 1 first, with no PLAY) instead of adding one; nothing moves when
    the half already shows the car.
- **Voice questions (E27):**
  - While Ask is held, a clip the radio starts (the closed phone's Scanner, Rivals) is stopped at
    once, before it can download and play, and every 250 ms the feeds are made quiet again
    whatever raised them (a clip that failed to load included): neither is heard, so neither
    reaches the microphone.
  - Pressing Ask stops only a clip that plays or loads: a "Couldn't load this clip" note stays.
  - Letting go gives the feeds their sound back only when no clip plays.
  - Listening ends as soon as the app leaves the screen (locked, home, the app switcher): with
    VoiceOver's activate there is no held press for iOS to cancel.
  - The single player's Ask is its icon alone, as the buttons beside it are.
  - Codes that are English words are the word, never the driver: HAD, PER, LAW, GAS, NOR, ANT, BOT,
    CAM and COL ("Has anyone had a pit stop?" asks which driver). Those drivers are still named by
    last name, first name or number; HAM still names Hamilton.
- **Two-audience tent (E28):**
  - With the switch off the tent holds no display: a kept tent session that connects then makes no
    window and is ended, and the switch going off while the tent shows drops its window, and ends
    the session, so iOS has the display back.
  - With no driver chosen and none of yours, the outer pages hold the leader first read, as the
    closed phone's Scanner does: no hop at a change of lead. It is read again after a seek, a
    driver step, another session, or picture time going back before it.
  - The Gap page's pair (the tent's driver and the nearer car ahead or behind) is found once and
    held, so it doesn't flip as the gaps move; a driver who is out keeps their place in it and the
    page says they are out, never showing P1 and P2.
  - The outer Radio page shows no ▶: nobody can tap that screen.
- **The Kitchen Board starts by itself (EKB):** an armed Pretend whose timer is cancelled (used, or
  switched off) ends there, and can no longer disarm a Pretend armed after it.
- **DuoCore:** three new tests: the closed layout ignores the layout id for five to nine feeds; a
  range of exactly 0.03 g (−1.0 and −0.97, a hair over in floating point) counts as still, and
  0.031 g doesn't; codes that are English words.
- **Shared code:** `MultiviewController` (the seek, `updatePreset`, and `canCornerCut` inside the
  E26 block), `MultiviewView` (one more `// E26 hook` line, in Driver of the Day's `covered:`;
  `!wide` out of two `// E12 hook` lines), `GapThermometerView` (one more `// E28 hook` line: the
  tent's pair), `RadioScannerView` (one more: no ▶ for the tent), `PlayerControls` (the E27 hook
  passes `iconOnly: true`), `ExperimentGate` and its Settings section, and two comments in
  `Transcriber.swift` (`VoiceListener` is the second place that calls the older Speech API; the
  speech reason no longer says the app never listens).
- Docs: builds 36 to 40 corrected: Then and Now above four feeds shows the main feed (not four
  tiles); the feeds editor's swap of the sound into a held slot; the multiview with Watch This
  Corner off behaves as build 36's (an inert modifier stays); Race Table halves trading cars under
  Watch This Corner; "Change car" and the remembered pair; build 38's words. The untested lists
  gain the checks for this build's fixes.
- Words this build adds where the spec has none: none. A driver who is out on the tent's Gap page
  gets the Gap Thermometer's own "{CODE} is out — swipe for another pair".
- Version: 1.0-beta.7 (build 42).

### Untested — check later (build 42)

- **The first Mac checks, in this order:**
  - E28 off: the app launches and a window shows, also after the app is killed in the background;
  - E28 off with an external display: it behaves as in build 38;
  - deprecation warnings on Speech (`SFSpeechRecognizer`, `SFSpeechAudioBufferRecognitionRequest`,
    `AVAudioApplication.recordPermission`) and on the scene API
    (`application(_:configurationForConnecting:options:)`, `UISceneConfiguration(name:sessionRole:)`,
    `.windowExternalDisplayNonInteractive`, and new here,
    `requestSceneSessionDestruction(_:options:errorHandler:)`);
  - `MultiviewView.body`'s type-check time (one more term in Driver of the Day's `covered:`); if it
    times out, move the `covered:` expression into a computed property;
  - Hinge dial (E24) with the Kitchen Board starting by itself (EKB): standing the phone like a book
    moves the hinge, so the dial may change the layout, and store it, under the board.
- **The build:** not compiled here: `ExperimentsSettingsSection` (the row reads `revision`),
  `AskButton` (the scene phase), `TentOuterView` (`onChange` of the switch), and the changed lines
  in `MultiviewView`, `GapThermometerView`, `RadioScannerView` and `PlayerControls`.
- **A refusal twice:** turn Voice questions on with the microphone off in iOS Settings, twice: the
  switch shows off both times.
- **The tent and its switch:** with the outer screen showing the tent, turn the switch off: the
  window goes at once, and whether iOS shows the display as before; a kept session coming back
  with the switch off makes no window; then turn it on again with the display still attached:
  the tent comes back only after the display reconnects.
- **The tent's pages:** no change of driver at a change of lead; the Gap pair doesn't flip; a
  driver who is out shows "{CODE} is out — swipe for another pair"; no ▶ on the Radio page.
- **Ask and the radio:** hold Ask while the closed Scanner would play a clip: no clip and no feed
  sound is heard at all while it is held; press Ask with "Couldn't load this clip" showing: the
  note stays.
- **Ask and leaving the app:** start listening with VoiceOver's activate, then lock the phone or go
  home: listening ends at once.
- **The player's Ask:** its icon alone in the top bar; VoiceOver still reads "Ask" or
  "Listening…".
- **Race Table during a feed's refresh:** the car "Change car" picked waits, and lands once the
  refresh is done. A car still on its way isn't put in a slot while the struggle rule has feeds
  paused (the tap itself brings them back, as any feed pick does); one removed in the feeds
  editor meanwhile comes back once nothing is paused.
- **Race Table, slot 1 empty:** three feeds with slot 1 emptied in the feeds editor, then "Change
  car" on the right half: that half's feed is replaced, still three feeds.
- **Watch This Corner with a feed lining up slowly:** cuts go on to the other cars meanwhile.
- **Questions with words that are codes:** "Has anyone had a pit stop?" asks which driver;
  "Where is Hadjar?" answers.

### v1.0-beta.7, build 41 — The Kitchen Board starts by itself

Not on the phone yet. Checked on a computer only:

- the syntax of every changed file, and again with every `// EKB hook` line taken out (`AppModel`
  and `RootView` are then build 40's byte for byte);
- `BoardAutoStartController` type-checked in Swift 6 against DuoCore, with a CoreMotion stand-in
  (non-Sendable classes, a handler type that isn't `@Sendable`), stand-ins for the players, the
  timing and the standing controller, and the real `ExperimentGate`, `FoldState` and
  `TimingModels` (no warnings; the app's posture passed as DuoCore's, the handler calling the
  controller without the hop to the main actor, a main-actor write from a detached task and a
  missing import were each caught). The `RootView` hook line, copied verbatim, type-checked too;
- `BoardAutoStartController` run in a small Swift 6 program, its readings handed over off the main
  thread: with the switch off no motion manager is made and motion never starts; 15 s still opens
  the board over the player (or the multiview), 14.9 s doesn't; a pick-up or the posture leaving
  book closes only its own board; a board opened with the button stays; a hand close keeps it
  closed (also across the background) until a pick-up and a new stand; motion stops on leaving
  book, closing the player, going to the background, losing the session (also unseen, at the next
  reading) and the switch going off, and a stand counts again from zero after each; readings from
  a stopped run and older readings are dropped; a hinge at 170° never stands; no device motion
  starts nothing; "Pretend the phone is standing" opens the board after 15 s, then hands back to
  real motion, and stops with the player. Mutated copies (any board closed, no hand-close hold,
  no stop, no run check, older readings kept, no posture pick-up, no session check per reading,
  the switch ignored, the handler built on the main actor) each failed it; the last one trapped.
  The review's fixes are in the same program: a pick-up after the app was away (a stand, a
  restart, then a reading 0.2 g off) closes the board, while untouched readings, even across a
  new stand, don't; a board the timing took away holds nothing; an armed Pretend lapses (checked
  with its 5 minutes shortened to 2 s). Mutated copies without each fix failed it.

The views and the hook lines were read, not compiled. DuoCore is untouched by this build.

- **The Kitchen Board starts by itself (EKB):** a new switch in Settings › Experiments, "Kitchen
  Board starts by itself" ("Stand the phone half-open on a table during a session. Pick it up to
  close the board."). Turning it on asks nothing: device motion needs no permission.
  - During a session in the player or the multiview, stand the phone half-open like a book on a
    table. After 15 s still, beta.6's Kitchen Board opens over the video by itself, as its
    "Kitchen Board" button opens it. Standing: book, the hinge between 60° and 150° and moving
    less than 3°, gravity along the screen (the larger of |x| and |y| at least 0.85 g, |z| at most
    0.5 g) and each component moving less than 0.03 g (DuoCore's `StandingDetector`).
  - Picking the phone up (a component more than 0.15 g from the reading at the stand, or the
    posture changing) closes a board that opened by itself, if it still shows with that video. A
    board opened with the button is never closed by it. The gravity at the stand is kept while
    the app is away (the side button, Control Center, a call), so picking the phone up afterwards
    still closes the board.
  - It opens once per standing: closed by hand, the board stays closed until the phone is picked
    up and stood again. Nothing opens while a board or the Countdown Lamp is already up.
- **Motion:** CoreMotion device motion at 10 Hz, only while the switch is on, the app is active, a
  player's cover shows a loaded session and the posture is book. The moment any of that stops,
  motion stops and the stand starts again from zero. One motion manager for the app, made the
  first time motion starts; with the switch off it is never made. Its timestamps (time since the
  phone started, never the wall clock) only go forward: a reading from before the last is dropped.
  With no device motion, nothing happens and no note shows. Nothing else is read and nothing is
  stored.
- **More › "Pretend the phone is standing"** (the simulator has no motion): the next time motion
  could run, still upright readings (0, −1, 0) take its place for 16 s, so the board opens after
  15; then real motion takes over and the stand starts again. Settings can't open over a player,
  so it waits for the next session in book. An armed Pretend lapses after 5 minutes.
- **Shared code:** `AppModel` (two marked lines) and `RootView` (one marked line: its `onChange`
  watches the switch, the posture, the players, the timing's status, the board and the scene, and
  hands the controller the fold; with the switch off it watches only the switch).
- Words this build adds where the spec has none (for build 42's reword pass): none. Every string
  is `BoardAutoText`'s or `ExperimentText`'s. One number is new: Pretend's 16 s (the brief's).

### Untested — check later (build 41)

- **The build:**
  - `xcodegen generate` first, for the new folder `DuoApp/Experiments/BoardAutoStart`;
  - not compiled here, under Swift 6's checks: `BoardAutoMorePage`, and the new lines in
    `AppModel` and `RootView`;
  - CoreMotion linked by its import (no project change).
- **"Pretend the phone is standing" in the simulator:** Settings › Debug › Simulate fold › Book,
  the switch on, More › "Pretend the phone is standing", then play a session with timing: the board
  opens about 15 s after the timing loads; simulating another posture closes it.
- **CoreMotion's axes on the Duo (O7):** which half's frame device motion reports in book, and
  whether gravity lies along the screen (|x| or |y| near 1 g) when the phone stands on a table.
- **False starts on a stand:** a phone stand, a dashboard, a lap; and a stand that never counts
  as still (a table that shakes, a fan).
- **Device motion without a permission prompt:** no prompt appears and the readings arrive.
- **Burn-in, heat and battery with the board (beta.6 O7),** now that it can open by itself and
  stay up for a whole race.
- Picking the phone up after the side button, Control Center or a phone call closes the board EKB
  opened.
- After a hand close, the board doesn't reopen until the phone is picked up and stood again.

### v1.0-beta.7, build 40 — Race Table

Not on the phone yet. Checked on a computer only:

- the syntax of every changed file, and again with every `// E12 hook` line taken out
  (`MultiviewView`, `MultiviewController` and `AppModel` are then build 39's byte for byte);
- `RaceTableController` type-checked in Swift 6 against DuoCore, with stand-ins for the timing and
  the multiview (its `layoutOption` and `cycleLayout` copied with their hook line), and the real
  `ExperimentGate`, `FoldState`, `MultiviewLayout` and `CompanionModels` (no warnings; an injected
  type error, the app's posture passed as DuoCore's, an injected actor-isolation error and a
  missing import were each caught);
- `RaceTableController` run in a small Swift 6 program on a five-car race: where it is offered
  (the switch, the posture, one to nine feeds, a portrait or too short screen, a fold line), ⟳
  from the first layout through the Race Table and back to the first, a stored Race Table with the
  switch off, the strips at picture time with later timing present, a seek back, every case with
  no gap to print, "Change car" on either half (with the sound on its feed, the car in a hidden
  slot, a feed with no player yet, nine slots, and the nine-slot case that makes five feeds),
  "Sound here", the remembered pair, and the switch off. Mutated copies (timing read past picture time, all nine slots used, no switch check, the
  other half's car taken, the multiview's hook left out, the table not kept for a new count) each
  failed it.

The views and the hook lines were read, not compiled. DuoCore is untouched by this build.

- **Race Table (E12):** a new switch in Settings › Experiments, "Race Table" ("Flat on a table
  between two people: each half turns to face its viewer.").
  - With the switch on, the phone flat and two to four feeds, ⟳ offers the Race Table as its last
    layout, where both halves fit: never in portrait. Above four feeds only the wide layouts are
    offered.
  - The screen is split in two halves, at the fold if iOS gives a standing one in flat, else at
    the middle with 40 pt left clear. Slot 0's feed fills the left half and slot 1's the right,
    each the largest 16:9 that leaves a strip under it, turned a quarter so it faces the person
    at that end of the table: the left half clockwise, the right one the other way. The other
    feeds play on out of sight, under the left tile. Each tile keeps its driver card, speaker,
    tap and drag, turned with it.
  - Under each tile, turned with it, a strip: that half's car at picture time, "{CODE} P{n} ·
    {gap} to {CODE}" (the gap to the other half's car), with its team colour; the feed's name when
    there is nothing to read (no timing or picture time yet, a feed that isn't an onboard, a car
    in the pits or out, before the first lap, outside races).
  - "Change car" moves that half to the next car in the running order at picture time that has an
    onboard in the session, never the other half's car, wrapping. It is placed by Rivals' rules
    for a screen: never in place of the other half's feed or the feed with the sound, a car
    already in a slot is traded in, and only the first four slots are used, so no feed is put past
    them; a feed added keeps the Race Table for the new count. With nine slots, a feed already past
    the fourth and an empty spot among the first four, filling that spot makes five feeds and the
    wide layouts take over (as E25's data layouts do). The sound stays where it is. "Sound here"
    moves the sound to that half's feed. Both buttons are 44 pt.
  - Since build 42, a car that can't take its half at once (a live feed whose PLAY hasn't
    answered) is dropped after a seek, scrub or jump, or picture time going back before the tap:
    it was picked from the running order at that moment. The multiview counts the main feed
    landing and its own time jumps as seeks too, so on a live session a car still on its way can
    be dropped; tap "Change car" again.
  - The two cars are remembered (since build 42, only once a car is on its half) and put back on
    the halves each time the table comes up.
  - A stored Race Table that doesn't fit (portrait, a narrow window) shows the posture's default
    and comes back when it fits. With the switch off it is never read back: ⟳'s list and every
    tile's frame and rotation are build 39's.
- **Picture time, never later:** the strips are read at picture time every 250 ms while the table
  shows, from timing at or before it only. A seek, scrub or jump clears them before they are read
  again at the new moment, so nothing read before it stays up past the next tick.
- **Shared code:** `MultiviewController` (two marked lines: a weak reference to the table, and the
  remembered choice read back), `MultiviewView` (nine marked lines: the tiles' turn, the table's
  frames, ⟳'s extra option, each turned tile drawn at its upright size and turned, and the strips)
  and `AppModel` (two marked lines).
- Words this build adds where the spec has none (for build 42's reword pass): none. Every string
  is `RaceTableText`'s or `ExperimentText`'s. One number is new: the 250 ms tick.

### Untested — check later (build 40)

- **The build:**
  - `xcodegen generate` first, for the new folder `DuoApp/Experiments/RaceTable`;
  - not compiled here, under Swift 6's checks: `RaceTableHalfOverlay`, `RaceTableOverlays`, and the
    new lines in `MultiviewView`, `MultiviewController` and `AppModel`;
  - the `.glass` button style and the two symbols on the strip's buttons.
- **Simulated flat in landscape:** Settings › Debug › Simulate fold › Flat, the simulator turned
  to landscape, two feeds: ⟳ reaches the Race Table last and comes back to the first layout; both
  halves face outwards, the tiles 16:9 and the strips readable from each end.
- **Touch on a turned half (O4):** the buttons answer where they are drawn; a tap on a turned tile
  swaps the two halves' feeds (the main feed changes, as anywhere); a drag from one turned tile
  onto the other trades them; the UIKit touch surface and the picture layer under the rotation.
- **Whether the interface turns while flat:** iOS may rotate the whole screen when the phone lies
  flat; the halves are laid out for whichever way is landscape.
- **A fold frame in flat (O8):** with one, the halves split at the fold; without one, at the middle
  with 40 pt left clear.
- **Legibility from each end:** the strip's size at arm's length across a table.
- **Watch This Corner with the Race Table:** a cut to the right half's car makes the two halves
  trade cars; cuts to a hidden feed replace the left half's.
- **"Change car" with the sound on that half:** the old feed keeps the sound out of sight, under
  the left tile, until "Sound here" is pressed on a half.
- **A live session:** a car whose feed hasn't answered yet is put in place once it has (tried
  every 250 ms while the table shows), unless a seek comes first.
- "Change car", then a seek back before the car arrives: the half keeps its car (build 42).
- **The strips' buttons under the multiview's bars:** the right strip's buttons end at the screen's
  top right, near ⟳, Map and Feeds, and the left strip's at the bottom left, near the bottom
  panel; while the controls show they may take those touches.
- **Nine slots with a feed past the fourth and an empty spot among the first four:** "Change car"
  fills the spot, five feeds show and the wide layouts replace the table.

### v1.0-beta.7, build 39 — Two-audience tent

Not on the phone yet. Checked on a computer only:

- the syntax of every changed file, and again with every `// E28 hook` line taken out but the app
  delegate's (`AppModel`, `MultiviewView`, `MultiviewControls` and `GapThermometerView` are then
  build 38's byte for byte; `RadioScannerView` differs by one `return`);
- `TentController`, `TentAppDelegate` and `TentSceneDelegate` type-checked in Swift 6 against
  DuoCore, with stand-ins for UIKit, SwiftUI's hosting controller, AVFoundation, the multiview,
  the timing, the radio and the companion, and the real `ExperimentGate` and `FoldState`, the
  stand-in delegate protocols main-actor as UIKit's are (no warnings; an injected type error, an
  injected actor-isolation error, a missing import and the app's posture passed as DuoCore's were
  each caught);
- the app delegate, `TentController`, `ExperimentGate` and `FoldState` run in a small Swift 6
  program on the São Paulo race slice: the configuration for each role with the switch off, on
  and before the controller exists; the switch off; active per posture; the main player following
  slot 0; the page and driver steps and what is saved; a seek; picture time moving without one;
  the 60 s rule, its reset, a relaunch and a connection; and the radio: the tent never takes or
  clears the radio's listener and registers only its own surface, while the Radio page shows.

The views and the hook lines were read, not compiled. DuoCore is untouched by this build.

- **Two-audience tent (E28):** a new switch in Settings › Experiments, "Two-audience tent" ("Open
  on a table, the outer screen shows the race to the person opposite.").
  - With the phone open as a book or a laptop and a multiview playing, the outer screen shows the
    closed phone's pages to the person across the table, while the inner screen keeps the
    multiview. It shows only if iOS offers the outer screen to the app as a second display while
    the phone is open; nothing assumes it does (O1).
  - Picture: the main feed, aspect-fit on black, through a second picture layer on the same
    player: nothing is loaded or decoded again, there is no second PLAY, and its sound isn't
    touched (the layer adds none). It follows the main feed when it changes (⟳, a tap, a corner
    cut).
  - Radio: the closed phone's Radio Scanner for the tent's driver, with its clips and their
    transcripts at picture time. It never plays a clip by itself, whatever "Play radio as it
    happens" says, and never shows "New radio — tap to play": the sound belongs to the person at
    the inner screen, and nobody can tap the outer one. It never takes the radio's listener, so
    Rivals' clips (played by themselves, to the left or right ear) and the closed phone's Scanner
    behave exactly as before. Transcripts run for it under its own name while it shows. Gap: the
    Gap Thermometer for that driver and the nearer car ahead or behind.
  - "Tent", a chip in the multiview's top bar (its icon alone on the closed phone), shows with the
    switch on and is lit while the outer screen shows the tent. It opens a small panel: "Outer
    screen" with ◀ Picture / Radio / Gap ▶, and "Driver" ◀ ▶ through the race order at picture
    time, starting from the driver shown (your driver, else the leader, when none is chosen). The
    page and driver are remembered. With VoiceOver each row is one adjustable element.
  - The outer screen takes no touch; it is driven from the panel. Its pages never change the
    closed phone's own driver or pair.
  - Closed is the normal closed phone; flat lays the outer screen face down, so it is black then,
    and also with no multiview open.
  - After a multiview open for 60 s in book or laptop without the outer screen ever being offered,
    the row says "The outer screen isn't offered to apps while the phone is open", after relaunches
    too. One offer clears it for good.
  - Off, nothing runs: no chip, no tick, no tent scene. The app delegate is there whatever the
    switch says (iOS asks only a delegate present at launch): it gives every scene iOS's default
    configuration, and an external display the configuration iOS chose for it.
- **Picture time, never later:** the tent's driver (the leader, when none is chosen) is read at
  picture time every 250 ms while the outer screen or the panel shows it. A seek, scrub or jump
  clears it within 250 ms and reads it again at the new moment, and rebuilds the outer Radio or
  Gap page, so nothing read before it stays up. The pages read picture time themselves, as on the
  closed phone.
- **Shared code:** the Radio Scanner and the Gap Thermometer each take an optional driver (one
  marked line each, and one line using it), passed only by the tent; the Scanner also skips its
  listening and its surface when it has one (three marked lines). Elsewhere they are unchanged.
  The app gains an app delegate (`@UIApplicationDelegateAdaptor`), its one unguarded E28 line.
- Words this build adds where the spec has none (for build 42's reword pass): none. Every string
  is `TentText`'s or `ExperimentText`'s ("Driver" is the plan's). One number is new: the 250 ms
  tick.

### Untested — check later (build 39)

- **E28 off: the app launches and a window shows.** The app now has an app delegate that answers
  `application(_:configurationForConnecting:options:)` with `UISceneConfiguration(name: nil,
sessionRole:)` for the app's window: check that SwiftUI still fills in its own scene delegate and
  the window shows, at launch and after the app is killed in the background.
- **The build:**
  - `xcodegen generate` first, for the new folder `DuoApp/Experiments/Tent`;
  - not compiled here, under Swift 6's checks: `TentOuterView`, `TentPanel`, `TentButton`,
    `PlayerLayerView`, the `tentPanel` modifier, and the new lines in `MultiviewControls`,
    `MultiviewView`, `AppModel`, `DuoApp`, `RadioScannerView` and `GapThermometerView`;
  - the `tent` symbol for the chip.
- **The tent on the simulator's external display** (I/O › External Displays, the same scene role):
  the tent's scene connects with the switch on, Picture shows the main feed, Radio and Gap follow
  the panel, a seek rebuilds them; a display connected before the switch is turned on stays as iOS
  shows it, at least until it is reconnected (see the scene session item below).
- **E28 off with an external display:** the display behaves as in build 38 (the configuration iOS
  chose for it is handed back).
- **Whether the Duo offers its outer screen while open (O1),** with which scene role, on which half
  in laptop and in book, and in which orientation; and whether the "not offered" line comes after
  a minute when it doesn't.
- **SwiftUI with an app delegate's scene configuration:** the tent's `UISceneConfiguration` with
  `delegateClass = TentSceneDelegate`, its `UIWindow(windowScene:)` shown with `isHidden = false`
  (not made key, so the inner screen keeps focus), and its `UIHostingController`.
- **Two picture layers on one player — watch the inner main tile:** if only the newest layer
  shows the picture (older iOS documentation said so), the inner screen's main tile goes black when
  the outer Picture page appears. Also whether the outer screen shows FairPlay feeds at all
  (protected video on another display) or goes black.
- **The Radio page on the outer screen:** transcripts appear for the tent's driver while it shows
  (its own surface, "tent.scanner"); Rivals in book keeps playing its clips by themselves, panned,
  with the outer page on Radio, through seeks.
- **The Gap page:** the pair is found once and held (build 42), so it doesn't change between the
  car ahead and the one behind as the gaps move; a driver who is out shows "{CODE} is out — swipe
  for another pair", never P1 and P2.
- **Turning the switch off while the outer screen shows the tent:** since build 42 the tent's
  window goes and its scene session is ended; whether iOS then shows the display as before.
- **Whether iOS keeps the external display's scene session between connections:** if it does, the
  app delegate isn't asked again. A kept tent session coming back with the switch off makes no
  window and, since build 42, is ended (what the display shows then is iOS's); one made with the
  switch off would never become the tent.
- **A TV or AirPlay display counts as the outer screen** with the switch on: it gets the tent (black
  unless in book or laptop with a multiview open), and its connection clears the "not offered" line
  for good, which would hide the O1 finding.
- **Deprecation warnings** on the scene API in iOS 27: `application(_:configurationForConnecting:options:)`,
  `UISceneConfiguration(name:sessionRole:)` and `.windowExternalDisplayNonInteractive`.
- **The outer pages' colours:** the tent's window gets the app's tint (its own root, so it is set
  there too); check the text colour, which the app's root sets as well.
- **The panel:** its height, the chip beside the other buttons on a narrow bar, and VoiceOver's
  adjustable rows.
- **Heat with both screens lit,** and battery, over a race.

### v1.0-beta.7, build 38 — Voice questions

Not on the phone yet. Checked on a computer only:

- the syntax of every changed file, and again with every `// E27 hook` line taken out (the five
  shared files with hooks are then build 37's, byte for byte);
- `VoiceController` and `VoiceListener` type-checked in Swift 6 against DuoCore, with stand-ins
  for Speech, AVFAudio, the timing, the calendar and the radio, and the real `ExperimentGate` and
  `LegacySpeech` (no warnings; an injected type error, an injected actor-isolation error and a
  missing import were each caught);
- `VoiceController`, `VoiceListener`, `ExperimentGate` and `LegacySpeech` run in a small Swift 6
  program on those stand-ins: the switch off, each refusal, a question held and let go, a seek and
  a step back while the card shows, no final text, a recogniser error, the engine or the session
  refusing, no microphone input, an interruption, the switch going off while held, permission
  taken away later, a typed question, the 10 s limit and the card's 8 s.

The views and the hook lines were read, not compiled. DuoCore is untouched by this build.

- **Voice questions (E27):** a new switch in Settings › Experiments, "Voice questions" ("Hold Ask
  and say a question about the race. Heard and answered on this iPhone; nothing is sent
  anywhere.").
  - Turning it on checks for on-device English speech, then asks for the microphone, then for
    speech recognition: then and only then, never at launch. Without on-device English the row
    says "Voice questions need on-device English speech on this iPhone"; a refusal says
    "Microphone or speech recognition is off for Apex DuoView — turn them on in Settings". Either
    way the switch stays off.
  - "Ask", a microphone in the player's and the multiview's top bars (its icon alone on the
    closed phone), shows only with the switch on. Hold it and ask: the words appear on a card at
    the top as you speak ("Listening…" until the first word), and the button reads "Listening…".
    Let go, and the answer shows under your words for 8 s; with nothing heard (a quick tap, a
    press with no speech), the card shows the help line alone. Listening stops by itself at 10 s.
    The controls stay up while it is held.
  - It answers the position, the gap between two drivers or to the car ahead, the leader, the
    lap, tyres, stops, the flag, the fastest lap and the next session, from DuoCore's parser and
    answers (build 38 adds none of its own). Drivers by last name, first name, code, number, or
    "my driver". Anything else gets the help line.
  - If the microphone or speech recognition was turned off in iOS Settings since, pressing Ask
    turns the switch off, and the row says why.
  - More › "Type a question": typed text through the same parser and answers, the answer shown
    on the page (for the simulator, or a quiet room).
  - Off, nothing runs: no button, no prompt, and the audio session is never touched.
- **On the phone only:** Speech's live-audio request with `requiresOnDeviceRecognition`, and only
  where the recogniser runs on the phone; there is no other path. The audio goes from the
  microphone into the recogniser and nowhere else: never written to a file, kept or sent. The
  question's text is kept only until its card closes, and nothing about questions or answers is
  logged.
- **While Ask is held:** a playing radio clip stops, the feeds go quiet (as for a clip) and the
  audio session moves to play-and-record with the built-in microphone preferred. On release the
  microphone goes off first, then the session goes back exactly as it was and the feeds get their
  sound back, then the last words are waited for (1.5 s at most). The same happens at 10 s, on a
  call or Siri, on a route or format change, if the switch goes off, the player closes, or
  anything fails on the way in.
- **Picture time, never later:** the answer is built at picture time when you let go, from the
  loaded session (nothing after that moment) and the calendar's next sessions. While the card
  shows, a seek, scrub or jump, picture time going back before the answer's, or another session
  clears it within 250 ms.
- **Privacy text:** the new microphone reason in Info.plist, and the speech reason now says what
  you ask is turned into text on the phone too ("The app never listens to you" is no longer true).
  The README's Privacy gains the voice paragraph. Earlier entries here ("never the microphone",
  beta.4) are history and describe transcripts, which still never use the microphone.
- **Shared code:** `LegacySpeech` (the transcripts' Speech helper) is internal instead of private,
  so voice uses its permission and on-device checks; that one word is marked E27.
- Words this build adds where the spec has none (for build 42's reword pass): "No leader yet."
  and "Lap {n}." (`VoiceText`'s, from DuoCore's answers; in no earlier list). Every other string
  is `VoiceText`'s or `ExperimentText`'s; "Hold to ask" is the button's VoiceOver hint. Two
  numbers are new: the 250 ms card guard and the 1.5 s wait for the last words.

### Untested — check later (build 38)

- **The build:**
  - `xcodegen generate` first, for the new folder `DuoApp/Experiments/VoiceQuestions`;
  - not compiled here, under Swift 6's checks: `AskButton`, `AnswerCard`, `VoiceMorePage`, and
    the new lines in `PlayerControls`, `PlayerView`, `MultiviewControls`, `MultiviewView` and
    `AppModel`.
- **Both permission prompts on turning it on,** with the new reasons; a refusal of each leaves the
  switch off with its line, and turning it on again after a refusal shows the switch off again.
- **On-device English on the Duo (O6):** whether the recogniser offers it for live audio, and
  whether the check gives the same answer before speech recognition is allowed (it is made
  first).
- **Answers in airplane mode** (T-E4): with a replay paused, the six examples still answer.
- **The route with AirPods (O5):** the built-in microphone while Ask is held, AirPods staying in
  their music mode, and the feeds' sound coming back on release; also after a call or Siri while
  held.
- **`AVAudioApplication` and the Speech buffer request on iOS 27:** `recordPermission`,
  `requestRecordPermission()`, `SFSpeechAudioBufferRecognitionRequest` and the engine's input tap;
  any deprecation warnings in the build.
- **Holding Ask:** the press held for up to 10 s while the controls' 4 s hide timer runs (the
  button keeps them up); a press that iOS cancels (a notification, the controls hiding) still ends
  listening; VoiceOver's activate starts, then ends it.
- **A radio clip** playing when Ask is pressed stops; one the closed phone's Scanner starts while
  Ask is held is stopped within 250 ms and the feeds go quiet again.
- **The card:** its place under the top bar, and beside the corner chip or the heat note when
  those show (each keeps its own inset); a seek clears it, and so does any step back of picture
  time, even the small one when the multiview's main feed changes (a swap or a corner cut).
- **A press that ends by itself:** listening ends on any route or format change of the engine;
  whether iOS sends one just after the microphone starts, which would end each press at once.
- **Ask while the picture plays on AirPlay:** whether play-and-record moves the sound off the
  AirPlay screen while Ask is held, and whether it comes back.
- **Closing the player while Ask is held:** the session goes back as it was and nothing is left
  recording.
- **The button's width:** "Ask" becomes "Listening…" while held; the press stays on it.

### v1.0-beta.7, build 37 — Watch This Corner

Not on the phone yet. Checked on a computer only:

- the syntax of every changed file, and again with every `// E26 hook` line and the multiview's
  E26 block taken out (the shared files are then build 36's, but for one blank line);
- `CornerController` type-checked in Swift 6 against DuoCore, with stand-ins for the timing, the
  map and the multiview (no warnings; an injected type error and an injected actor-isolation
  error were both caught);
- `CornerController` run in a small Swift 6 program on the São Paulo race slice with
  Interlagos' MultiViewer circuit, cutting through the multiview's `cornerCut` and `cornerRestore`
  copied unchanged, with stand-ins for the rest of the multiview: the cuts, Stop, a seek, a step
  back, a feed edit, a swap by hand, nine feeds with the heat hold, the freezes and the switch.

The views and the hook lines were read, not compiled. DuoCore is untouched by this build.

- **Watch This Corner (E26):** a new switch in Settings › Experiments, "Watch This Corner" ("The
  main picture cuts to each car's onboard as it reaches the corner you pick.").
  - Its button, "Watch This Corner" in the multiview's top bar (its icon alone on the closed
    phone), shows with the switch on, the session's timing loaded, a circuit map with its
    start/finish line and numbered corners, and at least two onboards in the slots. It doesn't
    show while Mirror Lap, Rivals, Race Engineer's console or the Logbook shows: they place their
    own onboards.
  - "Pick a corner" lists the circuit's corners as "Turn {n}{letter}", the one remembered for the
    circuit first (else Turn 1). A pick is remembered per circuit, and picking another while it
    runs moves the cuts there.
  - The main tile then cuts to the onboard of each car as it reaches the corner (DuoCore's
    director: from 150 m before to 60 m after, at least 2.5 s on each car, the nearest not yet
    past first). Only cars whose onboard is already in a slot: a cut only moves tiles, with no
    PLAY and nothing loaded. With nine feeds, up to eight onboards.
  - The cut is instant: the tiles don't glide while it runs (a swap by hand, ⟳ or a change of
    posture meanwhile doesn't glide either). The sound stays on the feed that had it.
  - The chip at the top reads "{CODE} into Turn {n}{letter}", or "Waiting for a car at Turn
    {n}{letter}" before the first cut, with "Only cars with an onboard playing" under it, and
    "Stop". With no car at the corner, the last one stays on the main tile.
  - Stop ends the cuts and puts the tiles back in the order they had, unless something else moved
    them meanwhile (a swap by hand, the feeds editor), or the feed that was the main one is paused
    by then (the heat hold reaching its slot, or the struggle freeze, when it doesn't have the
    sound): it isn't made the main feed while paused, and the tiles stay as the cuts left them.
    Leaving the multiview, turning the switch off, another session, or the corner no longer being
    available ends the cuts too.
  - The cuts never save the last-used feeds: a kill mid-run reopens on the viewer's own order.
    The order Stop puts back is saved as usual.
  - Off, nothing runs: no button, no tick, and the multiview behaves as build 36's.
  - Settings' row says "Watch This Corner needs the circuit map and two onboards — not available
    for this session" while a multiview is open without them.
- **Picture time, never later:** each onboard's distance is read at picture time, from data that
  reaches no further than its first position sample after it (the one the reading interpolates
  towards, at most 5 s on), built off the main thread. A seek, scrub or jump drops what was
  read within 200 ms: the chip goes back to "Waiting for a car at Turn {n}{letter}", and no cut
  comes until the reading is rebuilt for the new moment. Picture time stepping back up to 1 s
  without a seek (the main feed changing at a cut) is waited out; further back starts again.
- **With the heat hold or a freeze:** a feed the heat guard holds, or one paused to keep the main
  feed smooth (or by Then and Now), is never cut to, so a held feed is never brought back by a
  cut and the feed leaving the main spot never lands in a held slot. No cut is made while the
  others are frozen, in picture in picture, during a link refresh or on an error, nor to a feed
  still lining up with the others (placing, parked at its start or mid-seek): the next tick tries
  again.
- **The struggle rule during a run:** every cut, like any change of the slots, starts the
  multiview's 10 s wait for steady playback again, so with cuts closer than 10 s apart the rule
  that pauses the other feeds can't act until the cuts slow down or stop. The heat guard is not
  affected.
- **The multiview:** two new functions, `cornerCut(toChannel:)` and `cornerRestore(_:)`, in one
  block marked E26, plus a marked flag and guard that keep a cut from saving the last-used feeds.
  A cut moves the time-jump reference to the new main feed, so it isn't counted as a seek.
- Words this build adds where the spec has none (for build 42's reword pass): none. The letter in
  "{CODE} into Turn {n}{letter}" and "Waiting for a car at Turn {n}{letter}" is DuoCore's
  `CornerText`, as the plan lists it. One number is new: the 1 s step back that is waited out.

### Untested — check later (build 37)

- **The build:**
  - `xcodegen generate` first, for the new folder `DuoApp/Experiments/WatchThisCorner`;
  - not compiled here, under Swift 6's checks: `CornerPicker`, `CornerChip`, `CornerButton`,
    `cornerCutsInstant`, and the new lines in `MultiviewController`, `MultiviewControls`,
    `MultiviewView` and `AppModel`.
- **Turn 1 on the São Paulo replay,** with four or more onboards: the cuts follow the cars
  through the Senna S, the chip names each, Stop puts the tiles back.
- **How instant cuts feel (O10):** whether a cut with no glide is watchable, and how long the new
  main feed takes to sharpen (it asks for its full picture only once it is the main one). The
  no-glide transaction (`.transaction(value:)` inside the placement's `.animation`) is SwiftUI's
  and was not run here.
- **Cuts with nine feeds,** with "More than four feeds" on: cuts among up to eight onboards, and
  with "Pretend the phone is warm", never to a held tile.
- **Stop after a feed edit:** the tiles stay as the editor left them; after a swap by hand too.
- **Stop with the first main feed paused** (nine feeds and "Pretend the phone is warm" started
  mid-run, the sound moved off it first): the tiles stay as the cuts left them.
- **The struggle rule with frequent cuts:** whether a struggling phone stalls during a run, since
  each cut restarts the 10 s steady wait.
- **A seek, a scrub and Unfold to See's jump** while it runs: the chip waits, and no cut comes from
  before the seek.
- **Picture in picture and the struggle freeze** while it runs: no cut until they end.

### v1.0-beta.7, build 36 — More than four feeds

Not on the phone yet. Checked on a computer only:

- the syntax of every changed file;
- `MoreFeedsController` type-checked and run in Swift 6 against DuoCore, with stand-ins for the
  multiview, its layout area and iOS's thermal state (no warnings; an injected type error was
  caught);
- the multiview's new freeze, swap, spot-count and placement functions, and ⟳'s layout choice
  (`LayoutChoice`), copied unchanged into small Swift 6 programs with stand-ins and run (no
  warnings).

The views and the multiview's other new lines were read, not compiled. DuoCore is untouched by this
build.

- **More than four feeds (E25):** a new switch in Settings › Experiments, "More than four feeds"
  ("Up to nine feeds in a multiview. Heavy on battery and heat; drops back to four when the phone
  is warm.").
  - With it on, a multiview opened afterwards has nine slots. The feeds editor lists nine, and
    presets load up to nine.
  - The switch is read when a multiview opens. Turning it off with nine feeds open changes nothing
    until that multiview closes; the next one has four slots and shows the first four feeds.
  - Last-used feeds beyond four stay stored but unused, and come back with nine slots. "Make these
    my default" and "Update" on a preset from a four-slot multiview keep the stored picks beyond
    four the same way; since build 42, "Update" also keeps the preset's layout choices for five to
    nine feeds.
  - Off, a multiview is exactly build 35's: four slots, the same layouts and ⟳ options, no timer,
    no thermal observer.
- **Layouts for five to nine feeds**, from the wide layouts in DuoCore:
  - flat: "Main and five" and "Grid" for five or six feeds, "Grid" (3 × 3) for seven to nine;
  - book: "Grid on each screen", and "Main left" up to seven feeds;
  - laptop: "Main up, grid down";
  - closed: unchanged, two stacked and the rest hidden.
  - With more than four feeds, ⟳ offers only these, and the choice is remembered per feed count as
    any ⟳ pick is.
  - Then and Now's pane keeps its own layout: the main feed shows and the rest are hidden.
  - ⟳ shows no layout names (it never has), so the layout names aren't shown anywhere yet.
- **The heat guard:**
  - While a multiview with nine slots is open, iOS's thermal state is read when it changes and
    every 10 s.
  - From "serious" on, the feeds after the first four filled slots stop showing pictures,
    through the same freeze as "Paused to keep the main feed smooth". Empty slots don't count, so
    four pictures always play. "The phone is warm — showing four feeds" shows at the top of the
    multiview.
  - They come back, lined up with the main feed, once the phone has been "fair" or "nominal" for
    2 minutes. The reading lasts the app's run: closing and reopening a multiview doesn't skip the
    wait.
  - A tap, a swap or the 30 s rule never thaws a held slot: a feed in it stays paused. A held feed
    swapped into the main spot plays again, lined up.
  - When a tap or a drag sends the feed with the sound into a held slot, the sound follows the new
    main feed (as Then and Now's hold moves it), so four pictures still play.
  - A sound the viewer puts on a held tile themselves plays: that feed comes back, lined up, and
    five pictures play until the sound moves. It is the viewer's choice, and the struggle rule,
    which still applies on top, exempts the feed with the sound the same way. A swap in the feeds
    editor can also put the feed with the sound in a held slot, where it plays the same way: an
    explicit choice in the editor, like a sound pick on a held tile.
  - The switch's More page has "Pretend the phone is warm", which reads as "serious" for 3 minutes.
- **Quality:** feeds 5 to 9 on a tile under 320 pt wide ask for at most 640 × 360.
- **"Fewer than four feeds"** is still asked only below four feeds. "Keep four spots" keeps four
  spots, plus any slot filled beyond them, so one to four feeds keep the layouts, data layouts
  and showpieces they have with the switch off. Feeds 5 to 9 are added in the feeds editor.
- **Data layouts keep their feeds:** while a layout with data shows (Race Engineer, the Scrub Deck,
  the tower, Strategy, Rivals, Mirror Lap and the others), a car tapped, Race Engineer's taps,
  Rivals and Mirror Lap place feeds only in the first four slots, so a fifth feed never takes the
  data layout away.
- Words this build adds where the spec has none (for build 42's reword pass): "Pretend the phone is
  warm" (the More page's button). Everything else is the spec's copy, through DuoCore's `WideText`.

### Untested — check later (build 36)

- **The build:**
  - `xcodegen generate` first, for the new folder `DuoApp/Experiments/MoreFeeds`;
  - not compiled here, under Swift 6's checks: `HeatNote`, the More page, and the new lines in
    `MultiviewController`, `MultiviewView`, `FeedTile`, `FeedsEditor`, `PresetsView` and
    `AppModel`.
- **Nine replay feeds for 10 minutes in the simulator,** on the São Paulo race replay. Fill nine
  slots and step ⟳ through each pose's layouts. Swap, drag and give the sound to feeds 5 to 9.
- **The guard with "Pretend the phone is warm"** in the simulator:
  - feeds 5 to 9 pause and the note shows;
  - a tap on a held tile swaps it into the main spot, and the sound goes with it: four pictures;
  - "sound on" a held tile plays it (five pictures) until the sound moves;
  - they come back about 5 minutes later (3 minutes pretending, then 2 cool);
  - iOS's thermal-state notification itself was not run here.
- **Feeds and heat on the Duo (O3), battery:** how many feeds play before stalls or heat, which
  thermal states are reached, and battery over a race.
- **Nine live FairPlay feeds (O9):** nine feed PLAYs, each with its keys.
- **`preferredMaximumResolution` on small tiles:** feeds 5 to 9 ask for 640 × 360 on tiles under
  320 pt, while the main feed stays uncapped.
- **"Keep four spots" with nine slots:** one to four feeds show four spots and keep their data
  layouts; a feed added in slot 6 from the editor shows spots up to it.
- **Tap a car in Race Engineer with four feeds and nine slots:** the onboard replaces one of the
  four (or fills an empty one of them) and the console stays. The same for the tower and map in
  the Director's Desk, Rivals' strips and Mirror Lap. With an empty slot among the first four
  while a fifth slot has a feed (fit, holes), a tap can still fill that empty slot and bring the
  wide layouts.
- **Turning the switch off with nine feeds open:** the open multiview keeps nine until it closes,
  and the guard keeps running for it.
- Warm, scrub back: tiles 5 to 9 show the earlier moment (build 42).

### v1.0-beta.7, build 35 — Experiments and the hinge dial

Not on the phone yet. Checked on a computer only: the syntax of every changed file; the
`ExperimentGate` and the dial's rules (`HingeDialRules`) type-checked and run in Swift 6 against
DuoCore, with stand-ins for SwiftUI's `AnyView` and the multiview's layout area (no warnings; an
injected type error was caught in each). The Settings section and the dial's overlay were read, not
compiled. DuoCore is untouched by this build.

- **Settings › Experiments** (above Debug): one switch per experiment in the build, each with its
  one-line footer, and under the list "Experiments are off until you turn them on. Each is tried on
  the Duo, then kept or dropped." A row shows only when its experiment's code is in the build; an
  experiment may ask something before it turns on, and if that fails the switch goes back off and
  the row says why. A switch with choices or a Debug helper gets a "More" page.
- **Hinge dial (E24):** in book or laptop, in a multiview with timing, opening and closing the
  hinge steps the layout through three stops, more open for more picture: "Picture", "Picture and
  data" and "Data", named for 2 s in a chip where the hinge mixer's bar shows. The stops reuse
  layouts that exist: in book Per screen (Across with one feed), Data screen and Onboard and
  Logbook; in laptop the posture's first layout, the Scrub Deck and Race Engineer. A stop whose
  layout doesn't fit the screen leaves the layout as it is. The hinge mixer's angle handling
  (smoothing, 5° dead zone, settling) is reused unchanged, and a stop is left only 0.05 past its
  boundary, so a hand resting near one doesn't flick the layout. Switch layout (⟳) or a preset
  pauses the dial until the posture changes ("Dial paused"); a preset with a different number of
  feeds is followed by the dial. While Then and Now's pane holds the layout the dial waits (no
  chips, no layout changes), and a pause outlasts it. The dial stores its stop as the remembered
  layout, as a ⟳ pick does, so turning it off leaves its last stop as the remembered layout. It
  works only while Settings' "Hinge mixer" is off; with both on, its row says "Turn off the hinge
  mixer to use the hinge dial". That line is worked out each time Settings opens: after flipping
  the hinge mixer in Settings, it shows in the row the next time Settings opens. Off, none of its
  code runs.
- Laptop with one feed and timing: this one case keeps the Scrub Deck at the Picture stop, since its
  layout (Main up) isn't offered with timing in, and no chip shows there (to be ruled on in build
  42). A chip never names a layout that didn't take.

### Untested — check later (build 35)

- **The build:** `xcodegen generate` first, for the new folder `DuoApp/Experiments` (with
  `HingeDial`). Not compiled here: `ExperimentsSettingsSection`, `HingeDialOverlay` and the
  multiview's and Settings' new lines, under Swift 6's checks.
- **The dial on the fake hinge slider:** in the simulator, turn on Settings › Experiments › Hinge
  dial, then Settings › Debug › Simulate fold › Book (and Laptop), open a multiview with timing,
  and move the fake hinge-angle slider: the layout steps through the three stops and the chip
  names each; ⟳ shows "Dial paused" and holds until the posture changes; with the hinge mixer on,
  nothing moves and the row says why.
- **The hinge's accuracy and report rate (O2)** on the Duo: how close the angle is, and how often
  it reports while the phone opens and closes.
- **The stops' feel:** whether a stop change while watching feels good or jarring, and whether the
  0.05 margin is enough to keep a resting hand from flicking the layout.
- **Laptop, one feed, timing in:** opening the phone to the Picture stop leaves the Scrub Deck up
  and shows no chip; Picture and data and Data still change the layout with their chips.
- **The row's line with the hinge mixer on:** turn on the hinge mixer, then Hinge dial; the line
  shows under the switch at once, and goes once the mixer is off and Settings is opened again.
- **Under Then and Now** in book or laptop: moving the hinge changes nothing and shows no chip; a
  "Dial paused" from before still holds when the pane closes in the same posture.

## v1.0-beta.6 — Between races (pre-release, not tested yet)

Beta 6 is built (builds 28 to 34) and has not been tried on the phone. It is for the days without a
race, and for the phone when it isn't in your hands. Everything here was checked on a computer only:
the syntax of every changed file, the controllers type-checked in Swift 6 against DuoCore with
stand-ins, and DuoCore's tests (1,217 on main at build 34: 255 + 677 + 51 + 234, against the São
Paulo race and qualifying data and synthetic values). The owner's Mac build is the first real
compile of the app changes, and the project's first with a second target, the widget extension. Like
beta.4 and beta.5, it is published as a pre-release before testing; the owner tests betas 5, 6 and 7
once, after all three are built.

- **Calendar and reminders** (build 28): Race Weekend's "Calendar", the season by month in your own
  time, opening on "Upcoming", with seasons back to 1981; session reminders, off until you turn them
  on, as local notifications only.
- **Kitchen Board and Countdown Lamp** (build 29): the phone stood like a book on a table. The board
  is the timing in big type and turns yellow or red with the track, over a player at picture time or
  by itself on live timing held back to "Match my TV". The lamp is a dim countdown to the next
  session, with five red lights in the last five minutes.
- **Archive Atlas** (build 30): every circuit with a race since 1981, as drawings by country, and
  every race there, with "Watch" where F1 TV has it. Results only with "Show results", and the
  newest season only on a tap.
- **Island Flag Ring and the countdown widget** (build 31): a Live Activity in the Dynamic Island
  and on the Lock Screen at picture time, with alerts for red flags and safety cars, and a countdown
  widget for the Lock Screen and StandBy. The widget extension can be dropped if the build fails on
  it (see the list below).
- **The recap** (build 32): close the phone after the flag and the outer screen plays six silent
  cards of 10 s, once per session.
- **Driver of the Day and Up next** (build 33): a note near the end of a live Grand Prix that opens
  F1's vote page in an in-app Safari sheet; "Up next" at the top of Race Weekend, up to 7 picks that
  never show a result.
- **Fixes from the review** (build 34): the Kitchen Board's missing import (a compile break); the
  season's year read as Gregorian everywhere; the lamp asking the calendar again; nothing from after
  the picture left on screen after a seek; the recap counting its covers as the app not being in
  front; a video's page kept plain for this season's unfinished sessions; and more. See the section
  for build 34.

### Untested — check later (all of beta.6)

One list for builds 28 to 34, in the order to do it: the Mac build first, then the simulator, then
the phone, then a live race weekend. It stands in place of the spec's owner checks T-S, T-I and T-C6
(T-B, the build and a short simulator check, is covered by its first two parts). Nothing from the
builds' own lists is left out; where build 34 changed what an earlier line said, the line here says
what is true now. The lists under each build below stay as they were written.

**First, on the Mac (the build)**

- `xcodegen generate` first, for the new folders `DuoApp/Calendar`, `DuoApp/Standing`,
  `DuoApp/Atlas`, `DuoApp/Island`, `DuoApp/Recap`, `DuoApp/Vote` and `DuoApp/UpNext`, and the new
  target `DuoWidgets` with its folder. Then the zero-warnings build of both targets. Build 34 adds
  no file.
- Build 28: not compiled here: the views (`CalendarView`, `RemindersSheet`, `ReminderControls`,
  `CalendarSettingsSection`), the tab bar's selection, Race Weekend's navigation path, and the real
  `UserNotifications` (the delegate's two async methods, `notificationSettings()`,
  `pendingNotificationRequests()`, `add(_:)`) under Swift 6's checks.
- Build 29: not compiled here: the views (`StandingCover`, `KitchenBoardView`, `CountdownLampView`,
  `StandingSettingsSection`, the players' and Race Weekend's buttons), `ScreenProbe`, and the real
  UIKit and AVFoundation calls under Swift 6's checks. iOS 27 deprecation risk to check:
  `UIScreen.brightness`, `UIApplication.isIdleTimerDisabled`,
  `AVPlayer.preventsDisplaySleepDuringVideoPlayback`, `Glass.tint`. `KitchenBoardView` imports F1TV
  since build 34 (it would not have compiled): the build should get past it, and a scan of every app
  and widget file found no other DuoCore name used without its module.
- Build 30: not compiled here: the views (`AtlasView`, `CircuitGrid`, `AtlasRaceList`,
  `CircuitDrawing`, the Archive row), `.searchable` on the grid, and `navigationDestination(item:)`
  and `(isPresented:)` inside the Archive's stack.
- Build 31: not compiled here: the views (`FlagRingLiveActivity`, `CountdownWidget`'s views,
  `DuoWidgetsBundle`), the Island controller and `IslandSettingsSection`. The countdown's provider
  is written without `@Sendable` on its completions, which matches the iOS 27 SDK's
  `TimelineProvider` either way; whether `Text(timerInterval:)` keeps counting inside the Lock
  Screen line's text. Swift 6's Sendable rules for `Activity`, `ActivityContent` and
  `AlertConfiguration` under the iOS 27 SDK (the type-check here passes with them non-Sendable).
- **Two targets sharing code:** DuoCore's F1TV and LiveTiming linked into both the app and the
  extension (no duplicate-symbol warning expected for an extension, which runs on its own), and
  `FlagRingAttributes.swift` and `WidgetShare.swift` in both targets' sources from one folder.
- **The derived App Group and extension identifier** (in place of a line in
  `Signing.local.xcconfig`, which is never touched): nothing new is set by hand. Both are derived
  from the bundle identifier the owner already sets: the App Group is `group.<app id>.widgets`, and
  the extension's identifier is `<app id>.widgets` (from `$(inherited).widgets`). Neither is written
  down anywhere. Check that automatic signing registers the group for the app and the extension (a
  free personal team may refuse App Groups).
- **If the build fails on the widget extension, drop it.** Find its three commits with
  `git log --oneline --grep='^Widgets extension:'` (newest first):
  1. "Widgets extension: the Flag Ring on the Lock Screen and in the Dynamic Island";
  2. "Widgets extension: the countdown for the Lock Screen and StandBy";
  3. "Widgets extension: the App Group the app and the widget share".
- If only the App Group fails, revert 3 only: the widget then reads "Open Apex DuoView to load the
  calendar" (consider reverting 2 as well). If anything else fails, revert 3, then 2, then 1, newest
  first. Then `xcodegen generate`, and record the drop in this changelog. The DuoCore commit
  "Countdown rules in DuoCore: the face at a moment and the one-day lead, tested" comes before them
  and stays. The app keeps the Island's app side (idle without the extension, its Settings section
  hidden), the empty `DuoAppGroup` key, the snapshot writer (which writes nothing without a group)
  and DuoCore's countdown rules.
- Build 32: not compiled here: `RecapView` and its overlay, the two players' and Settings' changes,
  and `.accessibilityScrollAction` and `.accessibilityAction` on the cards. The SF Symbols the cards
  use: "pause.fill", "stopwatch", "waveform", "play.fill", "car.fill", "car", "flag.fill" and
  "flag.checkered".
- Build 33: not compiled here: `VoteNote`, `VoteSheet` and their layer in both players, `UpNextRow`,
  the tile that runs an action in `TileView`, and the Settings rows. The Safari sheet's coordinator
  is, since build 34, a plain object whose delegate method is `nonisolated` and hops to the main
  actor: the form that compiles with no warning whether or not the iOS 27 SDK isolates the delegate.
- Build 34: not compiled here: the views it changed (the board's colour, `RecapView`, `VoteNote` and
  the pickers' cover modifier, the multiview's top stack and its pickers' wiring, `BackChip`,
  `CalendarView`, the shared `MeetingRow`, `AtlasView`, `DetailView`, `RootView`'s hook).

**Then, in the simulator**

- **Exit test step 1 with the Debug reminder:** turn on Session reminders and allow notifications,
  then Settings › Debug › "Test reminder in 1 minute"; lock the simulator; it fires; tapping it
  closes Settings and opens the Calendar. The tap's handler is `nonisolated async`, so iOS's
  completion may come back off the main thread. If the tap asserts or the app stalls there, use the
  completion-handler form instead: a `nonisolated` `didReceive(_:withCompletionHandler:)` copies the
  two plain values, starts `Task { @MainActor in self.onOpen?(key, id) }` and calls
  `completionHandler()` at once. (`@MainActor` on the method doesn't type-check with the
  notification types, which aren't `Sendable`.)
- **The permission prompt** only on turning reminders on: not at launch, not from Debug.
- **A reminder tapped with the app not running:** the notification delegate is set in the model's
  init, and Race Weekend takes the route when it first shows (`initial: true`); the Calendar (or the
  live session's page) should still open.
- A reminder arriving with the app in front shows as a banner. A reminder tapped while the player is
  up: the Calendar opens behind it, in Race Weekend.
- **A tapped reminder on a slow connection** (build 34): the Calendar after about 3 s; if the
  session turns out to be live, its page replaces it.
- **The time-zone change** (Settings › General › Date & Time): the session times move and their days
  follow; the weekends' dates and months stay. Whether a reminder made before the change still fires
  at the same moment: its trigger's date carries the zone it was made in, and the next refresh
  replaces it anyway.
- **Dates west of UTC and other calendars** (build 34): with the phone in Los Angeles, the Archive's
  seasons show each weekend's first day as the Calendar does. On a Buddhist or Japanese calendar,
  Race Weekend's weekend, the Archive's seasons and "Pick your driver" still find this season.
- The Calendar's two screens in book and flat (left of the fold and right of it), and one column on
  the outer screen and with the fold simulated off. It opens scrolled to Upcoming, or to the tapped
  reminder's weekend. The seasons before 2018 show under the Calendar's own title.
- **Pull to refresh** (build 34): on a tapped reminder's past weekend it shows its sessions; on the
  outer screen they are listed under its row.
- A weekend counts as under way from 00:00 UTC on its first day, which is Thursday evening in the
  Americas.
- **Exit test step 2:** on the race replay, "Kitchen Board": the board fills the screen in large
  type, turns yellow at the yellow flags on laps 17 and 20 and back; on the qualifying replay the
  two red flags turn it red.
- **"CHEQUERED" between qualifying parts:** the board shows "CHEQUERED" after Q1 and Q2 (F1's own
  status at the end of each part), not only at the end of the session.
- **Exit test step 3:** Race Weekend › "Countdown Lamp" shows the next session (or, when the
  calendar lists no session at all, "Next season's calendar isn't on F1 TV yet"); Settings › Debug ›
  "Pretend the next session is in 6 minutes", close Settings, open the lamp: the five lights come on
  one a minute and go out at the start.
- **The lamp asking again** (build 34): open the lamp offline, then go online: within a minute it
  counts down. Leave it past its last listed session: within 15 minutes it counts to the next
  weekend (until then, a spinner).
- **The board over the players is an overlay, and by design it hides them:** the Driver of the Day
  note, the closed phone's pages and the next-live offer sit under it until it closes. Since build
  34 it counts as a cover for the recap: no recap is played or marked shown under it (build 32 had
  the recap play under it and count as shown). It is not a presentation, so the player never
  disappears under it: check that Then and Now's classic, Mirror Lap and haptics carry on, and that
  no touch reaches the player through it. The board by itself and the lamp are full screen covers at
  the root.
- **Closing on every path:** "Close", "Countdown Lamp", the player closing under the board (an
  error, a sign-out) or going to picture in picture, a tapped reminder, and a player coming back
  from picture in picture (over the lamp or the board by itself): the idle timer, the players'
  stay-awake and the timing's reader are put back. The app going to the background lets go of the
  same three and activation takes them up again. Whether the root shows the returning player's cover
  when it closes the lamp's in the same moment. Since build 34, signing out, or a refused sign-in on
  coming back to the app, closes the board by itself or the lamp with the players.
- **The top bars' room:** "Kitchen Board" is one more labelled button after Radio, in the
  single-feed player's bar and the multiview's (the closed phone's narrow bar too): whether they
  still fit.
- **Exit test step 4 at Interlagos:** Archive › Atlas, pick Interlagos (José Carlos Pace, under
  Brazil, or search "Interlagos"): every race there since 1981 is listed, those F1 TV has with
  "Watch"; one plays.
- **Which classics F1 TV has** (beta.5's O4): "No video on F1 TV" rows are expected, before 2018
  most of all; whether the titles match by name.
- **The grid's look on the flat screen:** the tiles' size, the drawings in the app's colours, the
  search field (`.searchable`, in the navigation bar) and whether it spans the fold, flat or as a
  book, and the races list on the right.
- **The Atlas opening** (build 34): closed, pick a circuit (its races' page shows), then open the
  phone: the circuits on the left and the races on the right.
- **Then and Now from a row:** the newer race's page opens, and Then and Now there starts on the
  row's race.
- **Many look-ups at once:** a circuit with 40 seasons asks F1 TV for up to 40 season lists, four at
  a time, the first time it is picked.
- **Results and the data's age:** the newest season in the app's race history stays behind "Show
  result"; earlier seasons follow the switch. With the bundled data that is 2026, which stays
  tap-only until the data is refreshed, also through 2027.
- **Settings shows the Dynamic Island section,** in the simulator and later on the phone: that
  proves the app's `.appex` check finds the extension. If it doesn't show, the Island never runs and
  nothing says why.
- **Exit test step 6:** play the race replay and go to the Home Screen: the flag, lap and your
  driver's position in a Dynamic Island (on the Duo simulator, or another iPhone simulator if the
  Duo's has none) and on the Lock Screen; at the lap 17 yellow the ring turns yellow.
- **A player opening or closing reaches the Island and the recap** (`watchingSession`, observed from
  `RootView` since build 34): opening a player starts the Island at once; closing it ends the
  activity at once, and the recap's loop. And whether the app's scene-phase `onChange` reaches the
  Island controller, in the front and on leaving.
- **Dragging the video back:** the Lock Screen and the Island show the new moment within a second.
- **`Activity.activityState`** (dismissed or ended), which is not on the plan's list of stable
  calls: how the controller sees an activity the viewer dismissed or iOS ended.
- **Calls outside the plan's list of stable forms:** `.activityBackgroundTint(.black)` (the Lock
  Screen's black, under white type and the ring's colours), `@Environment(\.widgetFamily)` (the
  inline line against the other two families) and `TimelineReloadPolicy.never` (the countdown's
  timeline with nothing ahead, which the app reloads after it saves the next sessions). The widget
  gallery shows the app's name for the countdown (no display name is set).
- **The countdown's line on the Lock Screen:** its length. "Next: Qualifying · Fri 21 Nov · 9:30 PM"
  is longer than the line holds, so the time is what gets cut.
- **Exit test step 5:** on the race replay, drag past the chequered flag, then close the phone. The
  recap plays on the outer screen; closing again does nothing. On the simulator, Settings is reached
  only from outside the player, so: picture in picture, Settings › Debug › Simulate fold › Closed,
  then back to the player. "Play the recap now" likewise needs a player still holding the session
  (picture in picture). Whether the players' `onChange` of the posture fires on appearing, on a
  restore from picture in picture and on a simulated close.
- **The recap's covers** (build 34): close the phone after the flag with the Kitchen Board, F1's
  vote page, the Prediction Pad, Then and Now or a Mirror Lap or Gap picker up: no recap. Close the
  cover with the phone still closed: the recap plays, and is marked shown only then. A phone closed
  before the flag, under a cover or not, gets no recap.
- **The pickers as covers** (build 34): Mirror Lap's car and lap pickers and the Gap page's driver
  picker now count as covers for the recap and the Driver of the Day note (build 33 did not count
  them). After closing a picker, the note and the recap come again (the count relies on each
  picker's appearing and disappearing being paired).
- **The cards at 466 × 678:** the podium with P4 to P10, the story strip with many safety cars (its
  marks don't shrink), a long transcript.
- **The radio card's transcript:** a clip after the flag has words only if it was transcribed (the
  Radio panel or a radio page open after the flag, Transcripts on), or kept from before.
- **No fade after a seek** (build 34): drag back while the recap's cards, the Driver of the Day note
  or the board's yellow or red show: each goes at once, with no fade or slide.
- **Debug's note:** "Show the Driver of the Day note", pressed in Settings, shows over the next
  player opened (Settings is reached only from outside the player on the simulator), and goes with
  its buttons or that player.
- **The note's place:** at the top right, under the player's top controls, in flat, book, laptop and
  closed; it never crosses the fold, and its buttons are at least 44 pt tall. Whether it sits over a
  floating panel or a feed's label in the multiview's flat and book layouts.
- **The note and the next-live prompt together:** with Debug's note up, a programme going live (or
  the broadcast ending) brings the prompt; the note moves under it, and on the outer screen (466 pt)
  both cards' buttons can be tapped.
- **The multiview's top stack** (build 34): after an Unfold to See jump near the end of a live Grand
  Prix, "Back to where you were" sits above the note (and under the next-live prompt when that
  shows), each one tappable, on the outer screen too.
- **Covered by design:** no note is offered under the Kitchen Board, the recap, a sheet of the
  player's (the Prediction Pad, Then and Now, the feeds editor, the "fewer feeds" question) or the
  vote's own sheet; one already up stays under them. Since build 34 the player's local pickers count
  as well (above).
- **Up next's plain tiles:** whether F1 TV's genres name the videos well enough ("Practice" for
  every practice is replaced by the session's own name, but two videos of one kind after the race
  show once); whether the row looks too bare with plain blocks.
- **A video's page** (build 34): from Up next or the Atlas, this season's unwatched race shows its
  plain title ("Race · 2026 São Paulo Grand Prix") on a plain block; once watched to the end, F1
  TV's title and picture (build 33 showed F1 TV's title and picture always).
- **Up next at a cold start and around picture in picture** (build 34): one run plus at most one
  more; picture in picture's start and end don't refresh it.

**On the phone (the real Duo)**

- **The standing pose (Q3, adopted without owner check T-S):** stand the Duo half-open like a book
  on a table, the hinge upright, the inner screen facing the room. iOS should report it as book, so
  the board's tower is on the left screen and its facts on the right. If it shows the outer screen
  instead, the board moves there.
- **A Dynamic Island on which screen (O1, owner check T-I):** look for one on the inner screen and
  on the outer screen, open and closed. If neither has one, the Duo shows the Lock Screen view only,
  which works either way.
- **The outer screen when closed (O2, beta.4's O6, owner check T-I):** close the phone during a
  replay and note whether the outer screen stays on with the app in front, or turns off and sends
  the app to the background. The recap and the Island both depend on it. If it turns off, the recap
  waits and plays the next time the outer screen shows the app, within 30 minutes; the 30 minutes
  hold only if the players' posture change reaches the app while it is in the background (delivered
  only on return, it reads as a new close).
- **Background updates (O6):** whether timing and the Live Activity keep updating while a video
  plays in the background; the Lock Screen view, the alerts, and "Paused" after a long pause in the
  background (each update goes stale after 60 s).
- **Apple's limits (O5),** rechecked in Apple's documentation too: a Live Activity's longest run and
  its update budget (a change at most every 2 s, and a refresh every 30 s while the picture moves);
  the pending-notification limit (two weekends' sessions, at most 60 at once, under iOS's 64); Live
  Activities in the simulator.
- **The vote page's sign-in (O8):** whether F1's page in the in-app Safari sheet asks you to sign in
  (it doesn't share Safari's cookies), and whether the race keeps playing behind the sheet, half
  height and full.
- **The countdown widget in StandBy.**
- **Readability across a room:** the tower's and the facts' type sizes, the team bars and the tyre
  letters on yellow and red.
- **The lamp's brightness** goes back when it closes; iOS's own restore when the app leaves the
  foreground or the phone locks, the lamp dimming again on activation, and closing then putting back
  that restored (or newly set) brightness.
- **The dim level, burn-in, heat and battery** with the board on for a race (O7, beta.7).
- **The single player's layout under its cover:** with `.foldTracking` on the single-feed player's
  cover, its layout (Then and Now's pane, where the controls end, the map panels by posture) follows
  a real close or open made while the cover is up.
- **The podium video under the cards:** the cards sit on a 0.85 black, so the video playing
  underneath may be too dim to see.
- **Up next's order against Android:** the same day's picks side by side with Android 0.99.9.

**On a live race weekend**

- **A real reminder (O3, owner check T-C6)** at the next session F1 TV lists, and a tap on it while
  that session is live opens its page. Also how early F1 TV lists a weekend's sessions with times,
  and when it lists next season.
- **On a sprint weekend:** "Only qualifying, sprints and races" plans the Sprint and Sprint
  Qualifying. Since build 34 the rule is an exact match of F1 TV's session names; a session named
  otherwise gets no reminder.
- **The board by itself on a live session (O9, owner check T-C6):** its clock (now minus the delay),
  and the measured TV delay: how far F1 TV's live picture runs behind live timing on the owner's
  connection (a measured delay under 5 s is ignored, and the start falls back to 30 s). Whether a
  live tile without a timing reference gets one from the video's details.
- **The next-live offer while the board by itself shows:** attaching the live item starts the root's
  60 s check, and its offer shows only in the players, so it isn't seen while the board shows
  (accepted).
- **The Flag Ring live (owner check T-C6):** the Dynamic Island and the Lock Screen through a live
  session, an alert at a real red flag or safety car, and the end ten minutes after the flag.
- **Driver of the Day live at the next Grand Prix (owner check T-C6):** the note at 6 laps to go,
  once; "Not now" and a later return to the race give no second note; a seek back before the last
  laps hides it within a second and it doesn't come back. With a Mirror Lap or Gap picker open, no
  note comes until it closes.
- **Up next's spoiler check:** on a race weekend with the race not yet watched, no tile shows a
  winner's name or a podium picture; after watching the race to the end, "After the race" tiles
  still show only the weekend and the kind of video.

### v1.0-beta.6, build 34 — fixes from the beta.6 review

Not on the phone yet. The fixes from the beta.6 final review, in its three areas. Checked on a
computer only: the syntax of every changed app file; a scan of every app and widget file for a
DuoCore name used without its module imported; the Kitchen Board and lamp's controller, the
recap's, Up next's and the calendar service type-checked in Swift 6 against DuoCore with
stand-ins (no warnings; an injected type error caught in each), and the tapped reminder's wait and
the vote sheet's coordinator in small Swift 6 copies; DuoCore's tests (1,217), with five new.
The views were read, not compiled. The first real compile is the owner's Mac build.

- **The first Mac build:** the Kitchen Board's view now imports F1TV (its "Countdown Lamp" button's
  word is F1TV's, and the file would not have compiled). A scan of every app and widget file finds
  no other DuoCore name used without its module.
- **The season's year is Gregorian everywhere:** Race Weekend's weekend, the Archive's seasons and
  "Pick your driver" read it as the Calendar does. On a phone set to the Buddhist or Japanese
  calendar they asked F1 TV for season 2569 or 8.
- **The Countdown Lamp asks again:** with nothing to count to, it reads the calendar again each
  minute until a first read succeeds (no connection at launch), then every 15 minutes (the listed
  sessions are all over). "Next season's calendar isn't on F1 TV yet" shows only when the calendar
  lists no session at all; otherwise a spinner while it asks. Before, a lamp left up kept its
  spinner, or said there was no next season in mid-season, until the app was next opened.
- **Nothing from after the picture lingers after a seek:** the recap's cards (also the radio card
  when a seek ends the recap with it), the Driver of the Day note and the Kitchen Board's flag
  colour now go at once, with no fade or slide (they took 0.3 s, a slide and 0.4 s on top of the
  250 ms guard).
- **The recap counts its covers as the vote does:** no recap is played or marked shown under the
  Kitchen Board, F1's vote page, the Prediction Pad, Then and Now's sheet, or the multiview's feeds
  editor and "fewer feeds" question, nor while picture in picture hides the player. A cover
  counts as the app not being in front: a close after the flag made under a cover waits, and once
  the cover goes, with the phone still closed, the recap plays. A phone closed before the flag,
  under a cover or not, gets no recap.
  Mirror Lap's car and lap pickers and the Gap page's driver picker now count as covers for the
  recap and the note.
- **A player opening or closing** reaches the Island and the recap from `RootView`'s body, where
  the model's reads are observed (it was on the app's scene, where SwiftUI may not track them).
  The scene-phase changes still go out from the app.
- **One calendar read at a cold start:** a refresh within 30 s of a successful one is skipped; pull
  to refresh and "Try again" always read.
- **Signing out, or a refused sign-in,** closes the board by itself or the lamp as well as the
  players.
- **A tapped reminder** opens the Calendar after about 3 s if F1 TV's "live now" hasn't answered;
  a late answer that the session is live still opens its page.
- **Calendar:** pull to refresh reads a marked weekend's sessions again when the calendar service
  doesn't hold them (they could stay on a spinner); in one column, a marked weekend no longer in
  Upcoming (a tapped reminder's, since passed) lists its sessions under its row.
- **A weekend's dates are one text** (DuoCore's `CalendarText.day` and `meetingLine`): the
  Gregorian date in UTC, as F1 publishes it, in the Calendar, the Archive's seasons and Up next's
  card. The Archive showed a weekend a day early west of UTC, and the Calendar followed the phone's
  calendar and language. The Calendar and the Archive share one row.
- **Up next reads less:** its refreshes never overlap; one asked for while another runs makes one
  more run after it. A player closing refreshes it only when no player shows and none plays in
  picture in picture (picture in picture's start and end each refreshed it).
- **Up next's "Before the {Weekend}"** leaves out, while the weekend runs, the videos from after
  one of its sessions: dated at or after the first session that has started, or a "Post-…",
  highlights or "… in 30" video.
- **Sessions and reminders:** a show ("Show" as a word of its title or kind) is never a weekend's
  session, whatever F1 TV's package says, and the reminders check it too. "Only qualifying, sprints
  and races" is an exact match of the session's name (Race, Qualifying, Sprint, Sprint Race, Sprint
  Qualifying, Sprint Shootout), as the whole title or after F1 TV's last " - ": a "Pre-Race Show"
  is not a race.
- **A video's page never shows a result early:** a race or session of this season that isn't live
  and that you haven't finished shows Up next's plain title ("Race · 2026 São Paulo Grand Prix") on
  a plain block, never F1 TV's title and picture. Live videos, ones you finished and other seasons'
  show as before. Up next's tiles and the Atlas's "Watch" lead there.
- **Atlas:** opening the phone while a circuit's races are pushed (from the closed phone) goes back
  to the two screens, so no single list crosses the fold.
- **Multiview:** "Back to where you were" sits in one stack with the next-live prompt and the
  Driver of the Day note, so it never covers the note.
- **The vote sheet's coordinator** is back to the form that compiles either way with no warning: a
  `nonisolated` delegate method that hops to the main actor.
- Docs: README's Privacy says the next sessions are saved on the phone for the app's own widget,
  and that the Lock Screen and the widget show race data only; the drop recipe gives the command
  that finds the three commits; build 29's words and the untested lists of builds 28, 29 and 31
  gain the lines the review found missing. Tidy-ups: a test checks the Island's 2 s rule before
  the seek that skips it; one doc comment rewrapped.
- Words this build adds where the spec has none: none (the page's plain title is Up next's; "Round
  {n}" is the rows' own).
- Version: 1.0-beta.6 (build 34).

### Untested — check later (build 34)

- **The build:** with `KitchenBoardView` importing F1TV, the Mac build gets past it. Not compiled
  here: the views (the board's colour, `RecapView`, `VoteNote` and the pickers' cover modifier,
  the multiview's top stack and its pickers' wiring, `BackChip`, `CalendarView`, the shared
  `MeetingRow`, `AtlasView`, `DetailView`, `RootView`'s hook) and `VoteSheet`'s coordinator (no
  warning expected either way).
- **No fade after a seek:** drag back while the recap's cards, the note or the board's yellow or red
  show: each goes at once, with no fade or slide.
- **The recap's covers:** close the phone after the flag with the Kitchen Board, F1's vote page,
  the Prediction Pad, Then and Now or a Mirror Lap or Gap picker up: no recap. Close the cover with
  the phone still closed: the recap plays, and is marked shown only then.
- **The pickers as covers:** with a Mirror Lap or Gap picker open near the end of a live Grand
  Prix, no note comes until it closes.
- **`watchingSession` from `RootView`:** opening a player starts the Island at once; closing it ends
  the activity at once, and the recap's loop.
- **The lamp asking again:** open the lamp offline, then go online: within a minute it counts down.
  Leave it past its last listed session: within 15 minutes it counts to the next weekend.
- **A tapped reminder on a slow connection:** the Calendar after about 3 s; if the session turns
  out to be live, its page replaces it.
- **The Calendar:** pull to refresh on a tapped reminder's past weekend shows its sessions; on the
  outer screen they are listed under its row.
- **Dates west of UTC:** with the phone in Los Angeles, the Archive's seasons show each weekend's
  first day as the Calendar does. On a Buddhist or Japanese calendar, Race Weekend's weekend, the
  Archive's seasons and "Pick your driver" still find this season.
- **The Atlas opening:** closed, pick a circuit (its races' page shows), then open the phone: the
  circuits on the left and the races on the right. And the search field (`.searchable`, in the
  navigation bar): whether it spans the fold, flat or as a book.
- **The multiview's top stack:** after an Unfold to See jump near the end of a live Grand Prix, the
  chip sits above the note (and under the next-live prompt when that shows), each one tappable,
  on the outer screen too.
- **A video's page:** from Up next or the Atlas, this season's unwatched race shows its plain title
  on a plain block; once watched to the end, F1 TV's title and picture.
- **Up next at a cold start and around picture in picture:** one run plus at most one more; picture
  in picture's start and end don't refresh it.
- **A refused sign-in with the lamp up** (on coming back to the app): the lamp closes with the
  players.

### v1.0-beta.6, build 33 — Driver of the Day and Up next

Not on the phone yet. Checked on a computer only: the syntax of every changed file; the new
`VoteController` and `UpNextController` type-checked in Swift 6 against DuoCore, with stand-ins for
the timing and the calendar (no warnings; an injected type error and an injected actor-isolation
error were caught); DuoCore's tests (1,212), with four new for Up next's plain tiles. The note, the
sheet, the Up next row and the Settings rows were read, not compiled. DuoCore's vote rule, Up
next's order and their words came with Task 4; this build adds a session's own name
(`TimingRef.sessionName`), Up next's plain tile title and its rule against two tiles alike, and
makes `VoteText.setting` the spec's "Driver of the Day reminder". The first real compile is the
owner's Mac build. This is the last feature build of beta.6.

- **Driver of the Day:** with 6 laps to go in a Grand Prix watched live (not a sprint), or within
  15 minutes after its flag, a small note at the top right of the player (right of the fold when
  flat): "Driver of the Day — vote on F1's site", with "Vote" and "Not now", and "Don't ask again"
  on the first note ever. Once per race. In the single-feed player and the multiview. When the
  next live programme's prompt shows too (the post-race programmes go live in the same window),
  the note sits right under it, so both can be tapped.
- **Never ahead of the picture:** the note reads the lap and the total laps at picture time, and
  the session's flag only once the picture has reached it; every 5 s while a player shows. A tick
  just after a seek waits for the next (the clock can still read the old time). The race counts as
  asked for, and the note as seen, only when the note comes up where it can be seen: the app in
  the front, not in picture in picture, and nothing over the player (the Kitchen Board, the
  recap, the vote's own sheet, the Prediction Pad, Then and Now's sheet, the multiview's feeds
  editor or its "fewer feeds" question). A note already up when one of them comes stays under it.
- **A seek while it shows:** a guard runs four times a second. A seek (the player's seek count)
  hides the note at once; about a second later picture time is judged: out of the window (back
  before the last 6 laps, or past the flag's 15 minutes) the note goes for this race, else it
  shows again. Picture time leaving the window without a seek ends it too.
- **"Vote"** opens F1's vote page (`https://www.formula1.com/en/page/vote`) in an in-app Safari
  sheet, half height or full; the race plays on behind it. Nothing is sent to the page or read
  from it, and it is opened only from "Vote".
- **Up next** at the top of Race Weekend, above Continue watching: up to 7 large tiles, each with
  its reason under it, in Android's order (DuoCore's `UpNext.picks`): "Live now"; "Featured on F1
  TV"; "In case you missed it" or "Catch up"; "After the race" or "After qualifying"; "Before the
  {Weekend}" and "Last year in {place}" within 7 days of the next weekend; the next weekend's card
  ("Next: {Session} · {time}" or "Next race weekend · {dates}"); "Pick up where you left off";
  "From the archive". Anything watched to the end is left out; the row is hidden with no picks. A
  video opens its page, the weekend's card the weekend, "Pick up where you left off" the player
  at the saved place.
- **Up next never shows a result:** a live item shows as F1 TV gives it (as "Live now" does), a
  saved place as Continue watching does, the weekend's card its name (and its picture only before
  the weekend starts). Every other video shows only the session's own name (a session) or F1 TV's
  kind of video, and the weekend ("Practice 2 · 2026 São Paulo Grand Prix", "Post-Race Show · 2026
  São Paulo Grand Prix") on a plain block: never F1 TV's own title or thumbnail, which can name a
  winner or show a podium. Two picks whose tiles would read the same come once. Its page, once
  tapped, shows F1 TV's own title and picture as before.
- **Up next's sources:** F1 TV's live now, its home page's featured items, last season's race
  replays and the archive's races, read together; the latest weekend and the one under way (else
  the next) from the calendar. A source that fails is left empty. Last season's replays and the
  archive are kept for the day. Refreshed from Race Weekend only: when it first shows, on pull to
  refresh, when a player closes, and when the calendar's weekends change while it is there. A
  refresh cancelled by leaving the room never throws away an earlier one still running.
- **Settings › Driver of the Day:** "Driver of the Day reminder" (on; off ends a note showing),
  from `VoteText.setting`.
- **Settings › Debug:** "Show the Driver of the Day note" shows the note with its three buttons
  over the next player on screen, past its rules, and writes nothing (its "Don't ask again" only
  closes it); "Vote" opens the sheet.
- Words this build adds where the spec has none (for build 34's reword pass): none. Up next's
  plain tiles join a session's name ("Practice 2", "Race": F1 TV's own session words) or F1 TV's
  kind of video with the weekend, as "{session or kind} · {season} {weekend}".

### Untested — check later (build 33)

- **The build:** `xcodegen generate` first, for the new folders `DuoApp/Vote` and `DuoApp/UpNext`.
  Not compiled here: `VoteNote`, `VoteSheet` and their layer in both players, `UpNextRow`, the
  tile that runs an action in `TileView`, and the Settings rows. The Safari sheet's coordinator
  is marked `@MainActor` for `SFSafariViewControllerDelegate` (check for an iOS 27 isolation
  warning).
- **Driver of the Day live at the next Grand Prix (T-C6):** the note at 6 laps to go, once; "Not
  now" and a later return to the race give no second note; a seek back before the last laps hides
  it within a second and it doesn't come back.
- **The vote page's sign-in (O8):** whether F1's page in the in-app Safari sheet asks you to sign
  in (it doesn't share Safari's cookies), and whether the race keeps playing behind the sheet,
  half height and full.
- **The Kitchen Board hides the note by design:** it is an overlay inside the players, over the
  note. No note is offered while the board is over the player; one already up stays under it.
- **Up next's order against Android:** the same day's picks side by side with Android 0.99.9.
- **Up next's spoiler check:** on a race weekend with the race not yet watched, no tile shows a
  winner's name or a podium picture; after watching the race to the end, "After the race" tiles
  still show only the weekend and the kind of video.
- **The note's place:** at the top right, under the player's top controls, in flat, book, laptop
  and closed; it never crosses the fold, and its buttons are at least 44 pt tall. Whether it sits
  over a floating panel or a feed's label in the multiview's flat and book layouts.
- **The note and the next-live prompt together:** with Debug's note up, a programme going live
  (or the broadcast ending) brings the prompt; the note moves under it, and on the outer screen
  (466 pt) both cards' buttons can be tapped.
- **Covered by design:** no note is offered under the recap or a sheet of the player's (the
  Prediction Pad, Then and Now, the feeds editor, the "fewer feeds" question); one already up
  stays under them, and under the vote's own sheet nothing is offered. The player's local pickers
  (Mirror Lap's and the Gap page's driver and lap pickers) are not counted: a note can come under
  one of those.
- **Up next's plain tiles:** whether F1 TV's genres name the videos well enough ("Practice" for
  every practice is replaced by the session's own name, but two videos of one kind after the race
  show once); whether the row looks too bare with plain blocks.
- **Debug's note:** pressed in Settings, it shows over the next player opened (Settings is reached
  only from outside the player on the simulator), and goes with its buttons or that player.

### v1.0-beta.6, build 32 — The recap

Not on the phone yet. Checked on a computer only: the syntax of every changed file; the new
`RecapController` type-checked in Swift 6 against DuoCore, with the app's real radio rows and
favourite-number cache and stand-ins for the timing, the posture and the scene phase (no warnings;
an injected type error and an injected actor-isolation error were both caught). The recap's views
were read, not compiled. DuoCore is unchanged (its recap script, gate and words came with Task 3).
The first real compile is the owner's Mac build.

- **The recap:** close the phone after the picture has passed the session's flag (a race or
  sprint; qualifying after Q3's flag) and the outer screen plays it, once per session: six cards
  of 10 s, one at a time over the dimmed picture. The podium large, then P4 to P10 ("Top ten" in
  qualifying); your driver's race ("HAM's race": "P8 → P3", "2 stops" with the tyres, the best
  lap; skipped with no driver); the fastest lap; the most places gained; the story strip (lights
  out, each safety car, VSC and red flag, and the flag, on one line); and the winner's last radio
  clip after the flag, if it has a transcript. A swipe skips to the next card, a tap pauses (a
  tap again goes on), "Swipe to skip" shows on the first card. It is silent: the video and its
  sound play on underneath. When it ends, or the phone opens, the closed Picture page shows.
- **Only on the step from open to closed:** watching the whole race on the outer screen, closed
  from before the flag, gives no recap; neither does a player opened with the phone already
  closed, until the phone is opened and closed again. The last posture is kept across picture in
  picture (the session is still watched), and starts afresh when a player closes.
- **Closed in the background** (the screen going off as the phone shuts): the recap waits, and
  plays the next time the app is in the front with the phone closed, within 30 minutes. If the app
  goes to the background just after the close, while the recap is being made or showing, its
  cards go back to the first and are held (none runs out unseen); back in the front within 30
  minutes they play from the first card. The session is marked shown only once its cards are in
  front, with a player on screen. A banner or Control Centre keeps a pause you made.
- **Never ahead of the picture:** the cards are built at picture time from what the session holds
  up to then, off the main actor; the radio card's words are read at that moment too. They show
  only if nothing moved while they were built (the same session, no seek, picture time not
  behind it); only then is the session marked shown (the last 50 sessions are remembered). While
  they show, the guard runs four times a second. A seek (the player's seek count, so a drag on
  the Lock Screen's scrubber counts at once, before it lands) takes the radio card out and hides
  the cards; about a second later picture time is judged: before the flag ends the recap, else
  the cards come back. Picture time back before the flag otherwise ends the recap, back before
  the radio clip takes that card out. Taking a later card out doesn't restart the card showing.
- **Settings › Closed phone:** "Recap after the flag" (on; off ends a recap showing).
- **Settings › Debug:** "Play the recap now" plays it at once, past the close and "Recap after the
  flag", never past the flag: nothing unless a player's picture has reached the session's flag. It
  shows over the player while the phone is closed, and doesn't use up the session's one recap.
- **The single-feed player** now reads the fold itself while its cover is up, as the multiview
  does, so its posture follows a close.
- Words this build adds where the spec has none (for build 34's reword pass): the compact lap
  "L{n}" on the fastest-lap card and under the story strip's marks; the story strip's "SC" and
  "VSC" (the Flag Ring's labels); its VoiceOver labels "Lights out", "Safety car", "Virtual safety
  car", "Red flag" and "Chequered flag" (the timeline's words), with " · L{n}".

### Untested — check later (build 32)

- **The build:** `xcodegen generate` first, for the new folder `DuoApp/Recap`. Not compiled here:
  `RecapView` and its overlay, the two players' and Settings' changes, and `.accessibilityScrollAction`
  and `.accessibilityAction` on the cards. The SF Symbols the cards use: "pause.fill", "stopwatch",
  "waveform", "play.fill", "car.fill", "car", "flag.fill" and "flag.checkered".
- **Exit test step 5:** on the race replay, drag past the chequered flag, then close the phone. The
  recap plays on the outer screen; closing again does nothing. On the simulator, Settings is
  reached only from outside the player, so: picture in picture, Settings › Debug › Simulate fold ›
  Closed, then back to the player. "Play the recap now" likewise needs a player still holding the
  session (picture in picture). Whether the players' `onChange` of the posture fires on appearing,
  on a restore from picture in picture and on a simulated close.
- **The screen-off wait** (O2, beta.4's O6): whether closing turns the screen off and sends the app
  to the background, and whether the recap then plays the next time the outer screen shows the
  app. The 30 minutes hold only if the players' posture change reaches the app while it is in the
  background; delivered only on return, it reads as a new close.
- **The cards at 466 × 678:** the podium with P4 to P10, the story strip with many safety cars
  (its marks don't shrink), a long transcript.
- **The radio card's transcript:** a clip after the flag has words only if it was transcribed
  (the Radio panel or a radio page open after the flag, Transcripts on), or kept from before.
- **The Kitchen Board hides the recap by design:** it is an overlay inside the players, over the
  recap. A recap that starts while the board is open plays under it and counts as shown.
- **The single player's layout under its cover:** with `.foldTracking` on the single-feed
  player's cover, its layout (Then and Now's pane, where the controls end, the map panels by
  posture) follows a real close or open made while the cover is up.
- **The podium video under the cards:** the cards sit on a 0.85 black, so the video playing
  underneath may be too dim to see; checked on the phone.

### v1.0-beta.6, build 31 — Island Flag Ring and the countdown widget

Not on the phone yet. Checked on a computer only: the syntax of every new Swift file; `project.yml`
read as YAML, and the two Info.plist files and the two entitlements files read as property lists;
the Island controller type-checked against DuoCore with stand-ins for ActivityKit, the scene phase
and the timing; the countdown widget, its views included, with the two app files the extension
shares, type-checked against DuoCore with stand-ins for SwiftUI, WidgetKit and ActivityKit;
DuoCore's tests (1,208), with seven new for the Island's seeks and seven for what the countdown
shows. The Live Activity's views were read, not compiled. The first real compile is the owner's Mac
build, and it is the project's first with a second target. This build also carries the Island's app
side, which had no build of its own.

- **Island Flag Ring:** when a session plays (a player's cover or its picture in picture) the app
  asks iOS for a Live Activity, from the front only, and it shows in the Dynamic Island and on the
  Lock Screen when you leave the app. It is updated at picture time, never ahead of the picture: a
  ring in the track's colour (green; yellow for a yellow flag, a safety car and a VSC; red; white
  for the chequered flag) around your driver's number, else the leader's, with "SC" or "VSC" beside
  it; on the right your driver's place ("P4"), else the lap ("L23/71"); the ring alone when another
  app's activity shares the Island. Expanded and on the Lock Screen: the session, the flag in words,
  "Lap 23/71", the place, the gaps ahead and behind ("+1.234 to VER"), and "Paused" when the picture
  stops or the app is suspended (each update goes stale after 60 s; a refresh every 30 s keeps it
  fresh while the picture moves). A change goes out at most every 2 s. It ends ten minutes after the
  session's flag (a seek back before then starts it again), when the player closes, or when the
  setting goes off; one you dismiss, or iOS ends, gets no successor until the app has been in the
  background and back. Activities left by an earlier run end at launch.
- **Alerts:** a step into a red flag or a safety car lights the Lock Screen ("Red flag · Lap 12",
  "Safety car · Lap 12", with the session's name). A VSC, a seek or a jump never does.
- **A seek** shows the new moment at once, past the 2 s rule. A seek to a moment with no timing
  ends the activity until you open the app again: a new one is asked for only from the front, once
  there is timing to show.
- **Only with the widget extension:** the Island starts only when the app holds the widget
  extension (an `.appex` in its PlugIns folder). Without it nothing runs and Settings hides the
  Dynamic Island section, so dropping the extension leaves the Island idle.
- **Settings › Dynamic Island:** "Show on the Lock Screen and Dynamic Island" (on; off ends the
  activity at once) and "Alerts for red flags and safety cars" (on), with "Race data only: flag,
  lap and positions. It shows on the Lock Screen."
- **The next sessions shared with the widget:** each time the calendar is read, the app saves the
  sessions still to come to the App Group it shares with the widget, and reloads the widget.
  Without the App Group nothing is written.
- **The countdown widget** (the Lock Screen's rectangle and its line above the clock, and StandBy's
  small widget): "Next: Qualifying", the weekend, then the session's day and time ("Fri 21 Nov ·
  9:30 PM") until a day before, the system's own countdown in the last day, and "Live now" for two
  hours from the start. "Next season's calendar isn't on F1 TV yet" when the app saved an empty
  list; "Open Apex DuoView to load the calendar" before the app has saved anything, and once every
  saved session is over.
- DuoCore: what the countdown shows at a moment (`CountdownFace`: the two messages, the date, the
  timer, "Live now") and the one-day lead (`NextSessionsSnapshot.timerLead`, which the timeline's
  day-before entry uses too) are DuoCore's, with tests. The widget only draws them.
- **Not droppable:** the DuoCore commit "Countdown rules in DuoCore: the face at a moment and the
  one-day lead, tested" comes first and stays after a drop.
- **The droppable set**, three commits on top of it and the Island's app side:
  1. "Widgets extension: the Flag Ring on the Lock Screen and in the Dynamic Island";
  2. "Widgets extension: the countdown for the Lock Screen and StandBy";
  3. "Widgets extension: the App Group the app and the widget share".

  The App Group and the extension's identifier are derived from the app's bundle identifier
  (`group.<app id>.widgets` and `<app id>.widgets`), never written down.

- **How to drop them** if the owner's build fails on them, then `xcodegen generate`, and record the
  drop here. To find them: `git log --oneline --grep='^Widgets extension:'` (newest first):
  - **Only the App Group fails:** revert 3 only. The widget then reads "Open Apex DuoView to load
    the calendar"; consider reverting 2 as well.
  - **Anything else fails:** revert 3, then 2, then 1, newest first. The app keeps the Island's app
    side (idle without the extension, its Settings section hidden), the empty `DuoAppGroup` key,
    the snapshot writer, which writes nothing without a group, and DuoCore's countdown rules.
- Words this build adds where the spec has none (for build 34's reword pass): the countdown's line
  on the Lock Screen, "Next: {Session} · " and the day and time, the countdown or "Live now" (the
  form of Up next's "Next: {Session} · {time}").

### Untested — check later (build 31)

- **The zero-warnings build with the second target:** `xcodegen generate` first, for the new
  target `DuoWidgets` and its folder. Not compiled here: the views (`FlagRingLiveActivity`,
  `CountdownWidget`'s views, `DuoWidgetsBundle`), the Island controller and `IslandSettingsSection`.
  The countdown's provider is written without `@Sendable` on its completions, which matches the
  iOS 27 SDK's `TimelineProvider` either way; whether `Text(timerInterval:)` keeps counting inside
  the Lock Screen line's text.
- **Automatic signing registering `group.<app id>.widgets`** for the app and the extension.
- **Two targets sharing code:** DuoCore's F1TV and LiveTiming linked into both the app and the
  extension (no duplicate-symbol warning expected for an extension, which runs on its own), and
  `FlagRingAttributes.swift` and `WidgetShare.swift` in both targets' sources from one folder.
- **The extension's identifier from `$(inherited).widgets`.** If either fails, drop the commits as
  above.
- **Exit test step 6:** play the race replay and go to the Home Screen: the flag, lap and your
  driver's position in a Dynamic Island, on the Duo or another simulator (O1), and on the Lock
  Screen; at the lap 17 yellow the ring turns yellow.
- **The Lock Screen view, the alerts, and "Paused"** after a long pause in the background (O6).
- **A Live Activity's longest run and the update budget** (O5).
- **The countdown widget in StandBy.**
- **The countdown's line on the Lock Screen:** its length. "Next: Qualifying · Fri 21 Nov · 9:30 PM"
  is longer than the line holds, so the time is what gets cut.
- **`Activity.activityState`** (dismissed or ended), which is not on the plan's list of stable
  calls: how the controller sees an activity the viewer dismissed or iOS ended.
- **Swift 6's Sendable rules** for `Activity`, `ActivityContent` and `AlertConfiguration` under the
  iOS 27 SDK (the type-check here passes with them non-Sendable).
- **Whether the app's scene-phase `onChange` reaches the Island controller**, in the front and on
  leaving.
- **A player opening or closing reaches the Island and the recap** (`watchingSession`, observed
  from `RootView` since build 34): the activity starts with the player, and ends at once when it
  closes.
- **Settings shows the Dynamic Island section** on the phone and in the simulator: that proves the
  app's `.appex` check finds the extension. If it doesn't show, the Island never runs and nothing
  says why.
- **Dragging the video back:** the Lock Screen and the Island show the new moment within a second.
- **Calls outside the plan's list of stable forms:** `.activityBackgroundTint(.black)` (the Lock
  Screen's black, under white type and the ring's colours), `@Environment(\.widgetFamily)` (the
  inline line against the other two families) and `TimelineReloadPolicy.never` (the countdown's
  timeline with nothing ahead, which the app reloads after it saves the next sessions). The widget
  gallery shows the app's name for the countdown (no display name is set).

### v1.0-beta.6, build 30 — Archive Atlas

Not on the phone yet. Checked on a computer only: the syntax of every changed file; the new
`AtlasController` type-checked against DuoCore, then run on the app's own race history with a
stand-in for F1 TV's season lists (the fallback, the season look-ups and their shared cache, look-ups
only while an Atlas screen shows, Then and Now, the results rules); the shared two-screen split run
on sample frames; DuoCore's tests, with seven new and two changed. The first real compile is the
owner's Mac build.

- **Archive › Atlas:** every circuit with a race since 1981, by country (A-Z), each a tile with its
  newest drawing from F1DB and its name, in the app's colours; a circuit F1DB has no drawing of is
  a plain row in its country. A search field finds a circuit by its name, full name, an earlier
  name ("Interlagos"), its place or its country, ignoring case and accents. "Pick a circuit" until
  one is picked; F1DB's credit ("Race history: F1DB, CC BY 4.0") sits under the circuits
  and under the races.
- **The races:** "Races at {circuit}", "{n} races since 1981", then every race there since 1981
  and up to today, newest first: the year, the Grand Prix's name that year, a small drawing of that
  year's layout, and "Watch" (the race's page) where F1 TV has it, else "No video on F1 TV" with
  nothing to tap. Each season is looked up on F1 TV only while an Atlas screen shows (race replays
  from 2018, the season's videos before), newest first, at most four at a time, and kept for the
  app's run, shared with Then and Now (a season either looked up isn't asked for again): a spinner
  until then, and ⟳ ("Try again") when a look-up failed, never "No video" for a
  race that wasn't looked up. No pictures from F1 TV in the Atlas: text and drawings only.
- **Two screens:** open flat or like a book, the circuits on the left screen and the races on the
  right; nothing crosses the fold (the same split as the Calendar's, now one helper). Closed, and
  on other iPhones, the circuits, then the races as a page of their own. The last circuit and "Show results" are remembered.
- **Show results** (off): adds the winner, pole and fastest lap to each race. The newest season in
  the app's race history (the season of its newest race held by today) says "Show result" on each
  of its races instead, shown by a tap and forgotten with another circuit, so a race you haven't
  watched yet is never spoiled by the switch being left on. With the bundled data that is 2026, and
  2026 stays tap-only until the data is refreshed.
- **Then and Now** on a race with a video, once every newer season at the circuit has been looked
  up: it compares with the nearest newer race F1 TV has. A tap makes the row's race the circuit's
  classic pick and opens the newer race's page; Then and Now there starts on that classic.
- **Without the race history** (the app's file missing or unreadable) the Atlas is "Races by Grand
  Prix": F1 TV's most watched races grouped by Grand Prix name, each group newest first, as text
  rows. Never a crash or an alert; a failed load says "Couldn't load F1 TV" with "Try again".
- The race history comes with the one load at launch (shared with Then and Now and the lamp); the
  Atlas shows a spinner until it is read.
- DuoCore: the Atlas's two words are the spec's, "Atlas" and "Races by Grand Prix" (they were
  "Archive Atlas" and "By Grand Prix"); `Atlas.tapToShowSeason`, `Atlas.result` (a row's result)
  and `Atlas.thenAndNowReady`, with tests; the search also reads a circuit's earlier names.
- Words this build adds where the spec has none (for build 34's reword pass): "Try again", the
  spoken label of a race's ⟳ when its season's look-up failed (the words Then and Now's list and
  the app's load errors already use). "Show result" and the credit line are Then and Now's.

### Untested — check later (build 30)

- **The zero-warnings build:** `xcodegen generate` first, for the new folder `DuoApp/Atlas`. Not
  compiled here: the views (`AtlasView`, `CircuitGrid`, `AtlasRaceList`, `CircuitDrawing`, the
  Archive row), `.searchable` on the grid, and `navigationDestination(item:)` and
  `(isPresented:)` inside the Archive's stack.
- **Exit test step 4 at Interlagos:** Archive › Atlas, pick Interlagos (José Carlos Pace, under
  Brazil, or search "Interlagos"): every race there since 1981 is listed, those F1 TV has with
  "Watch"; one plays.
- **Which classics F1 TV has** (beta.5 O4): "No video on F1 TV" rows are expected, before 2018
  most of all; whether the titles match by name.
- **The grid's look on the flat screen:** the tiles' size, the drawings in the app's colours, the
  search field across both screens, and the races list on the right.
- **Then and Now from a row:** the newer race's page opens, and Then and Now there starts on the
  row's race.
- **Many look-ups at once:** a circuit with 40 seasons asks F1 TV for up to 40 season lists, four
  at a time, the first time it is picked.
- **Results and the data's age:** the newest season in the app's race history stays behind "Show
  result"; earlier seasons follow the switch. With the bundled data that is 2026, which stays
  tap-only until the data is refreshed, also through 2027.

### v1.0-beta.6, build 29 — Kitchen Board and Countdown Lamp

Not on the phone yet. Checked on a computer only: the syntax of every changed file; the new
`StandingController` type-checked against DuoCore and the real `CalendarService`, with stand-ins
for the timing, the players, UIKit's idle timer and AVPlayer; the lamp's outline drawing run on
sample points; DuoCore's tests, with three new. The first real compile is the owner's Mac build.

- **Kitchen Board** (stand the phone half-open like a book, the inner screen facing the room): the
  timing as one big board. The tower is on the left screen: P1 to P10, then your driver's row if
  lower (highlighted), with the team's colour, the code, the gap in big digits and the tyre's
  letter. The right screen has the lap ("LAP 23/71") or the session clock, the track in one word
  ("GREEN", "YELLOW", "SAFETY CAR", "VSC", "RED FLAG", "CHEQUERED"), the leader, and your driver's
  place and gap. Nothing crosses the fold; away from book pose the screen splits at the middle of
  its longer side. On a flag the whole board turns yellow (yellow, safety car, VSC) or red (red
  flag) with dark type, and back to black when the track clears; the red lasts until the next
  green light. Ten minutes after the session's flag it dims and lets the screen sleep.
- **Opening it:** "Kitchen Board" after Radio in the player's and the multiview's top bars (with
  timing) lays the board over that player, full screen, and follows its picture: a rewind or a
  jump shows the board at the new moment at once, never a later one. The player stays open under
  it (Then and Now, Mirror Lap and the rest carry on) and the board takes every touch. In Race
  Weekend, "Kitchen Board" shows while something is live: the board by itself, on live timing
  held back to match your TV. Neither it nor "Countdown Lamp" shows while a video plays, picture
  in picture included; a player coming back from picture in picture, or a tapped reminder, closes
  the board by itself and the lamp.
- **Its controls:** a tap shows them for 4 s. "Close"; and on the board by itself, "Countdown
  Lamp" and "Match my TV": −5, −1, +1, +5 seconds, with "Timing 30 s behind live". The delay is
  remembered. Until you nudge it, it starts at how far F1 TV's live picture ran behind live timing
  the last time a live video played at the live edge in the app (checked every minute while one
  plays; a measured delay under 5 s is ignored), else at 30 s; always within 0 to 600 s.
- **Keeping the screen on:** while the board shows the screen stays on ("Keep the screen on", on by
  default), until it dims. Over a video, the player's own stay-awake is let go when the board dims
  and put back when it closes. In the background the board lets go of the timing and the
  stay-awake, and takes them up again when the app comes back.
- **Countdown Lamp** (Race Weekend's "Countdown Lamp", or the board's): a nearly black screen at
  the lowest brightness, counting to the next session of any kind: "Next: Qualifying", the
  weekend, the race's day in small type ("Race Sun 22 Nov"), "Lights out in" and "2 d 4 h",
  "4:12:09" under a day. In the last five minutes five red lights come on, one a minute; at the
  start they go out and "Live now" shows with "Watch": the session's page from F1 TV's live list,
  so it plays live (else the Calendar on its weekend, as a tapped reminder does). The circuit's
  outline from the race history glows faintly behind it. With nothing listed: "Next season's
  calendar isn't on F1 TV yet". It keeps the screen on until 10 minutes after the start. Coming
  back to the app dims the screen again; closing puts back the brightness you last had.
- **Settings › Kitchen Board:** "Match my TV" with the delay and "Reset" (back to the measured
  delay, else 30 s); "Keep the screen on".
- **Debug:** "Pretend the next session is in 6 minutes": the lamp counts to a start 6 minutes
  ahead the next time it shows (named after the next session, or "Test session" of "Apex DuoView"
  with nothing listed; no "Watch"). Forgotten when the lamp closes after that start.
- DuoCore: the TV delay is measured only off a player's picture from a real program date. The
  board's own clock is made from your delay, so measuring it would only give your delay back. A
  measured delay under 5 s is ignored (the start falls back to 30 s); a delay you set never is.
- The board's and the lamp's buttons are at least 44 pt high.
- Words this build adds where the spec has none (for build 34's reword pass): the steps "−5",
  "−1", "+1", "+5"; the board's "P1 VER" for the leader and "P4 NOR +3.2" for your driver.
  The lamp's pretend session with nothing listed reuses the test reminder's "Test session" and
  "Apex DuoView". The board's VoiceOver action reuses the players' "Show controls" and "Hide
  controls".

### Untested — check later (build 29)

- **"CHEQUERED" between qualifying parts:** the board shows "CHEQUERED" after Q1 and Q2 (F1's own
  status at the end of each part), not only at the end of the session.
- **The zero-warnings build:** `xcodegen generate` first, for the new folder `DuoApp/Standing`. Not
  compiled here: the views (`StandingCover`, `KitchenBoardView`, `CountdownLampView`,
  `StandingSettingsSection`, the players' and Race Weekend's buttons), `ScreenProbe`, and the real
  UIKit and AVFoundation calls under Swift 6's checks. iOS 27 deprecation risk to check:
  `UIScreen.brightness`, `UIApplication.isIdleTimerDisabled`,
  `AVPlayer.preventsDisplaySleepDuringVideoPlayback`, `Glass.tint`.
- **Exit test step 2:** on the race replay, "Kitchen Board": the board fills the screen in large
  type, turns yellow at the yellow flags on laps 17 and 20 and back; on the qualifying replay the
  two red flags turn it red.
- **Exit test step 3:** Race Weekend › "Countdown Lamp" shows the next session (or "Next season's
  calendar isn't on F1 TV yet"); Settings › Debug › "Pretend the next session is in 6 minutes",
  close Settings, open the lamp: the five lights come on one a minute and go out at the start.
- **The standing pose** (Q3, adopted without the T-S check): half-open like a book, the inner screen
  facing the room, reported as book.
- **Readability across a room:** the tower's and the facts' type sizes, the team bars and the tyre
  letters on yellow and red.
- **The board by itself on a live session:** its clock (now minus the delay) and the measured TV
  delay (O9), at the next live weekend. Whether a live tile without a timing reference gets one
  from the video's details.
- **The next-live offer while the board by itself shows:** attaching the live item starts the
  root's 60 s check, and its offer shows only in the players, so it isn't seen while the board
  shows (accepted).
- **The board over the players is an overlay (by design it hides them):** the recap, the vote
  note, the closed phone's pages and the next-live offer sit under it until it closes. It is not a
  presentation, so the player never disappears under it: check that Then and Now's classic, Mirror
  Lap and haptics carry on, and that no touch reaches the player through it. The board by itself
  and the lamp are full screen covers at the root.
- **Closing on every path:** "Close", "Countdown Lamp", the player closing under the board (an
  error, a sign-out) or going to picture in picture, a tapped reminder, and a player coming back
  from picture in picture (over the lamp or the board by itself): the idle timer, the players'
  stay-awake and the timing's reader are put back. The app going to the background lets go of
  the same three and activation takes them up again. Whether the root shows the returning
  player's cover when it closes the lamp's in the same moment.
- **The top bars' room:** "Kitchen Board" is one more labelled button after Radio, in the
  single-feed player's bar and the multiview's (the closed phone's narrow bar too): whether they
  still fit.
- **The lamp's brightness** goes back when it closes; iOS's own restore when the app leaves the
  foreground or the phone locks, the lamp dimming again on activation, and closing then putting
  back that restored (or newly set) brightness.
- **The dim level, burn-in, heat and battery** with the board on for a race (O7, beta.7).

### v1.0-beta.6, build 28 — Calendar and reminders

Not on the phone yet. Checked on a computer only: the syntax of every changed file; the calendar
service type-checked against DuoCore, and the reminders against DuoCore and a stand-in for
Apple's notifications built from the plan's list of calls; DuoCore's tests, with one new. The
first real compile is the owner's Mac build.

- **Calendar:** Race Weekend's top bar has "Calendar" with a bell. This season opens on
  "Upcoming": the weekend under way, or else the next, is marked, with its sessions listed under it
  in your time ("Fri 21 Nov · 9:30 PM Practice 1"), then the season by month. "Your time" says
  which zone ("Times in your time zone (GMT)"). A season picker goes back to 1981: from 2018 a
  season's weekends by month, before that its videos, as the season pages show them. Tap a weekend
  to open it. In book or flat, the months are on the left screen and the marked weekend's
  sessions on the right. The times follow the phone's zone when it changes and when the app comes
  to the front; a weekend's date is F1 TV's own date, the same day in every zone.
- **Between seasons:** after this season's last weekend, "Upcoming" lists next season's weekends
  once F1 TV has its calendar, and says "Next season's calendar isn't on F1 TV yet" until then.
- **Session reminders** (the Calendar's bell, and Settings › Calendar): off until you turn them on,
  which is when iOS asks for permission (never at launch). "Only qualifying, sprints and races";
  "How early": 5, 15, 30 or 60 minutes. A reminder reads "Race starts in 15 minutes" with the
  weekend's name. They cover the weekend under way and the next one, and are replaced each time
  the calendar is read (the app coming to the front, the Calendar opening) and each time a setting
  changes, so a moved session moves and a vanished one goes. If iOS's permission is refused, the
  switch goes back off and "Notifications are off for Apex DuoView — turn them on in Settings"
  shows. Local notifications only: the app has no server and nothing goes to Apple's push service.
- **Tapping a reminder** opens Race Weekend: the session's page if it is live now, else the
  Calendar on that weekend. Settings closes first if it is open (the Debug reminder is scheduled
  from there).
- **Debug:** "Test reminder in 1 minute" schedules a made-up session's reminder ("Test session
  starts in 15 minutes", "Apex DuoView") through the same path. It needs notifications allowed and
  never asks.
- DuoCore: a new test holds that F1 TV's live shows ("Pre-Race Show") never become reminders; the
  rule "contains Race, Qualifying or Sprint" would let them through, and only their own video
  package keeps them out of a weekend's sessions.
- At most 60 reminders are scheduled at once (the soonest), under iOS's 64 pending requests with
  room for the test reminder. A second tapped reminder replaces the first one's Calendar rather
  than stacking another, and closing Settings for a tap offers no "Pick your driver".
- Words this build adds where the spec has none (for build 34's reword pass): "Season" (the
  Calendar's season picker, read by VoiceOver; the menu shows the year).

### Untested — check later (build 28)

- **The zero-warnings build:** `xcodegen generate` first, for the new folder `DuoApp/Calendar`. Not
  compiled here: the views (`CalendarView`, `RemindersSheet`, `ReminderControls`,
  `CalendarSettingsSection`), the tab bar's selection, Race Weekend's navigation path, and the
  real `UserNotifications` (the delegate's two async methods, `notificationSettings()`,
  `pendingNotificationRequests()`, `add(_:)`) under Swift 6's checks.
- **Exit test step 1 with the Debug reminder:** turn on Session reminders and allow notifications,
  then Settings › Debug › "Test reminder in 1 minute"; lock the simulator; it fires; tapping it
  closes Settings and opens the Calendar. The tap's handler is `nonisolated async`, so iOS's
  completion may come back off the main thread. If the tap asserts or the app stalls there, use
  the completion-handler form instead: a `nonisolated` `didReceive(_:withCompletionHandler:)`
  copies the two plain values, starts `Task { @MainActor in self.onOpen?(key, id) }` and calls
  `completionHandler()` at once. (`@MainActor` on the method doesn't type-check with the
  notification types, which aren't `Sendable`.)
- **A real reminder** at the next session F1 TV lists (O3), and a tap on it while that session is
  live opens its page.
- **A reminder tapped with the app not running:** the notification delegate is set in the model's
  init, and Race Weekend takes the route when it first shows (`initial: true`); the Calendar (or
  the live session's page) should still open.
- **A reminder arriving with the app in front** shows as a banner.
- **The time-zone change in the simulator** (Settings › General › Date & Time): the session times
  move and their days follow; the weekends' dates and months stay. Whether a reminder made before
  the change still fires at the same moment: its trigger's date carries the zone it was made in,
  and the next refresh replaces it anyway.
- **The permission prompt** only on turning reminders on: not at launch, not from Debug.
- **The pending-notification limit (O5):** two weekends' sessions stay far under iOS's limit.
- The Calendar's two screens in book and flat (left of the fold and right of it), and one column
  on the outer screen and with the fold simulated off.
- The Calendar opens scrolled to Upcoming, or to the tapped reminder's weekend.
- A reminder tapped while the player is up: the Calendar opens behind it, in Race Weekend.
- A weekend counts as under way from 00:00 UTC on its first day, which is Thursday evening in the
  Americas.
- The seasons before 2018 under the Calendar's own title.

## v1.0-beta.5 — Showpieces (pre-release, not tested yet)

Beta 5 is built (builds 23 to 27) and has not been tried on the phone. It holds the four set
pieces only a folding phone does well. Everything here was checked on a computer only: the
syntax of every changed file, the controllers type-checked against DuoCore, and DuoCore's tests
(1,183 on main at the beta.5 tag, against the São Paulo race data and synthetic laps). The owner's Mac
build is the first real compile of the app changes. The owner tests betas 5, 6 and 7 once, after
all three are built.

- **Mirror Lap** (build 23): in book pose, two onboards held level by track position, with the gap
  between them on the hinge, for two cars racing or two laps side by side.
- **Strategy Lab** (build 24): every car's stints, a pace trend and "Pit now?", open flat or in a
  floating panel.
- **Then and Now** (build 25): today's race beside a classic race at the same circuit, from 1981
  on, with the starts lined up. The race history is F1DB's (CC BY 4.0), a file inside the app.
- **Prediction Pad** (build 26): your calls for a race, locked at lights out and scored as the
  picture reaches each answer, kept on the phone and never shared.
- **Fixes from the review** (build 27): a rewind clears Mirror Lap and the timing views within
  250 ms; the Strategy Lab and Prediction Pad keep a live session current in the single-feed
  player; Then and Now counts only F1 TV's own refusal; the Prediction Pad's ties, red-flag joins
  and points; and more. See the section for build 27.

### Untested — check later (all of beta.5)

One list for builds 23 to 27, in the order to do it: the Mac build first, then the simulator, then
the phone, then a live race weekend. Nothing from the builds' own lists is left out. The lists
under each build below stay as they were written.

**First, on the Mac (the build)**

- Build 23: the zero-warnings build (`xcodegen generate` first: a new folder `DuoApp/Mirror`). Not
  compiled here: the new views and sheets, the segmented picker, the controller's background
  builds and their Swift 6 isolation.
- Build 24: the zero-warnings build (`xcodegen generate` first: a new folder `DuoApp/Strategy`).
  Not compiled here: the views, the stint and pace `Canvas` drawing, the floating panel and its
  button, the Settings section's background read, and the controller's background builds and
  their Swift 6 isolation.
- Build 25: the build (`xcodegen generate` first: a new folder `DuoApp/ThenAndNow`; the resource
  `DuoApp/Resources/RaceHistory.json` must be in Copy Bundle Resources). Not compiled here: the
  controller's Swift 6 isolation, the season look-ups, the second `AVPlayer` and its observers,
  the pane, list and card views, and the player cover's new layout.
- Build 26: the build (`xcodegen generate` first: a new folder `DuoApp/Predictions`). Not compiled
  here: the pad, its grids, the sheet, "Your calls" and the Settings section; the controller's
  Swift 6 isolation (type-checked here against DuoCore with stand-ins for the app's types only).
- Build 27: the build. Not compiled here: the multiview's new `MultiviewLayoutReports` modifier
  (its types are `fileprivate` now); the single-feed player's one picture view (framed and
  positioned in the full screen's space, ignoring the safe area): full screen, in Then and Now's
  layout, rotation, picture in picture start and restore; `errorText`'s new `didSet` in both
  players; the classic's system-pause report; the list row's ⟳.

**Then, in the simulator**

- **Mirror Lap at Turn 1 (exit-test step 1, O1, by eye):** the São Paulo race replay, Mirror Lap
  on the pair **LEC/LIN (cars 16 and 41)**. Each time LIN's onboard turns into the Senna S, LEC's
  does too, within about a quarter of a second, and the pill changes as one gains. Then "Lap
  against lap" with "Fastest laps": both leave the line together and stay level.
- The onboards' timing offset (O2): whether every onboard matches timing at the same −7 s as the
  world feed.
- Lap against lap's seek: the jump to 3 s before the later lap, the held onboard's first seek (it
  can be many minutes back), and no pill until the held car has come as far round.
- The closed pill over the seam, and whether the top bar with the Mirror Lap toggle still fits the
  outer screen.
- Mirror Lap's controls drawn over the foot of the right onboard when less than 120 pt is free
  under it: with a pause line and the first-time hint as well, they may not fit.
- **Mirror Lap after a rewind:** drag back in `book.mirror` while a pause line shows ("Mirror
  paused — {CODE} in the pits"): it goes at once; the headers blank for a moment, then read the
  earlier lap. The hinge colour drops to neutral without a fade.
- Mirror Lap: a new pair or mode while mirroring (no jump back in the picture); "Fastest laps" (up
  to 3 s before the jump while the pair is placed); a tap on the right onboard (nothing happens).
- **Strategy Lab (exit-test step 2):** the São Paulo race replay, open flat, ⟳ "Strategy". Every
  car's stints match the tower's compound and tyre age at the picture. Tap a car: Pit now?'s
  first line gives the same rejoin as the pit circle's "If {CODE} stops now" line (position, the
  car it comes out behind, the gap).
- 22 rows readable on half the inner screen (about 455 pt wide), the stop laps too; and at larger
  text sizes, how far Pace and Pit now? move down the scroll.
- The panel on other iPhones and on the closed phone: its first place and size, and scrolling
  inside it.
- Whether the top bars still fit with one more button: the closed phone's, and the single-feed
  player's on a narrow iPhone.
- **The 51.2 ms a lap fuel allowance has not been checked on real dry-race data.** Check the trend
  on a dry race's long runs.
- Under a real safety car (São Paulo has one): the note alone before any stop under it, the lines
  after one is measured.
- Settings' "Pit loss" and "Reset" (open Settings with the video in picture in picture).
- Settings › Strategy › "Pit loss" opened before the session's timing loads.
- **Two videos at once on one account (O3, was T-C1): the card fallback is the only check here.**
- Which errors F1 TV actually sends when it won't play two videos at once (only `.refused` and
  other 4xx answers count now).
- **Which classic races F1 TV has, and their titles (O4, was T-C2): matched at runtime; rows with
  "No video on F1 TV" are expected.**
- A protected classic (F1 TV answering with DRM): the card without the refusal line, nothing
  remembered (F16).
- Asking for the session's video again after a refusal: the multiview's fresh PLAY from its
  bookmark (not for a live multiview asked feed by feed, which keeps its own "Watch the main
  feed"), and the single-feed player's restart at the same place.
- **Ask-again in the single-feed player:** after F1 TV refuses the classic while the feed stopped,
  the feed is asked for with a fresh PLAY (not the answer that stopped) and plays from where it
  was.
- The drawings' look (the pane's small one and the card's).
- "Line up the starts": both at lights out, both at 1×; the classic's scrubber and "Mark lights
  out".
- The sound hand-over between the two speakers, with and without a team radio clip playing.
- The pane in every posture: book (and the Now strip), laptop's bottom half, flat and a landscape
  iPhone's halves, closed under the picture with the pager stepping aside, and the sheet where a
  layout doesn't fit; the controls cut to the session's side (their icons fitting the book's left
  screen).
- The list sheet and the pane-as-sheet: dismissing closes Then and Now; a pick moves the pane into
  its region.
- The pane moving from a sheet into its region on unfold or rotate (the sheet's setter may close
  Then and Now instead).
- **Then and Now (exit-test step 3):** the São Paulo race replay, in book, "Then and Now". The
  list shows the classic races at Interlagos that F1 TV has; pick one. Today's race plays on the
  left, the classic on the right; "Line up the starts" puts both at lights out. If F1 TV refuses
  two videos at once, the right screen shows the card.
- The plain single-feed player with Then and Now never opened, after the cover's rework: full
  screen, picture in picture start and restore, rotation, the overlays at the top.
- Tap a car while the pane shows.
- Settings: "Forget lights-out marks", the About link to F1DB and the two Credits rows.
- The list's default pick: its mark and the scroll to it.
- The ⟳ rows with the phone offline, and a tap bringing the season in once back online.
- **The timing views after a rewind:** drag back past a lap in the multiview and in the
  single-feed player: the tower, the driver cards and Race Engineer's console show the earlier
  moment within 250 ms.
- **Prediction Pad (exit-test step 4):** a race replay, laptop before lights out (rewind to the
  formation lap), ⟳ "Predictions". Make the calls; they lock at lights out. Play or drag past the
  answers: the ticks and points come as the picture passes them, and go back to "Locked" on a
  rewind. Close and open the app: the calls are still there.
- The 44 pt targets: the grid's cells and the call rows, at larger text sizes too (codes scale down
  a little before they cut).
- The "Predictions" button on the closed phone's bar beside the other icons (room for all of
  them), and over the single-feed player.
- The sheet over the multiview and the single-feed player, with Then and Now's sheet on the same
  cover; and the sheet giving way when laptop's layout shows the pad.
- "Your calls" and its season totals after several races; "Clear my calls" while a session is open
  (its card starts again empty).
- "Your calls" after watching a race to the flag with the pad closed (the points arrive within
  about 10 s of each answer).

**On the phone (the real Duo)**

- Jitter of the held onboard under its speed changes: does it stutter? (At 2× the smoothing is all
  but gone: the lag moves twice as fast per tick.)
- **The hinge strip on the real Duo (Q3):** whether it reads in the crease.
- **Whether two onboards decode at once** in book on the real Duo (O7), with the other feeds
  playing out of sight.
- The rows are 18 pt tall at the default text size, under the 44 pt tap-target rule: whether a row
  is easy enough to tap.
- **The crease over the Lab in flat on the Duo:** the crease (x 456–496) lies under the feeds' last
  16.5 pt and the Lab's first 17.5 pt; the Lab's content starts 20 pt in. Whether that reads.
- The subset's size on the phone, and the one-off read at launch.
- Two videos decoding at once in book.
- Picture in picture, or the app in the background, while the classic has the sound (the classic
  is not in the window and the system may pause it).
- The flat crease over the pane's first 17.5 pt (its content 20 pt in), and the book controls
  ending at the fold.
- AirPlay while Then and Now shows (the classic stays on the phone).
- A phone call or other interruption, and a pause from the lock screen or a headset, while the
  classic has the sound (Now Playing holds only the session's player).
- The laptop pose on the real hinge: the pad on the flat half, the video upright.
- The timing's tick waking every 250 ms, and the Strategy Lab and Prediction Pad keeping it running
  in the single-feed player (the pad for the whole race while a call has no answer yet): battery
  and heat on a long session.
- The classic paused by the system: the app to the background without picture in picture, a phone
  call, headphones unplugged, the lock screen. And a session error while the classic plays after
  its first 30 s (it pauses).

**On a live race weekend**

- Live Mirror Lap at the first live weekend after build 23: one alignment seek when "Started"
  arrives (the distance series start again from the grid then), not more.
- The rare case where three agreeing bad position samples ahead of a car swap the pair for tens of
  seconds (none in the São Paulo slice).
- Live Strategy Lab at the first live weekend after build 24.
- A live "Now" with FairPlay beside a clear classic.
- **Live calls at the first live weekend:** pre-start calls before lights out (the feed's
  "Inactive"), their lock at lights out, the in-race calls after it, and no "Replay" on the card.
- A live join during a red flag whose snapshot reads "Inactive" counts as before the start (an
  existing DuoCore edge): pre-start calls would be offered and lock at the restart. (Fixed in
  build 27: not once a car has a lap done.)
- **Live in the single-feed player** with only the Strategy panel or the Predictions sheet open (no
  map, tower or radio): stints move on, the pre-start calls lock at lights out, the in-race calls
  open. At the first live weekend.

### v1.0-beta.5, build 27 — fixes from the beta.5 review

Not on the phone yet. The fixes from the whole-beta review, in three areas. Checked on a computer
only (the syntax of every changed file; the Mirror Lap, Strategy, Prediction Pad, timing and Then
and Now controllers type-checked against DuoCore; the rule changes in DuoCore's tests); the first
real compile is the owner's Mac build.

- **Mirror Lap:**
  - **A rewind clears it at once.** The mirror now checks the multiview's seek count every 250 ms
    (was a 0.5 s tick that ignored seeks): after a seek, scrub or jump, the pill, the hinge's
    colour, ▼/▲ and the pause's line (which could say a car was in the pits or out before the
    picture got there) go within 250 ms, and the headers show no position or lap until the
    mirror reads again. The hinge's colour no longer fades out from the later moment's.
  - **No step back after a change.** Picking another pair, other laps or the other mode lets go of
    the held onboard: for 1 s it isn't made the main feed, so it is brought level first and the
    picture doesn't jump back by the old lag. "Pick two laps" and "Fastest laps" now put the pair
    on its screens first, then jump to 3 s before the later lap.
  - A tap on the right screen's onboard no longer swaps the pair while Mirror Lap places it (the
    mirror put it straight back, with two seeks and a step back).
  - Closing the multiview forgets what Mirror Lap was showing, so the next session doesn't place a
    pair on a layout without it.
  - The held onboard's alignment seek no longer aims ahead to cover the seek's cost, so a lag of 0
    never lands it ahead of the main feed.
- **Live, in the single-feed player:** the Strategy Lab (while it shows) and the Prediction Pad
  (while it has a call to lock or settle) now keep the live session current on their own. Before,
  with no map, tower or radio open, the session stayed as it was when it loaded: lights out never
  arrived, so pre-start calls stayed open after the start, in-race calls never opened, and the
  stints stood still.
- **A rewind clears the timing views within 250 ms** (was up to 0.5 s): the tower, its header, the
  driver cards, Race Engineer's console, the Scrub Deck and the pit circle. The timing's tick now
  wakes every 250 ms; it still publishes at 2 Hz, and at once when the player's seek count moves.
- **Prediction Pad:**
  - Two cars giving the same place at the flag (it happens in timing): a retired or stopped car is
    left out, then the lower racing number takes it. Before, which one counted could change from
    one look to the next, and the points written were permanent.
  - A live race joined during a red flag (timing reads "Inactive", and the restart reads as lights
    out) no longer opens the five pre-start calls: once any car has a lap done, it is not before
    the start.
  - Answers reached with the pad closed now count in "Your calls": while a player is open and a
    locked call has no answer yet, the pad checks about every 10 s in the background and keeps the
    points the picture has reached. Nothing shows meanwhile.
  - "1 point" (was "1 points").
  - Each call's result is worked out once per update (was twice).
- **Strategy Lab:** under a safety car or VSC the small "Pit loss" line no longer shows (it gave the
  green-flag loss while the lines above used the safety car's). Settings › Strategy's "Pit loss"
  now fills in once the session's timing has loaded (it stayed blank if Settings opened first).
- **Then and Now:**
  - **What counts as F1 TV refusing two videos at once:** only F1 TV's own no to the classic's PLAY
    (a refusal, or another 4xx answer). A network failure, a server error (5xx), being signed out
    or an answer that couldn't be read gives the card without the refusal line and is not
    remembered. A stall now counts from when it began: one that began within the 30 s is a refusal
    even if it passes 8 s after them. Only the session's playing video stopping counts: a
    tap-a-car onboard whose PLAY fails no longer does.
  - **Asking for the session's video again** after a refusal, in the single-feed player, now sends
    F1 TV a fresh PLAY (it replayed the answer that had stopped).
  - **The system pausing the classic** (the app going to the background, a call, headphones
    unplugged): the pane shows it paused (its first tap plays it) and the sound goes back to the
    session, so picture in picture never plays the session at volume 0.
  - **An error on the session's side** that isn't a refusal (a stop after the 30 s, a failed PLAY):
    the classic pauses and gives the sound back, rather than play on under the error.
  - Scrubbing the classic to its end within its first 30 s gives the card without the refusal line
    and remembers nothing (it counted as a refusal).
  - **Offline:** a season whose F1 TV look-up failed no longer reads "No video on F1 TV": its rows
    show ⟳, and a tap looks the season up again.
  - The single-feed player keeps one picture view whether the pane shows or not (it moved the
    picture to a new parent each time the pane opened or closed).
- **The multiview's layout reports** (which feeds show, the docked panels, the race views, Mirror
  Lap, the Lab, the pad, the pane as a sheet, the posture) moved into a modifier of their own,
  unchanged and in the same order, so the Mac compiler doesn't time out on the view's long chain.
- **The race-history script** (`scripts/f1db-subset.py`) refuses an F1DB clone with local changes,
  and a race without laps or a podium place without a constructor (the app reads both as
  required: either would make the whole file unreadable). At the pinned commit it still writes
  `RaceHistory.json` byte for byte.
- Tidy-ups: DuoCore's Multiview tests name F1TV as a dependency; the fixtures README's total (3.20
  MB); a note that the first podium place is always the winner; two Mirror Lap test notes say
  exactly what they check.
- Words this build adds where the spec has none: "1 point" (the singular of "{n} points"), and the
  existing "Try again" as the spoken label of a list row's ⟳.
- Version: 1.0-beta.5 (build 27).

### Untested — check later (build 27)

- The build. Not compiled here: the multiview's new `MultiviewLayoutReports` modifier (its types
  are `fileprivate` now); the single-feed player's one picture view (framed and positioned in the
  full screen's space, ignoring the safe area): full screen, in Then and Now's layout, rotation,
  picture in picture start and restore; `errorText`'s new `didSet` in both players; the classic's
  system-pause report; the list row's ⟳.
- **Mirror Lap after a rewind:** drag back in `book.mirror` while a pause line shows ("Mirror paused
  — {CODE} in the pits"): it goes at once; the headers blank for a moment, then read the earlier
  lap. The hinge colour drops to neutral without a fade.
- **The timing views after a rewind:** drag back past a lap in the multiview and in the single-feed
  player: the tower, the driver cards and Race Engineer's console show the earlier moment within
  250 ms.
- **Ask-again in the single-feed player:** after F1 TV refuses the classic while the feed stopped,
  the feed is asked for with a fresh PLAY (not the answer that stopped) and plays from where it
  was.
- Mirror Lap: a new pair or mode while mirroring (no jump back in the picture); "Fastest laps" (up
  to 3 s before the jump while the pair is placed); a tap on the right onboard (nothing happens).
- **Live in the single-feed player** with only the Strategy panel or the Predictions sheet open (no
  map, tower or radio): stints move on, the pre-start calls lock at lights out, the in-race calls
  open. At the first live weekend.
- The timing's tick waking every 250 ms, and the Strategy Lab and Prediction Pad keeping it running
  in the single-feed player (the pad for the whole race while a call has no answer yet): battery
  and heat on a long session.
- "Your calls" after watching a race to the flag with the pad closed (the points arrive within
  about 10 s of each answer).
- The classic paused by the system: the app to the background without picture in picture, a phone
  call, headphones unplugged, the lock screen. And a session error while the classic plays after
  its first 30 s (it pauses).
- Which errors F1 TV actually sends when it won't play two videos at once (only `.refused` and other
  4xx answers count now).
- The ⟳ rows with the phone offline, and a tap bringing the season in once back online.
- Settings › Strategy › "Pit loss" opened before the session's timing loads.

### v1.0-beta.5, build 26 — Prediction Pad

Not on the phone yet. Checked on a computer only (the syntax of every changed file, and the pad's
controller type-checked against DuoCore; the calls, locking, scoring and the store underneath in
DuoCore's tests); the first real compile is the owner's Mac build.

- **Prediction Pad** (laptop, ⟳ "Predictions", for races and sprints with timing): the video on the
  upright half, the pad on the flat half. Five calls before the start, two during the race (Q10):
  - **Before the start** (they lock at lights out in the picture; until then a call can be
    changed): "Winner", "Podium" (three taps, in order), "Fastest lap", "Safety car?" ("Yes" /
    "No") and "{CODE} finishes" for your driver (Settings › Multiview › My driver; a place or
    "Out"; hidden with no driver picked).
  - **During the race** (lights out to the flag; locked as it is made, one open of each kind at a
    time): "Next to pit" (resolves at the next pit entry) and "Safety car in the next 10 laps?"
    (resolves after 10 laps or at a safety car).
  - Each call shows its pick, "Locks at lights out" or "Locked", then a tick or a cross and
    "{n} points" once the picture reaches its answer ("Next to pit" with no stop before the flag:
    "0 points" alone). The header: "{n} points" at picture time, with "Replay" on a card made on a
    replay. The footer: "Your calls stay on this iPhone.".
  - The cars are a grid of codes in team colours in the tower's order (before the start, the
    starting grid); "{CODE} finishes" has a grid of places and "Out". Every cell is at least
    44 pt.
  - Points (Q11): winner 5; each podium place 3 exact, 1 on the podium in the wrong place; fastest
    lap 3; safety car 2; your driver 3 exact, 1 within two places; next to pit 2; safety car in the
    next 10 laps 2. A VSC is not a safety car. Finishing places, fastest lap and your driver are
    timing's at the chequered flag.
- **Anywhere else:** a "Predictions" button beside Then and Now opens the pad as a sheet (its icon
  alone on the closed phone's bar and over the single-feed player). Not in laptop while ⟳ can reach
  the pad's own layout.
- **Nothing ahead of the picture:** the outcomes and the score are worked out in the background at
  picture time, at most once a second, while the pad or its sheet shows. A seek, scrub or jump
  clears them within 250 ms (a check every 250 ms of the player's seek count), and a result
  started before it, or for a later moment than the picture, is never shown. Rewinding before the
  flag turns ticks back to "Locked"; rewinding before lights out never unlocks a call (the check
  locks the calls as the picture passes lights out, also with the pad hidden while a player is
  open).
- **Points kept:** a call's points are kept for the season once the picture has reached its answer
  (they stay after a rewind), and only then written to the phone: a result worked out for a moment
  the picture has since left is dropped, not stored. They are kept only while the pad or its sheet
  shows: open it again after the race (anywhere past the flag) to count answers reached while it
  was closed.
- **Live, and joining late (F13, as revised):** a live race watched before lights out takes the
  pre-start calls while the timing still says the session is waiting ("Inactive"), and they lock
  when the lights go out; the in-race calls come once lights out is in the timing. A feed that
  joined with the session already under way has no lights-out time and gets no calls at all.
  Replays are not affected.
- **Settings › Predictions:** "Predictions" (on; off hides the layout and the button), "Your calls"
  (per season, newest first, "{n} points", then each race's card with its points and "Replay"),
  "Clear my calls" (asks first). Your calls stay in the app's own storage on this iPhone, never
  shared or sent (Q11).
- Words this build adds where the spec has none (for build 27's reword pass):
  - the confirmation's "Clear my calls?" and "Clear";
  - a finishing place picked shows as "P{n}";
  - a card's title, "{meeting} · {session}" (for example "São Paulo Grand Prix · Race");
  - "Done" on the sheet;
  - the digits on the podium's cells (1, 2, 3) and the finish grid's places;
  - "Yes" and "No" for the two safety-car calls (the spec has the calls' questions only).
- Version: 1.0-beta.5 (build 26).

### Untested — check later (build 26)

- The build: `xcodegen generate` first (a new folder, `DuoApp/Predictions`). Not compiled here: the
  pad, its grids, the sheet, "Your calls" and the Settings section; the controller's Swift 6
  isolation (type-checked here against DuoCore with stand-ins for the app's types only).
- **Exit-test step 4:** a race replay, laptop before lights out (rewind to the formation lap), ⟳
  "Predictions". Make the calls; they lock at lights out. Play or drag past the answers: the ticks
  and points come as the picture passes them, and go back to "Locked" on a rewind. Close and open
  the app: the calls are still there.
- The laptop pose on the real hinge: the pad on the flat half, the video upright.
- The 44 pt targets: the grid's cells and the call rows, at larger text sizes too (codes scale down
  a little before they cut).
- **Live calls at the first live weekend:** pre-start calls before lights out (the feed's
  "Inactive"), their lock at lights out, the in-race calls after it, and no "Replay" on the card.
- A live join during a red flag whose snapshot reads "Inactive" counts as before the start (an
  existing DuoCore edge): pre-start calls would be offered and lock at the restart. (Fixed in
  build 27: not once a car has a lap done.)
- The "Predictions" button on the closed phone's bar beside the other icons (room for all of them),
  and over the single-feed player.
- The sheet over the multiview and the single-feed player, with Then and Now's sheet on the same
  cover; and the sheet giving way when laptop's layout shows the pad.
- "Your calls" and its season totals after several races; "Clear my calls" while a session is open
  (its card starts again empty).

### v1.0-beta.5, build 25 — Then and Now

Not on the phone yet. Checked on a computer only (the syntax of every changed file; the race
history, the catalogue match, the words and the refusal rules underneath in DuoCore's tests); the
first real compile is the owner's Mac build.

- **Then and Now** (a "Then and Now" button beside Map and Strategy, in the multiview and over the
  single-feed player, only where the session has a circuit in the race history): today's session
  beside a classic race at the same circuit, from 1981 on.
  - **The list** (a sheet): "Races at {circuit}", newest first, without the session's own race.
    Each row: the year, the Grand Prix's name then, and "Watch" or "No video on F1 TV"; a spinner
    while its season is looked up on F1 TV (2018 on: the season's race replays; before: the
    season's videos), at most 4 seasons at a time, kept for the app's run. The race it opens on
    (the one last picked at this circuit, else F1 TV's most watched there, else the oldest F1 TV
    has) is marked and scrolled to. A pick is remembered per circuit.
  - **In book:** the session's main feed on the left screen with the Now strip under it ("2026 ·
    Lap 23/71" and a speaker), the other feeds paused; the classic on the right screen. On laptop
    the classic takes the bottom half; flat and a landscape iPhone split at the middle; closed it
    sits under the picture (the pages step aside). Where the posture's layout doesn't fit, the pane
    opens as a sheet over the session. The controls keep to the session's side, as icons (in book
    they end at the fold's leading edge, never in it); "Switch layout" hides until Then and Now
    closes, and the layout chosen before comes back.
  - **Declared exception (flat, as F9's Strategy Lab):** `flat.thenAndNow` splits at the middle, so
    on the Duo the crease (x 456–496) lies under the feed's last 16.5 pt and the pane's first
    17.5 pt. The pane's content starts 20 pt in from its leading edge. Untested.
  - **The pane:** the classic's picture, then "1991 · Brazilian Grand Prix" with the circuit as it
    was drawn that year, its own play/pause and scrubber (to find lights out), "Mark lights out"
    (stores the classic's place) or, once marked and with the session's lights out in timing,
    "Line up the starts": Now jumps to lights out, Then to its mark, both at 1× from there. Then
    "About lap {n} (estimate)" from the mark and the winner's time. "Show result" shows the
    winner, pole and fastest lap only when tapped; a new pick hides them again.
  - **One sound at a time:** each side's speaker takes it. The classic's sound silences the
    session's feed on top of the radio's ducking, never instead of it.
  - **The card (Q9's fallback):** instead of the picture, the circuit drawn large with the strip
    and "Show result": for a race with "No video on F1 TV", for a protected classic (no extra
    line), and when F1 TV won't play two videos at once.
- **When F1 TV refuses the second video:** its PLAY fails, or within 30 s of the classic starting
  either video fails or ends, or the classic stalls for more than 8 s after it has played
  (initial buffering never counts; the session's own stalls are not watched, only its stop).
  Build 27 narrows this: only F1 TV's own no to the PLAY counts, and a stall counts if it began
  within the 30 s. The classic stops, the card says "F1 TV won't play two races at once on this
  account", and that is remembered for the app's run (every later pick gives the card). If the
  session's own video stopped too, it is asked for again once, from where it was.
- Each pick asks F1 TV afresh for the classic, so a signed link kept from an earlier pick is never
  replayed. A failure after the first 30 s gives the card without the refusal line.
- **The race history** is F1DB's (CC BY 4.0): a file in the app, read once at launch off the main
  actor, never fetched. Without it (missing or unreadable), the button stays hidden. Settings ›
  About: "Race history: F1DB, CC BY 4.0" (a link to F1DB's page); Credits: "F1DB", "CC BY 4.0 ·
  race history and circuit drawings", and the licence's own row, "Creative Commons Attribution
  4.0 International" with "F1DB, changed: a subset of the fields; circuit drawings resampled to
  normalised points" (a link to the licence); the README's Credits and Privacy say the same.
- **Settings › Then and Now › "Forget lights-out marks".**
- Accessibility labels made from existing words: "Sound on Then" / "Sound on Now", "Races at
  {circuit}" on the pane's list button, and the players' own "Play", "Pause", "Position" and
  "Close".
- Words this build adds where the spec has none (listed in build 27):
  - "Show result"'s lines: "Winner {name} · {constructor}", "Pole {name}" and "Fastest lap {name}
    {time}";
  - Credits: "CC BY 4.0 · race history and circuit drawings"; the licence row, "Creative Commons
    Attribution 4.0 International" and "F1DB, changed: a subset of the fields; circuit drawings
    resampled to normalised points";
  - the speakers' spoken labels, "Sound on Then" and "Sound on Now".
- Version: 1.0-beta.5 (build 25).

### Untested — check later (build 25)

- The build: `xcodegen generate` first (a new folder, `DuoApp/ThenAndNow`; the resource
  `DuoApp/Resources/RaceHistory.json` must be in Copy Bundle Resources). Not compiled here: the
  controller's Swift 6 isolation, the season look-ups, the second `AVPlayer` and its observers,
  the pane, list and card views, and the player cover's new layout.
- **Two videos at once on one account (O3, was T-C1): the card fallback is the only check here.**
- **Which classic races F1 TV has, and their titles (O4, was T-C2): matched at runtime; rows with
  "No video on F1 TV" are expected.**
- A protected classic (F1 TV answering with DRM): the card without the refusal line, nothing
  remembered (F16).
- Asking for the session's video again after a refusal: the multiview's fresh PLAY from its
  bookmark (not for a live multiview asked feed by feed, which keeps its own "Watch the main
  feed"), and the single-feed player's restart at the same place.
- The subset's size on the phone, and the one-off read at launch.
- The drawings' look (the pane's small one and the card's).
- "Line up the starts": both at lights out, both at 1×; the classic's scrubber and "Mark lights
  out".
- The sound hand-over between the two speakers, with and without a team radio clip playing.
- Two videos decoding at once in book.
- A live "Now" with FairPlay beside a clear classic.
- The pane in every posture: book (and the Now strip), laptop's bottom half, flat and a landscape
  iPhone's halves, closed under the picture with the pager stepping aside, and the sheet where a
  layout doesn't fit; the controls cut to the session's side (their icons fitting the book's left
  screen).
- The list sheet and the pane-as-sheet: dismissing closes Then and Now; a pick moves the pane into
  its region.
- The pane moving from a sheet into its region on unfold or rotate (the sheet's setter may close
  Then and Now instead).
- Picture in picture, or the app in the background, while the classic has the sound (the classic
  is not in the window and the system may pause it).
- The flat crease over the pane's first 17.5 pt (its content 20 pt in), and the book controls
  ending at the fold.
- **Exit-test step 3:** the São Paulo race replay, in book, "Then and Now". The list shows the
  classic races at Interlagos that F1 TV has; pick one. Today's race plays on the left, the classic
  on the right; "Line up the starts" puts both at lights out. If F1 TV refuses two videos at once,
  the right screen shows the card.
- AirPlay while Then and Now shows (the classic stays on the phone).
- A phone call or other interruption, and a pause from the lock screen or a headset, while the
  classic has the sound (Now Playing holds only the session's player).
- The plain single-feed player with Then and Now never opened, after the cover's rework: full
  screen, picture in picture start and restore, rotation, the overlays at the top.
- Tap a car while the pane shows.
- Settings: "Forget lights-out marks", the About link to F1DB and the two Credits rows.
- The list's default pick: its mark and the scroll to it.

### v1.0-beta.5, build 24 — Strategy Lab

Not on the phone yet. Checked on a computer only (the syntax of every changed file; the strategy
logic underneath in DuoCore's tests, against the São Paulo race data and synthetic laps); the
first real compile is the owner's Mac build.

- **Strategy Lab** (open flat, ⟳ "Strategy" with timing): the feeds on the left half, the Lab on
  the right half, its content 20 pt in from its leading edge so the Duo's crease doesn't cover it.
  Top to bottom, scrolling when it doesn't fit:
  - **Stints:** one row per car in race order: position, team colour, code, then a bar per set of
    tyres in its compound's colour (soft red, medium yellow, hard white, intermediate green, wet
    blue), solid when new and hatched when used, the lap of each stop over it, and the race's
    remaining laps in fog after the picture's lap. Only what the picture has reached. Tap a row to
    pick the car for Pace and Pit now? (at first your driver, else the leader).
  - **Pace:** that car's laps in this stint as dots, clean laps filled, with the trend line and
    "+0.07 s a lap (estimate)"; under 5 clean laps, "Not enough clean laps yet". A lap on
    intermediates or wets is never clean.
  - **Pit now?:** "Out P7 · 1.4 s behind ALO · 2.0 s ahead of GAS" (the pit circle's rejoin), then
    "In 1 lap" to "In 3 laps" from each car's pace trend, marked "estimate" (only while the picked
    car has a trend: with too few clean laps, the stop now alone), and "A free stop" when the next
    car behind on track is further back than the pit loss. Under a safety car or VSC, "A stop now
    costs less (safety car)"; until this session has a stop under one to measure, that note shows
    alone, with no line and no number anywhere in the Lab. A car in the pits or out: the pit
    circle's "No pit window for {CODE} right now".
  - The pit loss in use, small: "Pit loss 21.8 s (this race, 6 stops)", "(Interlagos, stored)" or
    "(typical)"; hidden under a safety car or VSC until a stop under one is measured.
  - Qualifying and practice: Stints only, then "Pit now? works in races and sprints.". A session
    without stints: "Strategy needs timing — not available for this session".
- **Anywhere else:** a "Strategy" button beside Map opens the Lab as a floating panel, moved,
  resized and remembered per posture like the others. On the closed phone's bar and over the
  single-feed player the button is its icon alone. The panel and its button hide while the flat
  layout shows the Lab, and the panel closes with the player, as the map's do.
- Built in the background at picture time, at most once a second, while the Lab or its panel
  shows. A seek, scrub or jump clears it within 250 ms (a check every 250 ms of the player's seek
  count), and a build started before it is never shown; the next build starts at once. Live, a
  session whose tyre data hasn't arrived yet shows an empty Lab, not "Strategy needs timing".
- **Settings › Strategy › "Pit loss":** the value in use, with "Reset", which forgets the circuit's
  stored value (whenever one is stored, this session's own measurement included). It shows only
  while a session is attached (in practice, with the video in picture in picture).
- **The fuel allowance (Task 2's check):** the trend adds back 51.2 ms a lap (0.032 s/kg × 1.6 kg)
  before the fit. The São Paulo slice in DuoCore's tests (`sp26-race`) cannot check it: every car
  is on intermediates there, so no lap is clean and no car has a trend (the test
  `sliceIsWetSoNoCarHasATrend` pins that). As a diagnostic only, with the wet rule switched off, at
  the slice's last line (laps 2–8): 21 cars had a trend, median slope −294.1 ms a lap raw and
  −242.9 ms a lap with the allowance. That is a drying track getting faster, not tyre wear, so it
  says nothing about the allowance's size: 51.2 stays a labelled estimate.
- Words this build adds where the spec has none (listed in build 27):
  - the pit loss's sources beyond the spec's "(this race, 6 stops)" and "(Interlagos, stored)":
    "(this race, 1 stop)", "(stored)" with no circuit name, and "(typical)";
  - "estimate" alone after the "In 1 lap" to "In 3 laps" lines;
  - the panel's ✕, spoken "Close Strategy" (as "Close Map");
  - a stint row spoken as "{CODE}, {position}" with its sets ("medium, hard").
- Version: 1.0-beta.5 (build 24).

### Untested — check later (build 24)

- The zero-warnings build (`xcodegen generate` first: a new folder, `DuoApp/Strategy`). Not compiled
  here: the views, the stint and pace `Canvas` drawing, the floating panel and its button, the
  Settings section's background read, and the controller's background builds and their Swift 6
  isolation.
- **Exit-test step 2:** the São Paulo race replay, open flat, ⟳ "Strategy". Every car's stints match
  the tower's compound and tyre age at the picture. Tap a car: Pit now?'s first line gives the same
  rejoin as the pit circle's "If {CODE} stops now" line (position, the car it comes out behind, the
  gap).
- 22 rows readable on half the inner screen (about 455 pt wide), the stop laps too; and at larger
  text sizes, how far Pace and Pit now? move down the scroll.
- The rows are 18 pt tall at the default text size, under the 44 pt tap-target rule: whether a row
  is easy enough to tap.
- **The crease over the Lab in flat on the Duo:** the crease (x 456–496) lies under the feeds' last
  16.5 pt and the Lab's first 17.5 pt; the Lab's content starts 20 pt in. Whether that reads.
- The panel on other iPhones and on the closed phone: its first place and size, and scrolling
  inside it.
- Whether the top bars still fit with one more button: the closed phone's, and the single-feed
  player's on a narrow iPhone.
- **The 51.2 ms a lap fuel allowance has not been checked on real dry-race data.** Check the trend
  on a dry race's long runs.
- Under a real safety car (São Paulo has one): the note alone before any stop under it, the lines
  after one is measured.
- Settings' "Pit loss" and "Reset" (open Settings with the video in picture in picture).
- Live Strategy Lab at the first live weekend after this build.

### v1.0-beta.5, build 23 — Mirror Lap

Not on the phone yet. Checked on a computer only (the syntax of every changed file; the engine
underneath against the São Paulo race data in DuoCore's tests); the first real compile is the
owner's Mac build.

- **Mirror Lap** (book, ⟳ with timing and two feeds or more): one onboard on each screen, as
  large as fits, a one-line header over each (code, team colour, position, lap) and the gap on
  the hinge:
  - a strip down the fold in the Gap Thermometer's colours (blue at 3 s or more, amber at 2 s,
    red at 1 s or less) with a pill at its top: "+0.84", and ▼ closing or ▲ growing over the last
    3 s of the picture. VoiceOver reads "LEC is 0.84 s behind here".
  - Settings › Mirror Lap › "Gap on the hinge" (on). Off, the pill moves to the top of the right
    screen and no strip runs down the fold.
  - Tap a header to change the pair (racing) or the laps (lap against lap).
- **Racing:** two cars in the race. The first pair is the one you last picked, else your driver
  and the nearer car ahead or behind (as the Gap Thermometer's). The car behind keeps the real
  moment: its onboard is on the left, with the sound, and picture time follows it. The car ahead
  is replayed beside it, held back to when it was where the car behind is now, never ahead. An
  overtake swaps the screens after 1 s.
- **Lap against lap:** "Pick two laps" (one lap each of two cars, from the laps the picture has
  reached) or "Fastest laps". Every feed jumps to 3 s before the later lap's start; both onboards
  leave the line together and stay level, and the pill shows the running lap-time difference
  ("−0.21"). 2 s after the later lap's line the mirror stops and "Pick two laps" stands out. One
  driver's two laps (the spec's "lap 10 and lap 50") isn't offered: a multiview holds one player
  per feed.
- **Pauses,** with the spec's lines: a car in the pits ("Mirror paused — {CODE} in the pits"), out
  ("{CODE} is out — pick another car"), no positions for over 5 s ("Mirror paused"), more than a
  lap apart ("Too far apart to mirror — pick a closer car"), and before both cars have crossed
  the line after the start (nothing said). The held onboard then plays in plain step. With no
  start/finish line on the map, no positions or fewer than two onboards: "Mirror Lap needs two
  onboards and timing — not available for this race".
- **How it stays level:** each car's race distance from its positions on the circuit and its line
  crossings, built in the background (again as live timing grows, at most every 5 s); the lag
  smoothed over 1 s of picture time; the held onboard seeked once into place, then kept there by
  its speed (within ±10 %, an error closed over 2 s, 0.05 s left alone), and seeked again only
  when more than 1 s out.
- **Feeds:** the pair's onboards go in the first two spots by Rivals' rules (a feed makes way only
  if it doesn't have the sound), then the sound moves to the left onboard. A feed added for the
  pair keeps the Mirror Lap layout. A car with no onboard in the session gets the usual notice.
- **Closed phone:** with two stacked feeds, a "Mirror Lap" toggle (an icon) in the top bar. On,
  the two are held level and the pill sits over the seam between them (the line instead while
  paused).
- The first time only: "Both cars reach each corner together. The gap on the hinge is the time
  between them."
- **The exit test's pair** (from the São Paulo race slice in DuoCore's tests, `sp26-race`): **LEC
  and LIN, cars 16 and 41**, within 2 s of each other at all 7 laps both finished in the slice
  (mean gap 0.54 s). Against the difference of their line crossings, the mirror's gap was off by
  a median of 71 ms and at most 152 ms (gates: 150 and 400 ms).
- Strategy's and the Prediction Pad's layouts stay out of ⟳ until builds 24 and 26 draw them.
- The track map's direction check is now DuoCore's, the one copy that Mirror Lap uses too.
- Words this build adds where the spec has none (listed in build 27):
  - "Cancel" and "Done" on the pair's and the laps' pickers;
  - the pill's spoken gap in seconds: "{CODE} is 0.84 s behind here" (the spec's "{gap}").
- Version: 1.0-beta.5 (build 23).

### Untested — check later (build 23)

- The zero-warnings build (`xcodegen generate` first: a new folder, `DuoApp/Mirror`). Not compiled
  here: the new views and sheets, the segmented picker, the controller's background builds and
  their Swift 6 isolation.
- **Exit-test step 1 at Turn 1 (O1, by eye):** the São Paulo race replay, Mirror Lap on the pair
  **LEC/LIN (cars 16 and 41)**. Each time LIN's onboard turns into the Senna S, LEC's does too,
  within about a quarter of a second, and the pill changes as one gains. Then "Lap against lap"
  with "Fastest laps": both leave the line together and stay level.
- The onboards' timing offset (O2): whether every onboard matches timing at the same −7 s as the
  world feed.
- Jitter of the held onboard under its speed changes: does it stutter? (At 2× the smoothing is all
  but gone: the lag moves twice as fast per tick.)
- Lap against lap's seek: the jump to 3 s before the later lap, the held onboard's first seek (it
  can be many minutes back), and no pill until the held car has come as far round.
- The closed pill over the seam, and whether the top bar with the Mirror Lap toggle still fits
  the outer screen.
- Mirror Lap's controls drawn over the foot of the right onboard when less than 120 pt is free
  under it: with a pause line and the first-time hint as well, they may not fit.
- **The hinge strip on the real Duo (Q3):** whether it reads in the crease.
- **Whether two onboards decode at once** in book on the real Duo (O7), with the other feeds
  playing out of sight.
- Live Mirror Lap at the first live weekend after this build: one alignment seek when "Started"
  arrives (the distance series start again from the grid then), not more.
- The rare case where three agreeing bad position samples ahead of a car swap the pair for tens
  of seconds (none in the São Paulo slice).

## v1.0-beta.4 — Radio and the closed phone (pre-release, not tested yet)

Beta 4 is built (builds 17 to 22) and has not been tried on the phone. The phone keeps the race
build until after the Las Vegas race; then beta.4 is installed and the list below is checked.
Everything here was checked on a computer only: the DuoCore tests (706), the pure app files
against the São Paulo race data, and the syntax of every changed file. The owner's Mac build is
the first real compile of the app changes.

- **Team radio on replays** (build 17): a Radio panel, clips shown only once the picture has
  reached them, played while the feeds go quiet, with marks on the Scrub Deck and in Race
  Engineer.
- **Transcripts** (build 18): each clip turned into text on the phone by iOS's own speech
  recognition; never a server, never the microphone.
- **The closed phone** (build 19): the outer screen has three pages (Picture, Radio Scanner,
  Gap Thermometer), and Unfold to See: an event card slides in, and opening the phone jumps every
  feed to just before it.
- **Haptics** (build 20): one feel for each flag, your driver's stop and purple sectors, felt as
  the picture reaches them.
- **Book layouts and the hinge mixer** (build 21): Onboard and Logbook, Ear-Matched Rivals, and
  a hinge mixer for radio against commentary (clips only, until owner check T-R1).
- **Live multiview** (after build 16): each live feed asked for on its own, so a live multiview
  plays through FairPlay; checked only at a race weekend.
- **Polish**: the opening screen, the Apple design pass (q8 and q9 held until the laptop-pose
  bugs are fixed) and the single player's own controls (subtitles, mute, picture in picture,
  lock screen). See the sections below the untested list.
- **Final fixes** (build 22): from the final review, including the mixer settling at the hinge's
  angle, Unfold to See through an unknown posture, nothing left on the lock screen after closing
  the player, and a live multiview tile that asks again with a fresh link.

### Untested — check later (all of beta.4)

One list for builds 17 to 22, with what a later build answered taken out. The lists under each
build below stay as they were written.

**First, in the simulator**

- **The close check** (tests the lock-screen teardown): play a replay in the single-feed player,
  close it, then tap a car in another one and close again; nothing crashes. If closing crashes,
  the suspect is the last line of `PlayerController.stopNowPlaying()` (`removePlayer` on the
  session's only player): remove that line.
- The zero-warnings Mac build (`xcodegen generate` first: new folders `DuoApp/Closed`,
  `DuoApp/Haptics` and `DuoApp/Book`, and new files in `DuoApp/Radio`; DuoCore gains
  `UnfoldWatch.swift`). Not compiled here: the Now Playing teardown's MediaPlayer calls, the
  mixer's settling task, the Speech calls and Swift 6 isolation in `Transcriber`, the Core Haptics
  calls, the audio route and headphone calls, the views and gestures. (Build 17's own build was
  checked on the Mac at 15424b1: 0 warnings.)
- São Paulo race replay, laps 17–23: clips appear only as reached, under their lap; ANT has 8
  over the race ("Show the whole race", My driver or ANT's chip).
- Radio and transcripts: a clip plays while the feeds go quiet, at the feeds' speed (try 2×), and
  the sound comes back at its end, on a second tap, on a rewind past it and on closing the player;
  moving the sound to another tile during a clip; the soft flash only in normal play (also check
  a speed change while a clip is due); transcripts (if the probe shows the simulator can
  transcribe, O4); text only once the picture reaches its clip, also after a rewind and with
  "Show the whole race"; closing the panel mid-clip then opening it does the same clip again;
  "Transcripts" off and on; speech recognition denied and allowed again.
- Exit-test step 2 with Settings › Debug › Simulate fold › Closed: the Scanner on ANT plays his
  clips on laps 19, 20 and 22 as the picture reaches them; the Thermometer's colour follows the
  gap; a yellow flag (laps 17 and 20) brings a card, unfolding jumps every feed to 5 s before it,
  and "Back to where you were" returns.
- Exit-test step 3 with "Show haptics on screen": the race's yellow flags and the two red flags
  in the São Paulo qualifying replay each show "Haptic: …" as the picture reaches them; nothing
  on a scrub across one, nor in the 2 s after it.
- Both book options with a replay (⟳ in book with timing loaded); the Logbook follows a tap on
  the car ahead or behind; Rivals' header menu; the mixer with Simulate fold's angle slider (the
  bar, the levels, 70° and 160°).
- The Gap Thermometer swiping from a pair with a car that never ran; a remembered driver filter
  in a session without that car.
- Panning with headphones on the Mac running the simulator; centred without.

**On the phone**

- **Owner check T-R1 is still open:** play an onboard and list its audio options; is its
  team-radio track continuous radio, clips only, or onboard sound? The mixer is built for clips
  only; T-R1 decides whether a continuous-radio crossfade is added later.
- **Transcribe a test clip** (Settings › Debug) on the Duo, for O4 and O7: whether iOS can
  transcribe, the engine it picked, the locale, the seconds. It stays in this build until you
  have run it. If iOS wants a speech-recognition reason for this and the app closes when you tap
  it, that is the O1 answer, not a bug to chase.
- Transcripts: seconds per clip over 10 clips; the "Getting the speech model ready…" line the
  first time; whether a speech-recognition prompt appears (O1) and which engine ran (O7);
  warmth over 20 minutes of radio on screen; nothing transcribed with the app in the background
  (picture in picture, or the screen off with sound).
- **Lock screen:** play a single feed, close it, lock the phone and open Control Centre: no Apex
  DuoView entry. Tap a car twice, then close: still none. Close the player, or tap a car, while
  picture in picture shows: no window is left behind.
- The Radio panel on the Duo: the Scrub Deck's radio ticks (taller for your driver; none past the
  picture) and a tap on one; Race Engineer's spot for the top onboard (the mini map above it is a
  little shorter; with a notice line showing, its 122 pt may overflow); the multiview's top bar
  with the Radio button still fits closed and in book pose; a clip download that F1 refuses shows
  "Couldn't load this clip", the video plays on and nobody is signed out; a call, an alarm or
  Siri while a clip plays ends the clip and brings the feeds' sound back; tapping a car in the
  single-feed player while a clip plays stops the clip and empties the list for a moment.
- **The closed phone:** the outer screen's size (Settings › Debug › "Screen"); readability at
  arm's length; how the swipes feel (on a tile, on the black around it, on a page; the tower
  scrolls rather than changes the page); closed with the screen off (O6, Q10); two stacked feeds
  (tap to swap, hold and drag to trade, swipe left or right for the main feed; their quality
  caps); the Gap Thermometer's battery use at 2 Hz over a race.
- **Unfold to See on the Duo:** with a card up while closed, unfold to book and to flat, slowly
  and quickly; each time the feeds jump, the jump lands before the layout changes and the card
  goes. If one doesn't, record the posture order in the Debug log.
- **Haptics:** each "Feel it", and each event in a replay; whether the seven feel distinct;
  whether yellow nags through a busy session; Settings › Haptics shows on the phone; every
  "Show haptics on screen" label comes with a feel, also the first one after a long quiet spell;
  with the screen off or the app in the background (O2) Core Haptics is expected to stop, and the
  next haptic after coming back should still play; a yellow's haptic plays again after an Unfold
  to See jump back (it matches "haptics follow the picture"; say if the feel is wrong).
- **Book on the Duo:** the real book halves (the strips are as wide as their onboard, which in
  book is the whole half); AirPods panning; headphones going in or out while a clip plays end
  that clip and the next one plays in its ear.
- **The hinge mixer on the Duo:** fold quickly and stop; the bar settles at the hinge's angle
  within about 1.5 s; holding still doesn't make the mix waver; the feel of angle noise, how
  often the angle comes, and whether the 5° dead zone feels steppy.

**On a live weekend**

- **A live multiview:** four feeds play; the onboards are the right drivers; swapping a feed in
  Feeds plays it; a tile that stops comes back by itself once (a fresh PLAY); picking it again
  later than a minute after its last link tries again. Removing a stopped feed and adding it
  back, Clear all, Reset or a preset first try the link it had; only if that fails does it ask
  afresh (once a minute).
- New radio clips arrive with only the Radio panel open (the radio keeps the live timing being
  rebuilt while a player is open, as the map and tower do).
- In Rivals, a live feed starts only once its own PLAY answers, so the left rival may take a
  moment (or the next change of the feeds) to reach the left screen.
- On a live programme, haptics, Rivals' auto-play and the radio land with the picture, not the
  timing (T-C4); a card's jump back from the live edge, "Back" to the edge, and LIVE.

### v1.0-beta.4 — live multiview through FairPlay (not on the phone yet)

Asked as one multiview PLAY, F1 TV sends a live session's multiview as Widevine, which no iPhone
plays ("Multiview can't play this live session yet"). Asked one feed at a time, the way Safari
asks, each feed comes as FairPlay, and several play side by side (owner's probes and FP1). So a
live multiview now plays each feed on its own FairPlay session.

- Opening a live multiview: when the one multiview PLAY comes back protected, each slot's feed
  is asked for on its own (the remembered four at once); a feed picked later in Feeds is asked
  for when it is picked. Every feed the session lists can be picked. The main INTERNATIONAL
  feed is asked without a channel, as F1 TV's own link is.
- Each feed has its own FairPlay keys, for as long as the feed plays.
- A feed that F1 TV won't play shows the reason on its tile; the others play on. If the main
  feed can't play, the multiview ends with the reason and offers "Watch the main feed".
- An expired link asks for that one feed again, not every feed (at most once a minute per feed).
- Replays are unchanged: one multiview PLAY, unprotected streams.
- DuoCore: `PlayCoordinator.playLiveFeed(contentId:channelId:playChannelId:refresh:)` (tested):
  one Safari-style PLAY per feed, kept by channel; asking again sends nothing; a single or
  multiview PLAY, or a stop, clears them.

Untested — check later (on the phone, during a live session: the simulator can't play FairPlay):

- everything above: four feeds play; the onboards are the right drivers; swapping a feed in
  Feeds plays it; 10 minutes without a stall; "Watch the main feed" still shows if F1 TV refuses;
- the first build on the Mac (only the syntax of the app files was checked here).

### v1.0-beta.4 — polish: the opening screen, the Apple design pass and the single player (not on the phone yet; design-pass q8 and q9 held)

Moved forward from after beta.4 (owner, 2026-11-19), built while waiting for the race weekend.
The phone keeps the race build (commit `cc569d2`, the same app as `3073622`) until after the Las Vegas race. Each
change is its own commit so it can be kept or reverted on its own.

- **Opening screen** (direction A, "Night circuit"): the floodlit wet corner, red light trails
  drawn along the racing line, the neon APEX logo lighting up, "DuoView", "Every lap, every
  angle.", the version and the small print. About 1.6 s plus a short hold, once per launch; a
  tap skips it; Reduce Motion makes it a plain fade. The launch screen is now plain near-black
  (the old square logo is gone from it), so it hands over to the opening's first frame.
- **Apple design pass**, one commit each so any can be undone alone:
  - q6: the selected tab is white, not red.
  - q5: Apple's glass buttons (main actions stay red); the floating Live-now and sign-in
    banners are glass.
  - q2: feed name pills, speaker buttons and driver cards are clear glass; only SOUND is red.
  - q1: multiview's top bar and playback bar are clear glass, grouped; same touch areas.
  - q3: the floating map and tower are regular glass; docked they stay solid.
  - q7: tower rows, tyre letters, pit-circle labels and the Scrub Deck PIT grow with the text
    size (unchanged at the default size).
  - Waiting: q8 (44 pt touch areas) and q9 (VoiceOver for the map and pit circle, Move and Resize
    actions for panels), until the laptop-pose tap and drag problems are found. q4 is no change.
- **Welcome tour and first-time tips** (owner's picks, 2026-11-20): five swipeable cards on the
  first launch (Skip on each; Settings › Help › "How to use" plays them again), and tips the
  first time: try laptop pose (flat multiview), tap a car (the Map button), tap to bring the
  controls back, and closed it keeps playing. Settings › Help also has "Show tips" and "Reset
  tips". The card pictures are placeholders until the screenshots are taken after the race.
- **Clearing what you've watched** (owner request, FP1 night): touch and hold a Continue
  watching tile › "Remove from Continue watching"; "Clear all" beside the row's title (asks
  first); Settings › Watching › "Clear watch history" clears Continue watching and the watched
  marks (asks first). DuoCore: `RecentsStore.removeAll()`, `WatchHistory.removeAll()` (tested).
- **Single-feed player: the app's own controls** (owner's screenshots, FP1 night, option B):
  Apple's player is gone; the picture is the app's own, with the multiview's look: ✕ and mute,
  then Map, picture in picture and AirPlay at the top; at the bottom the scrubber, play/pause,
  back and forward 10 s, a LIVE that takes you live when tapped (red at the live point, outlined
  behind it), the speed, and one menu for the commentary language and subtitles (subtitles only
  if the video has any). They hide 4 s after the last touch; tap the picture to bring them
  back; they stay up while paused, loading or scrubbing. Mute and the subtitle choice stay when
  tapping a car switches feeds. Picture in picture also still starts by itself on leaving the
  app; the lock screen and Control Centre keep play, pause and the position; on AirPlay a line
  says "Playing on AirPlay". Fixes the doubled ✕ and Map, the LIVE that didn't go live, and
  Apple's controls that stayed stuck on screen. Not brought back: Apple's volume slider (the
  side buttons set the volume; mute is the app's) and its zoom-to-fill.
  Built in the simulator with 0 warnings (342b966, 2026-11-20). Untested: using it (simulator
  replay check next); live checks need the phone after the race.
- **Build check for the Mac** (`scripts/check-build.sh`): builds for the simulator without
  touching the phone; `--shots` also saves screenshots of the opening.

Built in the simulator with 0 warnings (opening screen and q1, q2, q3, q5, q6, q7; 2026-11-19).
Untested — check later: everything above on the phone (after the race).

### v1.0-beta.4, build 22 — final fixes

Not on the phone yet. The fixes from the final review of beta.4. Checked on a computer only
(syntax of every changed file; the DuoCore tests; the closed phone's and the radio's pure files
against the São Paulo race data with a stand-in player); the first real compile is the owner's
Mac build.

- **The hinge mixer reaches where the hinge stops.** The hinge reports an angle only when it
  moves, so the smoothed mix used to stop short once the hinge was still (one quick fold from
  160° to 90° left it at about 139°). After each reading it now keeps stepping, every 100 ms,
  until it lands on the resting angle. A small wobble inside the 5° dead zone still changes
  nothing. DuoCore: `HingeMixer.settle()` and `isSettled` (tested with one reading at a time, as
  the app gets them).
- **Unfold to See keeps its jump through an unknown posture.** If the hinge reports part-open
  before the fold is known, closed → (unknown) → book or flat is still an unfold, and the card
  showing is jumped to, also when the window reaches the inner screen first. An unknown reading
  on its own still never moves the video. DuoCore: `UnfoldWatch` (tested).
- **Closing the single-feed player leaves nothing on the lock screen.** Closing it (or new
  content, such as tapping a car) ends its lock-screen and Control Centre entry: nothing is
  published any more, play, pause and the position go, and the player leaves the session.
  Picture in picture already ended there.
- **A live multiview tile that stopped asks again with a fresh link and licence.** For any
  reason, not only an expired link: a new PLAY for that feed, at most once a minute per feed;
  failing again sooner, the tile says why. Picking a stopped live feed again also asks afresh
  (after that minute), never with the old link. The main feed keeps beta.1's rule (it ends the
  multiview and offers "Watch the main feed") unless its link expired.
- "Watch the main feed" after the main feed stops mid-session starts where the feeds were (the
  live edge on live), not where the multiview opened.
- Clear all, Reset or a preset on a live multiview keeps the spinner while a new feed's PLAY is
  still out.
- A seek's two quiet ticks wait for picture time to come back (the companion and the radio), so
  a short seek landing is never taken for normal play.
- Without a transcript, the Rivals strip and the Radio Scanner show the driver's code, not the
  lap label a second time under its header.
- The Radio Scanner holds its leader only once there is a picture time (before it, the order is
  by racing number).
- The Gap Thermometer's swipe works when one of the pair has no timing; it reads from the other
  car's place. DuoCore: `GapPair.shifted` (tested).
- The Gap Thermometer shows the timing's own note (as the tower does) while the timing is
  hidden on a rewound live programme, not "Gaps start after the first lap."
- A remembered radio filter for a driver this session doesn't have shows every clip.
- A haptic waiting its turn doesn't play once its switch (or Haptics) is off.
- Settings › Debug's "Haptic: …" label is clear glass, like the rest over the video.
- Rivals: headphones going in or out while a clip plays end that clip; the next clip plays in
  its ear. Build 21's note said it moved at once; that line is corrected. No change in the app.
- Settings › Debug's "Transcribe a test clip" stays in this build: the owner runs it on the Duo
  (O4, O7) before it is removed in a later commit.
- Version: 1.0-beta.4 (build 22).

### Untested — check later (build 22)

- **First, in the simulator:** play a replay in the single-feed player, close it, then tap a car
  in another one and close again; nothing crashes. If closing crashes, the suspect is the last
  line of `PlayerController.stopNowPlaying()` (`removePlayer` on the session's only player):
  remove that line.
- The zero-warnings build. No new app files; DuoCore gains `UnfoldWatch.swift` (the package
  picks it up). Not compiled here: the Now Playing teardown's MediaPlayer calls (in particular
  removing the session's only player), the mixer's settling task.
- **Lock screen:** play a single feed, close it, lock the phone and open Control Centre: no
  Apex DuoView entry. Tap a car twice, then close: still none.
- Close the single-feed player, or tap a car, while picture in picture shows: no window is left
  behind.
- **The hinge mixer on the Duo:** fold quickly and stop; the bar settles at the hinge's angle
  within about 1.5 s; holding still doesn't make the mix waver.
- **Unfold to See on the Duo:** with a card up while closed, unfold to book and to flat, slowly
  and quickly; each time the feeds jump. If one doesn't, record the posture order in the Debug
  log.
- **A live multiview:** a tile that stops comes back by itself once (a fresh PLAY); picking it
  again later than a minute after its last link tries again. Removing a stopped feed and adding
  it back, Clear all, Reset or a preset first try the link it had; only if that fails does it ask
  afresh (once a minute).
- In the simulator: Gap Thermometer swipes from a pair with a car that never ran; a remembered
  driver filter in a session without that car.

### v1.0-beta.4, build 21 — Onboard and Logbook, Ear-Matched Rivals, the hinge mixer

Not on the phone yet. Checked on a computer only (syntax of every changed file; the book's words,
the Rivals slot rules and the mixer's levels in the radio against the São Paulo race data with a
stand-in player); the first real compile is the owner's Mac build.

- **Onboard and Logbook** (book, ⟳ with timing): one onboard on the left screen, chosen as Race
  Engineer chooses (the main feed if it's an onboard, else your driver's, else the first); that
  driver's logbook on the right, in one column:
  - a header: position, the tyre and its laps, the last lap, and the cars ahead and behind;
    tapping one switches both screens to that car (tap-a-car's rules);
  - **Radio**: their clips so far with transcripts, tap to play ("No radio from {CODE} yet.");
  - **Laps**: newest first, with sector colours;
  - **Stops**: lap, pit-lane time, tyres off and on ("No stops yet.");
  - **Race control**: penalties, investigations and track limits naming the car, each with its
    lap; blue flags are left out ("Nothing from race control about {CODE}.").
  - Everything stops at the picture; with no onboard on the left, "Tap a car to pick an onboard".
- **Ear-Matched Rivals** (book, ⟳ with timing and two feeds or more): the two rivals' onboards,
  one per screen, each with a strip under it: "Left ear · {CODE}" / "Right ear · {CODE}", their
  last clip's words and ▶. With headphones the left screen's driver is in the left ear and the
  right's in the right; commentary stays in both. Without headphones clips play centred and the
  left strip says "Put on headphones to hear each driver in one ear".
  - The first pair: in a race your driver and the nearer rival; elsewhere your driver and the car
    next to them in the running order (or the first two). Tap a strip's header to change that
    screen's driver (picking the other screen's driver swaps the two). The pair is kept for the
    session.
  - The two onboards go in the first two spots. A feed makes way for them only if it doesn't
    have the sound; the feed with the commentary keeps playing out of sight.
  - With "Play radio as it happens" on, a clip plays by itself as the picture reaches it (never on
    a seek or a scrub), in the ear of the screen its driver is on. Headphones going in or out
    while it plays end that clip (corrected in build 22); the next clip plays in its ear, or in
    the middle without headphones.
  - **Leaving Rivals keeps its two onboards** at the front of the feeds (and remembered as the
    last used); the main feed from before isn't put back.
- **The hinge mixer** (Settings › Team radio › "Hinge mixer — fold to hear more radio, open for
  more commentary", off): in book and laptop, while a clip plays, the hinge sets the balance:
  70° all radio, 160° all commentary, in between a straight line; smoothed, with a 5° dead zone.
  A bar shows for 2 s when the mix changes, "Commentary ◀━━●━━▶ Radio", or "No radio to mix yet"
  before the first clip. With it off (or in other postures) a clip silences the feeds, as before.
  Without a clip the feeds are at full level. In book the bar sits in the main feed's half, off
  the fold. **The hinge mixer is multiview-only in this build** (controller ruling): the
  single-feed player keeps silencing the feeds under a clip.
- A tap in the Logbook (or a rival put in) that adds a feed keeps the book layout, as the laptop's
  data layouts are kept.
- Version: 1.0-beta.4 (build 21).

### Untested — check later (build 21)

- The zero-warnings build (`xcodegen generate` first: a new folder, `DuoApp/Book`). New audio
  calls not compiled here: the route-change notification, `currentRoute.outputs` and the
  headphone port types, the player node's volume.
- In the simulator: both book options with a replay (⟳ in book with timing loaded); the Logbook
  follows a tap on the car ahead or behind; Rivals' header menu; the mixer with Simulate fold's
  angle slider (the bar, the levels, 70° and 160°).
- Panning with headphones on the Mac running the simulator; centred without.
- On the Duo: the real book halves (the strips are as wide as their onboard, which in book is the
  whole half); AirPods panning; the hinge mixer's feel (angle noise, how often the angle comes,
  whether the 5° dead zone feels steppy).
- **T-R1** (an onboard's team-radio audio track: continuous radio, clips only, or onboard sound)
  is still open. The mixer is built for clips only; T-R1 decides whether a continuous-radio
  crossfade is added later.
- A live multiview in Rivals: a live feed starts only once its own PLAY answers, so the left
  rival may take a moment (or the next change of the feeds) to reach the left screen.
- A live programme: Rivals' auto-play lands with the picture, not the timing (T-C4).

### v1.0-beta.4, build 20 — haptics

Not on the phone yet. Checked on a computer only (syntax of every changed file; the haptic
vocabulary and the companion's haptic schedule against the São Paulo race data with a stand-in
player); the first real compile is the owner's Mac build.

- **A haptic for each event**, felt as the picture reaches it, in either player (the multiview,
  and the single-feed player, which has no closed-phone pages):

  | Event              | Feel                                                        |
  | ------------------ | ----------------------------------------------------------- |
  | Yellow flag        | two short soft taps (at most once a minute of picture time) |
  | Safety car         | three firm pulses                                           |
  | Virtual safety car | three soft pulses                                           |
  | Red flag           | one long strong buzz, 0.8 s                                 |
  | Your driver pits   | a rising ramp                                               |
  | Purple sector      | one crisp tick (your driver)                                |
  | Chequered flag     | a slow triple                                               |

- At most one haptic every 2 s; when two come close together the stronger waits for its turn
  (red, safety car, VSC, chequered, yellow, pits, purple) and the weaker is dropped. Only normal
  play counts: never data arriving, a seek or a scrub, nor the 2 s after a seek, and a seek
  forgets a haptic waiting. Your driver's haptics need a driver picked (Settings › Multiview ›
  My driver).
- **Settings › Haptics:** "Haptics" (on), then one switch per event, each with "Feel it"; footer
  "Haptics follow the picture, so they never come before what you see." A haptic plays only
  when "Haptics" and its own switch are both on. "Feel it" plays it whatever the switches say.
  Hidden on a phone that can't play haptics (the simulator).
- **Settings › Debug › "Show haptics on screen"** (off): "Haptic: Yellow flag" at the top of
  either player for 2 s each time one plays, from the same place as the real haptic, so it also
  works in the simulator.
- Core Haptics, haptics-only patterns, one engine for the app, made on the first haptic. It
  restarts after a reset or an interruption, sleeps between haptics, and starts again with the
  next one after the app was in the background.
- Version: 1.0-beta.4 (build 20).

### Untested — check later (build 20)

- The zero-warnings build (`xcodegen generate` first: a new folder, `DuoApp/Haptics`). The
  Core Haptics calls are checked against a stand-in only.
- Exit-test step 3 in the simulator with "Show haptics on screen": the race's yellow flags and
  the two red flags in the São Paulo qualifying replay each show "Haptic: …" as the picture
  reaches them; nothing on a scrub across one, nor in the 2 s after it.
- On the Duo: each "Feel it", and each event in a replay; whether the seven feel distinct;
  whether yellow nags through a busy session; Settings › Haptics shows on the phone.
- On the Duo with "Show haptics on screen" on: every label comes with a feel, also the first
  haptic after a long quiet spell (the engine sleeps between haptics).
- With the screen off or the app in the background (O2): Core Haptics is expected to stop; the
  next haptic after coming back should still play.
- A live programme: the haptic lands with the picture, not the timing (T-C4).

### v1.0-beta.4, build 19 — the closed phone and Unfold to See

Not on the phone yet. Checked on a computer only (syntax of every changed file; the closed
phone's models and its controller against the São Paulo race data with a stand-in player); the
first real compile is the owner's Mac build.

- **The closed phone has three pages:** Picture, Radio Scanner and Gap Thermometer. Swipe up or
  down between them (dots on the right edge, which also take a tap); left or right changes what
  the page shows. Closing opens the page used last (Picture the first time). The first time:
  "Swipe up or down for Picture, Radio and Gap". The feeds keep playing, with sound, on every
  page. This is wherever the multiview uses its closed layout, so also on any iPhone in portrait.
- **Picture fills the outer screen** (owner, 2026-11-18): with two or more feeds, two of them
  stacked full width, the main one on top (left and right still change the main one); with one
  feed, the timing tower fills the space below it. DuoCore: `closed.stack` in `LayoutEngine`.
- **Radio Scanner:** one driver's code, team colour, position and lap; their clips so far in
  large type, the newest at the bottom; one big ▶ / ■. A clip plays by itself when the picture
  reaches it ("Play radio as it happens"); with that off, "New radio — tap to play". Left and
  right change the driver in race order; the default is your driver, else the leader (kept when
  the lead changes). "No radio
  from {CODE} yet. Swipe for another driver." Transcripts are made while the Scanner shows.
- **Gap Thermometer:** two drivers' codes at either end of a tall bar, the gap in large digits,
  ▼ closing or ▲ growing; the bar goes from cool blue (3 s or more) through amber (2 s) to red
  (1 s or less). Twice a second. Left and right move the pair along the race order; touch and
  hold to pick both drivers. The default pair is your driver and the nearer car ahead or behind,
  as found when the page first shows (it doesn't flip as the gaps move).
  "The Gap Thermometer works in races and sprints.", "Gaps start after the first lap.",
  "{CODE} in the pits", "{CODE} is out — swipe for another pair".
- **Unfold to See:** while closed, an event slides in as a card at the top of any page, older
  ones stacked behind ("+2"): "Yellow flag · Lap 23", "Safety car · Lap 23", "Virtual safety car
  · Lap 23", "Red flag", your driver's stop, radio, passes and retirement, "Chequered flag", each
  with "Unfold to see". Cards come only when normal play reaches the moment: never on data
  arriving, a seek or a scrub, nor for 2 s after a seek; a seek back takes away the cards it
  passes. Open the phone while a card shows and every feed jumps to 5 s before it (the Scrub
  Deck's seek), with "Rewound to … — Back to where you were" for 15 s. Swipe a card away and
  opening simply carries on. On a phone without a fold, or on the Duo while closed, a tap on the
  card makes the jump. On a live programme, "Back" from the live edge returns to it, and LIVE
  still does. The moment jumped to brings no second card as the picture plays past it again.
- **Settings › Closed phone:** "Event cards" ("Flags", "My driver's stops and radio", "My
  driver's position changes", "Chequered flag") and "Rewind when opening" (3, 5, 10 or 15 s;
  5). Settings › Debug shows "Screen" in points, for measuring the outer screen.
- The single-feed player follows the same events (for build 20's haptics), with no pages or
  cards.
- Version: 1.0-beta.4 (build 19).

### Untested — check later (build 19)

- The zero-warnings build (`xcodegen generate` first: a new folder, `DuoApp/Closed`). The views
  and their gestures are checked by eye only.
- Exit-test step 2 in the simulator (Settings › Debug › Simulate fold › Closed): the Scanner on
  ANT plays his clips on laps 19, 20 and 22 as the picture reaches them, the transcript scrolls;
  the Thermometer's colour follows the gap; a yellow flag (laps 17 and 20) brings a card,
  unfolding jumps every feed to 5 s before it, and "Back to where you were" returns.
- On the Duo: the outer screen's size (Settings › Debug › "Screen"); readability at arm's
  length; how the swipes feel (up and down on a tile, on the black around it, on a page; the
  tower scrolls rather than changes the page); what a real unfold does (the app still in front?
  how fast the posture changes?); closed with the screen off (O6, Q10).
- Two stacked feeds on the outer screen: tap to swap, hold and drag to trade, swipe left or
  right for the main feed; their quality caps.
- A card at the moment the phone opens: the jump lands before the layout changes, and the card
  goes.
- A live programme: a card's jump back from the live edge, "Back" to the edge, and LIVE.
- The Gap Thermometer's battery use at 2 Hz over a race.

### v1.0-beta.4, build 18 — team radio transcripts

Not on the phone yet. Checked on a computer only (syntax of every changed file, and the
transcripts' logic and the radio controller against the São Paulo race data with a stand-in
transcriber); the first real compile is the owner's Mac build.

- **Transcripts on the phone.** Each clip is turned into text by iOS's own speech recognition,
  on the phone only: never a server, never the microphone (the app reads the clip files). Up to
  two lines show under the clip, in quotes; "Transcribing…" while it's being done; "(no words
  recognised)" when nothing was. Only once the picture has reached the clip: transcription may
  run up to 2 minutes ahead so the text is ready, but it never shows early.
- **One clip at a time, and only while the Radio panel is open** with Settings › Team radio ›
  "Transcripts" on: nearest the picture first; a clip not done in 45 s is skipped; three failures
  in a row wait 2 minutes. Closing the panel, or the app going to the background (picture in
  picture, audio only), stops the clip being transcribed (it is picked up again next time). With
  "Transcripts" off, none are made and none are shown.
- **Kept per session** beside the clips (`transcripts.json` in Caches, deleted with them after 7
  days), so a replay isn't transcribed twice.
- **The engine:** `SpeechTranscriber` (British English, else American), its model downloaded by
  iOS if missing; if it isn't available, `DictationTranscriber`; then `SFSpeechRecognizer` only
  where it runs on the phone. It leans toward the session's driver names, teams and common radio
  words ("box box", "copy", "lift and coast", …).
- **The panel's line** while transcripts can't run: "Getting the speech model ready…",
  "Transcripts aren't available on this iPhone — clips still play", or "Allow speech recognition
  in Settings to see transcripts". Clips play either way.
- **Speech recognition reason** in Info.plist: "Team radio clips are turned into text on this
  iPhone. The app never listens to you."
- Race Engineer's spot keeps its three clips without their words (no room).
- Settings › Debug › "Transcribe a test clip" now goes through the same transcriber, and also
  shows the engine it picked.
- README: the Privacy section says how clips become text, and that iOS may download its speech
  model the first time.
- Version: 1.0-beta.4 (build 18).

### Untested — check later (build 18)

- The zero-warnings build (`xcodegen generate` first: three new files in `DuoApp/Radio`). The
  Speech calls are checked against Apple's documentation, not compiled; Swift 6 isolation in
  `Transcriber` (the `@concurrent` engine functions, the `SFSpeechRecognizer` callbacks) is
  checked by eye only.
- Transcripts in the simulator, if the build 17 probe showed it can transcribe (O4).
- On the Duo: seconds per clip over 10 clips; the "Getting the speech model ready…" line the
  first time; whether a speech-recognition prompt appears (O1: with `SpeechTranscriber` or
  `DictationTranscriber` the app asks only if a transcription fails saying it wasn't authorized,
  then tries that clip again if allowed; a denial stops them only once one fails while denied;
  the `SFSpeechRecognizer` fallback asks before its first clip); which engine ran (O7: the
  probe's "Engine").
- Text appears only once the picture reaches its clip, also after rewinding and with "Show the
  whole race".
- Closing the panel mid-clip, then opening it: the same clip is done again, nothing is skipped.
- "Transcripts" off: no line, no text; on again: they come back.
- Speech recognition denied in Settings: the line; allowed again: transcripts carry on.
- Warmth over 20 minutes of radio on screen; and that nothing is transcribed with the app in the
  background (picture in picture, or the screen off with sound).

### v1.0-beta.4, build 17 — team radio on replays

Not on the phone yet: the phone keeps the race build until after the Las Vegas race. Checked on a
computer only (syntax of every changed file, and the radio's logic and controller against the São
Paulo race data); the first real compile is the owner's Mac build.

- **Team radio panel.** A "Radio" button beside Map (multiview's top bar and the single-feed
  player's) opens "Team radio", a floating panel like the map and the tower: moved, resized and
  remembered per fold posture, closed with its ✕ ("Hide team radio"). Oldest clip at the top,
  newest at the bottom, a small lap header ("Lap 23", "Before the start", "After the flag",
  "Q2 · 8:12 left", or the practice time) whenever the lap changes, and the list follows new clips.
  Chips: All · My driver (when you have one) · a driver. Before any clip: "Radio shows up here as
  it happens."; for one driver: "No radio from {CODE} yet."
- **Only what the picture has reached.** A clip appears once the picture reaches the moment F1
  published it; rewinding takes later clips out again, and stops a clip playing past it. "Show the
  whole race" shows every clip.
- **Playing a clip.** Tap a row to play it; the feeds go silent until it ends (or tap again to
  stop), and it plays at the feeds' speed. A clip crossed while the video plays flashes once,
  softly; one reached by a seek or a scrub never does.
- **Downloads.** A clip downloads the first time it is played, from F1's archive without the
  F1 TV sign-in; only if F1 refuses is it asked once more with it, to that address only. A
  refusal never signs you out: "Couldn't load this clip". Clips are kept on the phone for 7 days
  (Caches), then deleted at launch. A clip that won't play: "Couldn't play that radio clip".
- **Race Engineer's spot** (laptop pose): the top onboard's last three clips, each with ▶,
  instead of "Saved for beta.4: team radio".
- **Scrub Deck:** a small blue tick per clip along the top of the strip, a taller one for your
  driver, only up to the picture (under the fog); tap one to jump 5 s before it. "Radio" in the
  legend.
- **Settings › Team radio:** "Transcripts" and "Play radio as it happens" (both on). They are
  stored now; transcripts arrive with build 18, and "Play radio as it happens" is for the Radio
  Scanner and Rivals (builds 19 and 21).
- **Settings › Debug › "Transcribe a test clip"** (owner check O4; removed before release): turns
  the first clip you played into text on the phone and shows whether iOS's transcriber is
  available, the locale, whether the speech model was installed or had to download, the seconds
  it took, and the text.
- Version: 1.0-beta.4 (build 17).

### Untested — check later (build 17)

- ~~The zero-warnings build~~ checked on the Mac 2026-11-21: BUILD OK, 0 warnings at 15424b1 (the
  first build, at 3cb8d80, had 5 iOS 27 deprecation warnings in `RadioAudio`, now fixed).
- São Paulo race replay, laps 17–23: clips appear only as reached, under their lap; ANT has 8 over
  the race (Show the whole race on, My driver or ANT's chip).
- A clip plays while the feeds go quiet, at the feeds' speed (try 2×); the sound comes back at the
  clip's end, on a second tap, on a rewind past it, and on closing the player.
- In multiview, moving the sound to another tile while a clip plays: that tile stays quiet until
  the clip ends.
- The soft flash: once for a clip crossed in normal play; never after a seek, a scrub, ±10 s or a
  Scrub Deck tap. The video's own time-jump notice counts as a seek only when the time moved more
  than a second from where it should be, so a notice in normal play (a speed change, the end of a
  stall) no longer stops the flash; check a speed change while a clip is due.
- The radio ticks on the Scrub Deck (taller for your driver; none past the picture) and a tap on
  one; Race Engineer's spot for the top onboard (the mini map above it is a little shorter now).
- The multiview's top bar with one more button (Radio): that it still fits closed and in book
  pose, the title shortening first.
- A clip download that F1 refuses: "Couldn't load this clip", the video plays on, nobody is
  signed out.
- Headphones plugged in or out while a clip plays: the clip ends and the next one plays.
- A call, an alarm or Siri while a clip plays: the clip ends and the feeds' sound comes back.
- The probe in the simulator **and on the Duo** (O4): available, locale, model, seconds, text.
  The speech-recognition reason in Info.plist only arrives with build 18: if iOS wants it for
  this kind of transcription, tapping the probe closes the app (that is the O1 answer, not a bug
  to chase here).
- Live (next live weekend): new clips arrive with only the Radio panel open (the radio now keeps
  the live timing being rebuilt while a player is open, as the map and tower do).
- Tapping a car in the single-feed player while a clip plays: picture time is missing while the
  new feed loads, so the clip stops and the list empties for a moment.
- Pan for later builds (Rivals' one ear each): the clip now goes through a stereo submixer
  before the speed control, so pan on the clip's player applies; not yet heard.

### v1.0-beta.4 groundwork — radio and the closed phone (not in the app yet)

The shared logic for beta.4 is in, ahead of the app builds (17 to 21, after the Las Vegas
weekend). None of it is wired into the app, so build 16 is unchanged. Tested on a computer only
(637 tests, against the São Paulo race and qualifying data); nothing here has run on a phone yet.

- **Team radio:** reads F1's radio clips, shows only the ones already heard at the picture's
  moment, labels each with its lap (or the qualifying part, or the practice time), and queues
  transcripts nearest-first, made on the phone only.
- **Flags and buzzes:** spots yellow, safety car, virtual safety car, red and chequered flags,
  your driver's pit stops and purple sectors as the picture passes them, and spaces the buzzes
  (yellow at most once a minute, never more often than every 2 s).
- **Closed phone:** the three outer-screen pages (picture, Radio Scanner, Gap Thermometer), the
  gap between two drivers with its trend, and the hinge sound mixer (off by default).
- **Logbook:** each driver's laps, stops, tyres, radio and race-control messages up to the
  picture's moment.
- **Settings** for all of the above, with the agreed defaults.
- **Radio check for your Mac** (`--radio`, owner check T-A4): untested against F1's servers; its
  first run is the real test (checklist row b4-radio).

## v1.0-beta.3 — Live data (2026-11-20)

Released as commit `cc569d2`, the app on the phone for the Las Vegas weekend (built 2026-11-17, with
the fixes found on the Duo on Nov 18–19 in build 16).

Builds 11 to 16. In short:

- **Replays:** a track map (floating or docked), the timing tower, driver cards and race marks on
  the timeline follow the picture and never run ahead of it. Tap a car on the map or the tower to
  bring up its onboard.
- **Data layouts for the fold:** Director's Desk when flat; half-open like a laptop, Race
  Engineer (an onboard above, the engineer's console below) or Scrub Deck (the video above, a touch
  timeline of flags, overtakes, stops and laps below).
- **Races get a pit circle** that shows where each car would come out after a stop.
- **Live sessions** use F1's live timing, recorded on the phone so you can rewind, catch up from
  F1's archive when you join late, and offer the next live programme when one starts.
- Each build below lists what it changed and what is still to check. The live parts can only be
  tried on a live weekend (next: Las Vegas, November 19–22).

### v1.0-beta.3, build 16 — final fixes from the beta.3 review

- **Live timing stays light late in a race.** Each rebuild now reads only what arrived since the
  last one: about 20 ms at the end of a full race instead of over 4 s (measured on a computer,
  not yet on the phone). A top-up from F1's archive or a reconnect still rebuilds in full once.
- **Nothing from after the moment you joined shows before it.** On a live race you joined
  part-way, rewinding more than 90 s before the join hides the tower, header, cards, console,
  deck, pit circle, flags and marks behind "Timing catching up" until F1's archive fills that part
  in. Within 90 s of the join the state on joining shows, with the same label on every panel, not
  only the map. ("Show the whole race" doesn't override this: that timing isn't there yet.)
- **Joining live after the start** no longer puts lights out at the start of what the stream
  keeps; the real one comes with F1's archive.
- **Leaving a single feed for multiview** on a live session keeps the live connection: it stays up
  15 s after nothing uses it.
- **When F1 keeps refusing the account,** the note says so after three tries: "F1 isn't letting
  this account into live timing — trying again every minute".
- The tower and the laptop and multiview data regions show the same loading line as the map
  ("Connecting to live timing…" on a live session).
- **Rewinding** clears the console, deck and pit circle built for a later moment at once, and
  picking another car clears the console at once.
- A live map made before enough cars crossed the line gets its start/finish line later on.
- A live feed for another session no longer rebuilds in the background.
- The map stops redrawing while the picture is paused (battery).
- **Sturdier against bad data from F1:** a 0 ms lap no longer crashes the pit circle; positions
  outside 1–99, laps outside 0–999, temperatures outside −50 to 100 °C and wild map coordinates
  are ignored.
- **Tiles in a row are all the same height** (found on the Duo, 2026-11-18): a row whose first tile
  had no second line, such as Replays starting with "Race", cut the text off the tiles after it.
  Every tile now keeps room for two title lines and the line below.
- **Closed, the feed uses the outer screen's full width** (found on the Duo, 2026-11-18): it lost a
  strip on the right. Settings › Fold now also shows the screen's safe edges.
- **Races whose main feed is INTERNATIONAL play again** (found on the Duo, 2026-11-18: Abu Dhabi
  2021 showed "Couldn't load F1 TV: error 404" in every view). F1 TV's own play link for that
  feed names no channel, and asking for its channel number gets a 404. Each feed now plays exactly
  as F1 TV's link says. Checked against F1 TV's public feed list for that race; not yet on the phone.
- **"From the start" / "Watch live" points at the button you tapped** (found on the Duo,
  2026-11-19): on iOS 26 it is a bubble, and hung on the whole page it pointed at the picture.
- **Live sessions play (FairPlay)** (found on the Duo, 2026-11-19: the Las Vegas warm-up said
  "This session is protected"). F1 TV sends live video protected with Apple's FairPlay when asked
  Safari-style, as the app does. The single-feed player now gets each key from F1 TV's licence
  service the way F1 TV's own web player does (its certificate, then the phone's key request),
  and Apple's video engine plays it; nothing is decrypted or stored by the app. Replays are clear
  and take the same path as before. If a key can't be had, "This feed stopped: couldn't unlock
  this live stream: …" says which step failed. Built from F1 TV's web player settings; not yet
  tested on the phone.
- **Live multiview says "Multiview can't play this live session yet"** and offers "Watch the main
  feed": asked the app's multiview way, F1 TV sends live multiview as Widevine, which iPhones
  can't play. Whether the Safari-style request gives all live feeds is checked at FP1.
- **"Watch the main feed"** on multiview's "Not available for this race" (owner request,
  2026-11-19): closes the multiview and plays the race's main feed in the normal player, from
  where the multiview would have started. Close stays as the second button.
- **Settings › About shows which code a build came from** (e.g. "build 16 · 785255d"), when
  installed with `scripts/install-on-duo.sh`, so builds with the same number can be told apart.
- **Older races without multiview say "Not available for this race"** instead of failing: F1 TV
  answers the multiview request for races on its older video system with one plain stream.
- **"Couldn't load F1 TV" now says why** (found on the Duo, 2026-11-18: Abu Dhabi 2021 wouldn't
  play in any view): when F1 TV answers with an error, the message ends with its error number and
  its own words (links are never shown), so a failing race can be diagnosed from the screen.

### Untested — check later (build 16)

- The zero-warnings build (no new files; regenerate with XcodeGen anyway after pulling).
- ~~The same-height tiles~~ checked on the Duo 2026-11-19: the Race Weekend rows show every tile's text in full.
- Closed: the feed reaches both side edges of the outer screen. ("Safe edges" read 0, 0, 0, 0 closed on the Duo, 2026-11-19: the strip was not a safe-area inset.)
- ~~Live FairPlay~~ checked on the Duo 2026-11-19 (build 16 · 6564599): the Las Vegas warm-up played.
- ~~The live start choice~~ checked on the Duo 2026-11-19 (build 16 · 3073622): it points at the
  button tapped.
- A live session (FP1) › Watch: plays. If not, send the words after "This feed
  stopped:" (no build before this one can play live). The last build without FairPlay is d898169.
- A live session › Watch multiview: "Multiview can't play this live session yet" › "Watch the main
  feed" plays it live.
- Abu Dhabi 2021 › Watch multiview › "Watch the main feed": the INTERNATIONAL feed plays in the
  normal player, from the start (or the saved place).
- ~~Abu Dhabi 2021 › Watch plays the INTERNATIONAL feed~~ checked on the Duo 2026-11-19 (build 16 ·
  58a89f4); its multiview says "Not available for this race", as F1 TV sends one feed.
- São Paulo 2026: switching to the INTERNATIONAL feed plays (it had the same 404 problem).
- Live, joined part-way (Las Vegas): "From the start" or a rewind more than 90 s before the join
  shows empty panels with "Timing catching up"; within 90 s the state on joining with the label;
  the Scrub Deck's lap axis stays empty until F1's archive arrives.
- Live: single feed → multiview without "Connecting to live timing…" again.
- Live: the refused-account note (only if F1 refuses; unlikely with a working account).
- The map pausing with the picture: it may take up to half a second to move again after play,
  and buffering counts as paused; the flying-lap ring's pulse freezes while paused.
- How warm the phone gets and how smooth the feeds stay late in a long live race (the rebuild
  figures above come from a computer).
- Data use when joining late: each top-up try downloads the archive topics whole (up to about
  17 MB late in a race), on mobile data too.
- Small things the review left: a step back (even −1 s) blanks the console, deck and pit circle
  until they are rebuilt, about a second; the console area is blank, not "Tap a car to pick an
  onboard", while a session loads; a paused map may keep old car positions until play or a seek.
- Known, not fixed: after a reconnect, a lap count that rose while disconnected may be read as a
  line crossing at the reconnect, so that car's lap clock and lap window can be off until its next
  crossing.

### v1.0-beta.3, build 15 — Live timing, recording, pit circle, next live programme

- **Live timing.** A live session's map, tower, cards, header, console and deck now come from F1's
  live timing (SignalR at livetiming.formula1.com) instead of the archive, through one connection
  shared by the whole app and closed when nothing uses it. It subscribes to 14 topics, pings
  every 15 s and reconnects 5 s after a drop (after three refusals in a row, every 60 s; a
  refusal never signs you out). Your F1 TV sign-in goes only to F1's timing hosts, never to
  MultiViewer, and is never written down.
  - The map says "Connecting to live timing…" until the first data arrives, then, when needed,
    "Live timing dropped — reconnecting…" (the data in hand stays up) or "Live timing is
    connected, but F1 isn't sending car positions".
  - The session is rebuilt from live timing at most every 2 s, stretched to 4 times as long as
    a rebuild takes (up to 5 s); the 2 Hz views read the latest one in between.
  - **Live speed readouts:** the console's readouts and the cards' speed come from live car data.
    With "Speed readouts on mobile data" off, live car data isn't asked for on an expensive
    connection (13 topics then), and comes back once on Wi-Fi.
  - A live feed for another session than the one on screen shows "No timing for this session".
- **Rewinding a live session** works from the start of what was followed: the session's timing is
  recorded on the phone (Caches/live, one file per session, written every 2 s, appended to when
  you come back to the same session, deleted after 7 days) and played back to the views.
- **Catching up:** before the moment you joined, the views show the state on joining, labelled
  "Timing catching up", until F1's archive fills that part in. The app asks the archive at once,
  then every 2 minutes for up to 6 hours, until it reaches within 30 s of the join; a new session
  starts that over.
- **Pit circle** (races; the map panel's "Pit circle" / "Map" switch, floating or docked): the lap
  as a circle in time at the leader's pace, finish at the top, cars clockwise by their gap to the
  leader, cars in the pit lane on the inner ring.
  - Labels show the gap to the car ahead, or to the leader with "Gaps: car ahead" / "Gaps:
    leader". Lapped cars show F1's own text ("1L").
  - **Tap or hold a car** to measure every gap to it and see its pit window ("If HAM stops now,
    out 2.1 s behind NOR"), with the arc a stop costs drawn behind it; tap it again to let go.
    Holding a car on the map shows the same line for a few seconds.
  - Before the leader has finished a lap: "The circle starts once the leader has finished a
    lap."; after joining a live race part-way, until the leader's next crossing: "The pit circle
    appears when the leader next crosses the line."
  - The pit loss is this race's median clean stop; once three or more are measured it is kept
    for the circuit and used the next time before any stop is made there (else 22 s). The race
    that measured it never reads it back: rewound to before its stops, it shows what was kept
    before it (or 22 s).
- **Next live programme:** while you watch a live programme, F1 TV's "live now" list is checked
  every 60 s. A programme that has gone live since you opened yours (or any live one once yours
  has ended) is offered at the top of the video with "Switch" and "Not now"; "Switch" opens it at
  the live edge the same way you were watching (multiview or single feed), "Not now" isn't asked
  again for that programme. Never shown in picture in picture.

### Untested — check later (build 15)

- The zero-warnings build (regenerate the project with XcodeGen first: build 15 adds
  `DuoApp/Timing/LiveModels.swift`, `LiveConnection.swift`, `LiveRecorder.swift`,
  `PitCircleView.swift` and `NextLivePrompt.swift`).
- **T-C, the first live weekend after this build** (nothing of it can be tried without a live
  session):
  - live timing connects ("Connecting to live timing…" then the map), the map and tower match
    the picture, and the console's and cards' readouts move;
  - a dropped connection (airplane mode for 10 s) says "Live timing dropped — reconnecting…" and
    recovers without doubled laps, pit stops or race control messages;
  - rewinding a live session shows what was followed; closing and reopening the same session
    keeps the earlier part; "Timing catching up" before the join, gone once F1's archive has the
    session;
  - **first live weekend: seam/top-up with a real subscribe result** — the join between the
    archive and the live data has only been checked against snapshots built from the archive,
    never a real subscribe result. The recording file is the recording format, so the first
    weekend's `Caches/live/{sessionKey}.txt` can become a test fixture: please keep one;
  - "Live timing is connected, but F1 isn't sending car positions" if F1 sends none;
  - a live race showing "No timing for this session" while F1's live timing runs would mean F1
    TV's session key and live timing's differ (the app only shows live timing for the session
    on screen): note which session it was;
  - with "Speed readouts on mobile data" off on cellular, the readouts stay empty and come back
    on Wi-Fi;
  - the next-live prompt: offered when another programme goes live (or yours ends), "Switch"
    opening it the same way, "Not now" not asking again, never in picture in picture;
  - a live session moving on to another session (SessionInfo's path) reconnects and starts a new
    recording file.
- **T-D, the exit test** (São Paulo 2026 race replay): the map and timing match the picture, a
  tapped car brings up its onboard, Race Engineer and Scrub Deck work in laptop posture.
- The pit circle on the São Paulo race replay: cars spaced by their gaps, the finish at the top,
  the gap toggle, tap or hold a car for its window, the arc a stop costs, cars in the pits on the
  inner ring; the map's hold (a long press on a dot) showing the window; whether the long press
  ever steals a tap meant to open an onboard.
- The pit circle redraws at 2 Hz (the leader moves in small steps), built off the main thread;
  holding a car on the map still measures the race's stops once on the main thread (a short
  pause late in a long race).
- Smoothness late in a long live race: each rebuild parses every message so far again (off the
  main thread); the interval stretches with the cost.
- A rewind further back than 15 minutes on a live session shows no speed readouts (live car data
  is kept for the last 15 minutes only).
- Coming back to a live session after a break (or a reconnect after more than 3 s): the stretch
  between the earlier visit and the new join shows the earlier visit's last state labelled
  "Timing catching up". The archive top-up fills in only what came before the first join, so
  that stretch keeps the label.
- Resuming a bookmark saved during a live session opens it as live (live timing and the
  next-live check) only while F1 TV still lists it as live now, in the single player and the
  multiview. Once the session has ended, the same bookmark opens as a replay with archive
  timing. Untested: resuming while F1 TV's live-now list can't be read opens it as a replay.

### v1.0-beta.3, build 14 — Race Engineer and Scrub Deck

- **Race Engineer** (laptop, ⟳ with timing): the top screen shows an onboard — the main feed if
  it is one, else your driver's onboard, else the first onboard among the feeds — brought to the
  main spot without moving the sound. With no onboard among the feeds, "Tap a car to pick an
  onboard" shows over the main feed. Leaving Race Engineer puts the previous main feed back if
  nothing else changed; once you have tapped a car the arrangement is yours and stays. The
  bottom screen is the console:
  - speed (km/h or mph), gear, revs, and throttle and brake bars from F1's car data, holding the
    last value and greying after 5 s; a channel F1 doesn't send shows "—", never 0. The DRS or
    Aero light shows only when channel 45 carries something: São Paulo 2026 has no channel 45,
    so there is no light;
  - position, the car ahead and behind with the gap and whether it is closing or growing over the
    last 3 laps — tap either to make it the top onboard;
  - tyre and laps on the set, and "Pit now → P7 behind ALO" from the pit-circle maths (before the
    leader has finished a lap: "The circle starts once the leader has finished a lap."; joined
    late mid-race: "The pit circle appears when the leader next crosses the line.");
  - the last 5 laps with sector colours;
  - a mini map with only this car highlighted (tap a car there to pick it);
  - the drawn and labelled "Saved for beta.4: team radio" spot.
    In Race Engineer any car tapped (console, map, tower, Battle chip) becomes the top onboard;
    when no other spot can take it (the usual four feeds: an onboard, the world feed you hear, the
    tracker and the data feed), it takes the top onboard's place — never the feed you hear. The
    feeds remembered from Race Engineer (for next time, a preset, or "make these the default")
    keep the feed that was the main one before it first, even after a tap.
- **Scrub Deck** (laptop, the default with one feed): an event strip — lights out, pit stops
  (small ticks, a tall one for your driver), safety car, VSC and red flag bands, each new fastest
  lap, retirements, the chequered flag — and, for races and sprints, a lap chart with one line per
  driver and yours highlighted. Qualifying and practice show the strip by time.
  - **No spoilers:** both are drawn only up to the picture; the rest is a hatched, empty fog that
    fills in as the race plays.
  - **Drag** anywhere to preview a moment (its lap and time are shown); letting go moves every
    feed there, as the scrubber does. In the fog the moment is spread evenly over the rest of the
    video, so the lap there isn't shown.
  - **Tap a marker** to jump to 5 s before it; **tap a line** to highlight that driver and get
    "Open onboard".
- **Settings › Track map › "Show the whole race"** (was "Show the whole race on the Scrub Deck"):
  off by default; on, the Scrub Deck shows the whole race with no fog, and the timeline every flag
  period.

### Untested — check later (build 14)

- ~~The zero-warnings build~~ — checked 2026-11-17: build 14 built on the Mac with no
  warnings and runs on the iPhone Duo simulator.
- **T-B4, the exit test's laptop part** on the São Paulo 2026 race replay: in laptop posture,
  Race Engineer's console follows the top onboard, and dragging the Scrub Deck moves every feed
  to that moment.
- Race Engineer's top onboard: the main feed when it is an onboard, else My driver's, else the
  first onboard; the sound staying on the feed you were hearing; "Tap a car to pick an onboard"
  over the main feed with no onboard among the feeds; tapping the car ahead or behind (and a car
  on the mini map) making it the top onboard; the previous main feed coming back when you leave
  Race Engineer (⟳ or a fold change) without having changed anything.
- The readouts against the onboard picture (speed, gear, revs, throttle and brake), greying after
  5 s without data, and "—" for a channel F1 doesn't send; on a live session no readouts until
  live car data comes (build 15).
- **The active-aero light rule is provisional:** for 2026 the light shows (labelled "Aero") only
  if channel 45 changes in the car data, lit for any non-zero value. No 2026 data seen so far
  carries channel 45 (São Paulo 2026 has none, so no light there). Check it the first time a
  2026 session sends the channel.
- "The pit circle appears when the leader next crosses the line." shows only after a late join
  to a live session (up to a lap); it can't be seen on a replay.
- The Scrub Deck's fog: nothing past the picture before letting go of a drag; it fills in after
  the seek and as the race plays; with "Show the whole race" on, no fog. Dragging into the fog
  lands at an estimated lap (the video's time is spread evenly to its end).
- A marker tap landing 5 s before the event on the video (lights out, a pit stop, a band's
  start), after a −1 s / +1 s nudge too.
- Tapping a lap chart line and "Open onboard"; with one feed this adds a feed, and the Scrub
  Deck stays (it becomes the choice for the new feed count, unless it doesn't fit the screen).
- Whether the controls' bottom bar covers the console or the deck on the laptop's bottom screen,
  and the console's fit at 669 × 455 (and narrower).
- Qualifying and practice: the strip by time, with no lap chart.
- Tapping the car ahead or behind with the usual four feeds: it replaces the top onboard (the
  sound stays on the world feed). Closing the multiview from Race Engineer and opening it again,
  after a tap too: the world feed is the main feed with the sound, as before Race Engineer's
  swap; a preset saved or "make these the default" in Race Engineer keeps that order too. After a
  tap, leaving Race Engineer keeps the onboard as the main feed.
- A replay opened before lights out: the Scrub Deck is all fog until lights out (scrub past it
  with the timeline first); the pre-race part can't be reached from the deck.
- "Tap a car to pick an onboard" with only world, tracker and data feeds adds a feed, and Race
  Engineer stays for the new feed count.
- Smoothness late in a long race with the console or the deck open: both are now built off the
  main thread from the whole session so far (the test data has only 8 laps), and not again while
  paused. After a seek or a −1 s / +1 s, they catch up within half a second.
- VoiceOver on the Scrub Deck: the chart is one element (swipe up or down to move 30 s), and a
  highlighted driver's "Open onboard" button can be reached.

### v1.0-beta.3, build 13 — Duo data layouts and the tracker delay

- **Data layouts.** Once a session's timing has loaded, ⟳ offers each fold's data layout after
  its usual ones, remembered per posture and feed count like any other choice:
  - **Flat — Director's Desk:** the tower as a full-height column on the right, the main feed as
    large as fits beside it, and below it a row with up to two other feeds and the map. A fourth
    feed keeps playing out of sight.
  - **Book — Data screen:** the feeds on the left screen (one, two stacked, or a 2 × 2 grid), the
    map over the tower on the right. Nothing crosses the fold.
  - **Laptop — Race Engineer and Scrub Deck:** the main feed on the top screen, the bottom screen
    kept for the console or the deck, labelled "Race Engineer — next build" and "Scrub Deck — next
    build" until build 14. With one feed, Scrub Deck is now the default; beta.2's "Saved for
    beta.3" placeholder is gone. Without timing, the bottom half says "Loading timing…" or "No
    timing for this session" instead.
    The map and tower in these layouts are the same as the floating panels (tap a car, the Battle
    chip, −1 s / +1 s, turning the map); a floating panel the layout already shows hides while it
    does, and the Map button hides while the layout shows both. Layout changes and folds glide, as in beta.2. Without timing (loading, unavailable, or no
    timing for this session) a remembered data layout shows the fold's default instead, and comes
    back once the timing is there.
- **The tower fits its width:** narrower than its full set of columns (a resized panel, the
  Director's Desk column) it drops the interval, then the last lap (PIT then shows in the gap's
  place).
- **Tracker delay.** Settings › Multiview › "Tracker delay", in 0.5 s steps up to 20 s: the
  multiview keeps the TRACKER and DATA tiles that far behind the main feed. Made the main feed,
  TRACKER sets the pace and the others run level with it. It starts at 0 s until the lag has been
  measured.

### Untested — check later (build 13)

- ~~The zero-warnings build~~ — checked 2026-11-17 with build 14.
- **T-B3:** each fold's data layout on the São Paulo race replay — Director's Desk (flat, 1–4
  feeds), the book data screen (1–4 feeds), Race Engineer and Scrub Deck (laptop, 1–4 feeds) —
  and the glides between them and across folds, with the same views moving (no video restarts).
- The labelled placeholders on the laptop's bottom screen, and nothing drawn there on a screen
  too small for the deck.
- The map and tower in a layout: tapping a car or a row, the Battle chip, the header's controls
  fitting Director's Desk's 240 pt map slot, and the 200 pt tower column without the interval and
  last-lap columns.
- A floating panel hiding while the layout shows it, and coming back with a plain layout; the
  Map button gone while the layout shows both the map and the tower (Director's Desk, the book
  data screen) and back with any other layout.
- Laptop with one feed: "Loading timing…" in the bottom half while the timing loads, "No timing
  for this session" on a video without timing (a highlights video), and nothing there once the
  Scrub Deck takes over.
- An error over the multiview hides the layout's map and tower, as it hides the floating panels.
- A remembered data layout falling back to the fold's default on a video without timing, and
  coming back on a replay with timing.
- **The tracker delay default (T-B1):** still 0 s. Read how many seconds the TRACKER tile runs
  ahead of the world feed and set that as the default in the next build. Then check that with the
  delay set, TRACKER and DATA hold that far behind the world feed, with the main feed swapped
  (TRACKER as the main one: the others run level with it), after picture in picture, and on a
  live session.

### v1.0-beta.3, build 12 — tower, driver cards, tap a car

- **Timing tower.** The Map control's second panel is now the tower, twice a second at picture
  time: position, team colour, code, last lap (or PIT) in purple or green for pace, the gap
  ("Leader" in a race, "Fastest" otherwise), the interval and the tyre (a compound ring with its
  letter, and laps on the set). In qualifying the knockout zone is shaded and knocked-out cars
  are dimmed. Its header shows "Lap 23/71" in a race or the session clock otherwise, the track
  status, and the air and track temperature with a rain mark.
- **Battle.** In a race, when your driver (Settings › Multiview › My driver) is within 1.0 s of
  the car ahead or behind for two timing updates in a row, both rows glow and a "Battle" chip
  appears on the map's header; tapping it opens the rival's onboard. Off with no driver picked.
- **Driver cards** over every onboard, in multiview and in a single feed: position, number and
  surname in the team colour, the running lap clock (PIT in the pits), the lap time for 6 s
  after the line, three sector bars, the interval, and the speed in km/h or mph following the
  phone's region (hidden when its data is more than 5 s old). Long-press a card for "Hide card";
  a small button brings it back. On the map, a car on a flying lap in qualifying gets a yellow
  ring.
- **Tap a car** on the map or a row of the tower to open its onboard: in multiview it becomes
  the main feed if it is showing, else fills an empty spot, else replaces the least interesting
  onboard (never the main feed, the feed you hear, or the world feed, tracker or data); the new
  feeds are remembered as a swap's are. In a single feed the player switches to that onboard at
  the same moment. "No onboard for car 44 in this session." and "No free spot — change a feed in
  the editor." say when it can't.
- **Speed readouts** come from F1's car data, downloaded in the background once an onboard
  shows (byte ranges when F1 serves them), kept on the phone for 7 days, and paused on mobile
  data when "Speed readouts on mobile data" is off. For a session F1 hasn't closed yet, the
  download keeps asking for more every minute rather than stopping at what was there. Live
  broadcasts don't use it (their car data comes with live timing in a later build).

### Untested — check later (build 12)

- ~~The zero-warnings build~~ — checked 2026-11-17 with build 14.
- **T-B2:** tap a car on the map and on the tower; the card shows the lap time and the speed.
- Tap-a-car in multiview: a car already showing becomes the main feed; an empty spot fills; the
  least interesting onboard is replaced; the notices; the last-used feeds after it.
- Tap-a-car in a single feed: the onboard starts at the same moment as the feed before it.
- The card's long-press "Hide card" on a tile beside the tile's own press-and-hold drag; "Show
  card" afterwards; the card's size on a small tile and clear of the speaker button.
- The speed readout: units on a phone set to the US or UK region (mph) and elsewhere (km/h);
  hidden before the download reaches the picture and after a seek past it; the download pausing
  on mobile data with the switch off, and not fetched again after a seek back.
- The tower's columns fitting the panel's default width, the battle glow and chip during a race,
  and the knockout shading in qualifying.
- The yellow ring on a car's flying lap in qualifying (the trimmed fixtures stop before any).
- A replay watched soon after the session: the speed keeps coming as F1's car data grows, and the
  file isn't treated as complete until F1 marks the session finalised.
- The notices "Couldn't load this session's onboards…" (single feed, offline) and "Car N's onboard
  has stopped…" (multiview); cards only on the feeds the layout shows (e.g. closed, one tile).

### v1.0-beta.3, build 11 — data on replays

- **Track map on replays.** On a race, sprint, qualifying or practice replay, "Map" in the
  multiview controls (and beside Close in the single-feed player) shows the track map as a
  floating panel: every car in its team colour with its three-letter code, dimmed in the pits,
  the start/finish line, corner numbers, yellow sectors, and the outline in yellow under a safety
  car or VSC (red for a red flag), with a caption. It follows the picture: the stream's clock less
  7 s, with −1 s / +1 s on the panel and in Settings › Track map ("Reset to −7 s"). ⟲ ⟳ turn the
  map, remembered per circuit. Panels move by their header, resize from the corner or with a
  pinch, and remember their place per fold. The tower panel is a placeholder until build 12.
- **Timeline marks** under the multiview scrubber: lights out (session start outside races) and
  the chequered flag, plus safety car, VSC and red flag periods only as far as you've watched
  (all of them with "Show the whole race").
- Shows, highlights and press conferences get no data panels ("No timing for this session").
- Settings › Track map also has "Show the whole race on the Scrub Deck" (it also shows every
  flag period on the timeline) and "Speed readouts on mobile data" (used from a later build).

### Untested — check later (build 11)

- The map moving with the São Paulo replay within about a second (the zero-warnings build was
  checked 2026-11-17 with build 14);
  −1 s / +1 s; how far the TRACKER tile runs ahead of the world feed (owner check T-B1).
- The archive accepting the F1 TV token from the app; the retry line when offline.
- Dragging, resizing and pinching the panels, and their places per fold; AVKit's own controls
  in the single-feed player with the panels off and on.
- The timeline marks' positions against the scrubber's track.

## v1.0-beta.2 — Multiview and fold (2026-11-14)

- **Multiview.** On a session with two or more feeds, Premium accounts get a "Watch multiview"
  button: four feeds play at once, in step, from one F1 TV request. Other accounts see
  "Multiview needs F1 TV Premium".
- **Fit to the screen for every fold.** Flat, half-open like a book, half-open like a laptop and
  closed each get their own layouts for one to four feeds, using as much of the screen as the
  16:9 picture allows and keeping feeds out of the fold unless you pick the layout that spans it. "Switch layout" (⟳) goes through the
  other layouts for that fold and feed count, including one feed per screen when half-open, and
  remembers your choice. Folding and unfolding glides the feeds to their new places without
  restarting them. Closed, you swipe left or right to change the feed.
- **Arrange by hand.** Tap a small feed to swap it with the big one (tap again to swap back), or
  press, hold and drag a feed onto another to trade places.
- **Sound from any feed.** Each feed has a speaker button; the sound and the red SOUND badge move
  to that feed without moving it.
- **Choosing feeds.** The default four are the world feed, your driver's onboard, the tracker and
  the data feed. A "Pick your driver" sheet asks once after signing in (Premium accounts), and
  Settings › Multiview › My driver changes it. The feeds editor changes any spot, clears all,
  resets to default, and saves up to 8 named presets of feeds and layouts. The last feeds you
  used come back next time.
- **Fewer than four feeds.** When there are fewer than four (a feed removed, a remembered feed
  missing from this session, or a session with fewer feeds), the app asks once whether to keep
  four spots or fit the rest to the screen, and remembers the answer (Settings › Multiview › When a feed is missing).
- **Controls.** Play and pause, one timeline for every feed, speed from 0.5× to 2× (kept between
  videos; catching up to live goes back to 1× for that video), commentary language or Track FX for the feed with the sound, and LIVE during live
  sessions. They fade after a few seconds; tap "•••" or the space around the feeds to bring them
  back.
- **When the phone can't keep up,** the other feeds pause with "Paused to keep the main feed
  smooth" and come back in step. A speed that was too much is remembered while the app is open.
- **Picture in picture** for multiview (the feed you're listening to) and for a single feed.
- **Resume** reopens multiview at the same moment; its banner reads "Multiview · …".
- **Live sessions** ask "From the start" or "Watch live" before playing, and "From the start"
  starts at the start (Android 0.97–0.98).
- The multiview request identifies as the Android web player, which is how F1 TV returns every
  feed at once.
- The hidden test screen from beta.1 is removed.

### Untested — check later

Built and reviewed, but not yet tried by the owner:

- Builds 5 to 10 (controls, picture in picture, resume and live start, clean-up, final fixes):
  the simulator check for each (build 9 compiled on the Mac; build 10 only clears its one
  warning).
- Picture in picture: leaving the app, coming back by the window and by the app icon, the
  window's close button, and another app taking over picture in picture.
- Resume of a multiview session after closing the app, and the banner showing the right moment
  after a single feed's picture in picture is closed.
- Picture in picture for a single feed, started from the player's button (the player hides, the
  window brings it back), and "Watch multiview" pressed while that window is open.
- Picture in picture when the feed with the sound is hidden (closed phone, across the fold, one
  feed per screen).
- The commentary language menu and the timeline scrubber in multiview.
- Expired links: after a long pause (past the stream links' expiry), a swap or preset asks F1 TV
  once for fresh links and carries on. If it doesn't, the feed shows "This feed stopped" or
  multiview ends with an error; closing and resuming recovers.
- Speed kept between videos; a speed that struggled being remembered; the note it shows.
- The feeds editor's preset row (the menu and the tap sharing one row).
- VoiceOver on the feeds.
- Live-only: LIVE, the drop back to 1× at the live edge, "From the start" / "Watch live", and the
  multiview layouts on a live race (next live check: Las Vegas, Nov 19–22).
- The beta.2 exit test: four São Paulo feeds for 10 minutes without stalling, and every fold
  keeping the same feeds in step at the same moment.
- On the real iPhone Duo (beta.7): everything above on the hardware.

## v1.0-beta.1 — Foundation (2026-11-13)

- Approved roadmap to v1.0: seven betas, one release candidate, then launch.
- App named Apex DuoView: an iPhone app for watching F1 TV, built around the iPhone Duo's fold.
- Sign in with your F1 TV account on F1's own page, or paste a sign-in token instead. The app
  remembers it on your phone. If it expires you see a message with a Sign in button, and if F1 TV
  can't be reached when the app opens you can try again.
- Three rooms:
  - Race Weekend: live and upcoming sessions, the weekend's schedule and a Continue watching
    banner.
  - Paddock: rows of F1 TV's featured and recent content.
  - Archive: browse by season and race weekend, back to 1981.
- Open any session to see its feeds, including every onboard, and play one.
- The player plays one feed full screen, with a choice of commentary language or race sound
  without commentary (Track FX), and audio that keeps going when the screen is off. Picture in
  picture comes in a later beta.
- Bookmarks and resume: the app remembers where you stopped in each session, and picks up there
  when you reopen it, even after the app was closed.
- If your F1 TV account has no video plan, the app tells you so after sign-in.
- Settings shows the app version, for example "Apex DuoView v1.0-beta.1 (build N)".
- A fold adapter that reads the phone's hinge, with a readout in Settings and a simulated fold
  for testing without the hardware. The first thing that follows the fold: when the phone is
  half-open like a book, Settings sits on the right-hand screen instead of the left, and glides
  to the middle when you open the phone flat and back when you fold it again.
- A dark style with near-black backgrounds, silver text and racing red, and a new app icon,
  also shown on the launch screen, the sign-in screen and in About.
- A hidden test screen that checks how well two feeds stay in step, for the multiview work
  planned for later betas.
- DuoCore logic library: F1 TV request building, sign-in exchange and cookie decoding, resume
  bookmarks, watch history and the resume decision, with tests that run on every push.
- Throwaway stream check confirming F1 TV serves iPhone-playable streams for replays, with a
  live-session mode, a live timing recorder and fixture recording.

Known limits: no multiview yet, the dark style only, and live sessions are not yet verified.
