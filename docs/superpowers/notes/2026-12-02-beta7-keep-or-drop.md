# Beta.7 — keep or drop (template, filled in by the owner after the test round)

Each beta.7 experiment, and beta.4's hinge mixer, is tried on the iPhone Duo in the single test round (the spec's owner checks T-E1 to T-E8, also in `docs/testing/beta7-test-checklist.html`), then marked here. The columns are left blank until then.

## How to decide

Turn the switch on, try it as its T-E row says, and ask one question: would you leave it on for a race weekend? **Keep** it if it works on the Duo and you would use it; it then stays in v1.0 behind its switch, off by default, unless you ask for it to be on. **Drop** it if it doesn't work on the real phone (the tent if iOS never offers the outer screen while open, O1), if it costs too much heat or battery, or if it gets in the way more than it helps. A problem that is only a bug is not a reason to drop: mark it on the checklist and keep. Write one line of why either way.

A dropped experiment is removed before v1.0-rc.1 by its line in the CHANGELOG's beta.7 section, "Removing an experiment" (from the spec's recipe): its commits by title (`git log --oneline --grep '^<tag> '`), newest first, its folder, its `// <tag> hook` lines, E26's MARK block and E27's Info.plist, README and `LegacySpeech` lines. Write the commit that removes it in the last column, and add a line to the CHANGELOG. The hinge mixer is beta.4 code with its own switch: no recipe covers it, so a drop is done by hand in rc.1.

## The list

| Experiment                              | Test | Keep or drop | Why | Removal commit |
| --------------------------------------- | ---- | ------------ | --- | -------------- |
| E24, Hinge dial                         | T-E1 |              |     |                |
| E25, More than four feeds               | T-E2 |              |     |                |
| E26, Watch This Corner                  | T-E3 |              |     |                |
| E27, Voice questions                    | T-E4 |              |     |                |
| E28, Two-audience tent                  | T-E5 |              |     |                |
| E12, Race Table                         | T-E6 |              |     |                |
| EKB, the Kitchen Board starts by itself | T-E7 |              |     |                |
| Hinge mixer (beta.4)                    | T-E8 |              |     |                |
