# After the test round: what v1.0-rc.1 picks up

The single test round (betas 4 to 8 on the iPhone Duo, Mac build to live weekend) uses
[beta7-test-checklist.html](beta7-test-checklist.html). Everything below waits for what that round
finds. None of it is built yet. v1.0-rc.1 is fixes only (see [the roadmap](../roadmap.md)).

## Answers the round gives, and what each one decides

| Check in the round                           | What it decides                                                                                                                                                                                                                        |
| -------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| The Mac build (0 errors, 0 warnings)         | Any fix the compiler asks for. Build 43's watch list in the CHANGELOG names the likely places and their fixes.                                                                                                                         |
| "Transcribe a test clip" on the Duo (O4, O7) | Whether radio text works on the phone. Once answered, the Debug probe (`DuoApp/Radio/TranscribeProbe.swift` and its Settings rows) comes out.                                                                                          |
| T-R1: which audio track carries team radio   | Whether the hinge mixer mixes the onboard's own radio track or the clips.                                                                                                                                                              |
| Each experiment's keep-or-drop mark          | Dropped experiments come out by the CHANGELOG's removal recipe, and the decision goes in [the keep-or-drop note](../superpowers/notes/2026-12-02-beta7-keep-or-drop.md). Kept ones stay off by default.                                |
| Each beta 8 feature's stage 5 rows           | Whether it stays on for v1.0, is switched off for v1.0 (its default changed in `FeatureSettings`), or comes out by the CHANGELOG's "Removing a beta 8 feature". The decision goes in the same keep-or-drop note, one line of why each. |
| Beta 8's Mac build                           | The fixes for SharePlay, App Intents, the Focus filter and WatchConnectivity, which were checked against stand-ins only; the watch app's companion ID and its signing.                                                                 |
| Watch together on two phones (`s8-sp-*`)     | Whether the coordinator's contract (m4) needs the fuller fix: completion after the seek lands, the play command's host time, suspension while a player stalls.                                                                         |
| Taps and drags in laptop pose                | The Apple design pass's held parts, q8 (touch areas) and q9 (VoiceOver for the map and the pit circle), and the Scrub Deck tip.                                                                                                        |

## Known gaps parked for rc.1

- When the heat note, the corner chip and the answer card show together, they leave a gap between
  them.
- The tent's page timer keeps running in picture in picture; fix it only if the battery check shows it.
- A welcome-tour tip for each experiment that is kept.
- Once the keep-or-drop is done, empty `.swift-format-skip` and run `scripts/format.sh swift`: the
  53 files the experiments touched wait unformatted so each experiment can still be reverted cleanly.

## Beta 8 items parked for rc.1

The full list, with what each costs if it is wrong, is under "Parked for rc.1" in the CHANGELOG's
v1.0-beta.8 section. In short:

- **Car telemetry:** a tile frozen for a moment by Mirror Lap's align seek keeps its strip;
  picture in picture ends the strips.
- **Weather:** picture in picture ends a showing rain note; the rain note and the battle chip leave
  a 64 pt gap when both show.
- **Auto director:** tune the closing rule (0.3 s a lap over 3 laps, the 3.0 s cap), the 30 s
  expiry and the picture-time spacing from a full race.
- **Watch together:** the coordinator's contract (m4), after the first two-phone run; pauses the
  app makes itself aren't told to the group; a move from the single player to the multiview leaves
  the session if F1 TV's stop request takes over 3 s.
- **TV and Duo:** a multiview opened with the TV already chosen can fall back to the timing's
  estimate (a cheap guard was proposed, not built); a refreshed live feed could take an old date offset (N5:
  compare the item weakly); a pause, a freeze or a black picture in picture at the handover.
- **Siri and Shortcuts:** the driver list is the last loaded session's; a Mark button in the
  single player; a cold launch against Siri's time limit.
- **Spoiler-safe Focus:** whether alerts are held while the app isn't running (an App Intents
  extension if not); whether the watch and the countdown widget should go quiet too (the widget
  needs an App Group flag).
- **My moments:** keep each moment's feed and match it with the bookmark's, for sessions without
  timing.
- **Apple Watch flags:** the companion ID (`:base`) and signing on a free team; a double yellow
  shown while the track is already yellow is never sent; WatchConnectivity stays on after the
  switch goes off.
- **For the owner to approve:** the three changes from the spec (the subtitle button on the main
  tile, Watch together for a session's replay only, the single player coordinated in program-date
  time), the sound moving to the TV once per handover, Hold spoilers off by default, and the
  watch's two switches starting on.

## Done in build 46 (before the round)

- **Testing in the simulator:** while Simulate fold is on, a small chip ("Fold: Book 95°") floats
  over everything, the multiview and the players included, with the same Posture choices and
  Hinge angle slider as Settings › Debug. The rows that needed a pose or hinge change while a
  multiview plays now use it (the hinge dial and its pause, the dial under Then and Now, the
  Kitchen Board closing on a posture change, unfolding on a closed-phone card, the recap under a
  cover, the Driver of the Day note under "Back to where you were"). Settings itself still can't
  open over a multiview, so the rows that need a switch or a Pretend button mid-multiview stay as
  they were (More than four feeds off with nine open, the tent's switch while a page shows, a
  corner cut stopped by Pretend warm).
- Watch This Corner's Settings row now says what it needs while no multiview is open ("Needs a
  multiview with the circuit map and two onboards playing").
- A feed paused to keep the main feed smooth no longer keeps a later frame after a scrub back: a
  backward seek moves it too, still paused (this changes the app with every switch off).

The full list of rulings and parked items is in the rulings notes in
[docs/superpowers/notes](../superpowers/notes/).
