// Stage 5c, Beta 8's system features (track C: My moments, Siri and Shortcuts, Spoiler-safe Focus):
// step-by-step instructions, keyed by the checklist row id.
(function () {
  // ---------- Shared pieces (inside this function, so they never clash with the other stage files) ----------
  //
  // Settings opens only from the gear on the first page of a tab, so a switch is always set before a
  // multiview or a video is opened. Every row sets the switches it needs itself, so the rows can be
  // done in any order.

  // S(...) joins single steps and lists of steps into one list.
  function S() {
    var out = [];
    for (var i = 0; i < arguments.length; i++) {
      var a = arguments[i];
      if (Object.prototype.toString.call(a) === "[object Array]") {
        out = out.concat(a);
      } else {
        out.push(a);
      }
    }
    return out;
  }

  var BEFORE_SIM =
    "You need the simulator open with the app running and signed in to F1 TV with a Premium account (see Before you start). Settings can't be opened while a multiview or a video is open.";

  var BEFORE_PHONE =
    "You need the iPhone Duo with this build installed and signed in to F1 TV with a Premium account. Settings › Debug › **Simulate fold** is off.";

  var OPEN_SETTINGS = [
    "If a multiview or a video is open, show its buttons (tap the picture once, or the small **•••** at the top edge) and tap **Close** (the ✕ at its top left).",
    "Tap **Paddock** in the tab bar. If you see a back arrow at its top left, tap it until it goes.",
    "Tap the gear at the top right (**Settings**).",
  ];

  var TO_FEATURES = "Scroll down to the section **New in beta 8** (just above **Experiments**).";

  var DONE = "Tap **Done** at the top right of Settings.";

  // Sets one beta 8 switch on or off, from wherever the tester is, ending with Settings closed.
  function feature(name, on) {
    return S(OPEN_SETTINGS, [
      TO_FEATURES,
      on
        ? "Look at the row **" +
          name +
          "**. If its switch is off (grey), tap it so it turns on (green)."
        : "Look at the row **" +
          name +
          "**. If its switch is on (green), tap it so it turns off (grey).",
      DONE,
    ]);
  }

  var OPEN_RACE_PAGE = [
    "Tap **Archive** in the tab bar. If you see a back arrow at its top left, tap it until it goes.",
    "Under **Seasons**, tap **2026**.",
    "Tap the São Paulo weekend (**São Paulo Grand Prix**).",
    "Under **Sessions**, tap the **Race** tile. The race's page opens, with **Watch multiview** and the list of feeds.",
  ];

  var WATCH = [
    "Tap **Watch multiview**. If it asks **From the start** or **Watch live**, tap **From the start**.",
    "Wait until the feeds play and the button **Radio** has appeared in the bar at the top (the timing has loaded). This takes about 10 to 20 seconds.",
  ];

  var CONTROLS =
    "If the buttons along the top of the multiview have disappeared (they hide 4 seconds after a touch), tap the picture once (or the small **•••** at the top) to bring them back.";

  var MOMENTS_CHIP =
    "In the bar at the top of the multiview, find the chip **Moments** (a bookmark icon). If the chips don't all fit, the row scrolls sideways: swipe it left to find it. Tap **Moments**. A sheet **My moments** comes up from the bottom, with a red button **Mark this moment**.";

  var SCRUB = "Drag the round knob on the long bar at the bottom (the scrubber)";

  var SHOT_SIM =
    "Take a screenshot: click the simulator window, then press Command (⌘) + S (it is saved to the Mac's Desktop).";

  var SHOT_PHONE = "Take a screenshot: press the side button and the volume-up button together.";

  function wrong(shot, extra) {
    return (
      "Write in the note what you did (which step) and what you saw instead. " +
      shot +
      (extra ? " " + extra : "")
    );
  }

  // ---------- The rows ----------

  Object.assign(window.STEPS, {
    // ===== B8-MOM My moments =====

    "s8-mom-mark": {
      before: BEFORE_SIM,
      steps: S(feature("My moments", true), OPEN_RACE_PAGE, WATCH, [
        SCRUB +
          " to about the middle of the race, and let go. Wait 5 seconds for the feeds to play again.",
        CONTROLS,
        MOMENTS_CHIP,
        "Tap **Mark this moment**.",
        "Read the grey line under the button and the new row under it.",
        "Tap **Done** at the top right of the sheet.",
        CONTROLS,
        "Look at the lap shown in the timing tower's header (or open **Map** and read the lap there).",
      ]),
      expect:
        'The grey line reads "Moment marked: Lap N · H:MM:SS" (for example "Moment marked: Lap 35 · 1:02:10"). The new row shows the same "Lap N · H:MM:SS", with a red bookmark icon. N is the lap the tower showed when you tapped Mark (the same lap, or one less if a lap ended in between). The row shows no driver, position, gap or result. The feeds keep playing behind the sheet.',
      wrong: wrong(SHOT_SIM, "Copy the exact words of the grey line and of the row."),
    },

    "s8-mom-jump": {
      before:
        BEFORE_SIM +
        " Do the row **s8-mom-mark** first: the São Paulo race has one moment marked in the middle of the race.",
      steps: S(OPEN_RACE_PAGE, WATCH, [
        SCRUB + " back to near the start of the race, and let go. Wait 5 seconds.",
        CONTROLS,
        MOMENTS_CHIP,
        "Tap the row of the moment you marked (not **Mark this moment**).",
        "Watch the feeds for 5 seconds, then read the lap in the timing tower's header.",
      ]),
      expect:
        "The sheet closes by itself. Every feed (the main one and the small ones) jumps to the marked moment at once and plays on together from there. The tower's lap is the lap the moment's row showed. Within a second, the tower, the map and the radio show that moment, not the start.",
      wrong: wrong(
        SHOT_SIM,
        "Say whether the sheet closed, which feeds jumped and which stayed behind.",
      ),
    },

    "s8-mom-page": {
      before:
        BEFORE_SIM + " Do the row **s8-mom-mark** first: the São Paulo race has one moment marked.",
      steps: S(OPEN_SETTINGS.slice(0, 1), OPEN_RACE_PAGE, [
        "Scroll down the race's page, below the list of feeds, to the heading **MY MOMENTS**.",
        "Touch and hold the moment's row until a menu shows. Tap **Rename**.",
        "In the box that comes up, type **Great move** and tap **Save**.",
        "Read the row.",
        "Tap the row once.",
        "Wait up to 30 seconds while the multiview opens and the timing loads. Then read the lap in the timing tower's header.",
        CONTROLS,
        "Tap **Close** (the ✕ at the top left). Back on the race's page, touch and hold the moment's row and tap **Delete**.",
      ]),
      expect:
        'Under the feeds, a heading **MY MOMENTS** lists the moment, with a grey line under the list: "Tap a moment to watch from there. Kept on this iPhone only." After Rename, the row reads **Great move** on top and "Lap N · H:MM:SS" under it. Tapping the row opens the multiview, and once the timing has loaded every feed jumps to the moment (the tower shows lap N). After Delete the row and the heading go.',
      wrong: wrong(
        SHOT_SIM,
        "Say whether the multiview opened, and whether it jumped to the moment or stayed at its start.",
      ),
    },

    "s8-mom-off": {
      before: BEFORE_SIM,
      steps: S(
        feature("My moments", true),
        OPEN_RACE_PAGE,
        WATCH,
        [CONTROLS, MOMENTS_CHIP, "Tap **Mark this moment**, then **Done**."],
        feature("My moments", false),
        OPEN_RACE_PAGE,
        ["Scroll down the race's page below the feeds."],
        WATCH,
        [
          CONTROLS,
          "Look along the bar at the top of the multiview (swipe it sideways if it scrolls).",
        ],
        feature("My moments", true),
      ),
      expect:
        "With **My moments** off, the race's page has no **MY MOMENTS** heading, and the multiview's top bar has no **Moments** chip. Everything else is as in beta 7. Turned back on (the last steps), the moment you marked is still there.",
      wrong: wrong(SHOT_SIM),
    },
  });
})();
