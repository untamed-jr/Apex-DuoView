# Beta.7 — decisions made while building, and what was left for later

Kept from the build ledger (2026-12-01 and 2026-12-02), the plan check before the first task, the three-area final review and its re-review, so nothing decided on the owner's behalf is lost. Each line says what was decided and what it costs if it is wrong. The owner's instruction that started it ("finish building everything, test once at the end", 2026-12-01) and the later one to release each beta before testing are in `docs/roadmap.md`. The spec is `docs/superpowers/specs/2026-12-01-beta7-real-device-design.md`, which already marks each of its own choices as a **(controller's call)** with its cost; the plan is `docs/superpowers/plans/2026-12-01-beta7-real-device.md`. What the owner decides in the test round goes in `docs/superpowers/notes/2026-12-02-beta7-keep-or-drop.md`.

## The plan's departures from the spec

Each stands, with its reason and its cost if wrong.

- **No owner checks before the end.** The owner tests betas 4 to 7 once, after all of them are built (owner, 2026-12-01). T-B, T-S, T-M and T-E are not tasks; what they would check, with the open items O1 to O10, is on the CHANGELOG's combined "Untested — check later (all of beta.7)" list and in `docs/testing/beta7-test-checklist.html` — cost if wrong: rework after the test round.
- **The "More" pages carry the Debug helpers, and one more than the spec names:** E25's "Pretend the phone is warm" feeds the heat guard "serious" for 3 minutes, because the simulator has no heat — cost if wrong: one Debug button to remove.
- **The hinge dial is idle above four feeds,** because its stops are four-feed layouts; so it never fights E25's wide layouts. The spec is silent — cost if wrong: no dial with five to nine feeds.
- **The tent's "not offered" line** comes after one multiview shown for at least 60 s in book or laptop with the switch on and no outer scene connected (the spec says "after one multiview without it"), and one connection clears it for good — cost if wrong: one number, or a TV or AirPlay display clearing it (on the untested list).
- **Watch This Corner's Stop puts the order back only if nothing else moved the slots** (a feed edit, a swap by hand, a layout that places onboards); otherwise Stop just ends the cuts — cost if wrong: the tiles stay as the cuts left them after an edit.
- **Rule 4 reworded (F12):** shared code may name an experiment's types only on one-line hooks marked `// <tag> hook` (`// E25 hook`, `// E12 hook`, `// EKB hook`), each guarded by the switch, plus E26's one block between `// MARK: E26 hook` and `// MARK: E26 end`. Removing an experiment is its folder plus its marked lines. The spec's "no shared code uses its types" could not hold, since the multiview must host the experiments' views — cost if wrong: a reword. The spec's recipe was corrected in build 42 to grep these marks; the plan's Global Constraints line was corrected after it.

## Before the first task

- Ruling: no stop for a person (owner, 2026-12-01: build everything, test once at the end) — cost if wrong: rework after testing.
- Ruling: beta.7's DuoCore tasks (1 to 4) run beside beta.5's and beta.6's app work, because their DuoCore files are disjoint; Task 1 first, then 2, 3 and 4 side by side, since each reads the switchboard — cost if wrong: a cherry-pick conflict.
- Ruling: the app tasks (builds 35 to 41) start only once beta.6's build 34 is on main, one at a time — cost if wrong: a slower build.
- Ruling: the plan check found 24 problems (F1 to F24). Every proposed ruling is adopted as written, with the decisions on F2, F4, F12, F22, F23 and F24 below — cost if wrong: small reworks after testing.

The 24 fixes, one line each:

- Ruling (F1): each DuoCore test file is written in the step that builds its source, so every step's filtered test run builds — cost if wrong: none (order only).
- Ruling (F2): the position answer takes the spec's form, "{Last} is P{n}, {gap} behind {Last of the car ahead}.", with the tower's interval turned into seconds to one decimal ("1.2 s"); a lapped car reads "a lap behind {Last}" or "{n} laps behind {Last}" — cost if wrong: copy to reword.
- Ruling (F3): Watch This Corner's tests must be able to fail: at least one cut on the São Paulo slice, each car's own series passing the corner soon after its cut, and no test of existing code only — cost if wrong: tests that pass while the director is broken.
- Ruling (F4): the director cuts to the car nearest the corner and not yet past it, else the one most recently past; the arrival test spaces cars about 8 s apart. The spec wins over the plan's "smallest metres" — cost if wrong: a cut to a car already through the corner.
- Ruling (F5): `PresetsView.swift` is in E25's file list (it read the old fixed slot count) — cost if wrong: a compile error at the first Mac build.
- Ruling (F6): heat-held slots are left out of the multiview's "bring the frozen feeds back" and held again on the guard's 10 s tick, so a tap on a warm phone doesn't undo the guard — cost if wrong: the guard undone by one tap.
- Ruling (F7): the dial's Picture stop is tested against the layouts usable with and without timing together — cost if wrong: see Task 5's ruling below, which is the one case left.
- Ruling (F8): a ⟳ tap pauses the dial until the posture changes. As built, the dial's overlay notices a layout it didn't set, so a preset pauses it too, and E24 needs no hook in the multiview's controller (its two marked lines are in `AppModel` and `MultiviewView`) — cost if wrong: the dial fights a manual pick.
- Ruling (F9): the "microphone only in `VoiceListener`" rule reads as "audio capture only in `VoiceListener`"; permission and the session's set-up and restore are its static helpers — cost if wrong: a review check that fails on its own wording.
- Ruling (F10): the Race Table is offered only when its halves fit the screen and fold (never in flat portrait) — cost if wrong: an empty layout in a rare pose.
- Ruling (F11): the tent controller is made in the app model's init, before scenes connect, and tells the app delegate whether it is on — cost if wrong: no tent on a display attached at launch.
- Ruling (F12): rule 4 reworded (see the departures).
- Ruling (F13): a bare number names a racing number only when it stands alone, not next to "lap", "P", "turn", "place" or "position" — cost if wrong: a wrong driver answered.
- Ruling (F14): the unknown-name test is renamed: "Where is Senna?" asks which driver — cost if wrong: naming only.
- Ruling (F15): tyres read "1 lap" in the singular, and a new set with 0 laps drops the laps clause — cost if wrong: small copy.
- Ruling (F16): the stops answer uses the car's own lap when known, else the leader's, and says so in the code — cost if wrong: a wrong lap number for a lapped car.
- Ruling (F17): the dial's stops compare with a small margin, so exactly 100° is Data, with 100° and 130° tested — cost if wrong: an off-by-one stop.
- Ruling (F18): the standing detector treats a missing hinge angle as breaking the still window, the picked-up test goes back to upright before standing again, and sample times are whole tenths of a second — cost if wrong: a test that can't pass.
- Ruling (F19): new app code turns the app's posture into DuoCore's with `Multiview.Posture(rawValue: posture.rawValue) ?? .unknown` — cost if wrong: a third copy of the mapper.
- Ruling (F20): Watch This Corner's tests call Mirror Lap's fixture helpers by their real names, unmoved — cost if wrong: none.
- Ruling (F21): the corner's letter stays in the chip ("{CODE} into Turn {n}{letter}", "Waiting for a car at Turn {n}{letter}"), since 6A and 6B need it; listed as words this plan adds — cost if wrong: cosmetic.
- Ruling (F22): the tent's app delegate is there whatever the switch says (iOS asks only a delegate present at launch); it returns `UISceneConfiguration(name: nil, sessionRole:)` for every role but the external display. The first Mac check is "E28 off: the app launches and a window shows" — cost if wrong: a blank app on the first build, caught by that check.
- Ruling (F23): the board's automatic start watches its inputs through one marked `// EKB hook` `onChange` in `RootView` — cost if wrong: it never starts.
- Ruling (F24): Watch This Corner reuses Mirror Lap's series builder if its controller offers one, else builds its own. As built, `CornerController` keeps each onboard's `DistanceSeries` itself, extended off the main actor, keyed by the racing number as a string — cost if wrong: two copies drifting apart.

## While building tasks 1 to 11

- Ruling (Task 3): the director lets go of a car once its hold is over and it has left the window, so the same car can be cut to again on its next lap (the plan's sketch never let go); the app keeps the last car on screen when nobody else is there — cost if wrong: none seen (pinned by a test).
- Ruling (Task 3): the two corner lines use the spec's exact words — cost if wrong: none.
- Ruling (Task 5, I3): **laptop with one feed and timing in has no Picture stop.** The stop's layout (Main up) isn't offered with timing in, so the Scrub Deck stays and no chip shows; a chip never names a layout that didn't take. Reconsidered at the final review and left, since offering Main up with timing would change ⟳ with every switch off — cost if wrong: one fewer stop in that one case.
- Ruling (Task 5): the dial's setter is ⟳'s own choice of layout (`cycleLayout` with the stop's layout), so the stop is remembered as a ⟳ pick is; turning the dial off leaves its last stop as the remembered layout. A preset pauses the dial as ⟳ does; a new feed count or timing arriving restarts it. The dial waits while Then and Now's pane holds the layout, and a pause outlasts it. The mixer line under the row is live (worked out each time Settings opens) — cost if wrong: small reworks after T-E1.
- Ruling (Task 6): when a tap or drag sends the feed with the sound into a heat-held slot, the sound follows the new main feed, so four pictures play; a sound the viewer puts on a held tile themselves plays, five pictures until it moves — cost if wrong: one more picture on a warm phone by the viewer's choice.
- Ruling (Task 6): "Keep four spots" keeps four spots plus any slot filled beyond them, so one to four feeds keep their data layouts and showpieces; data layouts place tapped cars only in the first four slots. A hole among the first four with a feed beyond them can still make five feeds (accepted, on the untested list) — cost if wrong: the wide layouts replacing a data layout in that rare case.
- Ruling (Task 6): the slot count is read when a multiview opens: turning E25 off with nine feeds open changes nothing until it closes. The heat reading lasts the app's run, so reopening a multiview doesn't skip the cool-down — cost if wrong: none.
- Ruling (Task 7): **Watch This Corner is not offered while Mirror Lap, Rivals, Race Engineer's console or the Logbook shows**, since they place their own onboards — cost if wrong: one line in its availability.
- Ruling (Task 7): a step back of 1 s or less without a seek (the multiview's main feed changing at a cut) is waited out; further back starts the director again. A cut moves the multiview's time-jump reference, so it isn't counted as a seek — cost if wrong: one number.
- Ruling (Task 7): the cut has no glide (a transaction inside the placement's animation), and every cut restarts the multiview's 10 s steady wait, so the struggle rule can't act while cuts come faster than that — cost if wrong: a struggling phone stalls during a run (on the untested list).
- Ruling (Task 8): voice's set-up departures are accepted: `begin(host:)` takes the player; the controller takes the radio so a playing clip can be stopped; the listener reports an interruption or a route change so listening ends at once; on release the microphone goes off and the session and sound come back before the 1.5 s wait for the last words; the session helpers are static; `LegacySpeech` is opened with one word marked `// E27 word`. VoiceOver's activate starts listening without a hold, capped at 10 s — cost if wrong: small reworks after T-E4.
- Ruling (Task 8): "Listening…" shows only while the microphone runs; with nothing heard, the card shows the help line alone — cost if wrong: none.
- Ruling (Task 8): the on-device English check is made before speech recognition is allowed, as the plan orders it — cost if wrong: a capable phone refused (on the untested list, O6).
- Ruling (Task 9): the tent's fold is handed over from a multiview hook, the Radio Scanner and Gap Thermometer each take an optional driver on marked lines, and with E28 off an external display gets the configuration iOS chose for it — cost if wrong: none seen.
- Ruling (Task 9, I1): **the tent's Radio page never takes the radio's listener** and has its own surface ("tent.scanner"), so Rivals and the closed phone's Scanner behave as before; the outer page shows transcripts but never plays a clip by itself (an experiment; the shipped radio features win) — cost if wrong: no auto-play for the person opposite.
- Ruling (Task 10): "Change car" steps to the next car in the running order at picture time and places it by Rivals' rules over the first four slots (it may replace a half's feed that isn't an onboard); the remembered pair is put back each time the table comes up, retried every 250 ms while it shows; the sound stays where it is until "Sound here" — cost if wrong: small reworks after T-E6.
- Ruling (Task 10): a tap on a turned tile swaps the halves (the multiview's own rule), and Watch This Corner's cuts can make the halves trade cars — cost if wrong: one new shared flag to block it.
- Ruling (Task 11): Pretend arms, then runs: Settings can't open over a player, so "Pretend the phone is standing" arms 16 s of still upright readings for the next time motion could run; an armed Pretend lapses 5 minutes after it is armed. Times are the phone's uptime, never the wall clock — cost if wrong: a slow tester arms it again.
- Ruling (Task 11, I1): the gravity at the stand is kept through an interruption (the side button, Control Center, a call), so a pick-up afterwards still closes the board; the detector itself still starts fresh — cost if wrong: a nudge closes the board early.
- Ruling (Task 11): motion stops on "inactive" too; the hold after a hand close applies only while the timing isn't idle; a hand close keeps the board closed until a pick-up and a new stand — cost if wrong: one more stand needed now and then.

## The final review and build 42

- Ruling: the final review ran in three areas (A: builds 35 and 36; B: 37 and 40; C: 38, 39 and 41). All three Important findings are fixed in build 42, with one fix agent and one scoped re-review — cost if wrong: something missed until the Mac build.
- Ruling (A, I1): removing E25 must compile: the two Race Table hook lines no longer read E25's `wide` (the table is offered for two to four feeds only, so the guard was redundant) — cost if wrong: none.
- Ruling (A, I2): **a seek back moves the heat-held feeds too, still paused,** so tiles 5 to 9 never keep a later picture. It is limited to E25's held feeds: feeds the struggle rule paused keep beta.6's behaviour, because "with every switch off, the app is beta.6" binds — cost if wrong: a struggle-frozen tile can show a later frame after a scrub back, as in beta.6 (parked below).
- Ruling (B, I1): a Race Table "Change car" pick still on its way is stamped with the seek count and picture time of the tap, and dropped after a seek or picture time going back before it; the pair is remembered only once a car is on its half. On a live session the main feed landing and its own jumps count as seeks, so a pick can be dropped there — cost if wrong: "Change car" tapped again.
- Ruling (C, I1): with E28 off, the tent lets the outer display go: a kept session that connects with the switch off is ended, and the switch going off while the tent shows drops its window and ends the session — cost if wrong: if iOS refuses the request, the display stays black as before (a device check).
- Ruling: the triage's fix rows go into build 42: a repeated refusal redraws the switch off; a test that the closed layout ignores the option id; the spec's removal recipe; one "can cut" rule shared by the director and the cut; a hand swap during a reading noticed; no wrong reason in Settings under Mirror Lap and the rest; the corner picker counts as a cover for Driver of the Day; the right half's real slot; the radio quieted on every tick while Ask is held and a clip stopped at once; listening ends when the app leaves the screen; the player's Ask an icon alone; the tent's held leader and Gap pair, with a driver who is out kept in the pair; no ▶ on the outer Radio page; the standing detector's slack edge tested; a cancelled Pretend arm ends there — cost if wrong: small.
- Ruling (B triage, T10 M4 and M-B2, reworked during build 42): a car whose feed the multiview didn't put in its slot moves no other feed and waits; a pending put is tried again only while no feed is paused by the struggle rule, so it never thaws them. The first build 42 version dropped such a car, which lost a pick during any feed refresh — cost if wrong: a car with no link waits, harmlessly, until a seek or a close.
- Ruling (build 42, item 21): **codes that are English words are the word:** HAD, PER, LAW, GAS, NOR, ANT, BOT, CAM and COL never name a driver by code; those drivers are still named by last name, first name or number. HAM is kept for Hamilton on purpose — cost if wrong: "NOR" no longer names Norris by code; one word in a tested list.
- Ruling: the re-review's two CHANGELOG notes (the tent coming back only after the display reconnects; "exactly" taken out of build 37's line) and its comment note were made by the controller in one last commit — cost if wrong: none.
- Ruling: the 64 pt top-stack gap, C-M5's tent tick and the other "leave" rows stay parked (below) — cost if wrong: a later tidy-up.

## Numbers as built

As built. Where a number moved from the plan's Global Constraints, the line says so.

- Experiments: seven switches, all off by default; the store's keys start `experiments.`.
- Hinge dial (E24): the share is the hinge mixer's commentary level, 0 at 70°, 1 at 160°; Picture at 2/3 and over, Data at 1/3 and under (a small margin, F17), Picture and data between; 0.05 past a boundary to leave a stop; the chip shows 2 s; idle above four feeds.
- More than four feeds (E25): nine slots; four picture feeds at "serious" or "critical", back to nine after 120 s at "nominal" or "fair"; the thermal state read on a change and every 10 s while a nine-slot multiview is open; the reading lasts the app's run; "Pretend the phone is warm" reads "serious" for 3 minutes (not in the spec); tiles under 320 pt wide ask for at most 640 × 360.
- Watch This Corner (E26): from 150 m before the corner to 60 m after it; at least 2.5 s on a car; a jump over 10 s or a step back of more than 1 s starts the director again (the plan said any step back; build 37 waits out 1 s or less without a seek); metres from the lap fraction and the lap's length; a tick every 200 ms (5 Hz).
- Voice questions (E27): listening ends at 10 s; the card shows 8 s; English only (`en-US`); the card checked every 250 ms; up to 1.5 s waited for the last words after release (not in the plan); since build 42, the feeds made quiet again on every 250 ms tick while Ask is held.
- Two-audience tent (E28): the "not offered" line after 60 s of a multiview in book or laptop; the tent's driver read every 250 ms (4 Hz) while the outer screen or the panel shows it.
- Race Table (E12): two to four feeds, flat only; halves split at the fold, else at the middle with 40 pt clear (the crease at x 456 to 496 on the 951 pt screen); the strip at least 64 pt; the left half turned a quarter clockwise, the right one the other way; strips read every 250 ms; "Change car" and "Sound here" 44 pt.
- The Kitchen Board starts by itself (EKB): 15 s still; each gravity component within 0.03 g (since build 42, an exact 0.03 g counts as still); upright when the larger of |x| and |y| is at least 0.85 g and |z| at most 0.5 g; the hinge between 60° and 150°, moving less than 3°; picked up beyond 0.15 g from the stand's reading, or a posture change; motion at 10 Hz; Pretend gives 16 s of (0, −1, 0) and lapses 5 minutes after it is armed (not in the plan).
- DuoCore: 1,220 tests on main at build 42 (257 + 678 + 51 + 234), up from 1,217 at build 34.
- Screens (tests): flat and book 951 × 669 pt, laptop 669 × 951 pt, the fold 40 pt at x (or y) 456; closed 466 × 678 pt; tiles 16:9, at least 200 pt wide, 6 pt margins and gaps; tap targets at least 44 pt.

## Words this build adds where the spec has none

The plan's own list and every "Words this build adds" line of builds 35 to 42. Build 42's reword pass was allowed to change them; the review asked for none, so all stand.

- From the plan:
  - E25: "Pretend the phone is warm".
  - E27: "Hold to ask" (the button's VoiceOver hint); "Listening…"; "Which driver? Say a name, like Hamilton."; "Play a session to ask about the race."; and the answer sentences of the plan's Task 4, among them "{Last} leads.", "{Last} is in the pits, P{n}.", "{Last} is out.", "{Last} has no position yet.", "Gaps start after the first lap.", "Gaps are lap-time differences outside a race.", "No lap count yet.", "{Last} has no tyre data yet.", "{Last} hasn't stopped yet.", "The track is clear.", "No fastest lap yet.", "Live now: {title}.", "Nothing coming up on F1 TV's calendar yet." and the help line "Ask about positions, gaps, tyres, stops, the lap, the flag, the fastest lap or the next session." The position answer has the spec's form (F2); tyres say "1 lap" in the singular (F15).
  - E28: "Driver" (the panel's second stepper).
  - E12: "Change car"; "Sound here"; and the strip without timing, which shows the feed's own name.
  - E26: the corner's letter in "Turn {n}{letter}", "{CODE} into Turn {n}{letter}" and "Waiting for a car at Turn {n}{letter}" (F21).
- Build 35: none.
- Build 36: "Pretend the phone is warm" (the More page's button).
- Build 37: none; the letter is DuoCore's `CornerText`, as the plan lists it.
- Build 38: "No leader yet." and "Lap {n}." (from DuoCore's answers; listed in build 38's section since build 42).
- Builds 39, 40 and 41: none.
- Build 42: none. A driver who is out on the tent's Gap page gets the Gap Thermometer's own "{CODE} is out — swipe for another pair".

## Parked for later

Marked "leave" by the final review (A for builds 35 and 36; B for 37 and 40; C for 38, 39 and 41), or noted by the re-review and the build 42 fix round as out of their scope. None blocks the beta.

Named for the test round and after it

- **A struggle-frozen tile keeps a later frame after a backward seek.** It predates beta.7: a seek skips frozen feeds, so a feed the struggle rule paused shows the later moment until a tap or the 30 s rule brings it back. Build 42 fixed it for E25's held feeds only, since "off = beta.6" binds — cost: a timing page from later in the race can show on a paused tile for up to 30 s. It is on the test checklist; fixing it changes beta.6's behaviour, so it is the owner's call for rc.1.
- **The 64 pt top-stack gap:** E25's heat note, E26's corner chip and E27's answer card each take the full top inset when they show together, leaving a gap, because experiments may not read each other's state. One decision covers all three, for the experiments that are kept — cost: a gap, no overlap.
- **C-M5, the tent's tick in the background:** with E28 on and a multiview in picture in picture, the tent's 4 Hz tick goes on. Left unless the battery check shows it; the fix pauses the tick while the scene isn't active — cost: some battery.
- **The tent after off then on:** after the switch goes off, the tent has no window until the outer display reconnects; if iOS refuses the session's ending, the display stays black. The optional hardening (ending the session one turn after it connects) waits for the device round — cost: a reconnect needed.

Left as it is by the final review

- Hinge dial: laptop with one feed and timing has no Picture stop (Task 5's ruling); the mixer line also shows under an off switch, as a warning before turning on; a chip already up when Then and Now opens finishes its 2 s.
- More than four feeds: the 640 × 360 cap can lag a resize by one step (A-M3); a hole among the first four slots lets a tap make five feeds; the feeds editor's swap can put the feed with the sound in a held slot, where it plays (an explicit choice, as a sound pick on a held tile); Race Engineer's undo with a held slot doesn't return the sound (it can't happen while a data layout shows); the layout names (`WideText.name`) show nowhere, as ⟳ never shows names; `book.wide.gridEach`'s right column is top-aligned (judge it on the Duo); DuoCore's `middleSplit` is internal and unused.
- Watch This Corner: the button reads flags that aren't observed and may redraw late (Start checks again); hidden under Mirror Lap, Rivals, Race Engineer and the Logbook, and the 1 s step back waited out (both ruled).
- Race Table: a remembered table is read back by the layout's posture but drawn by the app's, so ⟳ can overwrite it in a rare pose (B, M-B1); a tile spins half a turn when the halves trade; a "Pick a feed" half has an empty strip; "Change car" can replace a half's non-onboard feed; the put-back on each show retries without a time limit while the table shows; the sound stays on a feed that left its half; the strips' buttons near the bars (a device check). From build 42: a pick pending when the halves' slots change is dropped and the old pair put back ("tap again", as after a seek); a car with no link waits, tried every 250 ms while nothing is paused; a car on its way removed in the feeds editor is put back once nothing is paused.
- Voice questions: the card's 250 ms guard can run a little over by scheduling; the leader in the pits reads "in the pits, P1"; "first" is a leader word, so "who finished first" answers the leader; "Max" and other first names match.
- Tent: `TentPlan`'s driver steps from the list's start with no driver (the controller starts from the shown one); one commit of build 39 doesn't build alone (history only); the outer Gap page's line for a driver who is out says "swipe" on a screen nobody can touch (the Gap Thermometer's own words).
- The Kitchen Board starts by itself: time going back clears a stand silently (the controller drops older readings first); an old stand's reading can clear a hold, allowing an earlier reopen only after real movement; one equivalent mutant survived the CHANGELOG's "every mutant failed" (cosmetic).
- The first Mac build: `requestSceneSessionDestruction(_:options:errorHandler:)` is written from memory of the SDK, and the views and hook lines were read, not compiled; all are on build 42's first-check list.

The way the work was organised (the waves, the review rounds) is not listed beyond the rulings above; it changed no behaviour.
