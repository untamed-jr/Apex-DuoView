// Stage 5b, Beta 8's playback features (track B: subtitles in multiview, TV and Duo, watch together): step-by-step instructions, keyed by the checklist row id.
(function () {
  // ---------- Shared pieces (inside this function, so they never clash with the other stage files) ----------
  //
  // Settings opens only from the gear on the first page of a tab (Race Weekend, Paddock, Archive),
  // never while a multiview or a video is open. So a switch is always set BEFORE anything plays.
  // Every row sets the switches it needs itself, so the rows can be done in any order.

  var OPEN_SETTINGS = [
    "If a multiview or a video is open, tap **Close** (the ✕ at its top left).",
    "Tap **Paddock** in the tab bar (at the bottom or top of the screen, or in the side bar). If you see a back arrow at its top left, tap it until it goes.",
    "Tap the gear at the top right (**Settings**). Settings opens as a panel or a sheet, with **Done** at its top right.",
  ];

  var TO_BETA8 =
    "Scroll down to the section **New in beta 8** (just above **Experiments**, near the bottom).";

  var DONE = "Tap **Done** at the top right of Settings.";

  // Sets one New in beta 8 switch, from wherever the tester is, ending with Settings closed.
  function setSwitch(name, on) {
    return OPEN_SETTINGS.concat([
      TO_BETA8,
      "Find the row **" +
        name +
        "**. " +
        (on
          ? "If its switch is off (grey), tap it so it turns on (green)."
          : "If its switch is on (green), tap it so it turns off (grey)."),
      DONE,
    ]);
  }

  var WATCH = [
    "Tap **Watch multiview**.",
    "Wait until the feeds play and the button **Radio** has appeared in the bar at the top (the timing has loaded). This takes about 10 to 20 seconds.",
  ];

  var TO_RACE = [
    'Tap **Archive** in the tab bar. (If it already shows the race\'s page with **Watch multiview**, skip to the step after "Race tile".)',
    "Under **Seasons**, tap **2026**.",
    "Tap the São Paulo weekend (**São Paulo Grand Prix**).",
    "Under **Sessions**, tap the **Race** tile.",
  ];

  var OPEN_RACE_MV = TO_RACE.concat(WATCH);

  var CONTROLS =
    "If the buttons along the top of the multiview have disappeared (they hide 4 seconds after a touch), tap the picture once (or the small ••• at the top) to bring them back.";

  var MAIN_TILE =
    "The main tile is the biggest picture (the feed in slot **Main**). Its name is in a small pill at its bottom left; its speaker button is at its top right.";

  var SHOT_SIM =
    "Take a screenshot: click the simulator window, then press Command (⌘) + S (it is saved to the Mac's Desktop).";
  var SHOT_PHONE = "Take a screenshot: press the side button and volume up together.";

  function wrong(extra, phone) {
    return (
      "Write in the note what you did (which step) and what you saw instead. " +
      (phone ? SHOT_PHONE : SHOT_SIM) +
      (extra ? " " + extra : "")
    );
  }

  // ---------- The rows ----------

  Object.assign(window.STEPS, {
    // ===== B8-SUB Subtitles in multiview =====

    "s8-sub-menu": {
      before:
        "You need the simulator (or the phone) with the app running and signed in to F1 TV with a Premium account. This row first finds out whether the race has F1 TV subtitles at all, in the single player, then uses them in the multiview.",
      steps: [].concat(
        setSwitch("Subtitles in multiview", true),
        TO_RACE,
        [
          "On the race's page, tap the first feed in the list of feeds (not **Watch multiview**). The race plays full screen in the single player.",
          "If the buttons have gone, tap the picture once. Look at the bottom panel, right of the speed (**1×**): is there a button reading **Subtitles** or a language, with a speech bubble or a wave icon? Tap it and look for a section **Subtitles**.",
          'If there is no **Subtitles** section: write "the race has no subtitles" in the note, and do this row again with another session (a Sprint, a Qualifying) until one has them. Then close the menu.',
          "Tap **Close** (✕, top left). You are back on the session's page.",
        ],
        WATCH,
        [
          MAIN_TILE,
          "Look at the main tile's bottom right corner: a small round button with a speech bubble.",
          "Tap that button. A menu opens: its heading reads **Subtitles on** and the main feed's name, then **Off** and one line per language.",
          "Tap a language (for example **English**).",
          "Watch the main tile for 20 seconds, while someone speaks.",
          CONTROLS,
          "Tap a smaller tile once (it swaps into the main spot). Watch the new main tile and the tile that just left the main spot for 20 seconds.",
          "Tap the new main tile's speech-bubble button and look at which line has the tick. Then tap **Off**.",
          "Watch the main tile for 20 seconds.",
        ],
      ),
      expect:
        "After choosing a language, subtitles appear on the main tile only; no other tile shows any. The speech bubble turns solid while subtitles are on. After the swap, the new main feed shows subtitles in the same language (if that feed has them), its menu's tick is on that language, and the tile that left the main spot shows none. After **Off**, the subtitles go, the bubble is outlined again, and they stay off after another swap.",
      wrong: wrong(
        "Say which session you used, which feed was main, and whether subtitles showed on a small tile or never showed at all.",
      ),
    },

    "s8-sub-kept": {
      before:
        "Do **s8-sub-menu** first, with the same session (one that has subtitles). Same setup.",
      steps: [].concat(
        setSwitch("Subtitles in multiview", true),
        [
          "Open the same session's page as in s8-sub-menu (Archive › its season › its weekend › its session tile).",
        ],
        WATCH,
        [
          "Tap the main tile's speech-bubble button and choose a language. Check the subtitles show.",
          CONTROLS,
          "Tap **Feeds** (top right). Tap the slot **Main**, then tap another feed that has subtitles (the main race feed, if it isn't main already). Tap **Done**.",
          "Watch the main tile for 20 seconds and tap its speech-bubble button: look at the tick.",
          "Tap **Close** (✕, top left), then **Watch multiview** again on the same page. Wait for the feeds.",
          "Tap the speech-bubble button and look at the tick.",
        ],
      ),
      expect:
        "While the multiview stays open, the language follows whichever feed is main, also when the main feed is changed in **Feeds** (the tick stays on it). Closing the multiview forgets the choice, as the single player does when it closes: opened again, the tick is on what F1 TV and your iPhone's caption setting give by default (usually **Off**).",
      wrong: wrong("Say which feeds you used and where the tick was each time."),
    },

    "s8-sub-none": {
      before:
        "Same setup as s8-sub-menu. You need a feed that has no subtitles: Data, Tracker or an onboard usually has none (check in the single player first, as in s8-sub-menu).",
      steps: [].concat(setSwitch("Subtitles in multiview", true), OPEN_RACE_MV, [
        MAIN_TILE,
        CONTROLS,
        "Tap **Feeds** (top right). Tap the slot **Main**, then tap a feed that has no subtitles (for example **Data**). Tap **Done**.",
        "Look at the main tile's bottom right corner for 10 seconds.",
      ]),
      expect:
        "No speech-bubble button on the main tile while its feed has no subtitles. Nothing else changes on the tile.",
      wrong: wrong("Say which feed was main, and what the button's menu listed if it showed."),
    },

    "s8-sub-off": {
      before: "Same setup as s8-sub-menu, with a session that has subtitles.",
      steps: [].concat(
        setSwitch("Subtitles in multiview", false),
        [
          "Open the session that has subtitles (as in s8-sub-menu) and tap **Watch multiview**. Wait for the feeds.",
          MAIN_TILE,
          "Look at the main tile's bottom right corner for 10 seconds.",
          CONTROLS,
          "Look at the bottom panel's buttons.",
        ],
        setSwitch("Subtitles in multiview", true),
      ),
      expect:
        "With **Subtitles in multiview** off, the main tile has no speech-bubble button and the multiview is as in beta 7: no subtitle choice anywhere in it. The last steps turn the switch back on.",
      wrong: wrong("Say where you saw a subtitle button or subtitles."),
    },
  });
})();
