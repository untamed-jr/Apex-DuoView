// Stage 5a, in the simulator (and one row on the phone), Beta 8's live data features: car telemetry, weather and the auto director. Step-by-step instructions, keyed by the checklist row id.
(function () {
  // ---------- Shared pieces (inside this function, so they never clash with the other stage files) ----------
  //
  // As in Beta 7's rows: the app's Settings opens only from the gear on the first page of a tab
  // (Race Weekend, Paddock, Archive), never over a multiview or a video, so a switch is always set
  // BEFORE the multiview or the video is opened. Beta 8's features are ON until turned off: every
  // row says which switches it needs, so the rows can be done in any order.

  var BEFORE =
    "You need the simulator open with the app running and signed in to F1 TV (see Before you start). Settings can't be opened while a multiview or a video is open, so everything in Settings is set before you open one.";

  var OPEN_SETTINGS = [
    "If a multiview or a video is open, tap **Close** (the ✕ at its top left).",
    "Tap **Paddock** in the tab bar (at the bottom or top of the screen, or in the side bar). If you see a back arrow at its top left, tap it until it goes.",
    "Tap the gear at the top right (**Settings**). Settings opens as a panel or a sheet, with **Done** at its top right.",
  ];

  var TO_BETA8 =
    "Scroll down near the bottom of Settings to the section **New in beta 8** (just above the section **Experiments**).";

  var DONE = "Tap **Done** at the top right of Settings.";

  // Sets one Beta 8 switch on (true) or off (false), from wherever the tester is, ending with
  // Settings closed.
  function feature(name, on) {
    return OPEN_SETTINGS.concat([
      TO_BETA8,
      on
        ? "Look at the switch beside **" +
          name +
          "**. If it is off (grey), tap it so it turns on (green)."
        : "Look at the switch beside **" +
          name +
          "**. If it is on (green), tap it so it turns off (grey).",
      DONE,
    ]);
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

  var CONTROLS =
    "If the buttons along the top of the multiview have disappeared (they hide 4 seconds after a touch), tap the picture once (or the small ••• at the top) to bring them back.";

  var FEEDS_OPEN =
    "Tap **Feeds** (top right of the multiview). A list **Feeds** opens with the slots **Main**, **2**, **3** and **4**.";
  var FEEDS_HOW =
    "To change a slot: tap it, then tap a feed under **This session's feeds**, or **Empty** to clear it. The list comes back by itself.";
  var FEEDS_DONE = "Tap **Done** at the top right of the list.";

  function feeds(what) {
    return [FEEDS_OPEN, FEEDS_HOW, what, FEEDS_DONE];
  }

  var ONBOARDS =
    "An onboard is a feed named after a driver. The main race feed, Data and Tracker are not onboards.";

  var SCRUB = "Drag the round knob on the long bar at the bottom (the scrubber)";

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
    // ===== B8-TEL Car telemetry =====

    "s8-tel-tiles": {
      before: BEFORE + " " + ONBOARDS,
      steps: [].concat(
        feature("Car telemetry", true),
        OPEN_RACE_MV,
        [CONTROLS],
        feeds(
          "Put the main race feed in **Main** and three onboards (three different drivers) in **2**, **3** and **4**.",
        ),
        [
          "Drag the scrubber's knob to about a third of the way along (the cars are racing, not on the grid), let go, and wait 10 seconds.",
          "Look at the bottom right corner of each onboard tile, and of the main tile.",
          "Watch one onboard tile for 30 seconds, through a braking zone (the speed drops and the red bar fills).",
          "Press and hold the driver card (the box at the top left of an onboard tile) and choose **Hide card**. Watch that tile's bottom right corner for 10 seconds.",
          "Tap the small card button that took the card's place, to show the card again.",
        ],
      ),
      expect:
        "At the bottom right of each onboard tile (never the main race feed's) a slim rounded strip shows: the speed (in km/h, or mph if the Mac's region uses miles), the gear in a small white box (\"N\" in neutral), a green throttle bar and a red brake bar. 2026 cars send no DRS channel, so there is no DRS light. The numbers and bars move with the car in the picture: the speed falls and the red bar fills as the car brakes into a corner, not before. On a small tile only the speed and the gear show. With the card hidden, the strip stays. The feed's name at the bottom left is not covered.",
      wrong: wrong(
        "Say which tile had no strip (or a strip on the main race feed), and whether the numbers ran ahead of or behind the picture.",
      ),
    },

    "s8-tel-seek": {
      before:
        BEFORE + " Do this row after s8-tel-tiles, with its three onboards still in the multiview.",
      steps: [].concat(feature("Car telemetry", true), OPEN_RACE_MV, [
        CONTROLS,
        "Tap the pause button (bottom left). Read one onboard's strip and keep the number in mind.",
        "Wait 10 seconds. Read the strip again.",
        "Tap play. " +
          SCRUB +
          " far back, to before the start (the grid), and let go. Watch the strips for 5 seconds.",
        SCRUB +
          " forward to the middle of the race, let go, and watch the strips as the picture lands.",
      ]),
      expect:
        "Paused, the strip holds the same numbers. Before the start the cars are standing: the strips show 0 or a few km/h and gear N or 1 (or no strip where F1 sent nothing yet); the racing speed from before the scrub never stays on screen once the picture has moved (it goes at once, then the new numbers come). After the forward scrub, the strips show racing speeds again within a second of the picture moving.",
      wrong: wrong("Say how long the old numbers stayed after the scrub, and on which tile."),
    },

    "s8-tel-player": {
      before: BEFORE + " " + ONBOARDS,
      steps: [].concat(feature("Car telemetry", true), [
        "Tap **Archive** in the tab bar, then **2026**, the São Paulo weekend and the **Race** tile.",
        "On the race's page, tap an onboard in the list of feeds (a driver's name, not **Watch multiview**). It plays full screen in the single player.",
        "Wait until the driver card shows at the top left, under the buttons (the timing has loaded).",
        SCRUB + " to the middle of the race and let go.",
        "Look just under the driver card.",
        "Tap ✕ (top left) and play the race's first feed (the main race feed) the same way. Look under the top bar.",
      ]),
      expect:
        "Under the driver card of the onboard, the same strip as on the tiles: speed, gear, throttle and brake bars, moving with the picture. On the main race feed there is no driver card and no strip.",
      wrong: wrong("Say whether the strip was missing, or showed on the main feed."),
    },

    "s8-tel-off": {
      before: BEFORE + " " + ONBOARDS,
      steps: [].concat(
        feature("Car telemetry", false),
        OPEN_RACE_MV,
        [
          CONTROLS,
          "Make sure at least one onboard is in a tile (Feeds, as in s8-tel-tiles). " +
            SCRUB +
            " to the middle of the race and let go.",
          "Look at the bottom right corner of every tile for 10 seconds.",
        ],
        feature("Car telemetry", true),
      ),
      expect:
        "With **Car telemetry** off there is no strip on any tile: the tiles look as they did in Beta 7 (the driver card still shows its speed). The last steps turn the switch back on for the other rows.",
      wrong: wrong("Say which tile still showed a strip."),
    },

    "s8-tel-mobile": {
      before:
        "On the phone, with Wi-Fi off and mobile data on, signed in to F1 TV. This row checks that the strip follows the setting **Speed readouts on mobile data**.",
      steps: [].concat(
        OPEN_SETTINGS,
        [
          "Scroll to the section **Track map** and turn **Speed readouts on mobile data** off (grey).",
          TO_BETA8,
          "Make sure **Car telemetry** is on (green).",
          DONE,
        ],
        OPEN_RACE_MV,
        [
          CONTROLS,
          "Make sure an onboard is in a tile. " +
            SCRUB +
            " to the middle of the race and wait 30 seconds.",
        ],
        OPEN_SETTINGS,
        [
          "Scroll to **Track map** and turn **Speed readouts on mobile data** on (green).",
          DONE,
          "Tap **Archive**: the race's page shows again.",
        ],
        WATCH,
        ["Wait 60 seconds and look at the onboard tile's bottom right corner."],
      ),
      expect:
        "With the setting off on mobile data, no strip shows (and the driver card has no speed). With it on, the strip comes once the car data has downloaded (within about a minute), as the driver card's speed does.",
      wrong: wrong("Say whether a strip showed with the setting off."),
    },
  });

  // ===== B8-WX Weather =====

  var OPEN_QUALI_MV = [
    "Tap **Archive** in the tab bar. Under **Seasons**, tap **2026**, then the São Paulo weekend (**São Paulo Grand Prix**).",
    "Under **Sessions**, tap the **Qualifying** tile.",
  ].concat(WATCH);

  var WEATHER_PANEL =
    "Tap **Weather** in the bar at the top (beside **Map** and **Strategy**; if the bar is too narrow, swipe the row of buttons sideways to find it). A panel **Weather** opens over the video.";

  // Simulate fold and the floating fold chip, as in Beta 7's rows.
  function posture(name) {
    return OPEN_SETTINGS.concat([
      "Scroll to the very bottom of Settings, to the section **Debug**.",
      "Look at the switch **Simulate fold**. If it is off (grey), tap it so it turns on (green).",
      "Tap **Posture** and choose **" + name + "**.",
      DONE,
    ]);
  }

  // The rain in São Paulo's qualifying, from F1's weather readings: dry until about 6 min 56 s
  // before Q1's red flag, wet for a minute, dry again, then wet from about 3 min 56 s before it.
  var RAIN_WHEN =
    "F1's weather readings for this qualifying say rain started twice before Q1's red flag: about 6 minutes 56 seconds before it (the video may not go back that far), and again about 3 minutes 56 seconds before it, after a dry minute.";

  var TO_BEFORE_RAIN = [
    "Look just under the scrubber: a red bar marks Q1's red flag (the first red bar).",
    "Drag the scrubber's knob to the start of that red bar and let go. Read the elapsed time at the left end of the scrubber and write it down.",
    "Drag the knob back until the elapsed time reads about 5 minutes less than what you wrote down, and let go.",
  ];

  // The red flag shows under the scrubber ahead of the picture only with "Show the whole race" on
  // (flag periods otherwise show up to picture time). Set before the multiview opens; off at the end.
  function wholeRace(on) {
    return OPEN_SETTINGS.concat([
      on
        ? "Scroll to the section **Track map** and turn on **Show the whole race** (green), so Q1's red flag shows under the scrubber."
        : "Scroll to the section **Track map** and turn **Show the whole race** off again (grey).",
      DONE,
    ]);
  }

  Object.assign(window.STEPS, {
    "s8-wx-panel": {
      before: BEFORE,
      steps: [].concat(feature("Weather", true), OPEN_RACE_MV, [
        CONTROLS,
        WEATHER_PANEL,
        "Read the panel's rows.",
        "Watch the panel for 2 minutes (F1 sends a reading about once a minute).",
        SCRUB + " to near the end of the race, let go, and read the panel again.",
        SCRUB + " back to near the start, let go, and read the panel again.",
        "Drag the panel by its title to another place, and make it bigger with its corner handle.",
        "Tap the ✕ in the panel's header. Tap **Weather** again.",
      ]),
      expect:
        'The panel lists **Air** and **Track** (in °C with one decimal, for example "16.3°"), **Humidity** (for example "88 %"), **Wind** (in km/h, or mph if the Mac\'s region uses miles, with where it blows from, for example "5 km/h from S") and **Rain** ("Dry" or "Raining"), with "Arrows: the last 10 minutes" under them. Air, Track, Humidity and Wind each have an arrow: up, down or flat. A value changes only when the next reading comes (about once a minute), and after each scrub the values are those of the new moment within a second. The panel moves and resizes like the Map panel, and opens again where you left it.',
      wrong: wrong(
        "Say which row was missing or showed a value that looked wrong, and whether the values followed the scrub.",
      ),
    },

    "s8-wx-rain": {
      before:
        BEFORE +
        " " +
        RAIN_WHEN +
        " This row also turns on **Show haptics on screen**, which shows a label when the phone would buzz (the simulator can't buzz).",
      steps: [].concat(
        feature("Weather", true),
        OPEN_SETTINGS,
        [
          "Scroll to the section **Haptics** and make sure **Haptics** is on (green).",
          "Scroll to the very bottom, to **Debug**, and turn on **Show haptics on screen** (green).",
          "Scroll to the section **Track map** and turn on **Show the whole race** (green), so Q1's red flag shows under the scrubber.",
          DONE,
        ],
        OPEN_QUALI_MV,
        [CONTROLS],
        TO_BEFORE_RAIN,
        [
          WEATHER_PANEL,
          "Let it play, without touching anything, for 5 minutes. Watch the top of the screen and the panel's **Rain** row.",
          "When the note **Rain at the track** shows, tap it.",
        ],
        OPEN_SETTINGS,
        [
          "Scroll to **Debug** and turn **Show haptics on screen** off again.",
          "Scroll to **Track map** and turn **Show the whole race** off again.",
          DONE,
        ],
      ),
      expect:
        'At the moment the panel\'s **Rain** row turns from "Dry" to "Raining" (about a minute and a half before Q1\'s clock starts, 4 minutes before the red flag), a capsule **Rain at the track** with a rain cloud appears at the top, never before the row changes. At the same moment the label "Haptic: Yellow flag" shows briefly (the rain uses the yellow flag\'s two soft taps). The note goes when tapped, or by itself about 12 seconds later. If the video reaches the earlier rain (about 7 minutes before the red flag), the note shows there too, and again when the rain comes back after the dry minute.',
      wrong: wrong(
        "Say whether the note came before, with or after the panel's Rain row changed, whether the haptic label showed, and the elapsed time.",
      ),
    },

    "s8-wx-rain-seek": {
      before: BEFORE + " " + RAIN_WHEN,
      steps: [].concat(
        feature("Weather", true),
        wholeRace(true),
        OPEN_QUALI_MV,
        [CONTROLS],
        TO_BEFORE_RAIN,
        [
          WEATHER_PANEL,
          "Let it play until the note **Rain at the track** shows. Write down the elapsed time.",
          "Straight away, " +
            SCRUB.toLowerCase() +
            " back by about 1 minute and let go. Watch the top of the screen.",
          "Let it play to the same moment again and watch the top.",
          SCRUB +
            " forward by about 1 minute (past the rain's start), let go, and watch the top for 15 seconds.",
        ],
        wholeRace(false),
      ),
      expect:
        "After the scrub back, the note goes at once (within a quarter of a second) and the panel's Rain row reads \"Dry\". Played to the same moment again, the note comes again with the row's change. After the scrub forward past the start, no note shows: the note only comes when the picture plays into the rain, never when a scrub lands after it.",
      wrong: wrong(
        "Say how long the note stayed after the scrub back, or whether a note came after the scrub forward.",
      ),
    },

    "s8-wx-closed": {
      before:
        BEFORE +
        " " +
        RAIN_WHEN +
        " The closed phone is simulated with Settings › Debug › Simulate fold, and changed while the video plays with the floating chip **Fold: …**.",
      steps: [].concat(
        feature("Weather", true),
        wholeRace(true),
        posture("Flat"),
        OPEN_QUALI_MV,
        [CONTROLS],
        TO_BEFORE_RAIN,
        [
          "Tap the floating chip **Fold: …**, tap **Closed** in its row of choices, then tap the ✕ at the panel's top right.",
          "Let it play for 5 minutes and watch the top of the screen. Swipe up once to the Radio page halfway through.",
          "Tap the floating chip **Fold: …**, tap **Flat**, then the ✕.",
        ],
        wholeRace(false),
      ),
      expect:
        "On the closed phone the note **Rain at the track** shows at the top as the rain starts (at the same moment as in s8-wx-rain), over the Picture page or the Radio page. It goes when tapped or about 12 seconds later.",
      wrong: wrong("Say which page showed, and whether the note showed or covered something."),
    },

    "s8-wx-off": {
      before: BEFORE + " " + RAIN_WHEN,
      steps: [].concat(
        feature("Weather", false),
        wholeRace(true),
        OPEN_QUALI_MV,
        [CONTROLS, "Look along the bar at the top for **Weather**."],
        TO_BEFORE_RAIN,
        ["Let it play for 5 minutes and watch the top of the screen."],
        feature("Weather", true),
        wholeRace(false),
      ),
      expect:
        "With **Weather** off there is no **Weather** button and no rain note: the multiview is as it was in Beta 7 (the tower's header still shows the air and track temperature and its rain mark). The last steps turn **Weather** back on and **Show the whole race** off.",
      wrong: wrong("Say whether the button or the note showed."),
    },
  });

  // ===== B8-DIR Auto director =====

  // The battles F1's timing shows in São Paulo's race (worked out from the app's own test data):
  // Hadjar and Russell for P4 from about 3 min 10 s after lights out, until about 3 min 35 s;
  // Albon and Piastri for P7 (and Piastri and Hamilton for P8) from about 4 min 10 s. The race has
  // no safety car or VSC (TrackStatus 4, 6 or 7), so the "quiet under a safety car" rule is a note.
  var BATTLES =
    "In this race, F1's timing shows Hadjar (HAD) and Russell (RUS) racing for 4th from about 3 minutes 10 seconds after lights out, and Albon (ALB) and Piastri (PIA) for 7th, with Hamilton (HAM) right behind Piastri, from about 4 minutes 10 seconds. The times can be a few seconds off.";

  function myDriver(name) {
    return OPEN_SETTINGS.concat([
      "Scroll to the section **Multiview** and tap **My driver**.",
      "Choose **" + name + "**, then go back (the arrow at the top left).",
      DONE,
    ]);
  }

  // Emptied first, so each onboard is new to the slots in turn: the director's "used longest ago"
  // is then Norris's, then Antonelli's.
  var THREE_ONBOARDS = feeds(
    "Set **2**, **3** and **4** to **Empty**. Then put the main race feed in **Main** and, in this order, a few seconds apart: Norris's onboard in **2**, Antonelli's in **3** and Bearman's in **4**.",
  );

  var TO_LIGHTS_OUT = [
    "Look just under the scrubber for the small white tick: lights out.",
    "Drag the scrubber's knob to just before that tick and let go. Don't tap the tiles from here on (a tap makes a tile the main one).",
  ];

  Object.assign(window.STEPS, {
    "s8-dir-offer": {
      before: BEFORE + " " + BATTLES,
      steps: [].concat(
        feature("Auto director", true),
        myDriver("None"),
        OPEN_RACE_MV,
        [CONTROLS],
        THREE_ONBOARDS,
        TO_LIGHTS_OUT,
        [
          "Let it play. Watch the top of the screen, under the bar of buttons, for about 5 minutes, and note the time and the words of each chip that shows.",
          "Don't touch the first chip. When the second chip shows, tap its words.",
          "Look at the four tiles.",
        ],
      ),
      expect:
        "Nothing during the first lap. About 3 minutes 10 seconds after lights out a chip shows with crossed flags: \"Battle for P4: HAD and RUS, 0.7 s. Show onboards?\" (the gap changes as they race) with an ✕ at its end. The video never changes by itself. Left alone, the chip goes when their battle ends (about 25 seconds later). The next chip comes no sooner than a minute after the first: \"Battle for P7: ALB and PIA, … s. Show onboards?\". Tapping it: Albon's and Piastri's onboards take the two tiles whose feeds have been there longest, tile 2 and tile 3 (Norris's and Antonelli's); the main race feed and Bearman's stay, and the sound stays where it was. The chip goes. (This race has no safety car or VSC. Under one, as under a red flag, no chip shows, and after the restart a pair is offered only once it has raced close for two green laps: if you watch a race that has one, note any chip that shows behind the safety car.)",
      wrong: wrong(
        "Note each chip's time after lights out and its words, and which tiles changed. Say if the video changed without a tap.",
      ),
    },

    "s8-dir-dismiss": {
      before: BEFORE + " " + BATTLES,
      steps: [].concat(
        feature("Auto director", true),
        myDriver("None"),
        OPEN_RACE_MV,
        [CONTROLS],
        THREE_ONBOARDS,
        TO_LIGHTS_OUT,
        [
          "Let it play until the second chip shows (Albon and Piastri). Tap the ✕ at its end.",
          "Keep watching the top for 3 more minutes and note any chip.",
        ],
      ),
      expect:
        "The ✕ takes the chip away at once and nothing in the tiles changes. Albon and Piastri are not offered again for 5 minutes, though they keep racing; other battles can be offered, at most one new chip a minute and only one at a time.",
      wrong: wrong(
        "Say whether Albon and Piastri came back within the 5 minutes, or two chips showed at once.",
      ),
    },

    "s8-dir-favourite": {
      before: BEFORE + " " + BATTLES,
      steps: [].concat(
        feature("Auto director", true),
        myDriver("Hamilton"),
        OPEN_RACE_MV,
        [CONTROLS],
        THREE_ONBOARDS,
        TO_LIGHTS_OUT,
        ["Let it play for about 5 minutes and note the words of each chip."],
        myDriver("None"),
      ),
      expect:
        "The first chip is HAD and RUS, as before. The second, about a minute later, is your driver's battle: \"Battle for P8: PIA and HAM, … s. Show onboards?\" instead of Albon and Piastri's. The last steps set My driver back to None.",
      wrong: wrong("Say which pair the second chip named."),
    },

    "s8-dir-seek": {
      before: BEFORE + " " + BATTLES,
      steps: [].concat(
        feature("Auto director", true),
        myDriver("None"),
        OPEN_RACE_MV,
        [CONTROLS],
        TO_LIGHTS_OUT,
        [
          "Let it play until the first chip shows (Hadjar and Russell).",
          "Straight away, " +
            SCRUB.toLowerCase() +
            " back to before the white tick (lights out) and let go.",
          "Watch the top for 10 seconds.",
          "Let it play and watch the top for about 4 minutes after lights out.",
        ],
      ),
      expect:
        "After the scrub back the chip goes at once (within a quarter of a second) and nothing shows before lights out or during the first lap. Played on, the same chip comes again at the same moment of the race (about 3 minutes 10 seconds after lights out).",
      wrong: wrong(
        "Say how long the chip stayed after the scrub, or what showed before lights out.",
      ),
    },

    "s8-dir-off": {
      before: BEFORE + " " + BATTLES,
      steps: [].concat(
        feature("Auto director", false),
        OPEN_RACE_MV,
        [CONTROLS],
        TO_LIGHTS_OUT,
        ["Let it play for 5 minutes and watch the top of the screen."],
        feature("Auto director", true),
      ),
      expect:
        "With **Auto director** off no battle chip ever shows: the multiview is as it was in Beta 7. The last steps turn the switch back on.",
      wrong: wrong("Say when a chip showed."),
    },
  });
})();
