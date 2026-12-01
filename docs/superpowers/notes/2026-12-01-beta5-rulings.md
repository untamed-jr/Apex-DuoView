# Beta.5 — decisions made while building, and what was left for later

Kept from the build ledger (2026-12-01), the plan check before the first task, and the final review, so nothing decided on the owner's behalf is lost. Each line says what was decided and what it costs if it is wrong. They are in the order they were made. The owner's own instruction that started it all (2026-12-01: "finish building everything, test once at the end") is in `docs/roadmap.md`. The choices taken from the decision pages are in `docs/superpowers/notes/2026-12-01-beta5-beta6-adopted-choices.md`.

## Before the first task

- Ruling: the build runs from task to task without a stop for a person, because the owner asked for everything to be built and tested once at the end — cost if wrong: rework after testing.
- Ruling: the tasks that only touch the tested core run side by side in separate working copies, in two waves (first the Mirror Lap engine, the Strategy engine, the race-history script and the Prediction engine; then the race-history reader, the layouts and the settings), and the app tasks (the four showpieces) run one at a time — cost if wrong: a merge conflict.
- Ruling: the plan check found 28 problems (F1 to F28). Every proposed fix is adopted as written, except three choices: F15 takes its first option, F17 follows the plan's rule, and F18 has the controller do the merging — cost if wrong: small reworks in review.
- Ruling: the layout task joins the first wave, because it needs nothing from the others and touches different files — cost if wrong: none.

The 28 fixes, one line each:

