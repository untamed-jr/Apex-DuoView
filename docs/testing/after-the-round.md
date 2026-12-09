# After the test round: what v1.0-rc.1 picks up

The single test round (betas 4 to 7 on the iPhone Duo, Mac build to live weekend) uses
[beta7-test-checklist.html](beta7-test-checklist.html). Everything below waits for what that round
finds. None of it is built yet. v1.0-rc.1 is fixes only (see [the roadmap](../roadmap.md)).

## Answers the round gives, and what each one decides

| Check in the round                           | What it decides                                                                                                                                                                                         |
| -------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| The Mac build (0 errors, 0 warnings)         | Any fix the compiler asks for. Build 43's watch list in the CHANGELOG names the likely places and their fixes.                                                                                          |
| "Transcribe a test clip" on the Duo (O4, O7) | Whether radio text works on the phone. Once answered, the Debug probe (`DuoApp/Radio/TranscribeProbe.swift` and its Settings rows) comes out.                                                           |
| T-R1: which audio track carries team radio   | Whether the hinge mixer mixes the onboard's own radio track or the clips.                                                                                                                               |
| Each experiment's keep-or-drop mark          | Dropped experiments come out by the CHANGELOG's removal recipe, and the decision goes in [the keep-or-drop note](../superpowers/notes/2026-12-02-beta7-keep-or-drop.md). Kept ones stay off by default. |
| Taps and drags in laptop pose                | The Apple design pass's held parts, q8 (touch areas) and q9 (VoiceOver for the map and the pit circle), and the Scrub Deck tip.                                                                         |

## Known gaps parked for rc.1

- When the heat note, the corner chip and the answer card show together, they leave a gap between
  them.
- The tent's page timer keeps running in picture in picture; fix it only if the battery check shows it.
- A welcome-tour tip for each experiment that is kept.
- Once the keep-or-drop is done, empty `.swift-format-skip` and run `scripts/format.sh swift`: the
  53 files the experiments touched wait unformatted so each experiment can still be reverted cleanly.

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
