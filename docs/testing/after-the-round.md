# After the test round: what v1.0-rc.1 picks up

The single test round (betas 4 to 7 on the iPhone Duo, Mac build to live weekend) uses
[beta7-test-checklist.html](beta7-test-checklist.html). Everything below waits for what that round
finds. None of it is built yet. v1.0-rc.1 is fixes only (see [the roadmap](../roadmap.md)).

## Answers the round gives, and what each one decides

| Check in the round | What it decides |
| --- | --- |
| The Mac build (0 errors, 0 warnings) | Any fix the compiler asks for. Build 43's watch list in the CHANGELOG names the likely places and their fixes. |
| "Transcribe a test clip" on the Duo (O4, O7) | Whether radio text works on the phone. Once answered, the Debug probe (`DuoApp/Radio/TranscribeProbe.swift` and its Settings rows) comes out. |
| T-R1: which audio track carries team radio | Whether the hinge mixer mixes the onboard's own radio track or the clips. |
| Each experiment's keep-or-drop mark | Dropped experiments come out by the CHANGELOG's removal recipe, and the decision goes in [the keep-or-drop note](../superpowers/notes/2026-12-02-beta7-keep-or-drop.md). Kept ones stay off by default. |
| Taps and drags in laptop pose | The Apple design pass's held parts, q8 (touch areas) and q9 (VoiceOver for the map and the pit circle), and the Scrub Deck tip. |

## Known gaps parked for rc.1

- A feed paused to keep the main feed smooth can show a later frame after a scrub back, until a
  tap or 30 s brings it back (from before beta 7; fixing it changes the app with every switch off).
- When the heat note, the corner chip and the answer card show together, they leave a gap between
  them.
- The tent's page timer keeps running in picture in picture; fix it only if the battery check shows it.
- A welcome-tour tip for each experiment that is kept.
- **Testing in the simulator:** Settings (and so Debug › Simulate fold) can't be opened over a
  multiview, so a pose or hinge angle can't change while a multiview plays. Several simulator rows
  can only be checked on the phone because of it (the hinge dial's pause, a corner cut stopped by
  heat, the Kitchen Board closing on a posture change). A small Debug fold control that floats over
  the player in the simulator would close the gap.
- Watch This Corner's Settings line ("needs the circuit map and two onboards") only shows while a
  multiview is open, which Settings never is, so no one can see it.

The full list of rulings and parked items is in the rulings notes in
[docs/superpowers/notes](../superpowers/notes/).