- Ruling (F1): in "Lap against lap" the two laps' time windows are fixed when the pair is picked (both laps have ended by then), because a lap that has not ended in the picture has no window yet; the gap still uses only what the picture has reached — cost if wrong: the mirror says "Pick two laps" instead of mirroring, or a late reading leaks.
- Ruling (F2): the layout tests that also break are changed too (the order of the last book layouts, and the helper that lists a layout's regions, with the hinge left out of the "no overlap" test) — cost if wrong: a failing test, nothing the owner sees.
- Ruling (F3): the test of a session's name and circuit now expects the circuit's short name — cost if wrong: one test line.
- Ruling (F4): "Pit now?" and the pit circle get the rejoin place, the car behind and the car ahead from one shared piece of code, so they cannot disagree — cost if wrong: the two could differ by a car.
- Ruling (F5): the F1DB drawing is chosen by reading the stroke setting properly (not by matching the exact text), because Madring writes it without spaces; the script stops if any circuit in use ends up with no drawing — cost if wrong: one circuit with no drawing.
- Ruling (F6): there is one copy of the "which way does the car go round the track" check, in the tested core, and the app's map uses it — cost if wrong: two copies drift apart.
- Ruling (F7): the "held car is never ahead" test checks the settled result against independent facts, because the first version could not fail — cost if wrong: a weaker test.
- Ruling (F8): the classic video counts as refused only if it stalls for more than 8 seconds (a slow start does not) — cost if wrong: a false "F1 TV won't play two races at once", remembered until the app is closed, or a missed one.
- Ruling (F9): the Strategy Lab in flat crosses the Duo's crease; the half-and-half split stays because the spec says so, it is declared as an exception, the Lab's content starts 20 pt in, and it is on the untested list — cost if wrong: the first few points of a row hidden under the crease.
- Ruling (F10): loading the race history is moved into the tested core, so a missing or broken file can be tested; the button stays hidden when the file cannot be read — cost if wrong: none seen.
- Ruling (F11): the shape of the track and the lights-out time may be read over the whole session but are never shown as data; the question "has the flag come yet" is asked at picture time — cost if wrong: a spoiler if the flag time leaked early.
- Ruling (F12): each in-race call has its own identity (its kind and when it was made), so two "Next to pit" calls in one race keep their own points — cost if wrong: the second call overwrites the first's points.
- Ruling (F13): with no lights-out time known, a pre-start call cannot be made (changed later: see the Prediction Pad fix below) — cost if wrong: no calls on a late live join.
- Ruling (F14): on the closed phone the Mirror Lap pill sits over the seam between the two pictures; it is the second declared overlap, and the 44 pt rule does not apply because it is not a button — cost if wrong: the pill covers a little of both pictures.
- Ruling (F15): the Strategy and Prediction layouts stay hidden until the build that draws them (two "built" switches, off at first, turned on in builds 24 and 26) — cost if wrong: an empty layout in the cycle, which only the owner could meet.
- Ruling (F16): a protected (FairPlay) classic shows the card without the refusal line and is not remembered as a refusal — cost if wrong: a protected classic reads as "won't play two".
- Ruling (F17): commit messages end with the session line only, with no co-author line naming a model; the plan's rule wins over the tool's reminder — cost if wrong: none.
- Ruling (F18): each builder commits on its own branch only; the controller merges in order, runs the whole test suite after each merge and then pushes — cost if wrong: a slower merge.
- Ruling (F19): the builder of the race-history script is handed the existing F1DB copy; if a fresh download is blocked, it reports "blocked" instead of guessing — cost if wrong: a wait.
- Ruling (F20): two lists of what a task needs are corrected in the plan's wording (the history reader needs both of the script's data files; the circuit's short name is listed for Then and Now) — cost if wrong: none.
- Ruling (F21): each builder keeps its test helpers in its own test file under its own name, and the whole suite is rerun after every merge — cost if wrong: a name clash at merge time.
- Ruling (F22): labels that are only spoken, made from words already in the app, are allowed and listed for the reword pass; "{n} points" stays as the spec wrote it — cost if wrong: a few words to reword.
- Ruling (F23): the Mirror Lap headers are 44 pt tall (not 28), because a tap on them changes the pair — cost if wrong: a little less room for the pictures.
- Ruling (F24): Mirror Lap stays on screen when placing the pair adds a feed (the rule that keeps a book layout learns about it) — cost if wrong: the layout vanishes under the viewer's tap.
- Ruling (F25): the Prediction Pad learns whether the content is live from a new read-only answer in the timing — cost if wrong: a wrong "Replay" label.
- Ruling (F26): the cost of a stop under a safety car is measured against the cars that did not stop over the same stretch, with the stop-walking code shared with the pit circle — cost if wrong: "A stop now costs less" carries no number, or a wrong one.
- Ruling (F27): five tests that could not fail are given sharper twins (the fuel test is renamed a plausibility check; the rest are added beside them) — cost if wrong: weaker checking.
- Ruling (F28): a lap on intermediates or wets is never clean, and a stint on them has no trend (the spec's risk list); the held onboard's speed holding departs from beta.2's numbers (±10 % and 0.05 s, not ±3 % and 0.1 s) and is listed as a departure — cost if wrong: no trend on a drying track; a stricter speed hold.

## While building tasks 1 to 11

- Ruling: F13 is kept as built for now: with no lights-out time, no call can be made (a live join after the start gets no calls) — cost if wrong: no in-race calls on a mid-race live join.
- Ruling: the Strategy engine's fixture fuel check is dropped, because the São Paulo slice is all on intermediates, so no lap is clean (F28 stands); a test says "the slice is wet, so no car has a trend" and the fuel allowance is covered by made-up laps; the changelog says the 51.2 ms allowance is unchecked on real dry data — cost if wrong: an unchecked fuel number until a dry race is tried.
- Ruling: in "Lap against lap" the gap never reads positions after the picture's time; if the held car's match lies later, there is no gap and no pill — cost if wrong: the pill blanks briefly in close lap pairs.
- Ruling: F7 is relaxed on this slice (timing agrees within 5 s, under 1 % out of order), one sample of read-ahead in the distance reading is accepted, and "before the start" and the grid-sample start are kept — these are facts of the data — cost if wrong: a test tolerance that is too loose.
- Ruling: the settings task starts before the Mirror Lap engine's re-review clears, on top of its commits, because it only uses two types that the fix does not change — cost if wrong: a rebase onto the fixed engine.
- Ruling: outlier position samples are rejected both ways, and three samples that agree with each other are accepted — cost if wrong: up to about 0.75 s of real data lost at a real feed step.
- Ruling: that agreement rule reads up to two samples (about 0.5 s) of positions past a sample, positions only — cost if wrong: a 0.5 s read-ahead of positions.
- Ruling: three bad samples that agree with each other ahead of a car can swap the pair for up to about 45 s; there were none on the real slice, so it is accepted and put on the phone test — cost if wrong: a confident wrong pair for tens of seconds after a rare feed fault.
- Ruling: Mirror Lap's first review round takes the compile error, the pill at the top of the right screen when the strip is off (the spec), the picker's title, the shown flags kept on detach, the pill hidden when the pair is not placed, the trend skipped when the time has not moved, and panel overflow moved to the untested list — cost if wrong: a small rework.
- Ruling: the Strategy engine's invented copy "(stored)" and "1 stop" stays as written and goes on the words-added list for the reword pass (the final review later said to leave them) — cost if wrong: two strings to reword.
- Ruling: the Strategy Lab's task carries: turn the Strategy layout on, a 20 pt Lab inset, F15, no "A free stop" and no line numbers under a safety car with no measured stop, the changelog note about the unchecked fuel allowance, and a guard on "Reset pit loss" — cost if wrong: a small rework.
- Ruling: the Strategy Lab's first review round takes: the Lab must not show a later moment for up to a second after a rewind (a check within 250 ms), no pit-loss number under a safety car in any case, hiding "In n laps" lines with no pace trend (the spec's "projections disappear when too few clean laps"), "Reset" enabling, no early "needs timing" on a live Lab, and a stale comment — cost if wrong: a small rework.
- Ruling: Then and Now's first review round takes: the book's bottom bar stays out of the fold, the flat pane is inset 20 pt and declared, the CC BY credit gets its licence link and a "changed" line in the README and in the app's Credits, the classic is closed before the sound session is shut off, plus the small items (the stall wording, the leading safe edge, the sound restored on release, AirPlay off for the classic, an unused field, two untested-list lines) — cost if wrong: a small rework.
- Ruling: the Prediction Pad's rule is replaced (F13): "before the start" is true before lights out when that is known; with no lights-out time, only while every status up to now is "Inactive"; the in-race calls still need lights out. A join during a red-flag "Inactive" could pass (on the untested list; fixed in build 27) — cost if wrong: a pre-start call possible on a red-flag join.

## The final review and build 27

- Ruling: the build 27 fix wave takes every "Important" from the three area reviews plus every minor and triage row marked "fix"; the rows marked "leave" stay parked as the reviewers triaged them — cost if wrong: a later tidy-up.
- Ruling: one fix agent does the whole wave, then one scoped re-review checks it — cost if wrong: something missed until the re-review or the Mac build.
- Ruling: the re-review's one new problem (a refused refresh after the playing feed's link died no longer counted as the session's stop) is fixed as a one-line follow-up, not a second wave, with two untested-list lines; the live twin of that line is left as it was, because it also serves a feed's first request and cannot tell a refresh from it — cost if wrong: none (it restores the behaviour from before build 27).

## Parked for later

Marked "leave" by the final review (A for Mirror Lap and the multiview, B for Strategy and the Prediction Pad, C for Then and Now), or parked in the ledger after the re-review. None blocks the beta. The re-review's list is numbered (2) to (8) and (10) in the ledger; its (1) was the follow-up fix above, and there is no (9).

Parked after the re-review (with the cost if wrong)

- A stopped feed that moves into the main slot after the first 30 s leaves the classic playing beside a dead tile — cost: a stray classic until Then and Now is closed.
- A "no" or "too many requests" answer to the classic's play request is remembered as a refusal for the run — cost: the card shows when it need not, until the app is closed.
- Battery: the quicker wake-up and the live rebuild stay on while a locked call has no answer yet — cost: warmth on a long race.
- An idle quick tick runs while an old card is up and there is no timing — cost: a little battery.
- The check for the system pausing the classic may give a false "paused" — cost: one tap recovers it.
- Lap against lap's jump is dropped if the tick stops within 3 s — cost: the jump does not happen once.
- A tap on the second screen's feed does nothing in Mirror Lap even when Mirror Lap is unavailable — cost: a dead tap.
- The layout-report change, the new error watchers and the single picture view were checked by reading and a small reproduction only — cost: a fault found at the Mac build or on the phone.

Left as it is by the final review

- Mirror Lap: the default racing pair is found once per session and survives a rewind to before that moment (Rivals does the same); setting laps overwrites Unfold to See's "Back to where you were"; the distance data restarts without stopping earlier work, and remembered laps run without the jump; the pair's three-bad-samples swap (above); the first-pass accuracy gate is coarse; the panel may overflow and the top bars may not fit (both for the phone).
- Mirror Lap and the multiview, small: a note that the id check is deliberately repeated, and one test that depends on timing.
- Strategy and the Prediction Pad: after a rewind, an in-race row with a later call shows nothing and cannot be tapped until the picture passes it; points reached stay in the season total after a rewind; cards left behind by a damaged index cannot be cleared; the plan's example of 7 points for one call is impossible (the tests use reachable cases) and some tests were written after the code, with deliberate-breakage checks in their place.
- Strategy words and rows: "1 stop", "(stored)" and "(typical)" stay; cars in the pits are left out of the "in n laps" lines; two small test weaknesses; the Lab may drop its data once when the player reattaches and flicker twice on a rewind in the multiview; Settings' Pit loss shows only while a session is attached; the rows are 18 pt tall; the large-text viewer needs the phone.
- Then and Now: the refusal card is hidden while a multiview error shows; a classic that fails after 30 s gives a card with no refusal line (the spec has none), and a stall that begins after 30 s gives no card; the race-history tests read the bundled file and will break at a data refresh; unreadable rows in the history are skipped quietly and duplicate keys are hidden; one small cosmetic formatting call; the helper that holds the other feeds does not check picture in picture.

The way the work was organised (the waves, the review rounds) is not listed beyond the rulings above; it changed no behaviour.
