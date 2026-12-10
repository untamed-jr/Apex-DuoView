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
})();
