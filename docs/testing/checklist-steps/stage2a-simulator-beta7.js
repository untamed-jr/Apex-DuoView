// Stage 2a, in the simulator, Beta 7's experiments (T-S): step-by-step instructions, keyed by the checklist row id.
(function () {
  // ---------- Shared pieces (inside this function, so they never clash with the other stage files) ----------
  //
  // One thing shapes every row: the app's Settings opens only from the gear on the first page of a
  // tab (Race Weekend, Paddock, Archive). While a multiview or a video is open, Settings can't be
  // reached. So a switch or a Pretend button is always set BEFORE the multiview is opened. Since
  // build 46 the posture and the hinge angle are the exception: while Simulate fold is on, a small
  // chip ("Fold: Book 170°") floats over every screen, the multiview and the player included, and
  // changes them in place (see chip() below). Every row also sets the experiment switches it needs
  // itself, so the rows can be done in any order.

  var BEFORE =
    "You need the simulator open with the app running and signed in to F1 TV (see Before you start). Settings can't be opened while a multiview or a video is open, so everything in Settings is set before you open the multiview. Only the posture and the hinge angle can change while it plays, with the floating chip **Fold: …**.";

  var EXP_NAMES = [
    "Hinge dial",
    "More than four feeds",
    "Watch This Corner",
    "Voice questions",
    "Two-audience tent",
    "Race Table",
    "Kitchen Board starts by itself",
  ];

  function bold(list) {
    return list
      .map(function (n) {
        return "**" + n + "**";
      })
      .join(", ");
  }

  // Opens Settings from wherever the tester is (closing a multiview or video first).
  var OPEN_SETTINGS = [
    "If a multiview or a video is open, tap **Close** (the ✕ at its top left).",
    "Tap **Paddock** in the tab bar (at the bottom or top of the screen, or in the side bar). If you see a back arrow at its top left, tap it until it goes.",
    "Tap the gear at the top right (**Settings**). Settings opens as a panel or a sheet, with **Done** at its top right.",
  ];

  var TO_EXPERIMENTS =
    "Scroll down near the bottom of Settings to the section **Experiments** (just above the section **Debug**).";

  var DONE = "Tap **Done** at the top right of Settings.";

  // Sets the Experiments switches so that exactly `on` are on.
  function switchesStep(on) {
    var off = EXP_NAMES.filter(function (n) {
      return on.indexOf(n) < 0;
    });
    if (!on.length) {
      return "Make sure every switch in **Experiments** is off (grey). Tap any that is on (green) to turn it off.";
    }
    return (
      "In **Experiments**, turn on " +
      bold(on) +
      " (green). Make sure these are off (grey): " +
      bold(off) +
      "."
    );
  }

  function postureSteps(posture, angle) {
    var s = [
      "Scroll to the very bottom of Settings, to the section **Debug**.",
      "Look at the switch **Simulate fold**. If it is off (grey), tap it so it turns on (green).",
      "Tap **Posture** and choose **" + posture + "**.",
    ];
    if (angle) {
      s.push(
        "Drag the **Hinge angle** slider until the number beside **Hinge angle** reads " +
          angle +
          "°, and let go.",
      );
    }
    return s;
  }

  // Everything a row needs set in Settings, from wherever the tester is, ending with Settings closed.
  // o: { on: [experiment names], mixer: false (turns Hinge mixer off), missing: "Keep four spots" | "Fit to the screen", posture, angle }
  function prep(o) {
    var s = OPEN_SETTINGS.slice();
    if (o.missing) {
      s.push("Scroll to the section **Multiview**.");
      s.push("Tap **When a feed is missing** and choose **" + o.missing + "**.");
    }
    if (o.mixer === false) {
      s.push(
        "Scroll to the section **Team radio**. If **Hinge mixer** is on (green), tap it to turn it off.",
      );
    }
    s.push(TO_EXPERIMENTS);
    s.push(switchesStep(o.on || []));
    if (o.posture) {
      s = s.concat(postureSteps(o.posture, o.angle));
    }
    s.push(DONE);
    return s;
  }

  var WATCH = [
    "Tap **Watch multiview**.",
    "Wait until the feeds play and the button **Radio** has appeared in the bar at the top (the timing has loaded). This takes about 10 to 20 seconds.",
  ];

  var OPEN_RACE_MV = [
    'Tap **Archive** in the tab bar. (If it already shows the race\'s page with **Watch multiview**, skip to the step "Tap Watch multiview".)',
    "Under **Seasons**, tap **2026**.",
    "Tap the São Paulo weekend (**São Paulo Grand Prix**).",
    "Under **Sessions**, tap the **Race** tile.",
  ].concat(WATCH);

  var OPEN_RACE_PLAYER = [
    "Tap **Archive** in the tab bar. (If it already shows the race's page, skip the next three steps.)",
    "Under **Seasons**, tap **2026**.",
    "Tap the São Paulo weekend (**São Paulo Grand Prix**).",
    "Under **Sessions**, tap the **Race** tile.",
    "On the race's page, tap the first feed in the list of feeds (not **Watch multiview**). The race plays full screen in the single player.",
    "Wait until the button **Kitchen Board** appears in the bar at the top (the timing has loaded). If the buttons have gone, tap the picture once.",
  ];

  // Close the multiview, change Settings › Debug, and open the multiview again.
  function reopen(posture, angle) {
    var s = OPEN_SETTINGS.slice();
    s.push("Scroll to the very bottom of Settings, to **Debug**.");
    if (posture) {
      s.push("Tap **Posture** and choose **" + posture + "**.");
    }
    if (angle) {
      s.push("Drag **Hinge angle** until it reads " + angle + "°.");
    }
    s.push(DONE);
    s.push(
      "Tap **Archive** in the tab bar: the race's page (with **Watch multiview**) shows again.",
    );
    return s.concat(WATCH);
  }

  // The floating fold control (build 46): it shows only while Simulate fold is on.
  var CHIP =
    "While **Simulate fold** is on, a small chip floats over every screen, the multiview and the player included. It reads **Fold:**, then the posture and the hinge angle (for example **Fold: Book 170°**). If it covers something you need, press on it and drag it out of the way.";

  // Changes the hinge angle and/or the posture with the floating chip, without leaving the multiview
  // or the player. The angle goes first, so the last change is the posture's.
  function chip(posture, angle) {
    var s = [
      "Tap the floating chip **Fold: …**. A small panel **Simulate fold** opens over the screen, with a row of posture choices and a **Hinge angle** slider.",
    ];
    if (angle) {
      s.push(
        "Drag the panel's **Hinge angle** slider until the number beside **Hinge angle** reads " +
          angle +
          "°, and let go. (It moves in steps of one degree; go slowly near the end.)",
      );
    }
    if (posture) {
      s.push("In the panel's row of choices, tap **" + posture + "**.");
    }
    s.push(
      "Tap the ✕ at the panel's top right. The panel folds back into the chip, which now shows the new posture and angle.",
    );
    return s;
  }

  var CONTROLS =
    "If the buttons along the top of the multiview have disappeared (they hide 4 seconds after a touch), tap the picture once (or the small ••• at the top) to bring them back.";

  var FEEDS_OPEN =
    "Tap **Feeds** (top right of the multiview). A list **Feeds** opens with the slots **Main**, **2**, **3**, **4** (and up to **9** when More than four feeds is on).";
  var FEEDS_HOW =
    "To change a slot: tap it, then tap a feed under **This session's feeds**, or **Empty** to clear it. The list comes back by itself.";
  var FEEDS_DONE = "Tap **Done** at the top right of the list.";
  var FEEDS_RESET = [FEEDS_OPEN, "Tap **Reset to default**.", FEEDS_DONE];

  function feeds(what) {
    return [FEEDS_OPEN, FEEDS_HOW, what, FEEDS_DONE];
  }

  var ONBOARDS =
    "An onboard is a feed named after a driver. The main race feed, Data and Tracker are not onboards.";

  var SCRUB = "Drag the round knob on the long bar at the bottom (the scrubber)";

  var INSPECTOR =
    "The simulator has no VoiceOver. Its \"activate\" is done with Xcode's Accessibility Inspector: on the Mac, in Xcode's menu choose **Xcode** › **Open Developer Tool** › **Accessibility Inspector**; in the Inspector choose the simulator as the target (the menu at its top left); use its pointer (target) button and click the button in the simulator; then use its **Activate** action.";

  var SHOT =
    "Take a screenshot: click the simulator window, then press Command (⌘) + S (it is saved to the Mac's Desktop).";

  function wrong(extra) {
    return (
      "Write in the note what you did (which step) and what you saw instead. " +
      SHOT +
      (extra ? " " + extra : "")
    );
  }

  // ---------- The rows ----------

  Object.assign(window.STEPS, {
    // ===== Settings › Experiments =====

    "s7-section": {
      before:
        "Do this row first, before any other Beta 7 row, while no experiment has been turned on yet. You need the simulator open with the app running (see Before you start).",
      steps: OPEN_SETTINGS.slice(1).concat([
        TO_EXPERIMENTS,
        "Read the seven rows in the section, from the top. Each has a switch on the right, a name, and a grey line under the name (Watch This Corner has one more line under that).",
        "Read the grey text under the section (its footer).",
      ]),
      expect:
        'The heading **Experiments** sits just above **Debug**. Seven rows, in this order, every switch off (grey): **Hinge dial** ("Open the phone wider for more picture, close it for more data. Book and laptop, with timing."); **More than four feeds** ("Up to nine feeds in a multiview. Heavy on battery and heat; drops back to four when the phone is warm."); **Watch This Corner** ("The main picture cuts to each car\'s onboard as it reaches the corner you pick.", and under it, in white: "Needs a multiview with the circuit map and two onboards playing"); **Voice questions** ("Hold Ask and say a question about the race. Heard and answered on this iPhone; nothing is sent anywhere."); **Two-audience tent** ("Open on a table, the outer screen shows the race to the person opposite."); **Race Table** ("Flat on a table between two people: each half turns to face its viewer."); **Kitchen Board starts by itself** ("Stand the phone half-open on a table during a session. Pick it up to close the board."). Three have a **More** row under them: More than four feeds, Voice questions and Kitchen Board starts by itself. Under the section: "Experiments are off until you turn them on. Each is tried on the Duo, then kept or dropped."',
      wrong: wrong("Say which row is missing, out of order, already on, or has different words."),
    },

    // ===== E24 Hinge dial =====

    "s7-dial": {
      before:
        BEFORE +
        " " +
        CHIP +
        " The dial works with four feeds or fewer; this row uses the default four.",
      steps: [].concat(
        prep({ on: ["Hinge dial"], mixer: false, posture: "Book", angle: 170 }),
        OPEN_RACE_MV,
        [CONTROLS],
        FEEDS_RESET,
        ["Tap **Close** (✕, top left). You are back on the race's page."],
        WATCH,
        [
          "Watch the bottom of the main video as the timing loads: a small rounded label shows for 2 seconds. Note its word and the layout. (If you missed it, tap **Close** and **Watch multiview** again: a label shows at every open.)",
        ],
        chip(null, 115),
        ["Watch the bottom of the main video: note the label and the layout."],
        chip(null, 80),
        ["Note the label and the layout."],
        chip("Laptop", 170),
        ["Note the label and the layout."],
        chip(null, 115),
        ["Note the label and the layout."],
        chip(null, 80),
        [
          "Note the label and the layout.",
          CONTROLS,
          "Tap **Switch layout** (the button with two circling arrows) once. Watch the bottom of the main video.",
          "Tap **Switch layout** once more. Watch again.",
        ],
        chip(null, 170),
        [
          "The dial is paused and the posture is still Laptop: watch for 5 seconds. Any label? Does the layout change?",
        ],
        chip("Book"),
        ["The posture changed: watch the bottom of the main video and the layout for 5 seconds."],
        OPEN_SETTINGS,
        [
          "Scroll to the section **Team radio** and turn **Hinge mixer** on.",
          DONE,
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        ["Watch for 20 seconds: any label? Does the layout change?"],
        chip(null, 80),
        ["Watch for 10 seconds: any label? Does the layout change?"],
        OPEN_SETTINGS,
        [
          TO_EXPERIMENTS,
          "Read the lines under **Hinge dial**.",
          "Scroll up to **Team radio** and turn **Hinge mixer** off again.",
          DONE,
        ],
      ),
      expect:
        'Book: at 170° the label reads **Picture** and there is one video on each screen; at 115° **Picture and data**: one screen shows the timing (map and tower) beside the video; at 80° **Data**: an onboard on the left screen and a driver\'s logbook on the right. Laptop: at 170° **Picture**: only videos, no timing data; at 115° **Picture and data**: video on top, the event strip and lap chart below (the Scrub Deck); at 80° **Data**: video on top and the console below (Race Engineer). Each label shows for about 2 seconds; while the slider moves, a label for a stop on the way may flash first: the last one is what counts. The first **Switch layout** tap changes the layout and shows **Dial paused**; the second changes it again with no label. Paused, moving the hinge to 170° in the same posture changes nothing and shows no label. Changing the posture to Book ends the pause: **Picture** shows for 2 seconds, with one video on each screen. With **Hinge mixer** on: no label, and the layout stays as it was when the hinge moves; under **Hinge dial** in Settings: "Turn off the hinge mixer to use the hinge dial".',
      wrong: wrong(
        "Say the posture, the angle, the label you saw (or none) and how the screen was laid out. If the chip **Fold: …** wasn't there or didn't change the hinge, say so. Make sure **Hinge mixer** is off again at the end.",
      ),
    },

    "s7-dial-laptop": {
      before:
        BEFORE +
        " This row leaves the multiview with one feed: the next row starts with Reset to default.",
      steps: [].concat(
        prep({
          on: ["Hinge dial"],
          mixer: false,
          missing: "Fit to the screen",
          posture: "Laptop",
          angle: 170,
        }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Set slots **2**, **3** and **4** to **Empty**, so only **Main** has a feed."),
        ["Watch the screen for 5 seconds: the layout, and the bottom of the video for a label."],
        reopen(null, 115),
        [
          "If more than one feed came back, open **Feeds** and set **2**, **3** and **4** to **Empty** again, then **Done**.",
          "Note the layout and the label.",
        ],
        reopen(null, 80),
        [
          "If more than one feed came back, empty slots **2** to **4** again.",
          "Note the layout and the label.",
        ],
      ),
      expect:
        "One feed at 170° (the Picture stop): the Scrub Deck stays (video on top, the event strip and lap chart below) and no label shows; this is left as built. 115°: the Scrub Deck with the label **Picture and data** for 2 seconds. 80°: Race Engineer (video on top, the console below) with the label **Data**.",
      wrong: wrong("Say the angle, the layout and the label (or none)."),
    },

    "s7-dial-mixer": {
      before:
        "You need the simulator open with the app running (see Before you start). No multiview needs to be open.",
      steps: OPEN_SETTINGS.concat([
        TO_EXPERIMENTS,
        "If **Hinge dial** is on, tap it to turn it off.",
        "Scroll up to the section **Team radio** and turn **Hinge mixer** on.",
        "Scroll back down to **Experiments** and turn **Hinge dial** on.",
        "Read the lines under **Hinge dial** straight away.",
        "Scroll up to **Team radio** and turn **Hinge mixer** off.",
        "Scroll down to **Experiments** and read the lines under **Hinge dial** again.",
        DONE,
        "Tap the gear (**Settings**) again and scroll to **Experiments**.",
        "Read the lines under **Hinge dial**.",
      ]),
      expect:
        'As soon as **Hinge dial** is turned on with the mixer on, a line shows under its footer: "Turn off the hinge mixer to use the hinge dial". Right after turning the mixer off the line may still be there. After **Done** and opening Settings again, it is gone.',
      wrong: wrong("Say at which step the line appeared or didn't, and when it went."),
    },

    "s7-dial-tn": {
      before: BEFORE + " " + CHIP,
      steps: [].concat(
        prep({
          on: ["Hinge dial"],
          mixer: false,
          missing: "Keep four spots",
          posture: "Book",
          angle: 170,
        }),
        OPEN_RACE_MV,
        [CONTROLS],
        FEEDS_RESET,
        ["Tap **Close** (✕, top left). You are back on the race's page."],
        WATCH,
        [
          "Wait for the label **Picture** at the bottom of the main video to come and go (one video on each screen).",
          CONTROLS,
          "Tap **Then and Now** in the top bar. A list of past races at this circuit opens.",
          "Tap any race in the list. The past race shows beside today's in a pane, and the other feeds pause.",
        ],
        chip(null, 80),
        [
          "Watch for 10 seconds: is there any dial label? Does the layout change?",
          "Tap **Then and Now** in the top bar again to close the pane.",
          "Watch the layout and the bottom of the main video.",
        ],
        chip(null, 170),
        [
          "Wait for the label **Picture** to come and go (one video on each screen).",
          CONTROLS,
          "Tap **Switch layout** once. Wait for **Dial paused** to come and go.",
          "Tap **Then and Now**, then tap a race in the list.",
          "Wait 10 seconds, then tap **Then and Now** again to close the pane.",
          "Watch the layout and the bottom of the main video for 5 seconds.",
        ],
      ),
      expect:
        'While the pane shows, moving the hinge to 80° changes nothing and shows no dial label. Closing the pane with no pause: the dial takes the hinge again: the label **Data** for 2 seconds, an onboard on the left screen and a driver\'s logbook on the right. After **Switch layout** ("Dial paused"), closing the pane in the same posture: no label, and the layout stays the one Switch layout gave (the pause still holds).',
      wrong: wrong("Say whether a label showed under the pane or after closing it, and which."),
    },

    // ===== E25 More than four feeds =====

    "s7-nine": {
      before:
        BEFORE +
        " Plan 20 minutes. With nine feeds only one layout fits, so **Switch layout** may not show; the other layouts show with five to seven feeds.",
      steps: [].concat(
        prep({ on: ["More than four feeds"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Fill all nine slots (**Main** to **9**), each with a different feed."),
        [
          "Let it play for 10 minutes. Look at every tile now and then: do they all move, in step?",
          "Tap a small tile in slot 5 to 9: it becomes the main (biggest) tile.",
          "Press and hold a small tile for about a second, drag it onto another tile, and let go: they trade places.",
          "Tap the speaker in the top right corner of a tile in slot 5 to 9: the red **SOUND** badge moves there and you hear it.",
        ],
        feeds("Set slots **6** to **9** to **Empty** (five feeds)."),
        [
          "Tap **Switch layout** several times, looking at each layout, until the first comes back.",
        ],
        reopen("Book"),
        [
          "If fewer than five tiles show, fill slots **Main** to **5** in **Feeds**.",
          "Tap **Switch layout** through each layout.",
          FEEDS_OPEN,
          "Fill slots **6** and **7**, then tap **Done**. Tap **Switch layout** through each layout again.",
        ],
        reopen("Laptop"),
        ["Look at the layout. Tap **Switch layout** if it shows."],
        reopen("Closed"),
        ["Look at the layout."],
      ),
      expect:
        'Nine feeds play for 10 minutes without a stall or a crash. A tap makes a tile the main one; a hold and drag trades two tiles; the sound moves to any tile, 5 to 9 too. Flat with five or six feeds: one big tile with five small ("Main and five") and an even grid; seven to nine: a 3 × 3 grid. Book: a grid on each screen, and up to seven feeds a big tile on the left screen ("Main left"). Laptop: a big tile on top, a grid below. Closed: two stacked feeds, the rest out of sight. The layouts have no names on screen.',
      wrong: wrong(
        "Say how many feeds, the posture, how long it had played, and what stalled. If a tile froze, say which slot.",
      ),
    },

    "s7-warm": {
      before:
        BEFORE +
        ' "Pretend the phone is warm" lasts 3 minutes from the tap, so open the multiview within 3 minutes of tapping it. Plan 10 minutes.',
      steps: [].concat(
        prep({ on: ["More than four feeds"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Fill all nine slots (**Main** to **9**)."),
        OPEN_SETTINGS,
        [
          TO_EXPERIMENTS,
          "Under **More than four feeds**, tap **More**.",
          "Tap **Pretend the phone is warm**. Nothing visible happens here (its line shows only while a multiview is open). Note the time.",
          "Go back (top left) and tap **Done**.",
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        [
          "Look at the top of the multiview and at tiles 5 to 9.",
          CONTROLS,
          "Make sure the red **SOUND** badge is on the main tile (tap the main tile's speaker if not).",
          "Tap a paused tile (one of 5 to 9).",
          "Count how many tiles are moving.",
          "Tap the speaker in the corner of a paused tile (5 to 9).",
          "Count the moving tiles again.",
          "Tap the speaker of the main tile to move the sound back.",
          "Leave it playing. Note the time when tiles 5 to 9 start moving again.",
        ],
      ),
      expect:
        'At once: "The phone is warm — showing four feeds" at the top, and tiles 5 to 9 stop moving (they may read "Paused to keep the main feed smooth"). A tap on a paused tile swaps it into the main spot, where it plays, and the sound goes with it: four pictures move. The sound put on a paused tile: that feed plays too (five pictures) until the sound moves, then it pauses again. About 5 minutes after the Pretend tap (3 minutes warm, then 2 cool) tiles 5 to 9 play again, in step, and the line goes.',
      wrong: wrong(
        "Say the time of the tap, when the line came and went, and how many tiles moved at each step.",
      ),
    },

    "s7-warm-seek": {
      before: BEFORE + " Open the multiview within 3 minutes of tapping Pretend.",
      steps: [].concat(
        prep({ on: ["More than four feeds"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds(
          "Fill all nine slots, with the **Data** feed in slot **6** (its lap number makes the moment easy to read).",
        ),
        OPEN_SETTINGS,
        [
          TO_EXPERIMENTS,
          "Under **More than four feeds**, tap **More**, then **Pretend the phone is warm**.",
          "Go back and tap **Done**.",
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        [
          'Check that tiles 5 to 9 are paused and "The phone is warm — showing four feeds" shows. Note what tile 6 shows (the lap).',
          CONTROLS,
          SCRUB + " back by about 10 minutes, and let go.",
          "Wait 5 seconds and look at tiles 5 to 9 again.",
        ],
      ),
      expect:
        "Tiles 5 to 9 stay paused but now show the earlier moment (an earlier lap on the Data tile). None keeps a picture from later in the race than the main feed.",
      wrong: wrong("Say what tile 6 showed before and after the drag."),
    },

    "s7-res": {
      before:
        BEFORE +
        " There is no number on screen for the picture size: this is judged by eye, and the phone checks it again.",
      steps: [].concat(
        prep({ on: ["More than four feeds"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Fill all nine slots (**Main** to **9**)."),
        [
          "Look closely at a small tile in slot 5 to 9 (each is under 320 points wide): its picture may be a little softer than the main tile's.",
          "Tap that small tile so it becomes the main tile.",
          "Watch it for 10 seconds.",
        ],
      ),
      expect:
        "Small tiles 5 to 9 may look slightly softer (they ask for at most 640 × 360). Once a feed is the main tile it sharpens within a few seconds; the main tile is never soft.",
      wrong: wrong(
        "Say if the main tile looked soft, or a feed stayed soft as the main one. If you can't tell by eye, write \"can't tell in the simulator\".",
      ),
    },

    "s7-four": {
      before: BEFORE,
      steps: [].concat(
        prep({ on: ["More than four feeds"], missing: "Keep four spots", posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Set slots **3** to **9** to **Empty** (two feeds left)."),
        [
          "Count the spots on screen.",
          "Tap **Switch layout** through every layout until the first comes back.",
        ],
        feeds("Tap slot **6** and pick any feed."),
        ["Count the spots on screen again."],
      ),
      expect:
        'With two feeds: four spots, the empty ones reading "Pick a feed". Switch layout still offers the data layouts (for example the tower and map beside the video). After a feed goes into slot 6: six spots, the empty ones reading "Pick a feed", in the bigger grids.',
      wrong: wrong("Say how many spots showed each time and which layouts Switch layout offered."),
    },

    "s7-tap9": {
      before: BEFORE + " Each part opens the multiview in another posture, set in Settings first.",
      steps: [].concat(
        prep({ on: ["More than four feeds"], missing: "Keep four spots", posture: "Laptop" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Make sure **Main** to **4** have feeds and set **5** to **9** to **Empty**."),
        [
          "Tap **Switch layout** until the screen shows a video on top and the console below (speed, bars, the cars ahead and behind, a mini map): Race Engineer.",
          "On the console, tap the car ahead (or a car on the mini map) whose onboard isn't on screen.",
          "Watch the tiles and the console.",
        ],
        reopen("Flat"),
        [
          "Tap **Switch layout** until a tower (list of cars) and a map show beside the video (the Director's Desk).",
          "Tap a car on the map, or a row in the tower, whose onboard isn't on screen. Watch.",
        ],
        reopen("Book"),
        [
          'Tap **Switch layout** until each screen has one onboard with a strip under it ("Left ear · …" and "Right ear · …"): Rivals.',
          "Tap a strip's header and pick another driver. Watch.",
          "Tap **Switch layout** until each screen has one onboard with a one-line header over it and a gap down the fold: Mirror Lap.",
          "Tap a header and pick another driver. Watch.",
        ],
        OPEN_SETTINGS,
        [
          "Scroll to **Multiview** and set **When a feed is missing** to **Fit to the screen**.",
          DONE,
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        [CONTROLS],
        feeds(
          "Set slot **4** to **Empty** and put a feed in slot **5** (four feeds, a gap in slot 4).",
        ),
        [
          "Tap **Switch layout** to Rivals or Mirror Lap, if offered, and pick another driver as above.",
          "Look at the layout.",
        ],
      ),
      expect:
        "Race Engineer, the Director's Desk, Rivals and Mirror Lap: the tapped car's onboard replaces one of the first four feeds (or fills an empty one of them), never a fifth slot, and the console, tower, map or strips stay on screen. With the gap in slot 4 and a feed in slot 5: the pick fills slot 4, five feeds show and the bigger grids replace the data layout (expected).",
      wrong: wrong(
        "Say the layout, the car you tapped, and where its onboard went (or that the data layout went away).",
      ),
    },

    "s7-e25-off": {
      before:
        BEFORE +
        " This row can't be done as written: turning the switch off needs Settings, Settings can't be opened while the multiview is open, and closing it is what ends the case. Do the steps for what can be checked, and write \"not reachable: Settings can't open over the multiview\" in the note.",
      steps: [].concat(
        prep({ on: ["More than four feeds"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Fill all nine slots (**Main** to **9**)."),
        OPEN_SETTINGS,
        [
          TO_EXPERIMENTS,
          "Turn **More than four feeds** off.",
          DONE,
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        ["Count the tiles. Then tap **Feeds**, count the slots, and tap **Done**."],
        OPEN_SETTINGS,
        [
          TO_EXPERIMENTS,
          "Turn **More than four feeds** on.",
          DONE,
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        ["Count the tiles."],
      ),
      expect:
        "Switch off, next multiview: four slots, showing the first four feeds. Switch on again: the nine feeds come back (the ones past four were kept). The row's own check (nine kept while the multiview stays open) can't be seen.",
      wrong: wrong("Say how many slots and tiles showed each time."),
    },

    // ===== E26 Watch This Corner =====

    "s7-corner": {
      before: BEFORE + " " + ONBOARDS,
      steps: [].concat(
        prep({ on: ["Watch This Corner"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Put four onboards (four different drivers) in **Main**, **2**, **3** and **4**."),
        [
          "Write down which driver is in which tile.",
          "Tap **Watch This Corner** in the top bar. A sheet **Pick a corner** opens with **Turn 1** first.",
          "Tap **Turn 1**.",
          "Watch the chip at the top and the main tile for two laps (about 3 minutes). Turns 1 and 2 are the Senna S.",
          "Tap **Stop** on the chip.",
        ],
      ),
      expect:
        'The chip reads "Waiting for a car at Turn 1", with "Only cars with an onboard playing" under it, until a car comes. Then, as each of your four cars reaches the Senna S, the main tile becomes that car\'s onboard and the chip reads "{CODE} into Turn 1" (for example "HAM into Turn 1"). Each cut is instant: the tiles jump, they don\'t glide. The sound stays where it was. **Stop**: the chip goes and the tiles go back to the order you wrote down.',
      wrong: wrong(
        "Say the car at each cut, whether it glided, and the order after Stop. If **Watch This Corner** doesn't show, say how many onboards were in the slots.",
      ),
    },

    "s7-corner-nine": {
      before:
        BEFORE +
        ' "Pretend the phone is warm" lasts 3 minutes from the tap: open the multiview within that time for the second part. ' +
        ONBOARDS,
      steps: [].concat(
        prep({ on: ["More than four feeds", "Watch This Corner"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds(
          "Put onboards in all nine slots (or the main race feed in **Main** and eight onboards in **2** to **9**).",
        ),
        [
          "Tap **Watch This Corner**, then **Turn 1**.",
          "Watch the cuts for two laps. Note which slots the cut cars came from.",
          "Tap **Stop**.",
        ],
        OPEN_SETTINGS,
        [
          TO_EXPERIMENTS,
          "Under **More than four feeds**, tap **More**, then **Pretend the phone is warm**.",
          "Go back and tap **Done**.",
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        [
          'Check that "The phone is warm — showing four feeds" shows and tiles 5 to 9 are paused.',
          CONTROLS,
          "Tap **Watch This Corner**, then **Turn 1**.",
          "Watch the cuts for two laps.",
        ],
      ),
      expect:
        "Without Pretend: cuts go to any of the up to eight onboards, tiles 5 to 9 included. With Pretend warm: cuts go only to onboards that are playing (slots 2 to 4); a paused tile (5 to 9) is never cut to, and no paused feed starts because of a cut.",
      wrong: wrong("Say which tile a wrong cut went to, and whether it was paused."),
    },

    "s7-corner-stop": {
      before:
        BEFORE +
        " " +
        ONBOARDS +
        " The third check of this row (Pretend warm started in the middle of the cuts) can't be set up in the simulator: Pretend is in Settings, Settings can't open over the multiview, and closing the multiview ends the cuts. Write \"third part not reachable in the simulator\" in the note.",
      steps: [].concat(
        prep({ on: ["Watch This Corner"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Put four onboards in **Main**, **2**, **3** and **4**."),
        ["Tap **Watch This Corner**, then **Turn 1**. Wait for at least two cuts."],
        feeds("Change one slot to another onboard."),
        [
          "Note the order of the tiles.",
          "Tap **Stop** on the chip. Note the order again.",
          "Tap **Watch This Corner**, then **Turn 1**. Wait for one cut.",
          "Tap a small tile so it becomes the main one (a swap by hand). Note the order.",
          "Tap **Stop**. Note the order again.",
        ],
      ),
      expect:
        "After the feeds editor: Stop leaves the tiles exactly as the editor left them (no jump back to the order before the cuts). After a swap by hand: Stop leaves them as you left them too.",
      wrong: wrong("Say the order before and after each Stop."),
    },

    "s7-corner-seek": {
      before:
        BEFORE +
        " " +
        ONBOARDS +
        ' The struggle freeze ("Paused to keep the main feed smooth") can\'t be made to happen on purpose: if it shows during the run, watch for a cut while it shows.',
      steps: [].concat(
        prep({ on: ["Watch This Corner"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Put four onboards in **Main**, **2**, **3** and **4**."),
        [
          "Tap **Watch This Corner**, then **Turn 1**. Wait for a cut.",
          SCRUB + " a few laps forward, and let go.",
          "Watch the chip and the main tile for 30 seconds.",
          "Drag the scrubber a short way back (about a minute). Watch again for 30 seconds.",
          "Press Command (⌘) + Shift + H (the simulator's Home Screen). If the video carries on in a small floating window, that is picture in picture.",
          "Wait 30 seconds.",
          "Tap the app's icon to go back. Watch the chip and the main tile.",
          "Tap **Stop**.",
        ],
        reopen("Closed"),
        [
          "Tap the picture to show the controls.",
          "Tap the round target button (**Watch This Corner**), then **Turn 1**.",
          "Wait for an event card to slide in at the top (a card with **Unfold to see** under its title). Tap the card: every feed jumps to just before it.",
          "Watch the chip and the main tile for 30 seconds.",
        ],
      ),
      expect:
        'After a scrub forward or back, or the card\'s jump: the chip goes back to "Waiting for a car at Turn 1" at once, and the next cut is a car reaching Turn 1 at the new moment, never one from before. While picture in picture plays, and while tiles read "Paused to keep the main feed smooth": no cut; cuts start again once it ends.',
      wrong: wrong(
        "Say what you did (scrub, card, picture in picture) and the car cut to right after.",
      ),
    },

    "s7-corner-slow": {
      before: BEFORE + " " + ONBOARDS,
      steps: [].concat(
        prep({ on: ["Watch This Corner"], missing: "Keep four spots", posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Put three onboards in **Main**, **2** and **3**, and set **4** to **Empty**."),
        ["Tap **Watch This Corner**, then **Turn 1**. Wait for a cut."],
        feeds("Put a new onboard in slot **4**."),
        [
          "While the new tile is still black or lining up (a few seconds), watch the chip and the main tile.",
          "Keep watching for one more lap.",
        ],
      ),
      expect:
        "While the new feed lines up, cuts carry on to the other cars as they reach Turn 1; nothing waits for the new one. Once it plays in step, its car is cut to as well.",
      wrong: wrong("Say whether the cuts stopped while the new feed lined up, and for how long."),
    },

    // ===== E27 Voice questions =====

    "s7-voice-prompts": {
      before:
        "You need the simulator open with the app running (see Before you start). The microphone and speech recognition must never have been answered for this app in this simulator. If they were, delete the app from the simulator (press and hold its icon, then remove it), run it again from Xcode (Command (⌘) + R) and sign in again.",
      steps: OPEN_SETTINGS.concat([
        TO_EXPERIMENTS,
        "Tap the switch **Voice questions** to turn it on.",
        "An iOS message asks for the microphone. Read its text.",
        "Tap **Don't Allow**.",
        "Look at the switch and the lines under **Voice questions**.",
        "Tap the switch again. Look again.",
        "Tap the switch a third time. Look again.",
        "Press Command (⌘) + Shift + H to go to the simulator's Home Screen.",
        "Open the grey **Settings** app, find **Apex DuoView** in its list of apps, and turn **Microphone** on.",
        "Tap the Apex DuoView icon to go back. Settings › **Experiments** is still open.",
        "Turn **Voice questions** on.",
        "If iOS asks for speech recognition, read its text, then tap **Don't Allow**.",
        "Look at the switch and its lines. Tap the switch again, and look again.",
        "In the simulator's **Settings** app › **Apex DuoView**, turn **Speech Recognition** on.",
        "Go back to the app and turn **Voice questions** on.",
      ]),
      expect:
        'The microphone message reads "Only for Voice questions, an experiment you turn on in Settings. While you hold Ask, your question is turned into text on this iPhone. It is never saved or sent anywhere." The speech message reads "Team radio clips are turned into text on this iPhone. If you turn on Voice questions, what you ask is turned into text on this iPhone too. Nothing is sent anywhere." After each refusal, and at every later try, the switch flips back off by itself and the row says "Microphone or speech recognition is off for Apex DuoView — turn them on in Settings". With both allowed, the switch stays on and the line goes.',
      wrong: wrong(
        'If the row says "Voice questions need on-device English speech on this iPhone" and no message appears, write that: the simulator has no on-device English and the voice rows can\'t be done here. If the switch stays on after a refusal, say at which try. If no speech message came, say so (speech may have been allowed earlier for radio transcripts).',
      ),
    },

    "s7-voice-typed": {
      before:
        BEFORE +
        " Voice questions must be on (row 'Voice questions: the two prompts'); the field is greyed out otherwise. The answers need a session playing: the single player's picture in picture keeps it playing while you use Settings.",
      steps: OPEN_RACE_PLAYER.concat([
        SCRUB + " to about the middle of the race.",
        "Tap the picture-in-picture button (top right, a rectangle with a smaller rectangle inside). The video moves into a small floating window and the app's pages show again.",
        "Tap **Paddock** in the tab bar, then the gear (**Settings**) at the top right.",
        TO_EXPERIMENTS,
        "Under **Voice questions**, tap **More**. A page opens with a field **Type a question**.",
        "Tap the field, type: Where is Hamilton? and press Return.",
        "Read the answer under the field at once (it goes after 8 seconds); take a screenshot if it helps.",
        "Do the same with: Gap between Norris and Piastri?",
        "Then: What tyres is Verstappen on?",
        "Then: How many laps to go?",
        "Then: When is the next race?",
        "Then: What is the weather?",
        "Then: Has anyone had a pit stop?",
        "Then: Where is Hadjar?",
      ]),
      expect:
        'Each shows your words in quotes and the answer under them, for example "Hamilton is P5, 2.1 s behind Leclerc.", "Norris is 1.4 s behind Piastri." (or the other way round), "Verstappen is on mediums, 12 laps on them.", "Lap 36 of 71, 35 to go.", and "Next: …, …." (or "Nothing coming up on F1 TV\'s calendar yet."). "What is the weather?" gets the help line "Ask about positions, gaps, tyres, stops, the lap, the flag, the fastest lap or the next session." "Has anyone had a pit stop?" asks "Which driver? Say a name, like Hamilton." "Where is Hadjar?" gives Hadjar\'s place.',
      wrong: wrong(
        'Copy each question and its exact answer. If every answer is "Play a session to ask about the race.", the session wasn\'t playing (picture in picture had closed): say so.',
      ),
    },

    "s7-voice-hold": {
      before:
        BEFORE +
        " Voice questions on (row 'Voice questions: the two prompts'). The simulator's microphone is the Mac's. " +
        INSPECTOR,
      steps: [].concat(prep({ on: ["Voice questions"], posture: "Flat" }), OPEN_RACE_MV, [
        CONTROLS,
        "Click and hold **Ask** (the microphone in the top bar) with the mouse, and keep holding for 12 seconds.",
        'While holding, say a question into the Mac, for example "Where is Hamilton?". Watch the button, the card at the top and the other buttons.',
        "Let go.",
        "Optional, for a press iOS cancels: set the Beta 6 Debug reminder (row 'A Debug reminder fires and opens the Calendar'), come back here, and hold **Ask** when its banner is due. Note whether listening ends when the banner comes.",
        "Open Accessibility Inspector and point it at **Ask**.",
        "Click **Activate** once. Look at the button in the simulator.",
        "Wait 3 seconds, then click **Activate** again.",
      ]),
      expect:
        'While held: the button reads "Listening…" with a red microphone, the card reads "Listening…" then your words, and the top buttons stay up the whole time (they normally hide 4 seconds after a touch). At 10 seconds listening ends by itself: the button reads **Ask** and the answer shows under your words. With the Inspector: the first Activate starts listening ("Listening…"), the second ends it and the answer shows.',
      wrong: wrong(
        "Say how long you held, when \"Listening…\" ended, and whether the buttons hid while you held. If the turn-on was refused, Voice questions is off: do row 'Voice questions: the two prompts' first.",
      ),
    },

    "s7-voice-radio": {
      before:
        BEFORE +
        " Voice questions on. Three parts; the third needs the Mac's internet turned off for a moment.",
      steps: [].concat(
        OPEN_SETTINGS,
        [
          "Scroll to **Team radio** and turn **Play radio as it happens** on.",
          TO_EXPERIMENTS,
          switchesStep(["Voice questions"]),
        ],
        postureSteps("Flat"),
        [DONE],
        OPEN_RACE_MV,
        [
          CONTROLS,
          "Part 1: tap **Radio** in the top bar. Tap ▶ on a clip.",
          "While you hear it, click and hold **Ask**.",
          "Let go of **Ask** after 3 seconds.",
        ],
        reopen("Closed"),
        [
          "Tap the dots on the right edge (or swipe up or down) until the Radio Scanner shows: a driver's code at the top and their radio clips in large type.",
          "Tap the screen to show the controls. Hold the microphone button (**Ask**) for 10 seconds, listening.",
          "Let go, wait 20 seconds, and hold again. Keep doing this for about 5 minutes, so a clip falls due while you hold.",
        ],
        reopen("Flat"),
        [
          CONTROLS,
          "Part 3: tap **Radio**. Turn off the Mac's Wi-Fi (or unplug its network).",
          "Tap ▶ on a clip you haven't played yet.",
          "When \"Couldn't load this clip\" shows, turn the Mac's Wi-Fi back on.",
          "Click and hold **Ask** for 3 seconds, then let go.",
        ],
      ),
      expect:
        "Part 1: the clip stops the moment Ask is pressed. Part 2: while Ask is held nothing at all is heard (no radio clip, no race sound); a clip that fell due shows in the list but doesn't then play by itself. Part 3: \"Couldn't load this clip\" stays on screen when Ask is pressed.",
      wrong: wrong("Say which part, and what you heard or what went away."),
    },

    "s7-voice-leave": {
      before:
        BEFORE +
        " Voice questions on. " +
        INSPECTOR +
        " While the Mac's microphone is in use an orange dot shows in the Mac's menu bar: that is how you see listening stop.",
      steps: [].concat(prep({ on: ["Voice questions"], posture: "Flat" }), OPEN_RACE_MV, [
        CONTROLS,
        "In Accessibility Inspector, point at **Ask** and click **Activate**.",
        'Check the button reads "Listening…" and the orange dot shows in the Mac\'s menu bar.',
        "Press Command (⌘) + L to lock the simulator. Look at the Mac's menu bar.",
        "Press Command (⌘) + Shift + H to wake it, and swipe up or press it again to unlock. Go back to the app.",
        "Look at the Ask button.",
        "Activate **Ask** again with the Inspector.",
        "Press Command (⌘) + Shift + H (Home). Look at the menu bar.",
        "Go back to the app and look at the Ask button.",
      ]),
      expect:
        "Both times listening ends at once: the orange dot goes within a second or two, and back in the app the button reads **Ask**.",
      wrong: wrong("Say whether the orange dot stayed, and for how long."),
    },

    "s7-voice-card": {
      before:
        BEFORE +
        " Voice questions on. The second and third parts need four onboards and nine feeds. Open the multiview within 3 minutes of tapping Pretend.",
      steps: [].concat(
        prep({
          on: ["More than four feeds", "Watch This Corner", "Voice questions"],
          posture: "Flat",
        }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Put four onboards in **Main** to **4**, and any feeds in **5** to **9**."),
        [
          'Hold **Ask**, say "Where is Hamilton?" into the Mac, and let go. Note where the card appears.',
          "Tap **Watch This Corner**, then **Turn 1**.",
          "While the chip shows at the top, ask again. Note where the card and the chip are, and whether they overlap.",
          "Ask again, and within 8 seconds drag the scrubber to another moment. Watch the card.",
          "Ask again, and within 8 seconds tap a small tile so it becomes the main one. Watch the card.",
          "Ask again, and wait for a corner cut within 8 seconds. Watch the card.",
          "Tap **Stop**.",
        ],
        OPEN_SETTINGS,
        [
          TO_EXPERIMENTS,
          "Under **More than four feeds**, tap **More**, then **Pretend the phone is warm**.",
          "Go back and tap **Done**.",
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        [
          'While "The phone is warm — showing four feeds" shows, ask again. Note the card and the line.',
        ],
      ),
      expect:
        "The card sits at the top, just under the top bar: your words in quotes and the answer in bold, for 8 seconds. Beside the corner chip or the heat line it keeps its own place; a gap of about 64 points between them is known. A scrub clears the card at once (within a quarter of a second), and so do a swap and a corner cut (picture time steps back slightly when the main feed changes).",
      wrong: wrong(
        "Say where the card was, whether it covered the chip or the line, and whether it stayed after a scrub, a swap or a cut.",
      ),
    },

    "s7-voice-ends": {
      before:
        BEFORE +
        " Voice questions on. " +
        INSPECTOR +
        " Watch the orange microphone dot in the Mac's menu bar.",
      steps: [].concat(prep({ on: ["Voice questions"], posture: "Flat" }), OPEN_RACE_MV, [
        CONTROLS,
        'Click and hold **Ask** for 5 seconds without moving the mouse. Watch whether "Listening…" stays the whole time or ends right after it starts.',
        "Do it 4 more times (5 in all).",
        'In Accessibility Inspector, point at **Ask** and click **Activate**, so it reads "Listening…".',
        "While it listens, tap **Close** (✕, top left) in the simulator.",
        "Look at the Mac's menu bar for 5 seconds.",
        "Play any video in the app. Is its sound normal?",
      ]),
      expect:
        "Each held press keeps listening until you let go. Closing the multiview while it listens: it closes, the orange dot goes within a few seconds, nothing keeps recording, and the next video's sound is normal.",
      wrong: wrong(
        "Say how many of the 5 presses ended by themselves, and how long the orange dot stayed after Close.",
      ),
    },

    "s7-voice-buttons": {
      before: BEFORE + " Voice questions on. " + INSPECTOR,
      steps: [].concat(prep({ on: ["Voice questions"], posture: "Flat" }), OPEN_RACE_PLAYER, [
        "Look along the top bar for the microphone.",
        "In Accessibility Inspector, point at the microphone. Read its label.",
        "Click **Activate** and read the label again.",
        "Click **Activate** again to stop.",
        "Tap **Close** (✕). On the race's page, tap **Watch multiview**.",
        CONTROLS,
        "Find **Ask** in the top bar. Click and hold it for 5 seconds without moving the mouse. Watch its word and width.",
        "Let go.",
      ]),
      expect:
        'Single player: Ask is only a microphone icon, no word, like the buttons beside it; the Inspector reads "Ask", and "Listening…" while it listens. Multiview: the button reads **Ask**, and "Listening…" while held; it gets wider, and the press stays on it (listening doesn\'t stop because the button grew).',
      wrong: wrong("Say what the button showed and what the Inspector read."),
    },

    // ===== E28 Two-audience tent =====

    "s7-tent": {
      before:
        BEFORE +
        " The simulator's menu bar on the Mac has **I/O** › **External Displays**: that stands in for the outer screen. Don't step the panel's **Driver** here (the choice is stored, and the row 'The tent's Radio and Gap pages' needs none chosen).",
      steps: [].concat(
        OPEN_SETTINGS,
        [
          "If a second (external display) window is open on the Mac, choose **I/O** › **External Displays** › **Disabled** in the Simulator's menu bar.",
        ],
        prep({ on: ["Two-audience tent"], posture: "Book" }).slice(OPEN_SETTINGS.length),
        [
          "In the Mac's menu bar (Simulator in front), choose **I/O** › **External Displays** and pick any size. A second window opens: the outer screen.",
        ],
        OPEN_RACE_MV,
        [
          "Look at the second window, and at the top bar of the multiview.",
          CONTROLS,
          "Tap **Tent** in the top bar. A small panel opens: **Outer screen** with ◀ **Picture** ▶, and **Driver** with ◀ a code ▶.",
          "Tap ▶ beside **Picture** (it becomes **Radio**). Look at the second window.",
          "Tap ▶ again (**Gap**). Look at the second window.",
          "Swipe the panel down to close it.",
          SCRUB + " to another moment. Look at the second window.",
          "Open **Tent** again and step **Outer screen** back to **Picture**. Close the panel.",
          "Tap a small tile so it becomes the main one. Look at the second window.",
          "Second part: tap **Close**. Choose **I/O** › **External Displays** › **Disabled**.",
        ],
        OPEN_SETTINGS.slice(1),
        [
          TO_EXPERIMENTS,
          "Turn **Two-audience tent** off.",
          DONE,
          "Choose **I/O** › **External Displays** and a size (the switch is off).",
          "Tap the gear (**Settings**), go to **Experiments**, turn **Two-audience tent** on, tap **Done**.",
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        [
          "Look at the second window.",
          "Choose **I/O** › **External Displays** › **Disabled**, then a size again. Look at the second window.",
        ],
      ),
      expect:
        "The second window shows the multiview's main feed fitted on black, with no extra sound; **Tent** in the top bar is lit (red). **Radio** shows the Radio Scanner for the panel's driver, **Gap** the Gap Thermometer for that driver. After a scrub the page is rebuilt for the new moment within a quarter of a second. **Picture** follows the new main feed. Second part: a display connected before the switch went on keeps showing what iOS shows (not the race) until it is disconnected and connected again; then the tent shows the main feed.",
      wrong: wrong(
        "Screenshot the second window too (click it, then Command (⌘) + S). Say the page and driver the panel showed.",
      ),
    },

    "s7-tent-switch": {
      before:
        BEFORE +
        " The switch can't be turned off while a page shows (Settings can't open over the multiview), so it is turned off with the tent's window up but black (no multiview open).",
      steps: [].concat(
        OPEN_SETTINGS,
        [
          "If a second (external display) window is open, choose **I/O** › **External Displays** › **Disabled**.",
        ],
        prep({ on: ["Two-audience tent"], posture: "Book" }).slice(OPEN_SETTINGS.length),
        ["Choose **I/O** › **External Displays** and a size."],
        OPEN_RACE_MV,
        [
          "Check the second window shows the main feed.",
          "Tap **Close**. The second window goes black (the tent's window with no multiview).",
        ],
        OPEN_SETTINGS.slice(1),
        [
          TO_EXPERIMENTS,
          "Watching the second window, turn **Two-audience tent** off.",
          "Note what the second window shows now (black, something from iOS, or nothing).",
          DONE,
          "Choose **I/O** › **External Displays** › **Disabled**, then a size again (the switch is still off). Note what the second window shows.",
          "Tap the gear (**Settings**), go to **Experiments** and turn **Two-audience tent** on. Tap **Done**.",
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        [
          "Look at the second window for 30 seconds.",
          "Choose **I/O** › **External Displays** › **Disabled**, then a size again. Look at the second window.",
        ],
      ),
      expect:
        "Switch off: the tent's window goes at once and the display is handed back to iOS (write what it shows). Reconnected with the switch off: no tent window. Switch on again with the display still attached: the second window doesn't show the race; only after it is disconnected and connected again does the tent come back with the main feed.",
      wrong: wrong("Say what the second window showed at each step."),
    },

    "s7-tent-scene": {
      before:
        BEFORE +
        " Two-audience tent on (row 'The tent on the simulator's external display'), Book, and the external display connected after the switch went on.",
      steps: [].concat(
        OPEN_RACE_MV,
        [
          "Check the second window shows the main feed.",
          CONTROLS,
          "Tap **Feeds**, then **Save as preset**.",
          "Click into the name field and type a few letters on the Mac's keyboard.",
          "Look at where the letters appear.",
          "Go back without saving (top left), then tap **Done**.",
          "Tap **Close**.",
          "Choose **I/O** › **External Displays** › **Disabled**, then a size again.",
        ],
        WATCH,
        ["Look at the second window."],
      ),
      expect:
        "The tent's window shows on the second display, but the inner screen keeps the keyboard: the letters appear in the name field on the inner screen. After disconnecting and connecting again, the tent comes back with the main feed. Whether iOS kept the scene between connections can't be seen directly: write what you saw.",
      wrong: wrong(
        "Say where the typing went, and what the second window showed after reconnecting.",
      ),
    },

    "s7-tent-layers": {
      before:
        BEFORE +
        " Two-audience tent on, Book. Start with no external display (**I/O** › **External Displays** › **Disabled**).",
      steps: [].concat(OPEN_RACE_MV, [
        "Watch the main tile on the inner screen.",
        "Choose **I/O** › **External Displays** and a size. Keep watching the inner main tile as the second window shows the picture.",
        CONTROLS,
        "Tap **Tent** and step **Outer screen** to **Radio**. Watch the inner main tile.",
        "Step it back to **Picture**. Watch the inner main tile.",
        "Close the panel. Tap a small tile to make it the main one. Watch both.",
      ]),
      expect:
        "The inner main tile keeps playing the whole time; it never goes black when the second window shows the Picture page. Both pictures move together.",
      wrong: wrong("Say which picture went black, and when. Screenshot both windows."),
    },

    "s7-tent-pages": {
      before:
        BEFORE +
        " Two-audience tent on, Book, display connected after the switch went on. The leader check needs no driver chosen in the Tent panel (if you stepped **Driver** before, the choice is stored and this part can't be done: write so).",
      steps: [].concat(
        OPEN_SETTINGS,
        [
          "Scroll to **Multiview**, tap **My driver** and choose **None**. Go back.",
          "Scroll to **Team radio**: turn **Transcripts** and **Play radio as it happens** on.",
          DONE,
        ],
        OPEN_RACE_MV,
        [
          CONTROLS,
          "Tap **Tent** and set **Outer screen** to **Radio**. Swipe the panel away.",
          "Note the driver's code at the top of the second window.",
          SCRUB +
            " to a few laps before a change of leader (for example the leader's pit stop) and let it play past it.",
          "Note the code again.",
          "Look at the Radio page: transcripts under the clips; is there a ▶ button?",
          'Tap **Switch layout** until each screen has one onboard with a strip under it ("Left ear · …", "Right ear · …"): Rivals.',
          "Let it play 5 minutes with the outer page on Radio. Drag the scrubber once.",
          "Open **Tent** and set **Outer screen** to **Gap**. Close the panel.",
          "Watch the second window for 2 minutes.",
          "Open **Tent** and step **Driver** with ◀ ▶ to a driver who retired from the race.",
          "Close the panel and drag the scrubber to after they retired. Look at the second window.",
        ],
      ),
      expect:
        "Radio: the tent driver's clips with their transcripts, and no ▶ (nobody can tap that screen). The driver stays the same through the change of lead. Rivals keeps playing its clips by itself, to the left or right, with the outer page on Radio and after the drag. Gap: the pair stays the same two drivers (it doesn't flip between the car ahead and the car behind). A driver who is out reads \"{CODE} is out — swipe for another pair\", never P1 and P2.",
      wrong: wrong(
        "Screenshot the second window. Say the codes before and after, and what the page showed.",
      ),
    },

    "s7-tent-look": {
      before:
        BEFORE + " Two-audience tent on, display connected after the switch went on. " + INSPECTOR,
      steps: [].concat(
        prep({ on: ["Two-audience tent"], posture: "Book" }),
        OPEN_RACE_MV,
        [
          CONTROLS,
          "Tap **Tent**, set **Outer screen** to **Radio**, and look at the colours of the second window: background, text, team colours, the red.",
          "Set it to **Gap** and look again.",
          "Look at the panel: are both rows (**Outer screen** and **Driver**) and their arrows fully inside it?",
          "In Accessibility Inspector, point at the **Outer screen** row. Read its label and value.",
          "Use the Inspector's increment action, then decrement, and watch the value.",
        ],
        reopen("Closed"),
        [
          "Tap the picture to show the controls.",
          "Look at the top bar: the tent icon among the other round buttons.",
        ],
      ),
      expect:
        'The second window is dark, with white text and the app\'s colours as on the closed phone\'s pages; nothing in a default blue or hard to read. The panel shows both rows whole. The Inspector reads the row as one element: label "Outer screen", value "Picture" (then "Radio", "Gap" as it steps). On the closed bar the tent is an icon alone, beside the other buttons, nothing overlapping.',
      wrong: wrong("Screenshot the panel, the second window and the bar."),
    },

    // ===== E12 Race Table =====

    "s7-table": {
      before: BEFORE + " " + ONBOARDS,
      steps: [].concat(
        prep({ on: ["Race Table"], missing: "Keep four spots", posture: "Flat" }),
        [
          "If the simulator's screen is taller than it is wide, turn it: in the Mac's menu bar choose **Device** › **Rotate Left** (or press Command (⌘) + Left arrow) until it is wider than tall.",
        ],
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Put two onboards in **Main** and **2**, and set **3** and **4** to **Empty**."),
        [
          "Tap **Switch layout** again and again, counting the taps, until the screen splits into two halves with each video turned on its side.",
          "Tap **Switch layout** once more. Note the layout.",
          "Tap **Switch layout** until the turned halves come back.",
          "Look at each half: is the video its normal 16:9 shape (not stretched)? Read the strip under each.",
          "Take a screenshot (Command (⌘) + S). Open it in the Mac's Preview and turn it so each half is upright in turn: is each strip readable the right way up?",
        ],
      ),
      expect:
        'The Race Table is the last layout Switch layout reaches; one more tap goes back to the first layout. Both halves face outwards (the left video turned a quarter turn one way, the right one the other way), each 16:9, nothing stretched. Under each video a strip reads like "HAM P4 · 1.2 to NOR", with a team colour bar and two buttons **Change car** and **Sound here**, readable from that half\'s end.',
      wrong: wrong(
        "Say how many taps it took, what the halves looked like, and what the strips said.",
      ),
    },

    "s7-table-corner": {
      before:
        BEFORE +
        " " +
        ONBOARDS +
        " The simulator turned wider than tall (row 'Race Table, flat in landscape').",
      steps: [].concat(
        prep({ on: ["Race Table", "Watch This Corner"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Put four onboards in **Main**, **2**, **3** and **4**."),
        [
          "Tap **Switch layout** until the Race Table shows (two turned halves).",
          "Write down the car on each half.",
          "Tap **Watch This Corner**, then **Turn 1**.",
          "Watch both halves through two laps.",
          "Tap **Stop**.",
        ],
      ),
      expect:
        "When the cut car is the right half's, the two halves trade cars. When it is a car not on screen (slots 3 or 4), it replaces the left half's car. Note whether a tile spins half a turn on the way (a question, not a fault).",
      wrong: wrong("Say the cars on each half before and after each cut, and whether a tile spun."),
    },

    "s7-table-change": {
      before: BEFORE + " " + ONBOARDS + " The simulator turned wider than tall.",
      steps: [].concat(
        prep({ on: ["Race Table"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Put onboards in **Main**, **2**, **3** and **4**."),
        [
          "Tap **Switch layout** until the Race Table shows.",
          "On the right half's strip, tap **Sound here**. You hear that car's onboard.",
          "On the same strip, tap **Change car**. Listen, and look at both halves.",
          "Tap **Sound here** on the right half again. Listen.",
          "Tap **Change car** on the left half, and within a second " +
            SCRUB.charAt(0).toLowerCase() +
            SCRUB.slice(1) +
            " back by about 5 minutes.",
          "Look at the left half for 10 seconds.",
        ],
      ),
      expect:
        "After Change car on the half with the sound: the new car shows, and the sound is still the old car's, playing out of sight (under the left tile), until **Sound here** is pressed; then it is the new car's. After Change car and an immediate seek back: the half keeps the car it showed at the seek; no other car lands on it afterwards.",
      wrong: wrong("Say which car you heard, and what each half showed after the seek."),
    },

    "s7-table-holes": {
      before: BEFORE + " " + ONBOARDS + " The simulator turned wider than tall.",
      steps: [].concat(
        prep({
          on: ["More than four feeds", "Race Table"],
          missing: "Fit to the screen",
          posture: "Flat",
        }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds(
          "Put onboards in **Main**, **3** and **4**; set **2** and **5** to **9** to **Empty** (three feeds, a gap in slot 2).",
        ),
        [
          "Tap **Switch layout** until the Race Table shows. Note the car on each half.",
          "Tap **Change car** on the right half.",
          "Count the feeds (open **Feeds** to read them, then **Done**) and look at both halves.",
        ],
        feeds(
          "Put onboards in **Main**, **2**, **3** and **5**; set **4** and **6** to **9** to **Empty** (four feeds, a gap in slot 4, one past the fourth).",
        ),
        [
          "Tap **Switch layout** until the Race Table shows.",
          "Tap **Change car** on either half. Look at the layout.",
        ],
      ),
      expect:
        "Three feeds with slot 2 empty: Change car on the right half replaces that half's car; still three feeds, the left half unchanged. Four feeds with a gap among the first four and a feed in slot 5: Change car fills the gap, five feeds show, and the bigger grids replace the Race Table (expected).",
      wrong: wrong("Say the feed in each slot before and after."),
    },

    "s7-table-bars": {
      before: BEFORE + " " + ONBOARDS + " The simulator turned wider than tall.",
      steps: [].concat(
        prep({ on: ["Race Table"], posture: "Flat" }),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds("Put onboards in **Main** and **2**."),
        [
          "Tap **Switch layout** until the Race Table shows.",
          CONTROLS,
          "Find the right strip's buttons (near the top right, close to **Switch layout**, **Map** and **Feeds**) and the left strip's (near the bottom left, close to the bottom panel).",
          "With the bars showing, tap the right strip's **Sound here**. Note what answered: the strip's button or a bar's button.",
          "Tap the left strip's **Sound here**. Note what answered.",
          "Wait until the bars hide (4 seconds), then tap each strip's **Sound here** again.",
        ],
      ),
      expect:
        "An observation: while the bars show they may take the touches meant for the strips' buttons. With the bars hidden, the strips' buttons answer.",
      wrong: wrong("Say which button answered each tap, with the bars up and hidden."),
    },

    // ===== EKB The Kitchen Board starts by itself =====

    "s7-ekb": {
      before: BEFORE + " " + CHIP + " Plan 10 minutes.",
      steps: [].concat(
        prep({ on: ["Kitchen Board starts by itself"], posture: "Flat" }),
        OPEN_SETTINGS.slice(1),
        [
          "Scroll to **Debug** and set **Posture** to **Book** (going through Flat first clears any earlier hand close).",
          TO_EXPERIMENTS,
          "Under **Kitchen Board starts by itself**, tap **More**.",
          "Tap **Pretend the phone is standing**. The button greys out (it is waiting).",
          "Go back and tap **Done**.",
        ],
        OPEN_RACE_PLAYER,
        [
          "From the moment **Kitchen Board** appears in the top bar, count about 15 seconds.",
          "When the board shows, look at it.",
        ],
        chip("Flat"),
        ["Watch the board for 5 seconds."],
        OPEN_SETTINGS,
        [
          "Scroll to **Debug**: set **Posture** to **Flat** (if it isn't already), then back to **Book**.",
          TO_EXPERIMENTS,
          "Under **Kitchen Board starts by itself**, tap **More**, then **Pretend the phone is standing**.",
          "Go back and tap **Done**. Don't play anything for 6 minutes.",
          "After 6 minutes, tap the gear, go to **Experiments** › Kitchen Board starts by itself › **More**, and look at the button.",
          "Go back, tap **Done**, play the race again in the single player, and wait 30 seconds.",
        ],
      ),
      expect:
        "About 15 seconds after the timing loads (the **Kitchen Board** button appears), the Kitchen Board opens over the video by itself, in large type. Tapping **Flat** on the floating chip closes it at once, and the video plays on. After the 6-minute wait the Pretend has lapsed: the button is tappable again (not grey), and playing the race opens no board.",
      wrong: wrong(
        "Say how many seconds after the timing loaded the board came (or that it never came), whether Flat closed it, and the button's state after 6 minutes.",
      ),
    },
  });
})();
