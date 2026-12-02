# Beta.6 — decisions made while building, and what was left for later

Kept from the build ledger (2026-12-01 and 2026-12-02), the plan check before the first task, the three-area final review and its re-review, so nothing decided on the owner's behalf is lost. Each line says what was decided and what it costs if it is wrong. The owner's instruction that started it ("finish building everything, test once at the end", 2026-12-01) and the later one to release each beta before testing are in `docs/roadmap.md`. The choices taken from the decision pages are in `docs/superpowers/notes/2026-12-01-beta5-beta6-adopted-choices.md`. The spec is `docs/superpowers/specs/2026-11-20-beta6-between-races-design.md`, the plan `docs/superpowers/plans/2026-12-01-beta6-between-races.md`.

## The plan's departures from the spec

Each stands, with its reason and its cost if wrong. The plan check (F28 below) ruled on every one.

- **No owner checks before the end.** The owner tests betas 5, 6 and 7 once, after all three are built (owner, 2026-12-01). The standing pose (T-S) is settled by the adopted Q3: the phone stands like a book, the inner screen facing the room. T-I, T-B, T-C6 and T-D are not tasks; what they would check is on the CHANGELOG's combined "Untested — check later (all of beta.6)" list: a Dynamic Island on which screen (O1), the outer screen staying on when closed (O2), Apple's limits (O5), background updates (O6), the vote page's sign-in (O8), the live TV delay (O9) — cost if wrong: rework after the test round, and the board moves to the outer screen if the standing phone shows that one.
- **The widget extension is checked by being droppable,** because the spec's "checked by the owner's build before anything else depends on them" cannot happen. Nothing after the extension's three commits edits their files or uses their types; the Island's app side compiles and runs without the extension; the CHANGELOG gives the revert recipe by commit title — cost if wrong: if the Mac build fails on it, the three "Widgets extension:" commits are reverted, the Island stays idle and there is no widget until it is fixed.
- **The App Group is derived, not set in `Signing.local.xcconfig`,** because that file is never touched. Both targets compute the same string from the bundle identifier the owner already sets: `group.<app id>.widgets`, and the extension's identifier `<app id>.widgets`. Nothing is written down — cost if wrong: if signing refuses the group (a free personal team may), only the App Group commit is reverted and the widget reads "Open Apex DuoView to load the calendar".
- **The reminder title follows the chosen lead:** "{Session} starts in {n} minutes", because the spec gives both "starts in 15 minutes" (Android's fixed lead) and a choice of 5, 15, 30 or 60 minutes — cost if wrong: none.
- **The lamp's circuit outline comes from F1DB only:** the drawing of the F1DB race within 3 days of the weekend, else none. MultiViewer's outlines are cached by circuit key, and an upcoming weekend is assumed to have none (O4) — cost if wrong: no outline on a new circuit until the race history is refreshed.
- **The Atlas's fallbacks:** with the race history missing or unreadable, "Races by Grand Prix" (the spec's); Q9's "list by country if the licence doesn't allow bundling" cannot happen (F1DB is CC BY 4.0), so a circuit with no drawing is a text row in its country instead — cost if wrong: none.
- **The Atlas's "Then and Now"** reads the spec's "when a current session at that circuit exists" as "the nearest newer race at the circuit that F1 TV has", once every newer season there has been looked up (F18). A tap makes the row's race the circuit's classic pick and opens the newer race's page — cost if wrong: the comparison is with a newer race rather than this weekend's.
- **The recap needs a close after the flag:** it plays when the phone goes from open to closed after the picture has passed the flag (races, sprints, and qualifying after Q3's flag; no practice). Closing before the flag, or watching the flag on the outer screen, plays none (F13) — cost if wrong: someone who watches on the outer screen, closed from before the flag, gets no recap (a second trigger, "closed and the flag passed", is the cheap change).
- **The Live Activity is asked for while the app is in front,** not "when you leave", because iOS starts one only from the foreground. It is asked for when a session with timing starts playing, or the app comes back to it, and the system shows it as soon as you leave — cost if wrong: none expected.
- **The single-feed player also gets the board, the recap, the Island and the vote note,** where the spec names only the player and multiview controls for the board and is silent on the rest — cost if wrong: more places to check on the phone.
- **The Calendar's past seasons:** from 2018 the season's weekends by month, with no "Upcoming"; before 2018 the season's videos, as the season pages show them (the spec's controller's call) — cost if wrong: none.
- **Up next's "Next race weekend · {dates}"** writes the dates as Android does, "Nov 20 to Nov 22" — cost if wrong: none.
- **A tapped reminder opens the Calendar on that weekend** (or the session's page if it is live): the spec says both "opens the app on that weekend" and, in the exit test, "opens the Calendar" — cost if wrong: none.
- **The Island refreshes every 30 s while the picture moves** (F1), though the spec says "only on a change, at most every 2 s". "Paused" needs a stale date, and a stale date needs refreshing; the 2 s limit and the change-only rule for content stand — cost if wrong: one extra update every 30 s against Apple's budget (O5).
- **A weekend's month and dates are its UTC date** (F9), though the spec's test line asks for "grouping across time zones". F1 TV's weekend dates are date-only values in UTC; the session times still follow the phone's zone. Build 34 made one date text for the Calendar, the Archive and Up next — cost if wrong: none (the dates match F1's).

## Before the first task

- Ruling: no stop for a person (owner, 2026-12-01: build everything, test once at the end) — cost if wrong: rework after testing.
- Ruling: beta.6's DuoCore tasks start while beta.5's app tasks run, because their files are disjoint and beta.5's race history was already on main — cost if wrong: a cherry-pick conflict.
- Ruling: the plan check found 28 problems (F1 to F28). Every proposed ruling is adopted as written, including F1, F9 and F18, which differ from the spec's text: each fixes a real misbehaviour the spec didn't foresee — cost if wrong: small reworks after testing.
- Ruling: Tasks 1 and 4 run side by side, then 2, then 3; the app tasks (builds 28 to 33) start only after beta.5's build 27 is on main, one at a time — cost if wrong: a slower build.

The 28 fixes, one line each:

- Ruling (F1): the Island's throttle refreshes an unchanged state every 30 s while the picture moves, and pushes once with "Paused" when it stops; otherwise "Paused" would show for part of every lap — cost if wrong: one update every 30 s.
- Ruling (F2): the Island's decisions live in one tested DuoCore value (`IslandTicker`): the last reading for the alert rule, a held alert beside a held state, and the keep-alive, so a red flag on a throttled tick still alerts — cost if wrong: none seen.
- Ruling (F3): the calendar service keeps a list of refresh handlers, so the reminders and the widget's writer both run — cost if wrong: one of them silently never runs.
- Ruling (F4): the TV delay is measured only off a player's picture from a real program date, never off the board's own clock (which would give the delay back) — cost if wrong: a measured delay equal to the one you set.
- Ruling (F5): no existing test file is moved or edited; the new tests use the existing long-race loader and their own private helpers — cost if wrong: none.
- Ruling (F6): the board's flag tests first require a non-empty list and take the red periods from the fixture's own race-control lines; synthetic tests cover safety car, VSC and red beating chequered — cost if wrong: weaker tests.
- Ruling (F7): the recap gets tests that can fail: a fastest-lap card from an event, a story with a safety car, VSC and red flag, qualifying using only Q3's flag, and a once-per-session sequence — cost if wrong: weaker tests.
- Ruling (F8): the session's flag uses the start when known, else the first "Finished", so a live join after the start still gets the recap, the Island's end and Driver of the Day's after-the-flag note — cost if wrong: none seen.
- Ruling (F9): a weekend's month is its UTC date; session days follow the zone — cost if wrong: none (see the departures).
- Ruling (F10): the year-turn rule is in DuoCore: in January with this year's calendar empty, last season and this one are asked for — cost if wrong: a blank Calendar in January.
- Ruling (F11): the reminder service is observable with its permission status, and every change in the sheet or Settings re-plans at once — cost if wrong: "off" waiting for the next refresh.
- Ruling (F12): the board's controller and the Atlas get the race history when its load finishes, not at start — cost if wrong: no lamp outline and "Races by Grand Prix" for the whole run.
- Ruling (F13): the recap's gate is the close after the flag; outer-screen watchers get none (see the departures).
- Ruling (F14): a missing start or finish drops the places line and keeps the stops and best lap; qualifying's story ends at its session flag; the Island's state is empty without a tower — cost if wrong: none.
- Ruling (F15): `favourite` is a racing number; each app controller converts the driver's name once per session — cost if wrong: no driver row.
- Ruling (F16): Up next's tests use made-up catalogue items only — cost if wrong: none.
- Ruling (F17): an unused dependency removed, a sketch fixed, a negative "no Then and Now" test added — cost if wrong: none.
- Ruling (F18): the Atlas's "Then and Now" rule is the nearest newer race with a video (see the departures).
- Ruling (F19): the extension compiles two app files (`FlagRingAttributes.swift` and `WidgetShare.swift`), both kept free of app-only types — cost if wrong: an extension compile error.
- Ruling (F20): the extension's first commit holds the Live Activity only, so each commit builds; the recipe drops the App Group alone if only it fails — cost if wrong: a working Flag Ring thrown away.
- Ruling (F21): the widget's timeline dates are DuoCore's and tested — cost if wrong: none.
- Ruling (F22): the app's entitlements file is excluded from its sources; no "set the identifier by hand" fallback, so no identifier is ever written into the project — cost if wrong: none.
- Ruling (F23): the Island runs only when the app holds the widget extension; Settings hides the Dynamic Island section otherwise — cost if wrong: a dead switch if the check misses the extension (on the untested list).
- Ruling (F24): the Island's ticker owns its lifecycle (idle, running, ended), with tests for a refused request, no retry without a new foreground stay, and the setting going off — cost if wrong: weaker tests.
- Ruling (F25): one reminders control for the sheet and Settings; one time-format builder; one "after the flag" constant — cost if wrong: copies drifting apart.
- Ruling (F26): file lists corrected; the board over a player hides the recap and the vote note by design (on the untested list) — cost if wrong: none.
- Ruling (F27): each app task starts only after beta.5's build 27 is on main, and the Atlas only once the classic pick exists — cost if wrong: a wait.
- Ruling (F28): every departure from the spec is ruled (see above) — cost if wrong: none.

## While building tasks 1 to 11

- Ruling: the widget's entries also hold each session's start plus 2 h, so it leaves "Live now" when a session ends — cost if wrong: one extra widget refresh per session.
- Ruling: Up next writes a weekend's dates in UTC, as F9, and session times in the phone's zone — cost if wrong: none (the dates match F1's).
- Ruling: the Atlas's "since 1981" is written in, Driver of the Day counts the lap in progress in its 6 laps, and its Grand Prix is a race session not named "Sprint" — cost if wrong: small copy or logic tweaks.
- Ruling: the board's red ends at the next green light (as the track flags do), not at "TRACK CLEAR", because the session is still stopped then and the board must agree with the map's banner — cost if wrong: the red lingers until the green light.
- Ruling: the chequered flag's lap is fixed at the source: the larger of F1's total laps at the flag and the lap count at the flag, for every user of it — cost if wrong: a lap number one higher than F1's total somewhere.
- Ruling: the Island's change key holds the car number, as the ring shows the leader's number — cost if wrong: more updates, still limited by the 2 s rule.
- Ruling: **the Kitchen Board over a player is an overlay inside the player's cover, not a nested full-screen cover** (departs from the brief and F26's wording; F26's intent, that the board hides what is under it, holds). A nested cover would make the player disappear and close Then and Now, Mirror Lap and the panels under it — cost if wrong: an overlay may not hide the status bar as a cover does.
- Ruling: **a measured TV delay under 5 s is ignored** (the start falls back to 30 s): a near-zero measurement is clock skew, and timing ahead of the TV is the spoiler the board exists to avoid. A delay you set is never ignored — cost if wrong: a real delay under 5 s must be set by hand.
- Ruling: the board's fix round also takes picture in picture coming back over the lamp, the brightness probe reading again, the board by itself letting go of its timing in the background, and the lamp ticking once a second — cost if wrong: a small rework.
- Ruling: the spec's words "Atlas" and "Races by Grand Prix" win over the invented "Archive Atlas" and "By Grand Prix", with their two test lines — cost if wrong: none.
- Ruling: **the Atlas's newest season is tap-only:** the newest season in the app's race history shows a race's result only on a tap of that row, even with "Show results" on (a safe-direction departure from the spec's plain switch). With the bundled data that is 2026, which stays tap-only until the data is refreshed — cost if wrong: one extra tap per race of that season.
- Ruling: a seek on the Island resets its throttle and pushes the new moment at once, from every loop step; an earlier picture time counts as a seek too — cost if wrong: an extra update per seek (Apple's budget).
- Ruling: **the Island ends on a seek to a moment with no timing:** with no tower there, the activity ends, and a new one is asked for only from the front once there is timing to show. Ending is the only true thing to show — cost if wrong: the Island disappears until the app is opened again.
- Ruling: an activity the viewer dismissed or iOS ended gets no successor until the app has been in the background and back; the timing reader turns on as soon as the Island is wanted — cost if wrong: no Island for the rest of that foreground stay.
- Ruling: the countdown's rules (the face at a moment and the one-day lead) went into a DuoCore commit of their own, tested, before the three droppable extension commits, which were rebuilt on top of it while still unpushed, so each droppable commit stands alone — cost if wrong: none outside the working copy.
- Ruling: the weekend line comes off the Lock Screen's Live Activity, because the spec's list binds — cost if wrong: none.
- Ruling: **a saved list that is all over shows "Open Apex DuoView to load the calendar"** on the widget, as one with nothing saved does (pinned by a test, left by the final review: honest) — cost if wrong: the widget asks you to open the app after a weekend's last session until the app reads the calendar again.
- Ruling: the recap's fix round takes a closed player resetting the gate and posture, the guard reading the seek count, a pause you made surviving a banner, adopting and marking only with a mounted overlay, and the card timer keyed on the card and the pause; the 0.85 dim stays for the phone — cost if wrong: one opacity change after the phone test.
- Ruling: **the recap's gate is once per session:** a session's recap, keyed by its timing path, is marked shown only once its cards are in front with a player on screen; the last 50 sessions are remembered. Debug's "Play the recap now" doesn't use it up — cost if wrong: a recap you missed under the board or in the background isn't offered again once marked.
- Ruling: Driver of the Day's note is offered and marked seen only where it can be seen (the app in front, not in picture in picture, nothing over the player); with the next-live prompt it sits under the prompt, since the prompt comes in the same window — cost if wrong: a small rework.
- Ruling: the setting is the spec's "Driver of the Day reminder", not the brief's word — cost if wrong: none.
- Ruling: **every Up next tile that isn't live shows only the session's name or F1 TV's kind of video and the weekend, on a plain block,** never F1 TV's own title or picture (over-broad, but no existing tile was spoiler-safe) — cost if wrong: a bare-looking row.

## The final review and build 34

- Ruling: build 34's work list takes the one compile break (the Kitchen Board's view lacked `import F1TV`), the two Important findings (the season year from the phone's calendar; the lamp never asking the calendar again), 22 minor and triage fixes and the docs; the rows marked "leave" stay parked — cost if wrong: a later tidy-up.
- Ruling: one fix agent does the whole round, then one scoped re-review checks it — cost if wrong: something missed until the Mac build.
- Ruling: the season's year is read as Gregorian everywhere (Race Weekend's weekend, the Archive's seasons, "Pick your driver"), as the Calendar already did — cost if wrong: none (a phone on the Buddhist or Japanese calendar asked F1 TV for season 2569 or 8).
- Ruling: the lamp asks the calendar again each minute until a first read succeeds, then every 15 minutes while it has nothing to count to; "Next season's calendar isn't on F1 TV yet" only when the calendar lists no session at all — cost if wrong: a spinner for up to 15 minutes mid-season (parked below).
- Ruling: a seek drops the recap's cards, the Driver of the Day note and the board's flag colour at once, with no fade or slide — cost if wrong: none.
- Ruling: **DetailView shows a plain page for unfinished sessions of this season:** a race or session of this season that isn't live and that you haven't finished shows Up next's plain title ("Race · 2026 São Paulo Grand Prix") on a plain block, never F1 TV's title and picture. Live videos, ones you finished and other seasons' show as before; highlights and shows of this season still show F1 TV's own (accepted: widening it is the owner's call) — cost if wrong: a highlights page can name a winner.
- Ruling: a show ("Show" as a word of its title or kind) is never a weekend's session, and "Only qualifying, sprints and races" is an exact match of F1 TV's session names (Race, Qualifying, Sprint, Sprint Race, Sprint Qualifying, Sprint Shootout), as the whole title or after its last " - " — cost if wrong: a session F1 TV names otherwise gets no reminder (on the untested list for a sprint weekend).
- Ruling: Up next's "Before the {Weekend}" leaves out, while the weekend runs, videos from after one of its sessions (dated at or after the first session that started, or a "Post-…", highlights or "… in 30" video): a heuristic with a test — cost if wrong: a wrong reason on a plain tile.
- Ruling: one calendar read at a cold start (a refresh within 30 s of a successful one is skipped; pull to refresh and "Try again" always read); a tapped reminder opens the Calendar after about 3 s if "live now" hasn't answered; signing out, or a refused sign-in, closes the board by itself or the lamp — cost if wrong: small.
- Ruling: Up next's refreshes never overlap (one asked for during a run makes one more run after it), and a player closing refreshes it only when no player shows or plays in picture in picture — cost if wrong: two reads in a row at a cold start, as ruled.
- Ruling: the recap counts the same covers as the vote note (the Kitchen Board, F1's vote page, the Prediction Pad, Then and Now's sheet, the multiview's feeds editor and "fewer feeds" question, picture in picture hiding the player), and Mirror Lap's and the Gap page's pickers count as covers for both — cost if wrong: a recap or note held back while a picker is up.
- Ruling (the re-review's one Important finding, fixed by the controller in two lines): **a cover counts as the app not being in front.** The first fix stopped stepping the recap's gate under a cover, so a phone closed under a cover before the flag played the recap when the cover went after it. Now the gate is stepped as usual and a close under a cover is held as "not in front": a close after the flag waits (up to 30 minutes) and plays once the cover goes with the phone still closed; a phone closed before the flag, under a cover or not, gets no recap — cost if wrong: none seen (both sequences read against the gate).
- Ruling: the re-review's other notes on the fix agent's concerns are accepted as built: the plain page covers sessions only; the "Before the…" heuristic; a refresh that outlives Race Weekend completes; the Atlas's open check is on the untested list; both players have a seek count; the Archive's rows share the Calendar's row; the lamp's spinner always ends — cost if wrong: small reworks after testing.

## Numbers this build fixed

As built. Where a number moved from the plan's Global Constraints, the line says so.

- Calendar: a weekend is under way from its start (00:00 UTC on its first day, Thursday evening in the Americas) until its end plus one day; the focus weekend is the one under way, else the next to start. A refresh within 30 s of a successful one is skipped (build 34; pull to refresh and "Try again" always read).
- Reminders: off by default, "Only qualifying, sprints and races" off by default; 5, 15 (default), 30 or 60 minutes early; the weekend under way and the next one; kept only if the reminder time is still ahead; at most 60 pending at once, the soonest (under iOS's 64, with room for the test reminder; not in the plan); the test reminder 60 s after it is asked for; a tapped reminder waits about 3 s for "live now" before the Calendar opens (build 34). "Main" moved from the plan's "contains Race, Qualifying or Sprint" to an exact match of six names (build 34).
- Countdown: "{d} d {h} h" from a day; "H:MM:SS" under a day; five red lights, none above 5:00, then one more each minute, all out and "Live now" at the start; "Pretend the next session is in 6 minutes" is 360 s ahead. The lamp keeps the screen on until 10 minutes after the start, ticks once a second, and asks the calendar again after 60 s (never read) or 15 minutes (read, nothing to count to) (build 34).
- Widget: the day and time until a day before the start, the system's countdown in the last day, "Live now" for 2 h from the start (Task 1 ruling); the saved list keeps a session for 3 h after its start.
- Kitchen Board: P1 to P10, then your driver's row if lower; yellow `#FFD60A` for yellow, safety car and VSC, red `#FF3B30` for a red flag, dark type on both, black otherwise; the red lasts until the next green light; dims and lets the screen sleep 10 minutes (600,000 ms of picture time) after the session's flag; controls show for 4 s on a tap; buttons at least 44 pt high.
- "Match my TV": the saved delay, else the measured one, else 30 s; steps −5, −1, +1, +5 s; 0 to 600 s; measured every minute while a live video plays at the live edge, from a player's real program date only (F4); a measured delay under 5 s is ignored (not in the plan).
- Recap: six cards of 10 s; once per session, the last 50 sessions remembered; waits for the outer screen up to 30 minutes; the guard runs every 250 ms while the cards show and judges picture time about a second after a seek; the cards sit on a 0.85 black.
- Island: a change at most every 2 s; a refresh every 30 s while the picture moves (F1, not in the plan's "only on a change"); each update goes stale after 60 s ("Paused"); alerts only on a step into a red flag or a safety car (not a VSC) with picture time moved forward 0 to 10 s; ends 10 minutes of picture time after the flag, when the player closes or the setting goes off; the loop checks for a seek every 250 ms.
- Driver of the Day: a live Grand Prix only (not a sprint); offered at 6 laps to go or fewer (the lap in progress counted), or within 15 minutes after the flag once the picture has reached it; once per race; checked every 5 s while a player shows, every 250 ms while the note shows, and about a second after a seek.
- Up next: at most 7 picks; "In case you missed it" under 2 days; build-up within 7 days of the next weekend; a saved place under 3 days old; the archive pick by days since 1970, a different one each day.
- Atlas: races since 1981 up to today, newest first; F1 TV's season lists asked for at most four at a time, only while an Atlas screen shows, and kept for the app's run (shared with Then and Now).
- Screens: the inner screen 951 × 669 pt flat, the fold at x 456–496; the outer screen 466 × 678 pt; nothing crosses the fold; tap targets at least 44 pt.

## Words this build adds where the spec has none

Every "Words this build adds" line of builds 28 to 34, and the plan's own list. Build 34's reword pass was allowed to change them; the review asked for none, so all stand.

- From the plan: the test reminder's made-up session "Test session" and weekend "Apex DuoView"; "1 race since 1981" and "1 stop" (singulars); alerts without a lap, "Red flag" and "Safety car"; the ring's labels "SC" and "VSC"; the qualifying recap's first card, "Top ten"; the Dynamic Island section's footer, "Race data only: flag, lap and positions. It shows on the Lock Screen."; the widget with nothing saved, "Open Apex DuoView to load the calendar"; the widget between seasons, the spec's "Next season's calendar isn't on F1 TV yet".
- Build 28: "Season" (the Calendar's season picker, read by VoiceOver; the menu shows the year).
- Build 29: the steps "−5", "−1", "+1", "+5"; the board's "P1 VER" for the leader and "P4 NOR  +3.2" for your driver. Reused: the lamp's pretend session with nothing listed reuses the test reminder's "Test session" and "Apex DuoView"; the board's VoiceOver action reuses the players' "Show controls" and "Hide controls".
- Build 30: "Try again", the spoken label of a race's ⟳ when its season's look-up failed (the words Then and Now's list and the app's load errors already use). "Show result" and the credit line "Race history: F1DB, CC BY 4.0" are Then and Now's. DuoCore's "Archive Atlas" and "By Grand Prix" became the spec's "Atlas" and "Races by Grand Prix".
- Build 31: the countdown's line on the Lock Screen, "Next: {Session} · " and the day and time, the countdown or "Live now" (the form of Up next's "Next: {Session} · {time}").
- Build 32: the compact lap "L{n}" on the fastest-lap card and under the story strip's marks; the story strip's "SC" and "VSC" (the Flag Ring's labels); its VoiceOver labels "Lights out", "Safety car", "Virtual safety car", "Red flag" and "Chequered flag" (the timeline's words), with " · L{n}".
- Build 33: none. Up next's plain tiles join a session's name ("Practice 2", "Race") or F1 TV's kind of video with the weekend, as "{session or kind} · {season} {weekend}".
- Build 34: none. A video's plain page uses Up next's plain title; "Round {n}" in the shared weekend row is the rows' own.

## Parked for later

Marked "leave" by the final review (A for home, Calendar, Atlas, Up next and the vote; B for the board, lamp, recap, Island, widgets, players and timing; C for wiring, settings, docs and privacy), or noted by the re-review as out of its scope. None blocks the beta.

Noted by the re-review

- The single-feed player in picture in picture doesn't report its posture: with the phone closed during picture in picture before the flag, coming back to the player after the flag can play the recap with no close after the flag (from build 32) — cost: one unasked-for recap.
- A saved place's page ("Continue watching") for a half-watched race of this season shows F1 TV's title and picture (it has no timing reference); in January, last season's final race is no longer "this season", so its page does too — cost: a possible spoiler on those pages.
- The lamp can show a spinner for up to 15 minutes mid-season, and about 75 minutes after a season's last session, because its re-ask counts from the last ask and the saved list keeps a session for 3 h — cost: a spinner; asking at once when the last session runs out is the optional fix.
- The pickers' cover count relies on each picker's appearing and disappearing being paired; if SwiftUI dropped one without the other, that multiview offers no note and plays no recap until it closes (on the untested list) — cost: a missing note or recap in that multiview.
- The test for a weekend's UTC date cannot fail for the old Archive bug, whose formatter is gone; it pins the text DuoCore owns — cost: none.
- A cover that arrives in the moment between the recap's gate saying yes and the cards being shown still uses up that close — cost: one missed recap, rarely.

Left as it is by the final review

- Calendar and reminders: the zone's short name may read "GMT+9" rather than "JST" (the platform chooses); the unused singular "1 minute".
- Up next: a pick carries the whole catalogue item (needed for the route; the tiles are plain); the next weekend's subtitle times only live events (a session still to start always is one); the archive pick is skipped on a day it is already used (one fewer tile that day); two picks whose tiles would read the same come once.
- Driver of the Day: the app's player notice is pushed down while the note shows (moving it would put it over the note on the outer screen).
- Kitchen Board: "CHEQUERED" shows between qualifying parts (F1's own status; on the untested list); the qualifying fixture has no timing data (test data only); from the lamp to the board, the first guard tick can be up to 1 s late (cosmetic).
- Island: its timing checks may lag one 250 ms step (safe direction: nothing shown); a moment with no state ends the activity (ruled); a push the controller's guard drops leaves the Lock Screen on an earlier moment until the next change or the 30 s refresh, never a later one; an app that is killed leaves its activity until the next launch, reading "Paused" after 60 s.
- Recap: the card timer restarts after a seek (rare, and errs towards more time); the 0.85 dim over the podium video is checked on the phone.
- The one commit with a co-author line that isn't the owner's is already on public main; rewriting history is worse.

The way the work was organised (the waves, the review rounds) is not listed beyond the rulings above; it changed no behaviour.
