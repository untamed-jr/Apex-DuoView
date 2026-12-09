# Beta 5 and beta 6: the choices adopted (2026-12-01)

The owner asked to finish building everything in one go and test once at the end (see
`docs/roadmap.md`, owner decision of 2026-12-01). The beta.5 and beta.6 decision pages had no
answers, so each page's **recommendation is taken as the choice**. These are the controller's
calls, not the owner's answers. Any of them can be changed after testing; each line says what it
costs if it is wrong.

## Beta 5 — Showpieces

| #   | Question                                    | Choice                                                                                                                        | Cost if wrong                     |
| --- | ------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- | --------------------------------- |
| Q1  | Mirror Lap: which laps                      | Both: two cars racing now, and "lap against lap" (any two laps)                                                               | One mode to hide                  |
| Q2  | Mirror Lap: which car keeps the real moment | The car behind; the car ahead is replayed a moment late, so nothing runs ahead of the timing                                  | The pair's lead swaps sides       |
| Q3  | Mirror Lap: where the gap shows             | A coloured strip down the hinge with a pill (the one exception to "nothing in the fold"), checked on the real hinge in beta.7 | Move the pill under the pictures  |
| Q4  | Strategy Lab: where it lives                | Open flat, feeds left and the Lab right; a floating panel on other iPhones                                                    | A layout change                   |
| Q5  | Strategy Lab: how much estimating           | Stints, "Pit now?" and each stint's pace trend, marked "estimate"                                                             | Hide the pace trend               |
| Q6  | "Pit now?": what it answers                 | Now and in 1, 2 or 3 laps; a safety-car note without a number                                                                 | Drop the extra laps               |
| Q7  | Race history from 1981                      | F1DB copied into the app as a small file, with credit in About and the README; no new website contacted                       | Swap the source; the credit stays |
| Q8  | Then and Now: lining up                     | Line up the starts once; no jumping during the race                                                                           | Add "keep at the same lap" later  |
| Q9  | If F1 TV plays one video at a time          | The classic becomes a card (result on tap, its facts and layout)                                                              | The two take turns instead        |
| Q10 | Prediction Pad: which calls                 | Five before the start and two during the race, races and sprints                                                              | Add qualifying later              |
| Q11 | Prediction Pad: scores                      | Points and a season total on the phone; nothing shared                                                                        | Add a share picture later         |

## Beta 6 — Between races

| #   | Question                                       | Choice                                                                                                         | Cost if wrong                        |
| --- | ---------------------------------------------- | -------------------------------------------------------------------------------------------------------------- | ------------------------------------ |
| Q1  | Calendar times                                 | Your time only                                                                                                 | Add the circuit's time in small type |
| Q2  | Reminders                                      | Android's two switches (all sessions / only qualifying, sprints and races) plus 5, 15, 30 or 60 minutes before | Simplify to one switch               |
| Q3  | How you stand the phone for the board and lamp | Half-open like a book, the inner screen facing the room                                                        | Move the board to the outer screen   |
| Q4  | How the Kitchen Board starts                   | A button; the automatic start is a beta.7 experiment                                                           | Add the automatic start              |
| Q5  | The Kitchen Board's clock                      | Both: it follows the app's video, and without one follows live timing held back to match your TV               | Drop one clock                       |
| Q6  | The Kitchen Board's layout                     | Tower on the left; lap, flag and your driver on the right; nothing crosses the fold                            | A layout change                      |
| Q7  | Countdown Lamp                                 | Next session, plus a Lock Screen and StandBy widget                                                            | Drop the widget                      |
| Q8  | Race history from 1981                         | Same as beta.5 Q7: F1DB in the app                                                                             | As beta.5 Q7                         |
| Q9  | Archive Atlas: picking a circuit               | A grid of track drawings, no network; a list by country if the drawings' licence doesn't allow bundling them   | A list instead of a grid             |
| Q10 | The recap                                      | By itself when you close after the flag, once per session, silent                                              | Make it tap-only                     |
| Q11 | Dynamic Island and Lock Screen                 | By itself when you leave the app during a session, alerts for red flags and safety cars only                   | Turn the alerts off                  |
| Q12 | Driver of the Day and "Up next"                | Both, as on Android (the vote page opens in a sheet: F1's own site)                                            | Remove one                           |

## Other calls made because the owner's checks wait until the end

- **Two videos at once (beta.5 T-C1, O3):** not probed. Then and Now tries the second player and
  falls back to Q9's card by itself if F1 TV refuses. Untested.
- **F1 TV's classic races (T-C2, O4):** not probed. The classic list comes from F1DB; each race is
  matched to F1 TV's catalogue at runtime, and a race with no match shows as a card, not an error.
  Untested.
- **The F1DB subset (T-F, O6):** made in the build container from F1DB's public repository at a
  pinned commit, by a script kept in the repo; only the small JSON is committed. F1DB is licensed
  CC BY 4.0.
- **Beta.7** has no spec yet; a short one is written before it is built: each experiment (24 to 28)
  and Race Table behind its own switch, off by default, removable on its own.
