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

  // Sets up a Focus called "Watching a replay" with the app's filter, on the iPhone (once).
  var FOCUS_SETUP = [
    "Open the iPhone's **Settings** app (not Apex DuoView's) and tap **Focus**.",
    "If there is no Focus named **Watching a replay**, tap **+** at the top right, then **Custom**, name it **Watching a replay**, pick any icon and colour, tap **Next**, then **Customise Focus**.",
    "Open the Focus **Watching a replay**. Under **Allow Notifications**, tap **Apps** and make sure **Apex DuoView** is in the allowed list (add it if not).",
    "Scroll down to **Focus Filters** and tap **Add Filter**. Tap **Apex DuoView**. (If a filter from Apex DuoView is already there, tap it instead.)",
    "Choose **Watching a replay**, turn **Hold spoilers** on (green), and tap **Add** (or **Done**).",
  ];

  var FOCUS_ON =
    "Swipe down from the top right corner to open Control Centre, tap **Focus**, and tap **Watching a replay** so it turns on. Close Control Centre.";
  var FOCUS_OFF =
    "Open Control Centre again, tap **Focus**, and tap **Watching a replay** so it turns off. Close Control Centre.";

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
        "Now the single player. Tap **Close** (the ✕ at the top left). On the race's page, tap the first feed in the list of feeds (not **Watch multiview**). The race plays full screen in the single player.",
        "Wait 10 seconds. If the buttons have gone, tap the picture once. In the bar at the top, find the round button with an outline bookmark (on the right, before the picture-in-picture and AirPlay buttons). Tap it once.",
        "Read the line that shows under the button (it goes after 3 seconds) and look at the button's bookmark.",
        "Tap **Close** (the ✕). On the race's page, scroll down below the feeds to **MY MOMENTS** and read the rows.",
        "Touch and hold the row that has the same words as the single player's line, and tap **Delete** (the next rows expect one moment).",
      ]),
      expect:
        'The grey line reads "Moment marked: Lap N · H:MM:SS" (for example "Moment marked: Lap 35 · 1:02:10"). The new row shows the same "Lap N · H:MM:SS", with a red bookmark icon. N is the lap the tower showed when you tapped Mark (the same lap, or one less if a lap ended in between). The row shows no driver, position, gap or result. The feeds keep playing behind the sheet. In the single player, the bookmark button marks with one tap: its bookmark fills in, and a line under it reads "Moment marked: …" with the picture\'s lap and time (or "Before the start", or "… into the video" before the timing has loaded), then goes after 3 seconds; the video keeps playing. The race\'s page then lists both moments; after Delete, only the multiview\'s is left.',
      wrong: wrong(
        SHOT_SIM,
        "Copy the exact words of the grey line and of the row. If the single player has no bookmark button, or its line said something else, say so.",
      ),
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
          "Tap **Close** (the ✕ at the top left). On the race's page, tap the first feed in the list of feeds (not **Watch multiview**). Wait 10 seconds; if the buttons have gone, tap the picture once. Look along the bar at the top of the single player, then tap **Close**.",
        ],
        feature("My moments", true),
      ),
      expect:
        "With **My moments** off, the race's page has no **MY MOMENTS** heading, the multiview's top bar has no **Moments** chip, and the single player's top bar has no bookmark button. Everything else is as in beta 7. Turned back on (the last steps), the moment you marked is still there.",
      wrong: wrong(SHOT_SIM),
    },
    "s8-mom-later": {
      before:
        BEFORE_SIM +
        " Use a session you haven't marked yet (or delete its moments first on its page).",
      steps: S(feature("My moments", true), OPEN_RACE_PAGE, WATCH, [
        SCRUB + " to about lap 30, and let go. Wait 5 seconds.",
        CONTROLS,
        MOMENTS_CHIP,
        "Tap **Mark this moment**. Swipe the new row to the left, tap **Rename**, type **Secret note**, tap **Save**. Tap **Done**.",
        CONTROLS,
        SCRUB + " back to about lap 10, and let go. Wait 5 seconds.",
        CONTROLS,
        "Tap **Moments**. Read the row. Touch and hold it, and read the menu. Swipe it left, and read the buttons. Tap **Done**.",
        CONTROLS,
        SCRUB +
          " forward past lap 30 (to about lap 32), let go, and tap **Moments** again. Read the row, then tap **Done**.",
        CONTROLS,
        SCRUB + " back to about lap 10 again, let go, and at once tap **Moments**. Read the row.",
      ]),
      expect:
        'With the picture at lap 10, the row shows only "Lap 30 · H:MM:SS": no "Secret note", and its menu and swipe offer **Delete** but no **Rename**. Past lap 30, the row shows **Secret note** over "Lap 30 · H:MM:SS", and Rename is back. After the second rewind to lap 10, the note is hidden again as soon as the sheet shows (within a quarter of a second). Tapping the row still jumps to lap 30 at any time.',
      wrong: wrong(
        SHOT_SIM,
        "Say at which step the words **Secret note** showed when they shouldn't, or didn't when they should.",
      ),
    },

    "s8-mom-later-page": {
      before:
        BEFORE_SIM +
        " Do the row **s8-mom-later** first: the race has a moment at lap 30 with the note **Secret note**.",
      steps: S(OPEN_RACE_PAGE, WATCH, [
        SCRUB +
          " to about lap 10, let go, wait 5 seconds, then close the multiview (show its buttons and tap the ✕). The race's page shows again.",
        "Scroll down to **MY MOMENTS** and read the row.",
        "Tap **Watch multiview** again (it resumes near lap 10). " +
          SCRUB.charAt(0).toLowerCase() +
          SCRUB.slice(1) +
          " to about lap 35, let go, wait 5 seconds, and close the multiview.",
        "Read the row under **MY MOMENTS** again.",
        "Tap **Race Weekend** in the tab bar (tap its back arrow until it goes). Under **Continue watching**, touch and hold the race's tile and tap **Remove from Continue watching**.",
        "Go to the race's page again (Archive › 2026 › São Paulo Grand Prix › Race) and read the row.",
      ]),
      expect:
        'Left at lap 10, the page shows only "Lap 30 · H:MM:SS" (no note). Left at lap 35, it shows **Secret note** over the label. With no resume place for the race (nothing watched), the note is hidden again. Tapping the row opens the race at lap 30 every time.',
      wrong: wrong(SHOT_SIM, "Say where you left the race and what the row showed."),
    },

    // ===== B8-AI Siri and Shortcuts (on the phone: the simulator's Siri can't be relied on) =====

    "s8-ai-installed": {
      before:
        BEFORE_PHONE +
        " Install this build, then do this row before opening the app (if the app was already open, swipe it away in the app switcher first).",
      steps: [
        "Without opening Apex DuoView, open the **Shortcuts** app on the iPhone.",
        "At the bottom, tap **Shortcuts**, then in the list on the left (or under **Apps**) find **Apex DuoView** and tap it.",
        "Read the tiles.",
        "Go to the Home Screen and swipe down in its middle to open Search. Type **multiview**.",
      ],
      expect:
        "Under Apex DuoView, the Shortcuts app shows five tiles: **Multiview**, **Onboard**, **Kitchen Board**, **Next session** and **Mark a moment** (red tiles). Search shows Apex DuoView's **Multiview** shortcut. Nothing needed the app to be opened first.",
      wrong: wrong(SHOT_PHONE, "Say which tiles are missing or named differently."),
    },

    "s8-ai-multiview": {
      before:
        BEFORE_PHONE +
        " Siri must be on (iPhone Settings › Apple Intelligence & Siri). Watch any race in the app once before this row, so it knows the drivers.",
      steps: S(feature("Siri and Shortcuts", true), [
        "Go to the Home Screen.",
        'Say "Hey Siri, open the multiview in Apex DuoView" (or hold the side button and say "Open the multiview in Apex DuoView").',
        "Listen to what Siri says and watch the screen for 30 seconds.",
        "Close the multiview (show its buttons, tap the ✕).",
        'Say "Hey Siri, watch Hamilton\'s onboard in Apex DuoView" (any driver of the latest race).',
        "Listen and watch for 30 seconds.",
      ]),
      expect:
        'Siri says "Opening the multiview." and the app opens the multiview on the session that is live now, or, with nothing live, on the latest session (a replay). For the onboard, Siri says "Opening the onboard." and that driver\'s onboard plays in the single player. Siri never says a session\'s title, a winner, a position or a time.',
      wrong: wrong(
        SHOT_PHONE,
        "Write down exactly what Siri said, and which session or feed opened.",
      ),
    },

    "s8-ai-onboard-playing": {
      before: BEFORE_PHONE,
      steps: S(feature("Siri and Shortcuts", true), OPEN_RACE_PAGE, WATCH, [
        'While the multiview plays, say "Hey Siri, watch Leclerc\'s onboard in Apex DuoView".',
        "Watch the tiles for 10 seconds.",
      ]),
      expect:
        "The multiview stays open and plays on. Leclerc's onboard becomes the main tile if it was already showing, otherwise it takes the place of another onboard (never the main feed). The picture's time doesn't move.",
      wrong: wrong(SHOT_PHONE, "Say which tile changed."),
    },

    "s8-ai-board-calendar": {
      before: BEFORE_PHONE,
      steps: S(feature("Siri and Shortcuts", true), [
        "Go to the Home Screen.",
        'Say "Hey Siri, show the next session in Apex DuoView".',
        "Look at the app for 10 seconds.",
        'Go to the Home Screen and say "Hey Siri, open the Kitchen Board in Apex DuoView".',
        "Look at the app for 10 seconds.",
      ]),
      expect:
        'For the next session: Siri says "Opening the calendar." and the app shows **Race Weekend** with the Calendar open on the weekend under way or the next. For the Kitchen Board: with a session live, Siri says "Opening the Kitchen Board." and the board shows by itself; with nothing live, Siri says "Nothing is live. Opening the Countdown Lamp." and the lamp counts to the next session.',
      wrong: wrong(SHOT_PHONE, "Write down exactly what Siri said."),
    },

    "s8-ai-off": {
      before: BEFORE_PHONE,
      steps: S(
        feature("Siri and Shortcuts", false),
        [
          "Go to the Home Screen.",
          'Say "Hey Siri, open the multiview in Apex DuoView".',
          "Listen, and look at the app.",
        ],
        feature("Siri and Shortcuts", true),
      ),
      expect:
        'Siri says "Siri and Shortcuts are off in Apex DuoView\'s Settings, under New in beta 8.", from the background: the app does not open and no multiview opens. (The shortcuts stay listed in Siri and the Shortcuts app: iOS gives an app no way to take them away while it runs.)',
      wrong: wrong(SHOT_PHONE, "Write down exactly what Siri said, and whether anything opened."),
    },
    "s8-ai-mark": {
      before:
        BEFORE_PHONE +
        " **My moments** and **Siri and Shortcuts** are both on in Settings › New in beta 8.",
      steps: S(OPEN_RACE_PAGE, WATCH, [
        'While the multiview plays, hold the side button and say "Mark a moment in Apex DuoView" (or "Hey Siri, mark a moment in Apex DuoView").',
        "Listen to what Siri says.",
        CONTROLS,
        "Tap the chip **Moments** in the top bar and look at the list.",
        "Tap **Done**. Close the multiview (✕), go to the Home Screen with nothing playing, and say the same again.",
      ]),
      expect:
        'While the multiview plays, Siri says only "Moment marked." (no lap, no time, no name) and the multiview keeps playing in front. A new row "Lap N · H:MM:SS" is in **My moments**, at the moment you spoke. With nothing playing, Siri says "Nothing is playing. Mark a moment while you watch." and nothing is added.',
      wrong: wrong(SHOT_PHONE, "Write down exactly what Siri said both times."),
    },
    // ===== B8-FOC Spoiler-safe Focus (on the phone: Focus filters need a real iPhone) =====

    "s8-foc-settings": {
      before: BEFORE_PHONE,
      steps: S(OPEN_SETTINGS, [
        TO_FEATURES,
        "Find the row **Spoiler-safe Focus**. Read it, then tap **More** under it.",
        "Read the page, then go back and tap **Done**.",
      ]),
      expect:
        "The row reads \"A Focus filter that keeps this app's alerts and the Island quiet while you watch a replay.\" with its switch on. **More** opens **Spoiler-safe Focus** with three parts: **ADD THE FILTER TO A FOCUS** (four numbered steps: Settings › Focus, pick a Focus, Add Filter › Apex DuoView, choose Watching a replay, turn on Hold spoilers, Add); **WHILE THAT FOCUS IS ON** (alerts that could name a result are held; the Driver of the Day note doesn't come up; the Dynamic Island and the Lock Screen show only the session's name and the lap); **OTHER APPS** (\"Apex DuoView can't silence other apps…\", suggesting F1's own apps be silenced in the same Focus).",
      wrong: wrong(SHOT_PHONE, "Copy any words that differ."),
    },

    "s8-foc-island": {
      before:
        BEFORE_PHONE +
        " In Apex DuoView's Settings, **Dynamic Island** › **Show on the Lock Screen and Dynamic Island** is on.",
      steps: S(
        feature("Spoiler-safe Focus", true),
        FOCUS_SETUP,
        [FOCUS_ON],
        OPEN_SETTINGS,
        [TO_FEATURES, "Under **Spoiler-safe Focus**, read the white line.", DONE],
        OPEN_RACE_PAGE,
        WATCH,
        [
          "Go to the Home Screen (swipe up from the bottom) while the race plays. Look at the Dynamic Island, then touch and hold it to open it.",
          "Lock the phone and look at the Lock Screen.",
          "Unlock the phone. " + FOCUS_OFF,
          "Wait 5 seconds and look at the Dynamic Island again (touch and hold it).",
        ],
      ),
      expect:
        'With the Focus on, Settings\' row has a white line "On now: a Focus is holding spoilers." While the race plays, the Island and the Lock Screen show only the session\'s name and the lap ("Lap 23/71" or "L23/71"): a grey ring with no number, no flag word, no position, no gaps. No red-flag or safety-car alert comes. Within about 3 seconds of turning the Focus off, the Island shows the flag colour, the car number, the position and the gaps again, as in beta 7.',
      wrong: wrong(
        SHOT_PHONE,
        "Screenshot the Island or the Lock Screen while the Focus is on, and say what it showed.",
      ),
    },

    "s8-foc-reminder": {
      before: BEFORE_PHONE + " Do the row **s8-foc-island** first (the Focus is set up).",
      steps: S([FOCUS_ON], OPEN_SETTINGS, [
        "Scroll to the very bottom of Settings, to **Debug**, and tap **Test reminder in 1 minute**.",
        DONE,
        "Lock the phone and wait 1 minute.",
        "Unlock the phone. " + FOCUS_OFF,
      ]),
      expect:
        "The test reminder (a made-up session's name and start) still arrives while the Focus is on: reminders carry no result, so the filter lets them through. (Alerts that could name a result would be held; the app has none today.)",
      wrong: wrong(
        SHOT_PHONE,
        "Say whether the reminder came, and whether Apex DuoView is in the Focus's allowed apps.",
      ),
    },

    "s8-foc-off": {
      before: BEFORE_PHONE + " Do the row **s8-foc-island** first (the Focus is set up).",
      steps: S(
        feature("Spoiler-safe Focus", false),
        [FOCUS_ON],
        OPEN_RACE_PAGE,
        WATCH,
        [
          "Go to the Home Screen while the race plays and look at the Dynamic Island (touch and hold it).",
          FOCUS_OFF,
        ],
        feature("Spoiler-safe Focus", true),
      ),
      expect:
        "With the app's **Spoiler-safe Focus** switch off, the Focus changes nothing: the Island shows the flag, the car, the position and the gaps, as in beta 7, while the Focus is on.",
      wrong: wrong(SHOT_PHONE),
    },
  });
})();
