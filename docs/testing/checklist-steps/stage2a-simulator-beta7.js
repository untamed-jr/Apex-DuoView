// Stage 2a, in the simulator, Beta 7's experiments (T-S): step-by-step instructions, keyed by the checklist row id.
(function () {
  // ---------- Shared pieces (kept inside this function so they never clash with the other stage files) ----------

  // One thing to know for every row below: the app's Settings can only be opened from the three tabs
  // (Race Weekend, Paddock, Archive). While a multiview or a video is open, Settings can't be reached.
  // So anything set in Settings (a fake posture, a hinge angle, a Pretend button) is set BEFORE the
  // multiview is opened.
  var NOTE_SETTINGS = "Settings can't be opened while a multiview or a video is open, so everything in Settings is set before you open the multiview.";

  var BEFORE = "You need the simulator open with the app running and signed in to F1 TV (see Before you start). " + NOTE_SETTINGS;

  var OPEN_SETTINGS = [
    "If a multiview or a video is open, tap **Close** (the ✕ at its top left) so you are back on the app's pages.",
    "Tap the gear at the top right of the screen (**Settings**). Settings opens as a panel or a sheet; it has **Done** at its top right."
  ];

  var TO_EXPERIMENTS = "Scroll down near the bottom of Settings to the section **Experiments** (it is just above the section **Debug**).";

  var DONE = "Tap **Done** at the top right of Settings.";

  function foldSteps(posture, angle) {
    var s = [
      "Scroll to the very bottom of Settings, to the section **Debug**.",
      "Look at the switch **Simulate fold**. If it is off (grey), tap it so it turns on (green).",
      "Tap **Posture** and choose **" + posture + "**."
    ];
    if (angle) {
      s.push("Drag the **Hinge angle** slider until the number beside **Hinge angle** reads " + angle + "°. Let go. (Small moves of the mouse change it by 1°.)");
    }
    return s;
  }

  var OPEN_RACE_MV = [
    "Tap **Archive** (at the bottom of the screen, or in the side bar).",
    "Under **Seasons**, tap **2026**.",
    "Tap the São Paulo weekend (**São Paulo Grand Prix**).",
    "Under **Sessions**, tap the **Race** tile.",
    "On the race's page, tap **Watch multiview**.",
    "Wait until the feeds are playing and the button **Radio** has appeared in the bar at the top (that means the timing has loaded). This takes about 10 to 20 seconds."
  ];

  var OPEN_RACE_PLAYER = [
    "Tap **Archive** (at the bottom of the screen, or in the side bar).",
    "Under **Seasons**, tap **2026**.",
    "Tap the São Paulo weekend (**São Paulo Grand Prix**).",
    "Under **Sessions**, tap the **Race** tile.",
    "On the race's page, tap the first feed in the list of feeds (not **Watch multiview**). The race plays full screen in the single player.",
    "Wait until the small round buttons appear along the top (the map, the radio and others). That means the timing has loaded."
  ];

  var CONTROLS = "If the buttons along the top of the multiview have disappeared (they hide after 4 seconds), tap the picture once, or tap the small ••• at the top, to bring them back.";

  var FEEDS = "Tap **Feeds** (top right of the multiview). A list called **Feeds** opens with the slots **Main**, **2**, **3**, **4** (and up to **9** when More than four feeds is on). To change a slot, tap it, then tap a feed under **This session's feeds**, or **Empty** to clear it. The list goes back by itself. When finished, tap **Done**.";

  var ONBOARDS = "An onboard is a feed named after a driver (for example a row with a driver's name). The main race feed, Data and Tracker are not onboards.";

  var SHOT = "Take a screenshot: click the simulator window, then press Command (⌘) + S (it is saved to the Mac's Desktop).";

  function wrong(extra) {
    return "Write in the note what you did (which step) and what you saw instead. " + SHOT + (extra ? " " + extra : "");
  }

  // ---------- The rows ----------

  Object.assign(window.STEPS, {

    // ===== Settings › Experiments =====

    "s7-section": {
      before: "Do this row first, before any other Beta 7 row, while no experiment has been turned on yet. " + BEFORE,
      steps: [].concat(OPEN_SETTINGS, [
        TO_EXPERIMENTS,
        "Read the seven rows in the section, from the top. Each has a switch on the right, a name, and a grey line under the name.",
        "Read the grey text under the last row of the section (the section's footer)."
      ]),
      expect: "The heading **Experiments** sits just above **Debug**. Seven rows, in this order, every switch off (grey): **Hinge dial** (\"Open the phone wider for more picture, close it for more data. Book and laptop, with timing.\"); **More than four feeds** (\"Up to nine feeds in a multiview. Heavy on battery and heat; drops back to four when the phone is warm.\"); **Watch This Corner** (\"The main picture cuts to each car's onboard as it reaches the corner you pick.\"); **Voice questions** (\"Hold Ask and say a question about the race. Heard and answered on this iPhone; nothing is sent anywhere.\"); **Two-audience tent** (\"Open on a table, the outer screen shows the race to the person opposite.\"); **Race Table** (\"Flat on a table between two people: each half turns to face its viewer.\"); **Kitchen Board starts by itself** (\"Stand the phone half-open on a table during a session. Pick it up to close the board.\"). Three of them have a **More** row under them: More than four feeds, Voice questions and Kitchen Board starts by itself. Under the section: \"Experiments are off until you turn them on. Each is tried on the Duo, then kept or dropped.\"",
      wrong: wrong("Say which row is missing, out of order, already on, or has different words.")
    },

    // ===== E24 Hinge dial =====

    "s7-dial": {
      before: BEFORE + " The hinge angle can't be moved while you watch: for each stop you set the angle, then open the multiview and watch the first seconds. Use the default four feeds (the dial works with four feeds or fewer).",
      steps: [].concat(OPEN_SETTINGS, [
        "Scroll to the section **Team radio**. If **Hinge mixer** is on, tap it to turn it off.",
        TO_EXPERIMENTS,
        "Tap the switch **Hinge dial** so it turns on (green)."
      ], foldSteps("Book", 170), [
        DONE
      ], OPEN_RACE_MV, [
        "Watch the bottom of the main video as the timing loads: a small rounded label appears for 2 seconds. Note its word and the layout.",
        "Tap **Close** (✕, top left).",
        "Open Settings again (the gear, top right), scroll to **Debug** and set **Hinge angle** to 115°. Tap **Done**.",
        "Tap **Watch multiview** again (you are still on the race's page). Watch the label and the layout.",
        "Close, set **Hinge angle** to 80° the same way, tap **Done**, and tap **Watch multiview** again. Watch the label and the layout.",
        "Close again. In Settings › **Debug**, set **Posture** to **Laptop** and **Hinge angle** to 170°. Tap **Done**.",
        "Repeat the three opens for Laptop: 170°, then 115°, then 80°, closing the multiview and changing only **Hinge angle** in between.",
        "With the multiview still open (in Laptop at 80°): " + CONTROLS,
        "Tap **Switch layout** (the button with two circling arrows) once. Watch the bottom of the main video.",
        "Tap **Switch layout** once more.",
        "Tap **Close**. In Settings, scroll to **Team radio** and turn **Hinge mixer** on. Set **Hinge angle** to 170°. Tap **Done**.",
        "Tap **Watch multiview** and watch the first 20 seconds.",
        "Tap **Close**, open Settings and scroll to **Experiments**. Read the lines under **Hinge dial**."
      ]),
      expect: "Book: at 170° the label reads **Picture** and there is one video on each screen; at 115° it reads **Picture and data** and one screen shows timing data (map and tower) beside the video; at 80° it reads **Data**: an onboard on the left screen and a driver's logbook on the right. Laptop: at 170° **Picture**: only videos, no timing data (the laptop's first layout); at 115° **Picture and data**: video on top, the event strip and lap chart below (the Scrub Deck); at 80° **Data**: video on top and the console below (Race Engineer). Each label shows for about 2 seconds. The first tap on **Switch layout** changes the layout and shows **Dial paused** for 2 seconds; the second tap changes the layout again with no label. With **Hinge mixer** on: no label at all and the layout stays the one from last time; under **Hinge dial** in Settings the line \"Turn off the hinge mixer to use the hinge dial\". Known: closing the multiview ends a pause, so the pause holding until the posture changes can't be seen in the simulator (it is checked on the phone).",
      wrong: wrong("Say the posture, the angle, which label you saw (or none) and how the screen was laid out. Turn **Hinge mixer** off again afterwards.")
    },

    "s7-dial-laptop": {
      before: BEFORE + " Hinge dial on and Hinge mixer off (as in the row 'Hinge dial on the fake hinge slider').",
      steps: [].concat(OPEN_SETTINGS, [
        "Scroll to the section **Multiview**. Tap **When a feed is missing** and choose **Fit to the screen**."
      ], foldSteps("Laptop", 170), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        FEEDS + " Set slots **2**, **3** and **4** to **Empty**, so only **Main** has a feed. Tap **Done**.",
        "Watch the screen for 5 seconds: the layout, and the bottom of the video for a label.",
        "Tap **Close**. Open Settings, set **Hinge angle** to 115° in **Debug**, tap **Done**, and tap **Watch multiview** again. If four feeds come back, empty slots 2 to 4 again as above.",
        "Watch the layout and the label.",
        "Do the same with **Hinge angle** at 80°."
      ]),
      expect: "One feed, 170° (the Picture stop): the Scrub Deck stays (video on top, the event strip and lap chart below) and no label shows. This is left as built. 115°: the Scrub Deck with the label **Picture and data** for 2 seconds. 80°: Race Engineer (video on top, the console below) with the label **Data**.",
      wrong: wrong("Say the angle, the layout and the label (or none).")
    },

    "s7-dial-mixer": {
      before: "You need the simulator open with the app running (see Before you start). No multiview needs to be open.",
      steps: [].concat(OPEN_SETTINGS, [
        TO_EXPERIMENTS,
        "If **Hinge dial** is on, tap it to turn it off.",
        "Scroll up to the section **Team radio** and turn **Hinge mixer** on.",
        "Scroll back down to **Experiments** and turn **Hinge dial** on. Read the lines under **Hinge dial** straight away.",
        "Scroll up to **Team radio** and turn **Hinge mixer** off.",
        "Scroll down to **Experiments** and read the lines under **Hinge dial** again.",
        DONE,
        "Open Settings again (the gear, top right) and scroll to **Experiments**. Read the lines under **Hinge dial**."
      ]),
      expect: "As soon as **Hinge dial** is turned on (with the mixer on), a line appears under its footer: \"Turn off the hinge mixer to use the hinge dial\". Right after turning the mixer off, the line may still be there. After Done and opening Settings again, the line is gone.",
      wrong: wrong("Say at which step the line appeared or didn't, and when it went.")
    },

    "s7-dial-tn": {
      before: BEFORE + " Hinge dial on, Hinge mixer off. Moving the hinge while Then and Now's pane shows can't be done in the simulator (the hinge angle is only in Settings); this row checks what can be: no label under the pane, and a pause still holding after the pane closes.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Book", 170), [
        DONE
      ], OPEN_RACE_MV, [
        "Wait for the label **Picture** at the bottom of the main video to come and go.",
        CONTROLS,
        "Tap **Then and Now** in the top bar. A list of past races at this circuit opens.",
        "Tap any race in the list. The past race shows beside today's in a pane, and the other feeds pause.",
        "Watch for 10 seconds: is there any dial label?",
        "Tap **Then and Now** in the top bar again to close the pane. Watch the bottom of the main video.",
        "Now tap **Switch layout** once. Wait for **Dial paused** to come and go.",
        "Tap **Then and Now**, pick a race again, wait 10 seconds, then tap **Then and Now** again to close the pane.",
        "Watch the layout and the bottom of the main video for 5 seconds."
      ]),
      expect: "While the pane shows: no dial label at all. Closing the pane without a pause: the dial takes the hinge again: one video on each screen and the label **Picture** for 2 seconds. After **Switch layout** (\"Dial paused\"), closing the pane in the same posture: no label, and the layout stays the one Switch layout gave (the pause still holds).",
      wrong: wrong("Say whether a label showed under the pane, or after closing it, and which one.")
    },

    // ===== E25 More than four feeds =====

    "s7-nine": {
      before: BEFORE + " Plan 15 minutes. With nine feeds only one layout fits, so **Switch layout** may not show; you see the other layouts with five to seven feeds.",
      steps: [].concat(OPEN_SETTINGS, [
        TO_EXPERIMENTS,
        "Turn **More than four feeds** on."
      ], foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        FEEDS + " Fill all nine slots (**Main** to **9**), each with a different feed. Tap **Done**.",
        "Let it play for 10 minutes. Look at every tile now and then: do they all move and stay together?",
        "Tap one of the small tiles: it becomes the main (biggest) tile. Tap a small tile in slot 5 to 9 the same way.",
        "Press and hold a small tile for about a second, then drag it onto another tile and let go: the two trade places.",
        "Tap the speaker in the top right corner of a tile in slot 5 to 9: the red **SOUND** badge moves to that tile and you hear it.",
        "Open **Feeds** again and set slots **6** to **9** to **Empty** (five feeds). Tap **Done**. Tap **Switch layout** several times and look at each layout, then once more to come back.",
        "Tap **Close**. In Settings › **Debug** set **Posture** to **Book**, tap **Done**, tap **Watch multiview** and repeat: Switch layout through each layout. Fill slots up to **7** and look again.",
        "Do the same with **Posture** **Laptop**, then **Closed**."
      ]),
      expect: "Nine feeds play for 10 minutes without a stall or a crash. A tap makes a tile the main one; a hold and drag trades two tiles; the sound moves to any tile, feeds 5 to 9 too. Flat: with five or six feeds Switch layout offers \"Main and five\" (one big tile, five small) and \"Grid\"; with seven to nine a 3 × 3 grid. Book: a grid on each screen, and \"Main left\" (a big tile on the left screen) up to seven feeds. Laptop: one big tile on top, a grid below. Closed: two stacked feeds, the rest out of sight. The layouts have no names on screen.",
      wrong: wrong("Say how many feeds, which posture, how long it had played, and what stalled or looked wrong. If a tile froze, say which slot.")
    },

    "s7-warm": {
      before: BEFORE + " More than four feeds on, and nine feeds stored from the row 'Nine replay feeds for 10 minutes'. \"Pretend the phone is warm\" lasts 3 minutes from the tap, so open the multiview within 3 minutes. Plan 10 minutes.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        TO_EXPERIMENTS,
        "Under **More than four feeds**, tap **More**.",
        "Tap **Pretend the phone is warm**. Nothing visible happens here (its line only shows while a multiview is open). Note the time.",
        "Go back and tap **Done**."
      ], OPEN_RACE_MV, [
        "If fewer than nine tiles show, open **Feeds** and fill all nine slots, then tap **Done**.",
        "Look at the top of the multiview and at tiles 5 to 9.",
        "Make sure the red **SOUND** badge is on the main tile (tap the main tile's speaker if not). Then tap a paused tile (one of 5 to 9).",
        "Count how many tiles are moving.",
        "Tap the speaker in the corner of a paused tile (5 to 9).",
        "Count the moving tiles again. Then tap the speaker of the main tile to move the sound back.",
        "Leave it playing. Note the time when tiles 5 to 9 start moving again."
      ]),
      expect: "At once: \"The phone is warm — showing four feeds\" at the top, and tiles 5 to 9 stop moving (they may read \"Paused to keep the main feed smooth\"). A tap on a paused tile swaps it into the main spot, it plays, and the sound goes with it: four pictures move. Sound put on a paused tile: that feed plays too (five pictures) until the sound moves away, then it pauses again. About 5 minutes after the Pretend tap (3 minutes warm, then 2 cool), tiles 5 to 9 play again, in step with the main feed, and the line goes.",
      wrong: wrong("Say the time of the tap, when the line came and went, and how many tiles moved at each step.")
    },

    "s7-warm-seek": {
      before: BEFORE + " As the row 'The heat guard with Pretend the phone is warm', with the **Data** feed in one of slots 5 to 9 (its lap number makes the moment easy to read).",
      steps: [].concat(OPEN_SETTINGS, [
        TO_EXPERIMENTS,
        "Under **More than four feeds**, tap **More**, then **Pretend the phone is warm**. Go back and tap **Done**."
      ], OPEN_RACE_MV, [
        "Check that tiles 5 to 9 are paused and the line \"The phone is warm — showing four feeds\" shows. Note what the paused tiles show (the lap on the Data tile, where the cars are).",
        CONTROLS,
        "Drag the round knob on the long bar at the bottom (the scrubber) back by about 10 minutes, and let go.",
        "Wait 5 seconds and look at tiles 5 to 9 again."
      ]),
      expect: "Tiles 5 to 9 are still paused, but now show the earlier moment (an earlier lap on the Data tile). None of them keeps a picture from later in the race than the main feed.",
      wrong: wrong("Say what a paused tile showed before and after the drag (the lap number if you can read it).")
    },

    "s7-res": {
      before: BEFORE + " More than four feeds on. There is no number on screen for the picture size: this is judged by eye. The phone check repeats it.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        "If fewer than nine tiles show, open **Feeds** and fill all nine slots, then tap **Done**.",
        "Look closely at a small tile in slot 5 to 9 (they are under 320 points wide): its picture may be a little softer than the main tile's.",
        "Tap that small tile so it becomes the main tile. Watch it for 10 seconds.",
        "Tap the main tile's old feed (now small) to swap back if you like."
      ]),
      expect: "The small tiles in slots 5 to 9 can look slightly softer (they ask for at most 640 × 360). Once a feed is the main tile it sharpens within a few seconds; the main tile is never soft.",
      wrong: wrong("Say if the main tile looked soft, or a feed stayed soft after becoming the main one. If you can't tell by eye, write \"can't tell in the simulator\".")
    },

    "s7-four": {
      before: BEFORE + " More than four feeds on.",
      steps: [].concat(OPEN_SETTINGS, [
        "Scroll to the section **Multiview**. Tap **When a feed is missing** and choose **Keep four spots**."
      ], foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        FEEDS + " Set slots **5** to **9** to **Empty**, and **3** and **4** to **Empty** too (two feeds left). Tap **Done**.",
        "Count the spots on screen. Tap **Switch layout** through every layout and back.",
        "Open **Feeds** again. Tap slot **6** and pick any feed. Tap **Done**.",
        "Count the spots on screen again."
      ]),
      expect: "With two feeds: four spots, the empty ones reading \"Pick a feed\". Switch layout still offers the data layouts (for example the tower and the map beside the video). After a feed goes into slot 6: six spots (the empty ones read \"Pick a feed\"), laid out with the bigger grids.",
      wrong: wrong("Say how many spots showed each time and which layouts Switch layout offered.")
    },

    "s7-tap9": {
      before: BEFORE + " More than four feeds on. Four feeds in slots Main to 4 and slots 5 to 9 empty. Each part opens the multiview in a different posture, set in Settings first.",
      steps: [].concat(OPEN_SETTINGS, [
        "Scroll to **Multiview**. Set **When a feed is missing** to **Keep four spots**."
      ], foldSteps("Laptop"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        FEEDS + " Make sure **Main** to **4** have feeds and **5** to **9** are **Empty**. Tap **Done**.",
        "Tap **Switch layout** until the screen shows the video on top and the console (a list of cars) below: that is Race Engineer.",
        "Tap a car's row in the console whose onboard is not on screen yet. Watch the tiles and the console.",
        "Close. Set **Posture** to **Flat**, open the multiview again, and tap **Switch layout** until a tower (list of cars) and a map show beside the video (the Director's Desk). Tap a car on the map or a row in the tower.",
        "Close. Set **Posture** to **Book**, open again, and tap **Switch layout** until each screen has one onboard with a strip under it reading \"Left ear · …\" and \"Right ear · …\" (Rivals). Tap a strip's header and pick another driver.",
        "Tap **Switch layout** until each screen has one onboard with a one-line header over it and a gap down the fold (Mirror Lap). Tap a header and pick another driver.",
        "Close. In Settings › **Multiview**, set **When a feed is missing** to **Fit to the screen**. Tap **Done** and open the multiview again (Book).",
        FEEDS + " Set slot **4** to **Empty** and put a feed in slot **5**. Tap **Done**.",
        "Tap **Switch layout** to a layout with a tower or a console, if one is offered, and tap a car whose onboard isn't showing."
      ]),
      expect: "Race Engineer, the Director's Desk, Rivals and Mirror Lap: the tapped car's onboard replaces one of the four feeds (or fills an empty one of the four), never a fifth slot, and the console, tower, map or strips stay on screen. With the gap in slot 4 and a feed in slot 5: the tap fills slot 4, five feeds show, and the bigger grids replace the data layout (expected).",
      wrong: wrong("Say which layout, which car you tapped, and where its onboard went (or that the data layout went away).")
    },

    "s7-e25-off": {
      before: BEFORE + " This row can't be done as written in the simulator: turning the switch off needs Settings, and Settings can't be opened while the multiview is open; closing the multiview is what ends it. Do the steps below for what can be checked, and write \"not reachable: Settings can't open over the multiview\" in the note.",
      steps: [].concat(OPEN_SETTINGS, [
        TO_EXPERIMENTS,
        "Make sure **More than four feeds** is on.",
        DONE
      ], OPEN_RACE_MV, [
        "If fewer than nine tiles show, open **Feeds**, fill all nine slots and tap **Done**.",
        "Tap **Close**. Open Settings, scroll to **Experiments** and turn **More than four feeds** off. Tap **Done**.",
        "Tap **Watch multiview** again. Count the tiles, and open **Feeds** to count the slots.",
        "Close, turn **More than four feeds** on again, and open the multiview again. Count the tiles."
      ]),
      expect: "Switch off, next multiview: four slots, showing the first four feeds. Switch on again: the nine feeds come back (the ones past four were kept). The row's own check (nine kept while the multiview stays open) can't be seen here.",
      wrong: wrong("Say how many slots and tiles showed each time.")
    },

    // ===== E26 Watch This Corner =====

    "s7-corner": {
      before: BEFORE + " " + ONBOARDS,
      steps: [].concat(OPEN_SETTINGS, [
        TO_EXPERIMENTS,
        "Turn **Watch This Corner** on."
      ], foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        FEEDS + " Put four onboards in **Main**, **2**, **3** and **4** (four different drivers). Tap **Done**.",
        "Write down which driver is in which tile.",
        "Tap **Watch This Corner** in the top bar. A sheet **Pick a corner** opens with **Turn 1** first.",
        "Tap **Turn 1**.",
        "Watch the chip at the top and the main tile for a full lap or two (about 3 minutes). Turns 1 and 2 are the Senna S.",
        "Tap **Stop** on the chip."
      ]),
      expect: "The chip reads \"Waiting for a car at Turn 1\", with \"Only cars with an onboard playing\" under it, until the first car comes. Then, as each of your four cars reaches the Senna S, the main tile becomes that car's onboard, and the chip reads \"{CODE} into Turn 1\" (for example \"HAM into Turn 1\"). Each cut is instant: the tiles jump, they don't glide. The sound stays where it was. **Stop**: the chip goes and the tiles go back to the order you wrote down.",
      wrong: wrong("Say which car the main tile showed at each cut, whether it glided, and the order after Stop. If the Watch This Corner button doesn't show, say how many onboards were in the slots.")
    },

    "s7-corner-nine": {
      before: BEFORE + " Watch This Corner and More than four feeds on. \"Pretend the phone is warm\" lasts 3 minutes from the tap: open the multiview within that time for the second part. " + ONBOARDS,
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        FEEDS + " Put an onboard in all nine slots, or the main race feed in **Main** and eight onboards in **2** to **9**. Tap **Done**.",
        "Tap **Watch This Corner**, then **Turn 1**. Watch the cuts for two laps. Note which slots the cut cars came from.",
        "Tap **Stop**, then **Close**.",
        "Open Settings › **Experiments**, under **More than four feeds** tap **More**, tap **Pretend the phone is warm**, go back, tap **Done**.",
        "Tap **Watch multiview**. Check the line \"The phone is warm — showing four feeds\" shows and tiles 5 to 9 are paused.",
        "Tap **Watch This Corner**, then **Turn 1**. Watch the cuts for two laps."
      ]),
      expect: "Without Pretend: cuts go to any of the up to eight onboards, including tiles 5 to 9. With Pretend warm: cuts go only to the onboards that are playing (slots 2 to 4, or the main one); a paused tile (5 to 9) is never cut to, and no paused feed starts playing because of a cut.",
      wrong: wrong("Say which tile a wrong cut went to, and whether it was paused.")
    },

    "s7-corner-stop": {
      before: BEFORE + " Watch This Corner on, four onboards in Main to 4 (as the row 'Watch This Corner at Turn 1'). The last check of this row (Pretend warm started in the middle of the cuts) can't be set up in the simulator: Pretend is in Settings, Settings can't open over the multiview, and closing the multiview ends the cuts. Write \"third part not reachable in the simulator\" in the note.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        "Tap **Watch This Corner**, then **Turn 1**. Wait for at least two cuts.",
        FEEDS + " Change one slot to another onboard (or swap two). Tap **Done**. Note the order of the tiles.",
        "Tap **Stop** on the chip.",
        "Tap **Watch This Corner**, then **Turn 1** again. Wait for one cut.",
        "Tap a small tile so it becomes the main one (a swap by hand). Note the order of the tiles.",
        "Tap **Stop**."
      ]),
      expect: "After the feeds editor: Stop leaves the tiles exactly as the editor left them (they don't jump back to the order before the cuts). After a swap by hand: Stop leaves the tiles as you left them too.",
      wrong: wrong("Say the order before Stop and after Stop.")
    },

    "s7-corner-seek": {
      before: BEFORE + " Watch This Corner on, four onboards in Main to 4. The struggle freeze (\"Paused to keep the main feed smooth\") can't be made to happen on purpose: if it shows during the run, watch for a cut while it shows.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        "Tap **Watch This Corner**, then **Turn 1**. Wait for a cut.",
        "Drag the round knob on the long bar at the bottom (the scrubber) to another moment of the race (a few laps on), and let go. Watch the chip and the main tile for 30 seconds.",
        "Tap the skip back or forward button once if there is one, or drag the scrubber a short way back. Watch again.",
        "Go to the Mac's simulator Home Screen: press Command (⌘) + Shift + H. If the video carries on in a small floating window, that is picture in picture. Wait 30 seconds.",
        "Tap the app's icon (or the floating window's button to go back to the app). Watch the chip and the main tile.",
        "Tap **Stop**, then **Close**. In Settings › **Debug**, set **Posture** to **Closed**. Tap **Done** and open the multiview again (two stacked tiles).",
        "Tap the picture to show the controls, tap the round target button (**Watch This Corner**) and **Turn 1**.",
        "Wait for an event card to slide in at the top (a card with **Unfold to see** under its title; flags and stops make one). Tap the card: every feed jumps to just before it.",
        "Watch the chip and the main tile for 30 seconds."
      ]),
      expect: "After a seek, a scrub or the card's jump: the chip goes back to \"Waiting for a car at Turn 1\" at once, and the next cut is a car reaching Turn 1 at the new moment, never a car from before the jump. While picture in picture plays, and while tiles read \"Paused to keep the main feed smooth\": no cut; cuts start again once it ends.",
      wrong: wrong("Say what you did (seek, scrub, card, picture in picture) and which car was cut to right after.")
    },

    "s7-corner-slow": {
      before: BEFORE + " Watch This Corner on, three onboards in Main to 3 and slot 4 empty, so a new feed can be added during the run.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        "Tap **Watch This Corner**, then **Turn 1**. Wait for a cut.",
        FEEDS + " Put a new onboard in slot **4**. Tap **Done**.",
        "While the new tile is still black or lining up with the others (a few seconds), watch the chip and the main tile.",
        "Keep watching for one more lap."
      ]),
      expect: "While the new feed lines up, cuts carry on to the other cars as they reach Turn 1; nothing waits for the new feed. Once it plays in step, its car is cut to as well.",
      wrong: wrong("Say whether the cuts stopped while the new feed lined up, and for how long.")
    },

    // ===== E27 Voice questions =====

    "s7-voice-prompts": {
      before: BEFORE + " This needs the microphone and speech recognition never answered for this app in this simulator. If they were answered before, delete the app from the simulator (press and hold its icon, then remove it) and run it again from Xcode (Command (⌘) + R); you will need to sign in again.",
      steps: [].concat(OPEN_SETTINGS, [
        TO_EXPERIMENTS,
        "Tap the switch **Voice questions** to turn it on.",
        "An iOS message asks for the microphone. Read its text, then tap **Don't Allow**.",
        "Look at the switch and the lines under **Voice questions**.",
        "Tap the switch again. Look at it again. Do this a third time.",
        "Go to the simulator's Home Screen (Command (⌘) + Shift + H). Open the grey **Settings** app, find **Apex DuoView** in its list of apps, and turn **Microphone** on.",
        "Go back to Apex DuoView (tap its icon) and in Settings › **Experiments** turn **Voice questions** on.",
        "If iOS asks for speech recognition, read its text, then tap **Don't Allow**. Look at the switch and its lines.",
        "Tap the switch again, and look again.",
        "In the simulator's **Settings** app › **Apex DuoView**, turn **Speech Recognition** on. Go back to the app and turn **Voice questions** on."
      ]),
      expect: "The microphone message reads \"Only for Voice questions, an experiment you turn on in Settings. While you hold Ask, your question is turned into text on this iPhone. It is never saved or sent anywhere.\" The speech message reads \"Team radio clips are turned into text on this iPhone. If you turn on Voice questions, what you ask is turned into text on this iPhone too. Nothing is sent anywhere.\" After each refusal, and every later try, the switch flips back to off by itself and the row says \"Microphone or speech recognition is off for Apex DuoView — turn them on in Settings\". With both allowed, the switch stays on and the line goes.",
      wrong: wrong("If the row says \"Voice questions need on-device English speech on this iPhone\" and no message appears, write that: the simulator has no on-device English, and the voice rows can't be done here. If the switch stays on after a refusal, say at which try. If no speech message came, say so (speech may have been allowed earlier for radio transcripts).")
    },

    "s7-voice-typed": {
      before: BEFORE + " Voice questions on (row 'Voice questions: the two prompts'). The answers need a session playing: the single player's picture in picture keeps it playing while you use Settings.",
      steps: [].concat(OPEN_RACE_PLAYER, [
        "Drag the round knob on the bar at the bottom (the scrubber) to about the middle of the race.",
        "Tap the picture-in-picture button (top right, a rectangle with a small rectangle inside). The video moves into a small floating window and the app's pages show again.",
        "Tap the gear (**Settings**, top right).",
        TO_EXPERIMENTS,
        "Under **Voice questions**, tap **More**. A page opens with a field **Type a question**.",
        "Tap the field, type: Where is Hamilton? and press Return. Read the answer under the field at once (it goes after 8 seconds); take a screenshot if it helps.",
        "Do the same, one at a time, with: Gap between Norris and Piastri? / What tyres is Verstappen on? / How many laps to go? / When is the next race? / What is the weather? / Has anyone had a pit stop? / Where is Hadjar?"
      ]),
      expect: "Each shows your words in quotes and the answer under them, for example \"Hamilton is P5, 2.1 s behind Leclerc.\", \"Norris is 1.4 s behind Piastri.\" (or the other way round), \"Verstappen is on mediums, 12 laps on them.\", \"Lap 36 of 71, 35 to go.\", and \"Next: …, ….\" (or \"Nothing coming up on F1 TV's calendar yet.\"). \"What is the weather?\" gets the help line: \"Ask about positions, gaps, tyres, stops, the lap, the flag, the fastest lap or the next session.\" \"Has anyone had a pit stop?\" asks \"Which driver? Say a name, like Hamilton.\" \"Where is Hadjar?\" gives Hadjar's place.",
      wrong: wrong("Copy the question and the exact answer. If every answer is \"Play a session to ask about the race.\", the session was not playing (picture in picture had closed): say so. If the field is greyed out, the switch is off.")
    },

    "s7-voice-hold": {
      before: BEFORE + " Voice questions on. The simulator's microphone is the Mac's. The simulator has no VoiceOver; Xcode's Accessibility Inspector stands in for its \"activate\" (described below).",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        "Click and hold **Ask** (the microphone in the top bar) with the mouse, and keep holding for 12 seconds. Say a question into the Mac, for example \"Where is Hamilton?\". Watch the button, the card at the top and the other buttons.",
        "Let go.",
        "Optional, for a press that iOS cancels: in another round, while holding **Ask**, let a notification arrive (for example the Debug reminder from the Beta 6 row 'A Debug reminder fires and opens the Calendar', set a minute before). Note whether listening ends when the banner comes.",
        "On the Mac, open Xcode's menu **Xcode** › **Open Developer Tool** › **Accessibility Inspector**. In the Inspector, choose the simulator as the target (the menu at its top left).",
        "Use the Inspector's pointer (target) button, then click **Ask** in the simulator, so the Inspector shows it.",
        "In the Inspector's actions, click **Activate** once. Look at the button in the simulator. Wait 3 seconds.",
        "Click **Activate** again."
      ]),
      expect: "While held: the button reads \"Listening…\" with a red microphone, the card reads \"Listening…\" then your words as you speak, and the top buttons stay up for the whole hold (they normally hide 4 seconds after a touch). At 10 seconds listening ends by itself: the button reads **Ask** again and the answer shows under your words. Accessibility Inspector: the first Activate starts listening (\"Listening…\"), the second ends it and the answer shows.",
      wrong: wrong("Say how long you held, when \"Listening…\" ended, and whether the buttons hid while you held. If nothing is heard at all, check the Mac's microphone is allowed for the Simulator.")
    },

    "s7-voice-radio": {
      before: BEFORE + " Voice questions on. Three parts; the third needs the Mac's internet turned off for a moment.",
      steps: [].concat(OPEN_SETTINGS, [
        "Scroll to **Team radio** and turn **Play radio as it happens** on."
      ], foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        "Part 1: tap **Radio** in the top bar. Tap ▶ on a clip. While you hear it, click and hold **Ask**.",
        "Let go of **Ask** after 3 seconds. Tap **Close**.",
        "Part 2: in Settings › **Debug**, set **Posture** to **Closed**. Tap **Done** and tap **Watch multiview**.",
        "Swipe up on the screen until the Radio Scanner shows (a driver's code at the top and their radio clips in large type).",
        "Tap the picture to show the controls. Hold the microphone button (**Ask**) for 10 seconds, let go, wait 20 seconds, and hold it again. Do this for about 5 minutes, so that a clip falls due while you hold. Listen while you hold.",
        "Part 3: tap **Close**, set **Posture** back to **Flat**, open the multiview again and tap **Radio**. Turn off the Mac's Wi-Fi (or unplug its network), then tap ▶ on a clip you have not played yet.",
        "When \"Couldn't load this clip\" shows, turn the Mac's Wi-Fi back on. Click and hold **Ask** for 3 seconds, then let go."
      ]),
      expect: "Part 1: the clip stops the moment Ask is pressed. Part 2: while Ask is held nothing at all is heard: no radio clip and no race sound; the clip that fell due shows in the list but doesn't play by itself after you let go. Part 3: \"Couldn't load this clip\" stays on screen when Ask is pressed.",
      wrong: wrong("Say which part, and what you heard or what went away.")
    },

    "s7-voice-leave": {
      before: BEFORE + " Voice questions on, and Accessibility Inspector set up as in the row 'Holding Ask'. While the Mac's microphone is in use, an orange dot shows in the Mac's menu bar: that is how you see listening has stopped.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        "In Accessibility Inspector, point at **Ask** and click **Activate**. Check the button reads \"Listening…\" and the orange dot is in the Mac's menu bar.",
        "Lock the simulator: press Command (⌘) + L. Look at the Mac's menu bar.",
        "Unlock (press Command (⌘) + Shift + H, then swipe up if asked) and go back to the app. Look at the Ask button.",
        "Activate **Ask** again with the Inspector, then press Command (⌘) + Shift + H (Home). Look at the menu bar, then go back to the app."
      ]),
      expect: "Both times, listening ends at once when the simulator locks or goes home: the orange dot goes within a second or two, and back in the app the button reads **Ask**.",
      wrong: wrong("Say whether the orange dot stayed, and for how long.")
    },

    "s7-voice-card": {
      before: BEFORE + " Voice questions on (and Watch This Corner and More than four feeds on for the second part).",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        "Hold **Ask**, say \"Where is Hamilton?\" into the Mac, let go. Note where the card appears.",
        "Tap **Watch This Corner** and **Turn 1** (four onboards needed). While the chip shows at the top, ask again. Note where the card and the chip are, and whether they overlap.",
        "Tap **Stop**, then **Close**. Tap **Pretend the phone is warm** (Settings › Experiments › More than four feeds › More), tap **Done** and open the multiview with nine feeds. While \"The phone is warm — showing four feeds\" shows, ask again. Note the card and the line.",
        "Ask again, and within 8 seconds drag the scrubber to another moment.",
        "Ask again, and within 8 seconds tap a small tile so it becomes the main one.",
        "Ask again with Watch This Corner running, and wait for a cut within 8 seconds."
      ]),
      expect: "The card sits at the top, just under the top bar: your words in quotes, the answer in bold, for 8 seconds. Beside the corner chip or the heat line it keeps its own place; a gap of about 64 points between them is known. A drag of the scrubber clears the card at once (within a quarter of a second), and so does a swap or a corner cut (the picture time steps back slightly when the main feed changes).",
      wrong: wrong("Say where the card was, whether it covered the chip or the line, and whether it stayed after a seek, a swap or a cut.")
    },

    "s7-voice-ends": {
      before: BEFORE + " Voice questions on, and Accessibility Inspector set up as in the row 'Holding Ask'. Watch the orange microphone dot in the Mac's menu bar.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Flat"), [
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        "Click and hold **Ask** for 5 seconds without moving the mouse. Watch whether \"Listening…\" stays the whole time, or ends by itself right after it starts. Do it 5 times.",
        "Activate **Ask** with the Inspector so it reads \"Listening…\".",
        "While it listens, tap **Close** (✕, top left) in the simulator.",
        "Look at the Mac's menu bar for 5 seconds.",
        "Play any video in the app: is its sound normal?"
      ]),
      expect: "Each held press keeps listening until you let go (it doesn't end by itself right after it starts). Closing the multiview while listening: the multiview closes, the orange dot goes within a few seconds, nothing keeps recording, and the next video's sound is normal.",
      wrong: wrong("Say how many of the 5 presses ended by themselves, and how long the orange dot stayed after Close.")
    },

    "s7-voice-buttons": {
      before: BEFORE + " Voice questions on, and Accessibility Inspector set up as in the row 'Holding Ask'.",
      steps: [].concat(OPEN_RACE_PLAYER, [
        "Look at the row of small round buttons along the top: find the microphone.",
        "In Accessibility Inspector, point at the microphone. Read its label.",
        "Click **Activate** in the Inspector and read the label again; click **Activate** again to stop.",
        "Close the player. Tap **Watch multiview** on the same page.",
        CONTROLS,
        "Find **Ask** in the top bar. Click and hold it for 5 seconds without moving the mouse, and watch its word and width."
      ]),
      expect: "Single player: the Ask button is only a microphone icon, no word, like the buttons beside it; the Inspector reads \"Ask\", and \"Listening…\" while it listens. Multiview: the button reads **Ask**, and \"Listening…\" while held; it gets wider, and the press stays on it (listening doesn't stop because the button grew).",
      wrong: wrong("Say what the button showed and what the Inspector read.")
    },

    // ===== E28 Two-audience tent =====

    "s7-tent": {
      before: BEFORE + " The simulator's own menu bar on the Mac has **I/O** › **External Displays**; that is the outer screen here.",
      steps: [].concat(OPEN_SETTINGS, [
        TO_EXPERIMENTS,
        "Turn **Two-audience tent** on."
      ], foldSteps("Book"), [
        DONE,
        "In the Mac's menu bar (with the Simulator in front), choose **I/O** › **External Displays** and pick any size. A second window opens on the Mac: that is the outer screen."
      ], OPEN_RACE_MV, [
        "Look at the second window, and at the top bar of the multiview.",
        CONTROLS,
        "Tap **Tent** in the top bar. A small panel opens: **Outer screen** with ◀ Picture ▶, and **Driver** with ◀ a code ▶.",
        "Tap ▶ beside **Picture** (it becomes **Radio**). Look at the second window. Tap ▶ again (**Gap**). Look again.",
        "Tap ▶ beside the driver's code. Look at the second window.",
        "Swipe the panel down to close it. Drag the scrubber to another moment. Look at the second window.",
        "Set the panel back to **Picture**. Tap a small tile in the multiview so it becomes the main one. Look at the second window.",
        "Now the second part. Tap **Close**. Choose **I/O** › **External Displays** › **Disabled**. In Settings › **Experiments**, turn **Two-audience tent** off, tap **Done**.",
        "Choose **I/O** › **External Displays** and a size again. Then turn **Two-audience tent** on in Settings, tap **Done**, and open the multiview. Look at the second window.",
        "Choose **I/O** › **External Displays** › **Disabled**, then a size again. Look at the second window."
      ]),
      expect: "First part: the second window shows the multiview's main feed, fitted on black, with no extra sound; **Tent** in the top bar is lit (red). Radio shows the Radio Scanner for the panel's driver, Gap the Gap Thermometer for that driver; a new driver shows at once. After a scrubber drag, the page is rebuilt for the new moment within a quarter of a second. Picture follows the new main feed. Second part: a display connected before the switch was turned on keeps showing what iOS shows (not the tent) until it is disconnected and connected again; after that it shows the tent.",
      wrong: wrong("Also screenshot the second window (click it, then Command (⌘) + S). Say which page and driver the panel showed.")
    },

    "s7-tent-switch": {
      before: BEFORE + " Two-audience tent on, Simulate fold on in Book, and the external display connected after the switch went on (as in the row 'The tent on the simulator's external display'). The switch can't be turned off while a page shows (Settings can't open over the multiview), so it is turned off with the tent's window up but black.",
      steps: [].concat(OPEN_RACE_MV, [
        "Check the second window shows the main feed.",
        "Tap **Close**. The second window goes black (the tent's window, with no multiview).",
        "Open Settings › **Experiments** and turn **Two-audience tent** off. Watch the second window as you tap.",
        "Note what the second window shows now (black, the simulator's own picture, or nothing). Tap **Done**.",
        "Choose **I/O** › **External Displays** › **Disabled**, then a size again (the switch is still off). Note what the second window shows.",
        "Turn **Two-audience tent** on in Settings, tap **Done** and open the multiview. Look at the second window for 30 seconds.",
        "Choose **I/O** › **External Displays** › **Disabled**, then a size again. Look at the second window."
      ]),
      expect: "Switch off: the tent's window goes at once, and the display is handed back to iOS (write what it shows). Reconnected with the switch off: no tent window. Switch on again with the display still attached: the second window doesn't show the race; only after the display is disconnected and connected again does the tent come back and show the main feed.",
      wrong: wrong("Say what the second window showed at each step.")
    },

    "s7-tent-scene": {
      before: BEFORE + " Two-audience tent on, Book, and the external display connected after the switch went on.",
      steps: [].concat(OPEN_RACE_MV, [
        "Check the second window shows the main feed.",
        CONTROLS,
        "Tap **Feeds**, then **Save as preset**. Click into the name field and type a few letters on the Mac's keyboard.",
        "Look at where the letters appear. Then go back without saving and tap **Done**.",
        "Tap **Close**, choose **I/O** › **External Displays** › **Disabled**, then pick a size again. Open the multiview again and look at the second window."
      ]),
      expect: "The tent's window shows on the second display, but the inner screen keeps the keyboard: the letters appear in the name field on the inner screen. After disconnecting and connecting again, the tent comes back on the second window. Whether iOS kept the scene between connections can't be seen directly: write what you saw.",
      wrong: wrong("Say where the typing went, and what the second window showed after reconnecting.")
    },

    "s7-tent-layers": {
      before: BEFORE + " Two-audience tent on, Book. Start with the external display disconnected (**I/O** › **External Displays** › **Disabled**).",
      steps: [].concat(OPEN_RACE_MV, [
        "Watch the main tile on the inner screen.",
        "Choose **I/O** › **External Displays** and a size. Keep watching the inner main tile as the second window shows the picture.",
        CONTROLS,
        "Tap **Tent**, step **Outer screen** to **Radio**, then back to **Picture**. Watch the inner main tile each time.",
        "Tap a small tile to make it the main one. Watch both."
      ]),
      expect: "The inner main tile keeps playing the whole time; it never goes black when the second window shows the Picture page. Both pictures move together.",
      wrong: wrong("Say whether the inner main tile, or the second window, went black, and when. Screenshot both windows.")
    },

    "s7-tent-pages": {
      before: BEFORE + " Two-audience tent on, Book, display connected after the switch went on. Do the 'driver held' part before stepping the panel's Driver, with **My driver** set to **None** in Settings › Multiview, so the outer pages follow the leader.",
      steps: [].concat(OPEN_SETTINGS, [
        "Scroll to **Multiview**, tap **My driver** and choose **None**. Go back.",
        "Scroll to **Team radio**: turn **Transcripts** and **Play radio as it happens** on.",
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        "Tap **Tent** and set **Outer screen** to **Radio**. Swipe the panel away.",
        "Watch the second window across a change of leader (drag the scrubber to a few laps before a pit stop of the leader and let it play). Note the driver code at the top.",
        "Look at the Radio page: transcripts under the clips, and whether there is a ▶ button.",
        "Tap **Switch layout** until each screen has one onboard with a strip under it (\"Left ear · …\", \"Right ear · …\"): Rivals. Let it play 5 minutes with the outer page on Radio; drag the scrubber once.",
        "Open **Tent**, set **Outer screen** to **Gap**. Watch the second window for 2 minutes.",
        "Step **Driver** with ◀ ▶ to a driver who retired from the race, and drag the scrubber to after they retired. Look at the second window."
      ]),
      expect: "Radio: the tent's driver's clips with their transcripts, and no ▶ (nobody can tap that screen). The driver stays the same through a change of lead. Rivals keeps playing its clips by itself, to the left or right, with the outer page on Radio and after the drag. Gap: the pair of drivers stays the same two (it doesn't flip between the car ahead and the car behind). A driver who is out reads \"{CODE} is out — swipe for another pair\", never P1 and P2.",
      wrong: wrong("Screenshot the second window. Say the driver codes before and after, and what the page showed.")
    },

    "s7-tent-look": {
      before: BEFORE + " Two-audience tent on, display connected after the switch went on, and Accessibility Inspector set up as in the row 'Holding Ask'.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Book"), [
        DONE
      ], OPEN_RACE_MV, [
        "Look at the colours of the second window on the Radio and the Gap pages (set from the Tent panel): background, text, team colours, the red. Compare with the same pages on the closed phone if you know them.",
        CONTROLS,
        "Tap **Tent**. Look at the panel: are both rows (**Outer screen** and **Driver**) and their arrows fully inside it?",
        "In Accessibility Inspector, point at the **Outer screen** row. Read its label and value. Use the Inspector's increment and decrement actions and watch the value.",
        "Tap **Close**. In Settings › **Debug**, set **Posture** to **Closed**. Tap **Done** and open the multiview. Tap the picture to show the controls.",
        "Look at the top bar: the tent icon among the other round buttons."
      ]),
      expect: "The second window is dark, with white text and the app's colours as in the closed phone's pages; nothing is in a default blue or unreadable. The panel shows both rows whole, not cut off. The Inspector reads the row as one element: label \"Outer screen\", value \"Picture\" (then \"Radio\", \"Gap\" as it steps). On the closed bar the tent is an icon alone, next to the other buttons, nothing overlapping.",
      wrong: wrong("Screenshot the panel, the second window and the bar.")
    },

    // ===== E12 Race Table =====

    "s7-table": {
      before: BEFORE + " " + ONBOARDS,
      steps: [].concat(OPEN_SETTINGS, [
        TO_EXPERIMENTS,
        "Turn **Race Table** on."
      ], foldSteps("Flat"), [
        DONE,
        "If the simulator's screen is taller than it is wide, turn it: in the Mac's menu bar choose **Device** › **Rotate Left** (or press Command (⌘) + Left arrow) until it is wider than tall."
      ], OPEN_RACE_MV, [
        CONTROLS,
        FEEDS + " Put two onboards in **Main** and **2**, and set **3** and **4** to **Empty**. Tap **Done**. If the question **Fewer than four feeds** appears, tap **Keep four spots**.",
        "Tap **Switch layout** again and again, counting the taps, until the screen splits into two halves with each video turned on its side. Then tap it once more.",
        "Tap **Switch layout** until the turned halves come back.",
        "Look at each half: is the video in its normal 16:9 shape (not stretched)? Under each, read the strip.",
        "Take a screenshot and turn it in the Mac's Preview so each half is upright: is each strip readable the right way up?"
      ]),
      expect: "The Race Table is the last layout Switch layout reaches; one more tap goes back to the first layout. Both halves face outwards (the left video turned a quarter turn one way, the right one the other way), each 16:9, nothing stretched. Under each video a strip reads like \"HAM P4 · 1.2 to NOR\", with a team colour bar and two buttons **Change car** and **Sound here**, readable from that half's end.",
      wrong: wrong("Say how many taps it took, what the halves looked like, and what the strips said.")
    },

    "s7-table-corner": {
      before: BEFORE + " Race Table and Watch This Corner on, Flat, wider than tall. " + ONBOARDS,
      steps: [].concat(OPEN_RACE_MV, [
        CONTROLS,
        FEEDS + " Put four onboards in **Main**, **2**, **3** and **4**. Tap **Done**.",
        "Tap **Switch layout** until the Race Table shows (two turned halves).",
        "Write down the car on each half.",
        "Tap **Watch This Corner**, then **Turn 1**. Watch both halves through two laps.",
        "Tap **Stop**."
      ]),
      expect: "When the cut car is the right half's, the two halves trade cars. When it is a car not on screen (slots 3 or 4), it replaces the left half's car. Note whether a tile spins half a turn on the way (it is a question, not a fault).",
      wrong: wrong("Say the cars on each half before and after each cut, and whether a tile spun.")
    },

    "s7-table-change": {
      before: BEFORE + " Race Table on, Flat, wider than tall, two to four onboards, the Race Table showing (as the row 'Race Table, flat in landscape').",
      steps: [].concat(OPEN_RACE_MV, [
        CONTROLS,
        "Tap **Switch layout** until the Race Table shows.",
        "On the right half's strip, tap **Sound here**. You hear that car's onboard.",
        "On the same strip, tap **Change car**. Listen, and look at both halves.",
        "Tap **Sound here** on the right half again. Listen.",
        "Tap **Change car** on the left half, and within a second drag the scrubber back by about 5 minutes. Look at the left half for 10 seconds."
      ]),
      expect: "After Change car on the half with the sound: the new car shows, and the sound is still the old car's, playing out of sight (under the left tile), until **Sound here** is pressed; then the sound is the new car's. After Change car and an immediate seek back: the half keeps the car it showed at the seek; no other car lands on it afterwards.",
      wrong: wrong("Say which car you heard, and what each half showed after the seek.")
    },

    "s7-table-holes": {
      before: BEFORE + " Race Table and More than four feeds on, Flat, wider than tall.",
      steps: [].concat(OPEN_SETTINGS, [
        "Scroll to **Multiview** and set **When a feed is missing** to **Fit to the screen**.",
        DONE
      ], OPEN_RACE_MV, [
        CONTROLS,
        FEEDS + " Put onboards in **Main**, **3** and **4**; set **2** and **5** to **9** to **Empty** (three feeds, a gap in slot 2). Tap **Done**.",
        "Tap **Switch layout** until the Race Table shows. Note the car on each half and count the feeds.",
        "Tap **Change car** on the right half. Count the feeds again and look at both halves.",
        FEEDS + " Put onboards in **Main**, **2**, **3** and **5**; set **4** and **6** to **9** to **Empty** (four feeds, a gap in slot 4, one past the fourth). Tap **Done**.",
        "Tap **Switch layout** until the Race Table shows, if it is offered.",
        "Tap **Change car** on either half. Look at the layout."
      ]),
      expect: "Three feeds with slot 2 empty: Change car on the right half replaces that half's car; still three feeds, the left half unchanged. Four feeds with a gap among the first four and a feed in slot 5: Change car fills the gap, five feeds show, and the bigger grids replace the Race Table (expected).",
      wrong: wrong("Say the feeds in each slot before and after (open Feeds to read them).")
    },

    "s7-table-bars": {
      before: BEFORE + " Race Table on, Flat, wider than tall, the Race Table showing.",
      steps: [].concat(OPEN_RACE_MV, [
        CONTROLS,
        "Tap **Switch layout** until the Race Table shows.",
        "With the top and bottom bars showing, find the right strip's buttons (near the top right, close to **Switch layout**, **Map** and **Feeds**) and the left strip's (near the bottom left, close to the bottom panel).",
        "Tap the right strip's **Sound here**. Note what answered: the strip's button, or a bar's button.",
        "Tap the left strip's **Sound here**. Note what answered.",
        "Wait until the bars hide (4 seconds) and tap each strip button again."
      ]),
      expect: "This is an observation: while the bars show, they may take the touches meant for the strips' buttons. With the bars hidden, the strips' buttons answer.",
      wrong: wrong("Say which button answered each tap, with the bars up and hidden.")
    },

    // ===== EKB The Kitchen Board starts by itself =====

    "s7-ekb": {
      before: BEFORE + " \"Simulating another posture closes it\" can't be done while the board shows (Settings can't open over a player): write \"posture part not reachable in the simulator\" in the note.",
      steps: [].concat(OPEN_SETTINGS, foldSteps("Book"), [
        TO_EXPERIMENTS,
        "Turn **Kitchen Board starts by itself** on.",
        "Under it, tap **More**, then tap **Pretend the phone is standing**. The button greys out (it is waiting).",
        "Go back and tap **Done**."
      ], OPEN_RACE_PLAYER, [
        "Note the moment the round buttons appear (the timing has loaded). Count about 15 seconds.",
        "When the board shows, look at it, then tap its **Close**.",
        "Close the player. Open Settings › **Experiments** › Kitchen Board starts by itself › **More** and tap **Pretend the phone is standing** again. Go back, tap **Done**, and do NOT play anything for 6 minutes.",
        "After 6 minutes, open the same **More** page again and look at the button. Then play the race and wait 30 seconds."
      ]),
      expect: "About 15 seconds after the timing loads, the Kitchen Board opens over the video by itself, in large type. After the 6-minute wait the Pretend has lapsed: the button is tappable again, and playing the race opens no board.",
      wrong: wrong("Say how many seconds after the timing loaded the board came (or that it never came), and the state of the button after 6 minutes.")
    }

  });
})();
