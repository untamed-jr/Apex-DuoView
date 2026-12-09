// 4 · On a live race weekend: step-by-step instructions, keyed by the checklist row id.
// Every row here is on the real iPhone Duo with Settings › Debug › Simulate fold OFF.
// "Open the live session in multiview" always means: tap Race Weekend at the bottom, under
// Live now tap the session's tile, tap Watch multiview, and tap Watch live if it asks.
Object.assign(window.STEPS, {
  // ---- The mode sweep (T-M) ----
  "l-all": {
    before:
      "The iPhone Duo with the app installed (see Before you start: The phone) and Simulate fold off. Steps 1 to 10 in **practice**; steps 11 to 17 in the **race**.",
    steps: [
      "Practice: open the app. If it says you're signed out, tap **Sign in** at the top right, then **Sign in with F1 TV**, and sign in with your F1 TV email and password.",
      "Tap **Race Weekend** at the bottom. Under **Live now**, tap the practice session's tile.",
      "On its page, tap **Watch multiview**. If it asks, tap **Watch live**. Watch 1 minute with the phone open flat.",
      "Tap the X button at the top left (**Close**) to close it. (If the buttons at the top are hidden, tap the small ••• at the top edge first.)",
      'Back in **Race Weekend**, look at the top: a banner with the session\'s name, "Multiview · Live" and **Resume**. Tap **Resume**.',
      "Note which feeds play and the session clock.",
      "Fold the phone half-way and hold it like a book (book). Wait 10 seconds.",
      "Turn it so the fold runs left to right and the top half stands up (laptop). Wait 10 seconds.",
      "Close the phone (closed). Wait 10 seconds and look at the outer screen.",
      "Open it flat again. Wait 10 seconds.",
      "Race, before the start: close the video. Tap the gear (**Settings**) at the top right.",
      "Under **Haptics**, check **Haptics** is on, and **Yellow flag**, **Safety car**, **Red flag** and **Chequered flag** are on.",
      "Under **Dynamic Island**, switch on **Show on the Lock Screen and Dynamic Island** and **Alerts for red flags and safety cars**. Tap **Done**.",
      "Open the race in multiview and watch. Each time a flag shows (a yellow flag, a safety car), notice whether the phone buzzes.",
      "During the race, press the side button once to lock the phone, then press it again to wake it. Look at the Lock Screen.",
      "Unlock and go to the home screen (swipe up from the bottom edge). Look at the Dynamic Island at the top of the screen.",
      "At the chequered flag, notice the buzz.",
    ],
    expect:
      'The sign-in sheet closes by itself once you\'re in. **Resume** opens the multiview again, live, with the same feeds. Folding and unfolding (steps 7 to 10) keeps the same feeds playing, at the same moment, with no restart. In the race, a buzz comes with each flag, as the picture shows it (never before). The Lock Screen and the Dynamic Island show the race: flag, lap ("Lap 23/71") and positions.',
    wrong:
      "Mark **Problem**. Write which step and which pose, what you expected and what you saw (a feed that changed, the video restarting, no buzz, nothing on the Lock Screen). Take a screenshot (see Before you start: Taking a screenshot) of the Lock Screen or the Island if they look wrong.",
  },
  "l-flat": {
    before:
      "The iPhone Duo, Simulate fold off. Steps 1 to 7 in **practice**; steps 8 to 13 in the **race**; steps 14 to 17 any time (no live session needed).",
    steps: [
      "Practice: open the live practice session in multiview (**Race Weekend** › **Live now** › the session › **Watch multiview** › **Watch live** if it asks).",
      "Open the phone fully flat.",
      "If fewer than four pictures play, tap **Feeds** at the top right. The list shows the slots (**Main**, 2, 3, 4); tap one that reads **Pick a feed**, then tap a feed under **This session's feeds**. Repeat until four slots have feeds. Tap **Done**.",
      "Tap **Switch layout** in the top bar. Watch the new layout for 20 seconds.",
      "Tap **Switch layout** again, and again, watching each layout 20 seconds, until the first layout comes back. Count the layouts.",
      "One of the layouts is the Director's Desk: the feeds with the timing tower and the track map beside them. Stay on it 1 minute and tap a car in the tower: its onboard joins the feeds.",
      "Tap the X button at the top left (**Close**) to close.",
      "Race: open the race in multiview, open flat, with four feeds.",
      "Tap **Switch layout** until the Strategy Lab shows (**Stints**, **Pace** and **Pit now?**). Or tap **Strategy** in the top bar.",
      "Watch it for 10 laps: the stints should grow lap by lap and change when a car pits.",
      "Tap **Then and Now** in the top bar. A list of past races at this circuit that F1 TV has opens. Tap one.",
      "The pane opens: the live race on one side, the past race on the other. (If F1 TV won't play two at once, a card says \"F1 TV won't play two races at once on this account\".)",
      "Tap **Mark lights out** at the moment the past race's lights go out, then **Line up the starts**.",
      "Close the pane with its X (**Close**), then close the video.",
      "Any time: tap **Archive** at the bottom, then **Atlas** at the top.",
      "Under **Pick a circuit**, tap the search field at the top, type Interlagos (or sao) and tap the circuit.",
      "Look at the list of races there; tap **Watch** on one and let it play 10 seconds; close it.",
      "Switch on **Show results** at the top of the list and read a race's result.",
    ],
    expect:
      "Practice: three flat layouts for four feeds plus the data ones (the Director's Desk and the Strategy Lab); every layout fills the screen with no black or frozen tiles. Race: the Strategy Lab's stints and pace follow the race. Then and Now plays the past race you picked beside the live one and lines the starts up. The Atlas lists every race at the circuit since 1981, with **Watch** on those F1 TV has, and its results.",
    wrong:
      "Mark **Problem**. Write which layout or panel, which session and what was wrong (a black tile, a frozen tile, wrong stints). Take a screenshot of it.",
  },
  "l-book": {
    before:
      "The iPhone Duo, Simulate fold off, and wired or Bluetooth headphones for Rivals. Steps 1 to 5 in **practice**; steps 6 to 20 in the **race**.",
    steps: [
      "Practice: open the live practice session in multiview with four feeds (**Feeds** › fill four slots › **Done**).",
      "Fold the phone half-way and hold it like an open book, one half in each hand (book).",
      "Tap **Switch layout**. Watch the new layout 20 seconds.",
      "Keep tapping **Switch layout** until the first layout comes back. Each layout should use the two screens on each side of the fold.",
      "Close the video.",
      "Race: open the race in multiview with the main feed and at least two onboards, and hold the phone in book.",
      "Tap **Switch layout** until one screen shows an onboard and the other shows the logbook (**Radio**, **Laps**, **Stops**, **Race control**). This is Onboard and Logbook. Watch it for 5 laps.",
      'Put on headphones. Tap **Switch layout** until each screen shows one onboard with a strip ("Left ear · …" and "Right ear · …"). This is Ear-Matched Rivals.',
      "Listen for each driver's radio in the ear on their side. Watch it for 5 laps.",
      "Take the headphones off. Close the video.",
      "Tap the gear (**Settings**). Under **Mirror Lap**, check **Gap on the hinge** is on. Tap **Done**.",
      "Open the race in multiview again, in book. Tap **Switch layout** until Mirror Lap shows (two cars, one per screen, with the gap in a strip down the fold).",
      "If it asks, pick two cars. Watch for 3 laps: both cars should reach each corner together, with the gap on the hinge strip.",
      "Open and close the phone a little while Mirror Lap shows. The strip should stay on the fold.",
      "Close the video. Tap the gear (**Settings**). Under **Team radio**, switch on **Hinge mixer**. Tap **Done**.",
      "Open the race in multiview again, in book.",
      "Close the phone slowly until the halves are closer than a right angle (tighter than an L, about 70°): the commentary gets quieter and the radio louder.",
      "Open it slowly until it is nearly flat (about 160°): the commentary comes back and the radio goes quieter.",
      "Do the same in laptop.",
      "When done, switch **Hinge mixer** off again in Settings › Team radio (the hinge dial needs it off).",
    ],
    expect:
      "Every book layout uses the two screens on each side of the fold, nothing crosses the crease badly, and the feeds keep playing. Onboard and Logbook fills its four lists as the race goes. Rivals plays each driver in their own ear with headphones. Mirror Lap holds the two cars level with the gap on the hinge, on the real fold. The hinge mixer changes the sound smoothly as you open and close.",
    wrong:
      "Mark **Problem**. Write the layout (describe what each screen showed), the lap, and what went wrong (strip off the fold, sound wrong in an ear, mixer jumping). Take a screenshot.",
  },
  "l-laptop": {
    before:
      "The iPhone Duo, Simulate fold off. Steps 1 to 7 in **practice**; steps 8 to 14 in the **race**. Settings › **Predictions** must be on for the Prediction Pad (it is on unless you turned it off).",
    steps: [
      "Practice: open the live practice session in multiview with one feed (**Feeds** › **Clear all**, then tap the **Main** slot and pick the main feed › **Done**).",
      "Fold the phone half-way, set the bottom half on a table and stand the top half up (laptop).",
      "With one feed, the first layout is the Scrub Deck: the picture on top and the lap chart you can drag along below. Drag along it and let go.",
      "Tap **Switch layout**: the Race Engineer's console shows below the picture (the tower and the car's details). Tap a car.",
      "Tap **Feeds**, add a second and third feed, tap **Done**, and tap **Switch layout** through every laptop layout.",
      "Watch each one 20 seconds.",
      "Close the video.",
      "Race, at least 10 minutes before lights out: open the race in multiview, in laptop.",
      'Tap **Switch layout** until the Prediction Pad shows (**Winner**, **Podium**, **Fastest lap**, **Safety car?** and "Locks at lights out").',
      "Make your calls: a winner, a podium, a fastest lap and the safety car.",
      "Watch lights out. Look at the pad.",
      "After lights out, try the in-race calls (**Next to pit**, **Safety car in the next 10 laps?**).",
      "After the race, close the video. Tap the gear (**Settings**), then **Your calls** under **Predictions**.",
      "Look at the race's card.",
    ],
    expect:
      "The Scrub Deck and Race Engineer follow the picture and answer taps. Every laptop layout keeps the picture on the top half. The pad takes calls before the start, shows **Locked** at lights out, takes in-race calls after, and **Your calls** shows the race's card with your score.",
    wrong:
      "Mark **Problem**. Write which layout, the moment (before or after lights out) and what was wrong. Take a screenshot of the pad or layout.",
  },
  "l-closed": {
    before:
      "The iPhone Duo, Simulate fold off, in the **race**. Before the race, in Settings › **Closed phone**, check the **Event cards** switches are on and **Recap after the flag** is on.",
    steps: [
      "Open the race in multiview and close the phone. The outer screen shows the race picture.",
      "Swipe up on the outer screen: the **Radio Scanner** shows a driver's team radio.",
      "Swipe up again: the **Gap Thermometer** shows the gap between two cars. Swipe sideways for another driver or pair.",
      "Swipe down twice to get back to the picture.",
      'Wait for an event (a pit stop, a pass, a yellow flag): a card slides in with "Unfold to see".',
      'Open the phone while the card shows. The video jumps back to the moment of the event, with "Rewound to … — Back to where you were" at the top.',
      "Tap that line to go back to where you were.",
      "Close the phone again. Press the side button so the screen goes off. Wait 1 minute.",
      "Press the side button again. Note whether the app is still in front on the outer screen, and whether cards or buzzes came while it was off.",
      "At the chequered flag, keep watching with the phone closed.",
      'After the flag, close the phone (if it was open). The recap plays: six cards ("Recap": the podium, the top ten, the fastest lap, the most places gained, team radio, your driver\'s race). Swipe to skip one.',
      "Open and close the phone again. Note whether the recap plays a second time.",
    ],
    expect:
      'The outer screen shows Picture, Radio Scanner and Gap Thermometer by swiping up and down. A card\'s "Unfold to see" jumps back to the event when you open the phone, and the line at the top takes you back. The recap plays once, after the flag, with six cards. Write down what the screen-off test showed (step 9): that is the answer to O6.',
    wrong:
      "Mark **Problem**. Write which page or card, the lap, and what you saw. Take a screenshot of the outer screen (see Before you start: Taking a screenshot).",
  },
  "l-standing": {
    before:
      "The iPhone Duo, Simulate fold off, a table, and the charger unplugged. Steps 1 to 3 before a session starts; steps 4 to 8 in **qualifying**; steps 9 to 14 in the **race**. In Settings › **Kitchen Board**, check **Keep the screen on** is on.",
    steps: [
      "Before a session starts: tap **Race Weekend** at the bottom, then **Countdown Lamp**.",
      'Stand the phone half-open on its edges, like a book on a table (standing). Watch the lamp: "Lights out in" and the next session.',
      "Tap the lamp once and tap **Close**.",
      "Qualifying: open qualifying in multiview, open flat.",
      "Tap **Kitchen Board** in the top bar.",
      "Stand the phone half-open on the table (standing). The board shows the lap, the flag and the order, big enough to read from a few steps away.",
      "Watch the board through one part of qualifying (Q1).",
      "Tap the board once to show its controls, then tap **Close**.",
      "Race: write down the battery percentage. Open the race in multiview and tap **Kitchen Board**.",
      "Stand the phone and leave the board up for the whole race.",
      "Every 15 minutes, write the battery percentage and whether the phone feels warm.",
      "After the flag, tap the board once and tap **Close**, then close the video.",
      "Show a plain white picture full screen (a white photo in Photos, or a blank page in Safari) and look closely at where the board's numbers were.",
      "Note any ghost of the board left on the screen (burn-in).",
    ],
    expect:
      "The Countdown Lamp counts to the next session. The Kitchen Board follows the session and stays readable; the screen stays on. Battery and heat are noted every 15 minutes; the phone gets warm at most, never too hot to hold, and no ghost image stays after the race.",
    wrong:
      "Mark **Problem** if the board stopped, the screen went off, the phone got hot, or a ghost image stayed. Write the battery list into the note in any case. Take a photo of any burn-in with another phone or camera.",
  },
  "l-between": {
    before:
      "The iPhone Duo, Simulate fold off. Steps 1 to 6 before the weekend's first session; steps 7 to 9 after any session; steps 10 to 14 in the **race**.",
    steps: [
      "Tap **Race Weekend** at the bottom, then **Calendar** at the top left.",
      "Check this weekend's sessions show under **Upcoming**, in your time.",
      "Tap the bell at the top right (**Session reminders**).",
      "Switch on **Session reminders**. If iOS asks to allow notifications, tap **Allow**.",
      "Set **How early** (for example 15 minutes). Tap **Done**.",
      'Wait for the next session: the reminder arrives at that time (see the row "A real reminder").',
      "After a session ends, go back to **Race Weekend**. Look at the **Up next** row at the top.",
      'Read each tile and its reason (for example "After the …", "Catch up").',
      "Check nothing in it gives away a result you haven't watched (see the row \"Up next's spoiler check\").",
      "Race: before the race, tap the gear (**Settings**) and check **Driver of the Day reminder** is on (under **Driver of the Day**). Tap **Done**.",
      "Open the race in multiview and watch to the end.",
      'At 6 laps to go, a note shows: "Driver of the Day — vote on F1\'s site".',
      "Tap **Vote**: F1's page opens in a sheet. Close it.",
      "Watch on; the note doesn't come back.",
    ],
    expect:
      "The Calendar lists the weekend's sessions in your time. The reminder is set. Up next shows sensible next videos with no spoilers. The Driver of the Day note shows once at 6 laps to go and **Vote** opens F1's page.",
    wrong:
      "Mark **Problem**. Write which part (Calendar, reminder, Up next, Driver of the Day) and what you saw. Take a screenshot.",
  },
  "l-radio": {
    before:
      "The iPhone Duo, Simulate fold off, in the **race** (practice also has radio, but its list is by time, not by lap). In Settings › **Team radio**, switch on **Transcripts**. The first time, iOS may download its English speech model.",
    steps: [
      "Open the race in multiview.",
      "Tap **Radio** in the top bar. The team radio list opens.",
      'Watch the list for 10 laps. New clips appear under lap headings ("Lap 12").',
      "Tap a clip: it plays and the feeds go quiet.",
      'Under the clip, "Transcribing…" shows, then its words.',
      "Tap the chips at the top (**All**, **My driver**, **Driver**) to filter.",
      "Tap **Radio** again to close the list.",
    ],
    expect:
      "Clips appear only once the picture reaches them, under the right lap. Each played clip gets a transcript on the phone within a few seconds. The feeds' sound comes back after the clip.",
    wrong:
      'Mark **Problem**. Write the lap, the driver and what went wrong (no clip, wrong lap, no transcript, "Couldn\'t load this clip"). Take a screenshot of the list.',
  },

  // ---- The experiments (T-E): mark keep or drop ----
  e1: {
    before:
      "The iPhone Duo, Simulate fold off, in **practice** (the dial needs a session with timing). The hinge dial only works with the hinge mixer off, and with four feeds or fewer.",
    steps: [
      "Tap the gear (**Settings**). Under **Team radio**, check **Hinge mixer** is off.",
      "Scroll to **Experiments** and switch on **Hinge dial**. Tap **Done**.",
      "Open the live practice session in multiview with two to four feeds.",
      "Hold the phone in book (half-open, fold up and down).",
      'Start with the halves at a right angle, an L shape: the chip says "Data". Open it slowly towards flat. A chip names the stop each time it changes: "Data" up to just past the L (about 100°), "Picture and data" in between, "Picture" once it is clearly wider than an L, about half-way from the L to flat (about 130° and more).',
      "Close it slowly back through the three stops.",
      "Rest the phone just past an L shape (about 100°, the line between Data and Picture and data) for 30 seconds, as if watching.",
      "Rest it about half-way between the L and flat (about 130°, the line between Picture and data and Picture) for 30 seconds.",
      'Tap **Switch layout**: a chip says "Dial paused". Move the hinge: nothing changes until you fold to another pose.',
      "Do steps 4 to 8 again in laptop (bottom half on the table).",
      "Press **Keep** or **Drop** on this row and write one line of why.",
    ],
    expect:
      "The layout steps between more data and more picture as you open and close, the chip names each stop for 2 seconds, and resting near a line doesn't make it flick back and forth.",
    wrong:
      "Mark **Problem** as well if the layout flicked while resting, jumped two stops, or didn't follow. Write the pose and roughly the angle. A short screen recording helps (Control Center › Screen Recording).",
  },
  e2: {
    before:
      "The iPhone Duo, Simulate fold off, charger unplugged. Steps 1 to 10 through a whole **practice** session; step 11 in the **race**. The app doesn't show iOS's thermal state, so note the warm message, the battery and how warm the phone feels.",
    steps: [
      "Tap the gear (**Settings**). Under **Experiments**, switch on **More than four feeds**. Tap **Done**.",
      "Write down the battery percentage and the time.",
      "Open the live practice session in multiview.",
      "Tap **Feeds**. The list now has nine slots (**Main**, 2 to 9). Tap each one that reads **Pick a feed** and tap a feed under **This session's feeds**, until all nine have feeds. Tap **Done**.",
      'Open the phone flat and tap **Switch layout** through the layouts ("Main and five", "Grid").',
      "Fold to book and laptop and look at their layouts too.",
      "Every 15 minutes, write the battery percentage, whether the phone feels cool, warm or hot, and whether feeds stall.",
      'Watch for the note "The phone is warm — showing four feeds" at the top: write the time it shows. Feeds 5 to 9 pause while it shows.',
      "Write the time the note goes and the feeds come back.",
      "At the end of the session, write the battery percentage.",
      "Race: open the race in multiview with as many feeds as play without stalls; write how many held, then press **Keep** or **Drop** and write one line of why.",
    ],
    expect:
      "Nine feeds play in practice, in every pose's layouts. If the phone warms up, the warm note shows, feeds 5 to 9 pause, and they come back after it has cooled for 2 minutes. You have a list of battery and warmth every 15 minutes.",
    wrong:
      "Mark **Problem** as well if feeds stalled, the phone got too hot to hold, or the note never came though the phone was hot. Put your 15-minute list in the note either way.",
  },
  e3: {
    before:
      "The iPhone Duo, Simulate fold off, in the **race**, from before lights out. You need four or more onboards playing.",
    steps: [
      "Tap the gear (**Settings**). Under **Experiments**, switch on **Watch This Corner**. Tap **Done**.",
      "Open the race in multiview, open flat.",
      "Tap **Feeds** and fill the slots with onboards until four or more onboards play. Tap **Done**.",
      "Tap **Watch This Corner** in the top bar. **Pick a corner** opens.",
      "Tap **Turn 1**.",
      'Watch the start and the first laps. The main tile cuts to each car\'s onboard as it reaches Turn 1, and a chip says "… into Turn 1" (or "Waiting for a car at Turn 1").',
      "Watch 5 laps.",
      "Tap **Stop** on the chip. The tiles go back as they were.",
      "Press **Keep** or **Drop** and write one line of why.",
    ],
    expect:
      "Cuts come as each car with an onboard reaches Turn 1, with no glide; the chip names the car; **Stop** puts the tiles back.",
    wrong:
      "Mark **Problem** as well if cuts came late, to the wrong car, or the new main feed stayed blurry for long. Write the lap and the car.",
  },
  e4: {
    before:
      "The iPhone Duo, Simulate fold off. Steps 1 to 9 in the **race**; steps 10 to 15 after it, on the São Paulo race replay (any replay works); steps 16 to 19 with AirPods.",
    steps: [
      "Tap the gear (**Settings**). Under **Experiments**, switch on **Voice questions**.",
      "iOS asks for the microphone: tap the button that allows it. Then it asks for speech recognition: allow that too.",
      "Check the switch stays on. Tap **Done**.",
      "Race: open the race in multiview.",
      'Press and hold **Ask** in the top bar. It turns to "Listening…".',
      'Say "Where is Hamilton?" and let go. An answer card shows for 8 seconds.',
      'Do the same with: "Gap between Norris and Piastri?"',
      '"What tyres is Verstappen on?"',
      '"How many laps to go?" and "When is the next race?"',
      'Ask something off-topic, for example "What\'s the weather?": the card shows the help line.',
      "After the race: open the São Paulo race replay in multiview and pause it.",
      "Swipe down from the top right corner to open Control Center and tap the aeroplane button (airplane mode on).",
      'Close Control Center. Hold **Ask** and say "Where is Hamilton?". Let go.',
      'Ask "How many laps to go?".',
      "Open Control Center and turn airplane mode off again.",
      "Close the video.",
      "Put in AirPods and play the replay in multiview, so the feeds' sound is in the AirPods.",
      "Hold **Ask** and ask one question. Listen while you hold it and after you let go.",
      "Note whether the sound switched to the AirPods' phone-call quality, or stayed music quality.",
      "Press **Keep** or **Drop** and write one line of why.",
    ],
    expect:
      'The switch stays on after both prompts. Each question gets a right answer from the race (for example "Hamilton is P4, 1.2 s behind Norris."), and the off-topic one gets "Ask about positions, gaps, tyres, stops, the lap, the flag, the fastest lap or the next session." In airplane mode the answers still come. With AirPods, the feeds go quiet while you hold **Ask** and come back in the AirPods when you let go, still in music quality.',
    wrong:
      "Mark **Problem** as well if the switch went back off (copy the line under it), one of the five questions got a wrong answer or the help line, or the sound didn't come back. Write the exact words you said and the answer.",
  },
  e5: {
    before:
      "The iPhone Duo, Simulate fold off, a table, and someone sitting opposite you. Any live session works; do it in **practice**. The tent works only in laptop or book.",
    steps: [
      "Tap the gear (**Settings**). Under **Experiments**, switch on **Two-audience tent**. Tap **Done**.",
      "Open the live practice session in multiview.",
      "Put the phone on the table in laptop: the bottom half flat, the top half upright facing you. The outer screen, on the back of the upright half, faces the person opposite (tent).",
      "Ask them what the outer screen shows. Wait 1 minute.",
      "Tap **Tent** in the top bar. A small panel opens with two rows, **Outer screen** and **Driver**, each with a back and a forward arrow.",
      "Tap the forward arrow beside **Outer screen** to go from Picture to Radio to Gap; ask what they see each time.",
      "Tap the forward arrow beside **Driver** to change the driver.",
      "Turn the phone to book on the table and ask again.",
      'If the outer screen stayed dark, close the video, open Settings and look under **Two-audience tent** for "The outer screen isn\'t offered to apps while the phone is open".',
      "Press **Keep** or **Drop** and write one line of why.",
    ],
    expect:
      "The person opposite sees the race on the outer screen (Picture, then Radio and Gap pages), while you keep the full app on the inner screen. If iOS doesn't offer the outer screen while open, the line in step 9 shows and the experiment can be dropped.",
    wrong:
      "Mark **Problem** as well if the outer screen showed something wrong or went black on Picture. Write which half had the outer screen, which way up it was, and what showed. Answer O1 in the note.",
  },
  e6: {
    before:
      "The iPhone Duo, Simulate fold off, a table and a second person. Do it in **practice** (any live session with timing). The Race Table is offered with 2 to 4 feeds, not with more than four.",
    steps: [
      "Tap the gear (**Settings**). Under **Experiments**, switch on **Race Table**. Tap **Done**.",
      "Open the live practice session in multiview with two onboards (**Feeds**, two slots, **Done**).",
      "Open the phone flat on the table between you, each person at a short end.",
      "Tap **Switch layout** until the last layout: each half turns to face its own end. This is the Race Table.",
      'Each person reads their own strip (for example "HAM P4 · 1.2 to NOR").',
      "Person one taps **Change car** on their half once. Their half moves to another car.",
      "Person two taps **Change car** on their half once.",
      "Each person taps **Sound here** on their half in turn.",
      "Each person taps their own tile once and drags it onto the other once.",
      "Press **Keep** or **Drop** and write one line of why.",
    ],
    expect:
      "Both halves face their viewer and the strips read the right way up from each end. Each **Change car** changes only that half's car; **Sound here** moves the sound to that half. Taps land where the buttons are drawn.",
    wrong:
      "Mark **Problem** as well if a tap missed its button, the screen turned, or a change car didn't land. Write which half and what happened. Answer O4 and O8 in the note (did the halves split at the fold?).",
  },
  e7: {
    before: "The iPhone Duo, Simulate fold off, a table, in **qualifying**.",
    steps: [
      "Tap the gear (**Settings**). Under **Experiments**, switch on **Kitchen Board starts by itself**. Tap **Done**.",
      "Open qualifying in multiview (or play one feed).",
      "Fold to book and stand the phone half-open on its edges on the table, like a book (standing). Don't touch it.",
      "Time how long it takes for the Kitchen Board to open by itself (it should be about 15 seconds).",
      "Leave it for 1 minute.",
      "Pick the phone up. The board closes.",
      "Stand it again and wait for the board. Tap the board once to show its controls, then tap **Close**.",
      "Leave it standing 1 minute: the board should stay closed.",
      "Pick the phone up and stand it again: the board opens again after about 15 seconds.",
      "Press **Keep** or **Drop** and write one line of why.",
    ],
    expect:
      "The board opens about 15 seconds after the phone stands still, closes when you pick it up, and after a **Close** by hand stays closed until the phone is picked up and stood again. No permission prompt appears.",
    wrong:
      "Mark **Problem** as well if it never opened, opened while held, or kept opening. Write the seconds you timed and what the phone stood on.",
  },
  e8: {
    before:
      "The iPhone Duo, Simulate fold off, in the **race**. The hinge mixer is beta 4's, with its own switch; it and the hinge dial never run together.",
    steps: [
      "Tap the gear (**Settings**). Under **Experiments**, check **Hinge dial** is off.",
      "Under **Team radio**, switch on **Hinge mixer**. Tap **Done**.",
      "Open the race in multiview and hold the phone in book.",
      "Close it slowly until the halves are closer than a right angle (tighter than an L, about 70°): more radio, less commentary. A small bar shows the mix.",
      "Open it slowly until it is nearly flat (about 160°): more commentary, less radio.",
      "Use it for 10 laps as you would watching.",
      "Do the same in laptop for 5 laps.",
      "Press **Keep** or **Drop** and write one line of why.",
      "Switch **Hinge mixer** off again if you drop it.",
    ],
    expect:
      "The mix follows the hinge smoothly, with no jumps or crackles, and resting still keeps it steady.",
    wrong:
      "Mark **Problem** as well if the sound jumped, crackled or didn't follow. Write the pose and roughly the angle.",
  },

  // ---- Live only ----
  "l7-nine": {
    before:
      "The iPhone Duo, Simulate fold off, in **practice**, with Settings › Experiments › **More than four feeds** on. You can do this together with T-E2.",
    steps: [
      "Open the live practice session in multiview.",
      "Tap **Feeds**. Tap each slot that reads **Pick a feed** (there are nine, **Main** and 2 to 9) and tap a feed under **This session's feeds**, until nine have feeds. Tap **Done**.",
      "Count how many tiles show a moving picture after 1 minute.",
      "Note any tile that stays black or shows a short message instead of a picture.",
      "Watch 10 minutes.",
    ],
    expect: "All nine live feeds play: F1 TV gives each its keys, and none is refused.",
    wrong:
      "Mark **Problem**. Write how many played, which ones didn't, and any message on a tile. Take a screenshot. That number is the answer to O9.",
  },
  "l7-table": {
    before:
      "The iPhone Duo, Simulate fold off, in **practice** (a live session), with Settings › Experiments › **Race Table** on. Do the row T-E6 first.",
    steps: [
      "Open the live practice session in multiview with two onboards and lay the phone flat.",
      "Tap **Switch layout** until the Race Table shows (each half faces an end).",
      "Tap **Change car** on one half. Wait 20 seconds for that car's feed to arrive.",
      "Tap **Change car** on the other half straight after the main feed changes (for example after a swap or **LIVE**).",
    ],
    expect:
      "A car whose feed hasn't answered yet lands on its half once it does. If the main feed's landing counts as a seek and the car is dropped, tapping **Change car** again brings it.",
    wrong:
      "Mark **Problem** if a car never landed after a second **Change car**. Write how long you waited and what the half showed.",
  },
  "l6-reminder": {
    before:
      'The iPhone Duo, Simulate fold off. Set it up the day before; the reminder comes before the next session F1 TV lists (**practice** if you leave "Only qualifying, sprints and races" off).',
    steps: [
      "Open the app so it loads F1 TV's schedule.",
      "Tap the gear (**Settings**). Under **Calendar**, switch on **Session reminders**. If iOS asks, tap **Allow**.",
      "Set **How early** (for example 15 minutes). Leave **Only qualifying, sprints and races** off. Tap **Done**.",
      'Wait for the notification before the session ("… starts in 15 minutes").',
      "When the session is live, tap the notification (or a later one) on the Lock Screen.",
      "On a sprint weekend: switch on **Only qualifying, sprints and races** and check the Calendar's reminders include the Sprint and Sprint Qualifying.",
    ],
    expect:
      "The notification arrives at the time you set, before the right session. Tapped while the session is live, the app opens that session's page.",
    wrong:
      "Mark **Problem**. Write when it came (or that it didn't), which session it named, and what the tap opened. Take a screenshot of the notification.",
  },
  "l6-board": {
    before:
      "The iPhone Duo, Simulate fold off, in **qualifying**, with a TV showing the same session to compare. No video playing in the app.",
    steps: [
      "Close any video. Tap **Race Weekend** at the bottom.",
      "While something is live, a **Kitchen Board** button shows beside **Countdown Lamp**. Tap **Kitchen Board**.",
      "Stand the phone. The board follows live timing with no video.",
      "Tap the board once to show its controls (they stay 4 seconds after each tap). Under **Match my TV**, tap −5, −1, +1 or +5 until the board's flag and lap change when your TV's do.",
      'Read the line "Timing … s behind live" and write the number: that is the delay on your connection.',
      "Check the board's clock reads the time now minus that delay.",
      "Write whether the board shows timing at all for this session (a live tile without its own timing link should get one from the video's details).",
      "Tap the board again to show its controls and tap **Close**.",
    ],
    expect:
      "The board shows live timing held back to match your TV, its clock is now minus the delay, and the delay line shows the seconds you set. No next-live offer shows on the board (that only shows in the players).",
    wrong:
      "Mark **Problem** if the board had no timing, or couldn't be matched to the TV. Write the delay you found and what was wrong. Take a screenshot.",
  },
  "l6-ring": {
    before:
      "The iPhone Duo, Simulate fold off, in the **race**. In Settings › **Dynamic Island**, both switches on (**Show on the Lock Screen and Dynamic Island**, **Alerts for red flags and safety cars**).",
    steps: [
      "Open the race in the app and start watching.",
      "Swipe up from the bottom edge to go to the home screen. Look at the Dynamic Island.",
      "Lock the phone (side button) and wake it. Look at the Lock Screen.",
      "Through the race, check both now and then.",
      "If a red flag or safety car comes, note whether an alert shows on the Lock Screen.",
      "After the chequered flag, note the time. Check the Lock Screen every few minutes until the activity goes.",
    ],
    expect:
      "The Island and the Lock Screen show the flag, lap and positions all race. A red flag or safety car brings an alert. The activity ends about ten minutes after the flag.",
    wrong:
      "Mark **Problem**. Write what was missing or wrong, and when. Take a screenshot of the Lock Screen and the Island.",
  },
  "l6-dotd": {
    before:
      "The iPhone Duo, Simulate fold off, in the **race** (live). Settings › **Driver of the Day** › **Driver of the Day reminder** on.",
    steps: [
      "Open the race in multiview and watch to 6 laps to go.",
      'At 6 laps to go a note shows: "Driver of the Day — vote on F1\'s site". Tap **Not now**.',
      "Close the video, then open the race again from **Race Weekend**.",
      "Watch 1 lap: no second note.",
      "Drag the timeline back 10 laps and watch: no note while you are before 6 to go.",
      "(If the note hasn't come yet when you try this) open Mirror Lap or the Gap Thermometer's picker at 7 laps to go and keep it open past 6 to go: the note waits until it closes.",
    ],
    expect:
      "The note shows once, at 6 laps to go. **Not now** and coming back later bring no second note. A seek back hides it. With a Mirror Lap or Gap picker open, it waits until the picker closes.",
    wrong:
      "Mark **Problem**. Write the lap it showed (or that it didn't), and what you tapped. Take a screenshot of the note.",
  },
  "l6-upnext": {
    before:
      "The iPhone Duo, Simulate fold off. After the **race** has ended, before you have watched it to the end in the app.",
    steps: [
      "Tap **Race Weekend** at the bottom. Look at the **Up next** row.",
      "Read every tile: its title, picture and reason line.",
      "Check none shows the winner, a podium, or a result picture.",
      "Watch the race replay to the end (you can drag to the last minute), then close it.",
      "Look at **Up next** again.",
    ],
    expect:
      'Before and after watching, the tiles only say the kind of video and the weekend (for example "Race · 2026 … Grand Prix") on a plain block; never a winner, a podium or F1 TV\'s own thumbnail that could show one.',
    wrong:
      "Mark **Problem**. Write the tile's exact words. Take a screenshot (cover the result if you like).",
  },
  "b4-b-live-rival": {
    before: "The iPhone Duo, Simulate fold off, in **practice** (a live session), with headphones.",
    steps: [
      "Open the live practice session in multiview with two onboards.",
      "Hold the phone in book.",
      'Tap **Switch layout** until Ear-Matched Rivals shows (one onboard per screen, "Left ear · …" and "Right ear · …").',
      "Wait up to 30 seconds and watch the left screen.",
      "Listen with headphones for each driver's radio on their side.",
    ],
    expect:
      "Both onboards play, one per screen. The left rival may take a moment to reach the left screen, then stays.",
    wrong:
      "Mark **Problem** if the left screen stayed empty or wrong after 30 seconds. Write how long it took. Take a screenshot.",
  },
  "b4-l-multi": {
    before:
      "The iPhone Duo, Simulate fold off, in **practice** (a live session), with an F1 TV plan that has multiview.",
    steps: [
      "Tap **Race Weekend**. Under **Live now**, tap the practice session.",
      "Tap **Watch multiview**. If it asks, tap **Watch live**.",
      "Check four feeds play, and that each onboard shows the driver its name says.",
      "Tap **Feeds**, tap a slot, and pick a different feed. Tap **Done**.",
      "Check the new feed plays.",
      "Watch 10 minutes without touching it.",
      "If F1 TV refuses multiview, look for **Watch the main feed** and tap it.",
    ],
    expect:
      "Four live feeds play, the onboards are the right drivers, a swapped feed plays, and nothing stalls for 10 minutes. If F1 TV refuses, **Watch the main feed** still shows and plays the main feed.",
    wrong:
      "Mark **Problem**. Write which feed failed, any message on screen, and the time. Take a screenshot.",
  },
  "b4-l-stuck": {
    before:
      "The iPhone Duo, Simulate fold off, in **practice** (a live session). Watch for a stopped tile; you can't force one.",
    steps: [
      "Open the live practice session in multiview with four feeds.",
      "Watch for a tile whose picture stops (frozen, or a short message on it).",
      "When one stops, wait 30 seconds: it should come back by itself once.",
      "If it stops again, wait more than 1 minute, then tap **Feeds**, tap that slot and pick the same feed again. It should try again.",
      "Another time: tap **Feeds**, tap the stopped feed's slot and tap **Empty** to remove it, tap **Done**; then tap **Feeds** again, tap that slot (it reads **Pick a feed**) and pick the same feed back.",
    ],
    expect:
      "A stopped tile comes back by itself once. Picked again more than a minute later, it tries again. Removed and added back, it comes back straight away.",
    wrong:
      "Mark **Problem**. Write which feed, when it stopped, and which of the three ways didn't bring it back. Take a screenshot.",
  },
  "b4-l-radio": {
    before: "The iPhone Duo, Simulate fold off, in **practice** (a live session).",
    steps: [
      "Open the live practice session (multiview or one feed).",
      "Tap **Radio** in the top bar to open only the Radio panel.",
      "Leave it open for 20 minutes, watching the list.",
    ],
    expect:
      "New clips keep arriving at the top as the session goes on, without closing and reopening the panel.",
    wrong:
      "Mark **Problem** if no new clip came for a long time while the session had radio. Write the time of the last clip. Take a screenshot.",
  },
  "b4-l-edge": {
    before:
      "The iPhone Duo, Simulate fold off, in the **race** (live), watching at the live edge. Settings › **Closed phone** › **Event cards** on, and Settings › **Haptics** on.",
    steps: [
      "Open the race in multiview, live (**Watch live**).",
      "Close the phone. Wait for a card (a pit stop, a pass, a flag).",
      "Open the phone while the card shows: the video jumps back from the live edge to the event.",
      'Tap "Back to where you were" at the top: it goes back to the live edge.',
      "Tap **LIVE** in the bottom bar: it stays live.",
      "When a flag comes, note whether the buzz comes with the picture of the flag, or earlier (with the timing).",
      "Note anything that looks late.",
    ],
    expect:
      "The card's jump goes back from the live edge, Back returns to live, and **LIVE** still works. Each buzz lands with the picture, not before it.",
    wrong:
      "Mark **Problem**. Write the card, the lap and what went wrong (Back went somewhere else, LIVE didn't work, the buzz was early or late, by how many seconds).",
  },
  "l5-mirror": {
    before: "The iPhone Duo, Simulate fold off, in the **race** (live), from before the start.",
    steps: [
      "Open the race in multiview with at least two onboards, in book.",
      "Tap **Switch layout** until Mirror Lap shows; pick two cars if it asks.",
      "Watch the start: when the race starts, Mirror Lap makes one jump to line the cars up.",
      "Watch 10 laps. Note if the two cars swap places for tens of seconds for no reason.",
      "Close the video. Open the race again, open flat, and tap **Strategy** in the top bar (or **Switch layout** to the Strategy Lab).",
      "Watch 10 laps: the stints grow live and change when cars pit.",
    ],
    expect:
      "One alignment jump at the start, then the two cars stay level. The Strategy Lab's stints move on live. A rare swap of the pair for tens of seconds is known; note it if seen.",
    wrong:
      "Mark **Problem**. Write the lap, the cars, and what happened (more than one jump, a swap, stints not moving). Take a screenshot.",
  },
  "l5-pad": {
    before:
      "The iPhone Duo, Simulate fold off, in the **race** (live), from at least 10 minutes before lights out. Settings › **Predictions** on.",
    steps: [
      "Open the race in multiview, live, in laptop. Tap **Switch layout** until the Prediction Pad shows.",
      "Make pre-start calls (**Winner**, **Podium**, **Fastest lap**, **Safety car?**).",
      "At lights out, check the pre-start calls show **Locked**.",
      "After lights out, make in-race calls (**Next to pit**, **Safety car in the next 10 laps?**).",
      "Close the video. Play one feed of the race (tap the main feed's row on the race's page).",
      "Open only **Strategy**, then only the pad (**Predictions** in the top bar), and check both still follow the race.",
      'Close the single player. Open the race in multiview again and tap **Then and Now**: the live race (protected by FairPlay) should play as "Now" beside the clear classic race.',
      'If you join while a red flag reads "Inactive", note whether the pad treats it as before the start.',
    ],
    expect:
      'Pre-start calls before lights out, locked at lights out, in-race calls after, also in the single player with only the Strategy panel or the pad open. In Then and Now, the live race plays as "Now" beside the classic. A join during a red flag that reads "Inactive" counts as before the start until a car has a lap done.',
    wrong:
      "Mark **Problem**. Write the moment (before or after lights out), the call, and what was wrong. Take a screenshot of the pad.",
  },
});
