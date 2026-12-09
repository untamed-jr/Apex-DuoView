// Stage 2b, in the simulator (betas 6, 5 and 4): step-by-step instructions, keyed by the checklist row id.
// The shared steps below (opening Settings, setting a pose, opening the São Paulo replay, moving to a lap,
// picture in picture) are plain strings joined into each row, so every row reads on its own.
//
// Two facts from the code shape these steps:
// - Settings opens only from the app's rooms, never over a playing video. In the single-feed player,
//   the picture-in-picture button moves the video to a small window and frees the rooms, so a pose can be
//   changed mid-video and the player brought back. Going to the Home Screen also starts picture in
//   picture, but then the player stays on top when you come back.
// - Multiview has no picture-in-picture button and stays on top in picture in picture, so Settings
//   can't be reached while a multiview plays.
// - Since build 46, while Simulate fold is on, a small chip ("Fold: Book 95°") floats over every
//   screen, the multiview, the player and the Kitchen Board included, and changes the pose in place
//   (chip() below). The rows that need a pose change in the middle of a multiview or under a cover use
//   it; the others keep their Settings or picture-in-picture route, which still works.
(function () {
  var NEED =
    "You need the iPhone Duo simulator open on the MacBook, with Apex DuoView running and signed in to F1 TV (see Before you start).";
  var GEAR =
    "Tap the **Settings** button: the gear at the top right of the **Race Weekend**, **Paddock** or **Archive** screen. (It is not there while a video fills the screen.)";
  var DEBUG = "Scroll all the way down to the section **Debug**.";
  var DONE = "Tap **Done** (top right) to close Settings.";

  // Settings › Debug › Simulate fold › Posture (and the hinge angle when given).
  function fold(posture, angle) {
    var s = [
      GEAR,
      DEBUG,
      "If the switch **Simulate fold** is off, tap it to turn it on (it is on when it is coloured).",
      "Tap **Posture** and choose **" + posture + "**.",
    ];
    if (angle)
      s.push("Drag the **Hinge angle** slider until the line above it reads **" + angle + "°**.");
    s.push(DONE);
    return s;
  }

  // Archive › 2026 › the São Paulo weekend › a session.
  function session(name) {
    return [
      "Tap **Archive** in the bar of tabs at the bottom of the screen.",
      "Scroll down to **Seasons** and tap **2026**.",
      "Tap the São Paulo weekend (its name has São Paulo in it).",
      "Under **Sessions**, tap the " + name + " tile.",
    ];
  }
  var RACE = "race's";
  var QUALI = "qualifying";
  var WAIT =
    "Wait until the picture plays and the **Map** button shows at the top right: that means the timing has loaded (up to about 30 seconds). If the buttons have gone, tap the picture once to bring them back (in multiview, tap the small ••• at the top edge of the screen).";
  function single(name) {
    return session(name || RACE).concat([
      "On the video's page, tap the first feed's row in the list under **Watch multiview** (the main broadcast). If the page shows only a **Play** button, tap **Play**. If the video starts by itself, that is fine.",
      WAIT,
    ]);
  }
  function multi(name) {
    return session(name || RACE).concat([
      "On the video's page, tap **Watch multiview**.",
      "If a question about missing feeds comes up, tap **Keep four spots**.",
      WAIT,
    ]);
  }

  // Moving the picture to a lap with the tower's "Lap n/total" line.
  function toLap(n) {
    return [
      "If the timing tower is not showing, tap **Map** (top right) to show the map and the tower.",
      "Find the tower's top line: it reads **Lap** and two numbers, for example Lap 12/71.",
      "Drag the round handle of the bar along the bottom of the screen (the scrubber) left or right and let go. Read the tower's lap, and repeat until it reads **Lap " +
        n +
        "**.",
    ];
  }

  var CONTROLS = "Tap the picture once to show the controls.";
  var CLOSE_PLAYER =
    "Tap the picture once to show the controls, then tap **✕** (Close) at the top left.";
  var PIP_BUTTON =
    "Tap the picture once to show the controls, then tap the picture-in-picture button at the top right, just before the AirPlay button (a rectangle with an arrow into a smaller rectangle). The video moves to a small floating window and the app's rooms show.";
  var RESTORE =
    "Click the small floating video window once to show its buttons, then click the button at its top that sends it back to full screen. The player comes back.";
  // The floating fold control (build 46): it shows only while Simulate fold is on.
  var CHIP =
    "While **Simulate fold** is on, a small chip floats over every screen, videos included. It reads **Fold:**, then the posture and the hinge angle (for example **Fold: Book 95°**). If it covers something you need, press on it and drag it out of the way.";
  // A pose change with the floating chip, without leaving the video.
  function chip(posture) {
    return [
      "Tap the floating chip **Fold: …**. A small panel **Simulate fold** opens over the screen.",
      "In the panel's row of choices, tap **" + posture + "**.",
      "Tap the ✕ at the panel's top right. The panel folds back into the chip, which now reads **Fold: " +
        posture +
        "** and the angle.",
    ];
  }
  var HOME =
    "Go to the Home Screen: in the Simulator's menu bar choose **Device › Home** (or press Shift (⇧) + Command (⌘) + H).";
  var HOME_PIP = HOME + " The video goes on playing in a small floating window.";
  var RETURN =
    "Click the **Apex DuoView** icon on the Home Screen. If the player doesn't come back by itself, click the small video window and then its button that sends it back to full screen.";
  var LOCK = "In the Simulator's menu bar choose **Device › Lock** (or press Command (⌘) + L).";
  var UNLOCK = "To unlock, click the Lock Screen and drag up from its bottom edge.";
  var RESTART =
    "Restart the app: click the Xcode window, press Command (⌘) + . (stop), then Command (⌘) + R (run).";
  var SHOT =
    "Take a screenshot: click the simulator window and press Command (⌘) + S (it is saved on the Mac's Desktop).";
  var LOG =
    "If Xcode stopped with a red line or a crash, click in Xcode's console (the bottom pane), press Command (⌘) + A then Command (⌘) + C, paste it into a text file and keep it for Claude.";

  Object.assign(window.STEPS, {
    // ---------------- Beta 6 ----------------

    "s6-reminder": {
      before: NEED + " Close any video that is playing.",
      steps: [
        GEAR,
        "Scroll down to the section **Calendar**.",
        "Turn on the switch **Session reminders**.",
        "A box from iOS asks to allow notifications: click **Allow**.",
        DEBUG,
        "Tap **Test reminder in 1 minute** once. Leave Settings open.",
        LOCK,
        "Wait 60 seconds, watching the Lock Screen (give it up to 2 minutes).",
        'A notification arrives: "Test session starts in 15 minutes", with "Apex DuoView" under it (the number is the **How early** choice in Settings › Calendar; 15 minutes unless it was changed).',
        "Click the notification.",
        UNLOCK,
      ],
      expect:
        "The notification arrives about a minute after the tap. Clicking it opens the app: Settings closes by itself and the **Race Weekend** room shows the **Calendar** page (the title Calendar at the top). Nothing freezes.",
      wrong:
        'Note how long you waited and what showed. If no notification came after 2 minutes, open Settings › Calendar and note whether it says "Notifications are off for Apex DuoView — turn them on in Settings". If the app froze or stopped when you clicked the notification, write "tap stalled" (the CHANGELOG has a fallback for this). ' +
        SHOT +
        " " +
        LOG,
    },

    "s6-prompt": {
      before:
        NEED +
        " This check removes the app and puts it back, so that iOS asks about notifications again. You will go through the welcome tour again and may need to sign in again.",
      steps: [
        HOME,
        "Press and hold the **Apex DuoView** icon, choose **Remove App**, then **Delete App**, then **Delete**.",
        "Click the Xcode window and press Command (⌘) + R (run) to put the app back and start it.",
        "Watch the app as it starts for 10 seconds: no box asking about notifications should appear. Go through the tour and sign in if asked.",
        GEAR,
        DEBUG,
        "Tap **Test reminder in 1 minute**: no box should appear.",
        "Scroll up to **Calendar** and turn on **Session reminders**: the box asking to allow notifications appears now. Click **Allow**.",
        DEBUG,
        "Tap **Test reminder in 1 minute** again.",
        DONE,
        "Click the Xcode window and press Command (⌘) + . (stop). The app is no longer running.",
        "Wait up to 2 minutes for the notification on the simulator's Home Screen, then click it. Note what opens.",
        GEAR,
        DEBUG,
        "Tap **Test reminder in 1 minute**.",
        DONE,
        "Stay in the app on the **Race Weekend** room and wait about a minute.",
        "When the banner comes down at the top of the screen, click it.",
      ],
      expect:
        "No question about notifications at start-up and none from Debug's button; it comes only when you turn on Session reminders. With the app not running, clicking the notification starts the app on Race Weekend's **Calendar**. With the app in front, the reminder shows as a banner at the top of the screen; clicking it opens the Calendar.",
      wrong:
        "Note which step showed the question (or which never did), and what opened after clicking each notification. " +
        SHOT,
    },

    "s6-slow": {
      before:
        NEED +
        " The Debug test reminder can't be used for this (it skips the live check), so this needs a real reminder: a real session in the Calendar's **Upcoming** list, starting within the next day or so. It also needs a way to slow the Mac's connection, such as Apple's Network Link Conditioner (from Xcode's Additional Tools; once installed it shows in the Mac's System Settings).",
      steps: [
        "Open the app. On **Race Weekend**, tap **Calendar** (top left, with a bell).",
        "Under **Upcoming**, write down the next two sessions and their times.",
        GEAR,
        "In the **Calendar** section, turn on **Session reminders** (click **Allow** if asked).",
        "Tap **How early** and choose **5 minutes**.",
        DONE,
        "About 10 minutes before the first session's reminder is due, open the Mac's **System Settings**, find **Network Link Conditioner**, choose a slow profile (for example 3G or Very Bad Network) and turn it **On**.",
        "When the reminder arrives on the simulator, click it at once and count the seconds until a page shows.",
        "For the second part, let the next session's reminder arrive but don't click it. Wait until that session has started.",
        "Drag down from the top-left edge of the simulator's screen to open the notifications list.",
        "Click that reminder and count the seconds.",
        "Turn the Network Link Conditioner **Off** when done.",
      ],
      expect:
        "First part: the **Calendar** page shows about 3 seconds after the click, even on the slow connection. Second part (the session already live): the Calendar may show first, then the live session's own page replaces it.",
      wrong:
        "Write how many seconds each part took and which page showed in the end. If nothing opened after 10 seconds, write that. " +
        SHOT,
    },

    "s6-zones": {
      before: NEED + " Close any video first.",
      steps: [
        "On **Race Weekend**, tap **Calendar** (top left).",
        'Under **Your time**, write down the line "Times in your time zone (…)" and one session\'s day and time.',
        HOME,
        "Open the simulator's own **Settings** app (the grey gears icon).",
        "Tap **General**, then **Date & Time**.",
        "If there is a **Set Automatically** switch, turn it off.",
        "Tap **Time Zone**, type Los Angeles and choose it. (If the simulator won't change it, change the Mac's time zone instead in the Mac's System Settings › General › Date & Time, then quit and reopen the Simulator.)",
        "Click the **Apex DuoView** icon on the Home Screen.",
        "Open **Race Weekend › Calendar** again and compare with what you wrote down.",
        'Tap **Archive**, then **2026** under **Seasons**. Read the date on a weekend\'s line (for example "Round 21 · São Paulo · Nov 20").',
        "Find the same weekend in the Calendar and compare its date.",
        HOME,
        "In the simulator's **Settings** app, tap **General › Language & Region › Calendar** and choose **Buddhist**.",
        "Click the **Apex DuoView** icon. Check that **Race Weekend** shows this season's weekend.",
        "Tap **Archive**, then **2026**: this season's weekends are listed.",
        "Open the app's Settings, tap **My driver** in the **Multiview** section: the list titled **Pick your driver** shows this season's drivers. Go back and tap **Done**.",
        "Repeat the last four steps with the **Japanese** calendar.",
        "Put everything back in the simulator's Settings app: the **Gregorian** calendar, and your own time zone (or Set Automatically on).",
      ],
      expect:
        "After the time-zone change, the zone line names the new zone (PST or similar) and the session times move by the time difference; their days follow the times. The weekends' own dates (Nov 20 and so on) stay the same. In Los Angeles the Archive's 2026 list shows each weekend's first day as the Calendar does. With the Buddhist or Japanese calendar, Race Weekend, the Archive's 2026 list and Pick your driver all still find this season (nothing empty, no error).",
      wrong:
        "Write which screen was wrong, under which time zone or calendar, and what it showed (an empty list, a wrong day, an error). " +
        SHOT,
    },

    "s6-calendar": {
      before: NEED + " Close any video first.",
      steps: fold("Book").concat(
        [
          "On **Race Weekend**, tap **Calendar** (top left).",
          "Look at the page as it opens: on the left the list (Upcoming, then the months); on the right **Your time**, the marked weekend's row and its sessions.",
          "Check that the page opened scrolled to **Upcoming** (not to the top of the year).",
          "Pull the list down from its top and let go (pull to refresh). Wait 5 seconds.",
          "Tap the year button at the top right (it shows 2026) and choose **2017**.",
          "Check what shows under the title Calendar, then tap the year button and choose **2026** again.",
          "Tap the back arrow (top left) to leave the Calendar.",
        ],
        fold("Closed"),
        ["Open **Race Weekend › Calendar** again and look at it."],
        fold("Flat"),
        [
          "Open **Race Weekend › Calendar** again and look at it.",
          GEAR,
          DEBUG,
          "Turn **Simulate fold** off, then tap **Done**.",
          "Open **Race Weekend › Calendar** again and look at it.",
          "Later, on the Thursday of the next race weekend (in the evening if you are in the Americas), open the Calendar and see whether that weekend is already marked as under way (a red bar beside it).",
        ],
      ),
      expect:
        "Book: two panes, the months on the left and the marked weekend's sessions on the right, nothing across the fold. Closed: one column, with the sessions listed under the marked weekend's row. Simulated Flat gives one column in the simulator (the pretend fold has no fold line when flat); with Simulate fold off, note what the simulator shows. The page opens on Upcoming. Pull to refresh shows a spinner, then the same page. 2017 shows that season's videos under the Calendar's own title. A weekend counts as under way from midnight UTC on its first day (Thursday evening in the Americas).",
      wrong:
        "Note the posture, what was on each side and what looked wrong (cut off, across the fold, empty). " +
        SHOT,
    },

    "s6-board": {
      before: NEED,
      steps: [
        GEAR,
        "In the section **Track map**, turn on **Show the whole race** (so the red flags show under the scrubber later).",
        DEBUG,
        "Turn on **Simulate fold** if it is off, then tap **Posture** and choose **Book**.",
        DONE,
      ].concat(
        single(),
        toLap(16),
        [
          CONTROLS,
          "Tap **Kitchen Board** (top right, after **Radio**).",
          "Look at the board: the tower on the left; on the right the lap (LAP 16/71), the flag's word (GREEN), and P1 with the leader's code.",
          "Let it play to lap 17 (2 to 3 minutes). Watch the background when the yellow flag comes, and when it ends.",
          "Tap the board once; its buttons show for 4 seconds. Tap **Close**.",
        ],
        toLap(19),
        [
          CONTROLS,
          "Tap **Kitchen Board** and let it play through lap 20.",
          "Tap the board once and tap **Close**.",
          CLOSE_PLAYER,
        ],
        single(QUALI),
        [
          CONTROLS,
          "Look just under the scrubber: two red bars mark the red flags, and small black-and-white squares mark the end of Q1, Q2 and Q3.",
          "Drag the scrubber to just before the first red bar and let go.",
          "Tap **Kitchen Board** and let it play until the red flag comes.",
          "Tap the board, tap **Close**, and drag the scrubber to just before the second red bar.",
          "Tap **Kitchen Board** and watch the red flag come.",
          "Tap the board, tap **Close**, and drag the scrubber to just before the first black-and-white square (the end of Q1).",
          "Tap **Kitchen Board** and watch the end of Q1.",
          "Tap the board, tap **Close**, and do the same for the second square (the end of Q2).",
          "Close the board and the player. In Settings › **Track map**, turn **Show the whole race** off again.",
        ],
      ),
      expect:
        "The board fills the screen in very large type. At the lap 17 yellow the whole background turns yellow and the word reads YELLOW, then it goes back to black with GREEN; the same at lap 20. In qualifying each red flag turns it red with RED FLAG. At the end of Q1 and of Q2 the word reads CHEQUERED, not only at the very end.",
      wrong:
        "Write the lap (or the time on the scrubber) and what the board showed instead. " + SHOT,
    },

    "s6-lamp": {
      before:
        NEED +
        " Close any video, and make sure none plays in a small picture-in-picture window (the lamp's button is hidden then).",
      steps: [
        "On **Race Weekend**, tap **Countdown Lamp** (timer icon, below Continue watching).",
        'Read the lamp: "Next:" and a session, the weekend\'s name, the race day, "Lights out in" and a countdown.',
        "Tap the screen once, then tap **Close**.",
        GEAR,
        DEBUG,
        "Tap **Pretend the next session is in 6 minutes**.",
        DONE,
        "Tap **Countdown Lamp** again.",
        "Watch for 6 minutes, noting the countdown each time a red light comes on.",
        "Tap the screen once and tap **Close**.",
        "On the Mac, turn Wi-Fi off (and unplug any network cable).",
        RESTART,
        "Tap **Countdown Lamp**. Note what shows.",
        "Turn the Mac's Wi-Fi back on and watch the lamp for 60 seconds.",
      ],
      expect:
        'The lamp is nearly black and calm, showing the next session (or "Next season\'s calendar isn\'t on F1 TV yet" if F1 TV lists none). With the pretend session it counts from about 0:06:00; at 0:05:00 the first of five red lights comes on, one more each minute, and at 0:00:00 they go out and "Live now" shows. Offline it may show a spinner; once back online it counts down within a minute.',
      wrong:
        "Note the countdown when each light came on, and anything that stayed wrong (no lights, lights at the wrong minute, still a spinner after a minute online). " +
        SHOT,
    },

    "s6-board-cover": {
      before:
        NEED +
        " This row has several short parts. Some paths can't be made in the simulator: the player closing on an error or a sign-out, and a player coming back from picture in picture over the lamp (the lamp's button is hidden while a video is in picture in picture). The idle timer and stay-awake can't be seen here either: those are for the phone.",
      steps: fold("Book").concat(
        multi(),
        [
          "Part 1, Mirror Lap under the board: tap **Switch layout** (the circling arrows, top right) until each screen shows one onboard with a small header above it and the buttons **Racing** and **Lap against lap** under the right one (that is Mirror Lap).",
          "Wait until a gap number (for example +0.84) shows on the strip between the screens.",
          "Tap **Kitchen Board**. Wait 30 seconds.",
          "Tap the board's top-left corner, where the player's ✕ was: the player must not close.",
          "Tap the bottom middle of the board, where the scrubber was: the picture must not move. Only the board's own buttons show.",
          "Tap **Close** (tap the board first if it is hidden). Check that Mirror Lap is still running (the gap number is there and changes) and the tower or map still moves.",
          "Part 2, Then and Now under the board: tap **Then and Now** (clock icon, top right).",
          "Tap a race that says **Watch**, and let both races play for 10 seconds.",
          "Tap **Kitchen Board** and wait 30 seconds.",
          "Tap the board and tap **Close**: both races should still be playing, the classic not restarted.",
          "Part 3, picture in picture: tap **Kitchen Board** again.",
          HOME_PIP,
          "Click the **Apex DuoView** icon on the Home Screen and check whether the board is still up.",
          CLOSE_PLAYER,
          "Part 4, a tapped reminder over the lamp: " +
            GEAR.charAt(0).toLowerCase() +
            GEAR.slice(1),
          "In **Calendar**, check **Session reminders** is on (click **Allow** if asked).",
          DEBUG,
          "Tap **Test reminder in 1 minute**.",
          DONE,
          "On **Race Weekend**, tap **Countdown Lamp**.",
          "Wait about a minute for the reminder banner at the top, then click it.",
          "Part 5, the top bars: open the race in multiview as above (still in Book). " +
            CONTROLS +
            " Check every button of the top bar shows in full, **Kitchen Board** included.",
          CLOSE_PLAYER,
        ],
        fold("Closed"),
        multi(),
        [CONTROLS + " Check the narrow top bar: every button shows in full.", CLOSE_PLAYER],
        fold("Flat"),
        single(),
        [CONTROLS + " Check the single-feed player's top bar: every button shows in full."],
      ),
      expect:
        "Under the board, Mirror Lap and Then and Now keep going, and no tap reaches the player. Going to picture in picture closes the board: back in the app the player shows without it. Clicking the reminder closes the lamp and opens the Calendar. After Close, the timing keeps moving. In every top bar, **Kitchen Board** and the other buttons fit without being cut off or overlapping.",
      wrong:
        "Write which part failed and what you saw (the player closed, a classic restarted, the board or lamp stayed, a button cut off). " +
        SHOT,
    },

    "s6-atlas": {
      before: NEED,
      steps: fold("Book").concat(
        [
          "Tap **Archive**, then **Atlas** (map icon, at the top of the page).",
          "Wait for the grid of circuits (a spinner shows first). Note how it looks: tiles grouped by country, line drawings of the tracks in the app's colours.",
          "Find the search field (pull the grid down a little if you can't see it) and note where it sits: does it cross the fold?",
          "Type Interlagos in the search field, or scroll to **Brazil** and find **José Carlos Pace**. Tap that tile.",
          'On the right, read the header: "Races at Autódromo José Carlos Pace" and "… races since 1981".',
          "Note how long the rows take to fill in: each shows a spinner, then **Watch** or **No video on F1 TV**.",
          "Tap **Watch** on one row.",
          "On the video's page, tap the first feed's row (or **Play**) and check it plays.",
          CLOSE_PLAYER,
          "Tap the back arrow (top left) to return to the Atlas.",
          "On an older row that has **Then and Now**, tap **Then and Now**. The newer race's page opens.",
          "Tap the first feed's row to play it. " + WAIT,
          "Tap **Then and Now** (clock icon, top right) and note which race the list starts on (it is marked).",
          "Close the list (✕), then close the player (✕).",
          "Tap **Race Weekend** in the tabs.",
        ],
        fold("Closed"),
        [
          "Tap **Archive**, open **Atlas** and tap **José Carlos Pace**: its races show on a page of their own.",
          "Tap **Race Weekend** in the tabs (the Archive keeps its page).",
        ],
        fold("Book"),
        ["Tap **Archive** and look at the Atlas."],
      ),
      expect:
        "Every race at Interlagos since 1981 is listed, newest first. Many rows, older ones most of all, read \"No video on F1 TV\" (expected). One with Watch plays. Book: circuits on the left, races on the right, nothing across the fold. After closed then opened: the circuits on the left and that circuit's races on the right. Then and Now from a row opens the newer race, and Then and Now there starts on the row's race. The first time a circuit is picked, the rows fill in over a while (F1 TV is asked for each season, four at a time) without errors.",
      wrong:
        "Write the step, what showed, and any row that kept a spinner or a ⟳. Note whether the race titles look like they match the right races. " +
        SHOT,
    },

    "s6-atlas-results": {
      before: NEED,
      steps: fold("Book").concat([
        "Tap **Archive**, then **Atlas**.",
        "Tap **José Carlos Pace** (or type Interlagos in the search field).",
        "Check the switch **Show results** at the top of the races list: it starts off. Look at the rows: no winners are shown.",
        "Turn **Show results** on.",
        "Look at the newest season's row (2026) and at an older row (for example 2019).",
        "On the 2026 row, tap **Show result**.",
      ]),
      expect:
        'With the switch off, no results anywhere. With it on, the older rows show lines such as "Winner …", "Pole …" and "Fastest lap …", but the 2026 row shows only a **Show result** button; its result appears only after that tap.',
      wrong: "Write which row showed a result too early (or never). " + SHOT,
    },

    "s6-island": {
      before:
        NEED +
        " If the iPhone Duo simulator has no Dynamic Island, the Lock Screen part still counts; the Island part can be repeated on another iPhone simulator that has one (choose it beside DuoApp at the top of Xcode, then Command (⌘) + R).",
      steps: [
        GEAR,
        "Scroll down and check there is a section **Dynamic Island** with **Show on the Lock Screen and Dynamic Island** and **Alerts for red flags and safety cars**, both on.",
        "In the **Multiview** section, check **My driver** names a driver. If it says None, tap it, pick a driver and go back.",
        DEBUG,
        "Turn on **Simulate fold** if it is off, then tap **Posture** and choose **Flat**.",
        DONE,
      ].concat(
        session(RACE),
        [
          "On the video's page, tap the first feed's row (or **Play**).",
          "As soon as the picture plays: " + HOME_PIP.charAt(0).toLowerCase() + HOME_PIP.slice(1),
          "Look at the top of the screen: the Dynamic Island shows a coloured ring with a car number and, on the right, your driver's place (P and a number) or the lap.",
          LOCK,
          "Read the Lock Screen: the ring, the session, the flag's word, Lap and a number, P and a number, and the gaps.",
          UNLOCK,
          RETURN,
        ],
        toLap(16),
        [
          HOME_PIP,
          "Stay on the Home Screen and let it play to lap 17 (2 to 3 minutes), watching the ring.",
          RETURN,
          "Drag the scrubber back to about lap 10.",
          HOME,
          "Note how quickly the Island shows the earlier lap.",
          RETURN,
          CLOSE_PLAYER,
          HOME,
          "Look at the Island, then lock (Command (⌘) + L) and look at the Lock Screen.",
          UNLOCK,
        ],
      ),
      expect:
        "Settings has the Dynamic Island section (this proves the widget extension was found). The Island and the Lock Screen show the flag, lap and your driver's place as soon as a player opens. At the lap 17 yellow the ring turns yellow. After dragging back, the Island and the Lock Screen show the earlier lap within a second. Closing the player ends them at once.",
      wrong:
        "If the Dynamic Island section is missing from Settings, write that first (the Island can't run). Otherwise write what showed where, the lap, and how long the changes took. " +
        SHOT,
    },

    "s6-widget-calls": {
      before:
        NEED +
        ' Do the row "The Dynamic Island section and the Flag Ring" first, so you know the Flag Ring shows.',
      steps: fold("Flat").concat(single(), [
        HOME_PIP,
        LOCK,
        "Look at the Flag Ring on the Lock Screen: a black background, white text, the ring in the track's colour.",
        "Drag the Flag Ring to the left on the Lock Screen and click **Clear** (or its ✕) to remove it.",
        UNLOCK,
        RETURN,
        "Let it play for 30 seconds.",
        HOME,
        "Lock again (Command (⌘) + L) and see whether a Flag Ring comes back. Note what happens; the app must not crash.",
        UNLOCK,
        RETURN,
        CLOSE_PLAYER,
        LOCK,
        "Click and hold on an empty part of the Lock Screen until it shrinks, then click **Customize** and choose the Lock Screen.",
        "Click the space under the clock to add a widget. Find **Apex DuoView** in the list (note the name it shows) and add the rectangle-shaped countdown.",
        "Click the date line above the clock and choose Apex DuoView for that one-line spot.",
        "Click **Done**, then look at both widgets.",
        UNLOCK,
        "Optional: on the Home Screen, click and hold an empty spot, click **Edit › Add Widget**, and add Apex DuoView's small widget.",
      ]),
      expect:
        'The Flag Ring\'s Lock Screen view is black with white type. Removing it does not crash the app (note whether it comes back). The widget list shows the countdown under the app\'s name. The rectangle shows "Next:" and a session, the weekend, and its day and time (or a countdown). The one-line spot shows "Next: {Session} · " then the day and time, and the time is what gets cut off when it is too long. If it reads "Open Apex DuoView to load the calendar", open the app once and check the widget updates.',
      wrong: "Write what each widget showed and where the line was cut. " + SHOT + " " + LOG,
    },

    "s6-recap": {
      before:
        NEED +
        " The recap plays once per session, so this row uses the race, then the qualifying. The phone is 'closed' with the floating chip, over the video. " +
        CHIP +
        " The race's part closes the phone under the Kitchen Board first (a cover), so the one recap of the race is the one that waits for the cover to go.",
      steps: [
        GEAR,
        "In the section **Closed phone**, check **Recap after the flag** is on.",
        DEBUG,
        "Turn on **Simulate fold** if it is off, then tap **Posture** and choose **Flat**.",
        DONE,
      ].concat(
        single(),
        [
          CONTROLS,
          "Drag the scrubber to just past the small black-and-white square under it near the end (the chequered flag). Let it play 20 seconds.",
          "Under a cover: tap the picture once to show the controls.",
          "Tap **Kitchen Board**. The board covers the video.",
        ],
        chip("Closed"),
        [
          "Watch for 30 seconds: nothing should play over the board.",
          "Tap the board, then tap its **Close**.",
          "Watch for 60 seconds without touching anything.",
        ],
        chip("Flat"),
        chip("Closed"),
        [
          "Watch for 20 seconds: nothing should play this time.",
          CLOSE_PLAYER,
          "Before the flag, on the qualifying (it has had no recap yet):",
        ],
        fold("Flat"),
        single(QUALI),
        [
          "Leave it well before the end (before the last black-and-white square under the scrubber).",
        ],
        chip("Closed"),
        ["Watch for 30 seconds."],
      ),
      expect:
        'Race, after the flag, closed under the Kitchen Board: nothing plays while the board shows; a few seconds after the board closes (the phone still closed), the recap plays: six cards, about 10 seconds each, the first saying "Swipe to skip"; the video plays on underneath. Opening and closing again plays nothing (once per session). Qualifying closed before the flag: no recap.',
      wrong:
        "Write which part did not happen (a recap over the board, no recap after the board closed, a recap twice, a recap before the flag), and which close played a recap if one came later than expected (for example only at the second Closed). " +
        SHOT,
    },

    "s6-recap-cards": {
      before:
        NEED +
        ' Do the row "The recap after the flag" first. Here Debug\'s **Play the recap now** brings the cards back; it works only while a player has passed the chequered flag and the phone is set to Closed.',
      steps: [
        GEAR,
        "In **Team radio**, check **Transcripts** is on.",
        DEBUG,
        "Turn on **Simulate fold** if it is off, then tap **Posture** and choose **Flat**.",
        DONE,
      ].concat(single(), [
        CONTROLS,
        "Tap **Radio** and leave the Radio panel open.",
        "Drag the scrubber past the chequered flag (the small black-and-white square near the end) and let it play 60 seconds, so radio after the flag can be turned into text.",
        PIP_BUTTON,
        GEAR,
        DEBUG,
        "Tap **Posture** and choose **Closed**.",
        "Tap **Play the recap now**.",
        DONE,
        RESTORE,
        "Read each card as it comes: the podium (with places 4 to 10), your driver's race, the fastest lap, most places gained, team radio, and the story strip of the race.",
        "On the team radio card, check whether the clip has words or only the driver's code.",
        "Do the picture-in-picture, Settings and **Play the recap now** steps again to bring the cards back.",
        "While a card shows, drag the scrubber back a little (tap the picture's edge outside the card first if the controls are hidden).",
      ]),
      expect:
        "Every card fits: no text cut off, the story strip's marks keep their size even with several safety cars, a long transcript wraps. On the radio card the words show if that clip was turned into text. When you drag back, the cards go at once, with no fade or slide.",
      wrong:
        "Write which card was cut or wrong and how. The pretend closed phone keeps the inner screen's size, so the real 466 × 678 outer screen can only be checked on the phone: say so in the note if the cards look fine here. " +
        SHOT,
    },

    "s6-dotd": {
      before:
        NEED +
        " The real note comes only in a live Grand Prix; here Debug shows it. Each press of the Debug button shows the note over the next player you open. The part with the next-live prompt needs a live session: leave it for the weekend. " +
        CHIP,
      steps: [
        GEAR,
        DEBUG,
        "Turn on **Simulate fold** if it is off, then tap **Posture** and choose **Flat**.",
        "Tap **Show the Driver of the Day note**.",
        DONE,
      ].concat(
        single(),
        [
          "Look for the note at the top right, under the player's top buttons: \"Driver of the Day — vote on F1's site\", with **Vote** and **Not now** (and **Don't ask again** the first time ever). Check it doesn't cross the middle of the screen.",
          "Tap **Vote**. F1's page opens in a sheet inside the app.",
          "Close the sheet (**Done** at its top left).",
          CONTROLS,
          "Tap **Kitchen Board**: the note is hidden under it.",
          "Tap the board and tap **Close**: the note is back.",
          CONTROLS,
          "Tap **Then and Now** (clock icon): while its list is up the note is hidden.",
          "Close the list (✕): the note is back.",
          "Tap **Not now**: the note goes.",
          CLOSE_PLAYER,
          "Do all the steps above again with **Posture** set to **Book**, then again with **Laptop**, then with **Closed**. Each time, note where the note sits.",
        ],
        fold("Book"),
        [GEAR, DEBUG, "Tap **Show the Driver of the Day note**.", DONE],
        multi(),
        [
          "Tap **Switch layout** (circling arrows) until the two onboards show with **Racing** and **Lap against lap** under the right one (Mirror Lap). The note shows at the top right.",
          "Tap **Pick two cars**: the note hides while the list is up.",
          "Tap **Cancel**: the note comes back.",
          CLOSE_PLAYER,
          'Under "Back to where you were":',
        ],
        fold("Closed"),
        [GEAR, DEBUG, "Tap **Show the Driver of the Day note**.", DONE],
        multi(),
        toLap(16),
        [
          'Let it play to lap 17: a card "Yellow flag · Lap 17" slides in at the top. While it shows, do the next three steps.',
        ],
        chip("Book"),
        [
          'Every feed jumps back, and a chip "Rewound to … — Back to where you were" shows at the top for 15 seconds. Look at where the note sits.',
        ],
      ),
      expect:
        "The note sits at the top right, under the top buttons, never across the fold, in every posture; its buttons are easy to tap (at least a finger's width tall). After the jump it sits just below the chip \"Rewound to … — Back to where you were\", not over it. It is never seen under the Kitchen Board, a sheet or list of the player's (Predictions, Then and Now, Feeds), the vote's own sheet or Mirror Lap's or the Gap page's pickers; one already up comes back after. Vote opens F1's page in a sheet.",
      wrong:
        "Write the posture and layout, where the note was and what it covered or failed to hide under. " +
        SHOT,
    },

    "s6-upnext": {
      before: NEED,
      steps: [
        "Open the app on **Race Weekend**. Look at **Up next** at the top: up to 7 large tiles, each with a reason under it.",
        "Check every tile that isn't live: a plain block with no picture and a plain title such as \"Race · 2026 São Paulo Grand Prix\", never a winner's name or a podium picture.",
        "Tap a tile of a race of this season that you haven't watched to the end. Its page shows the same plain title on a plain block.",
        "Play it (tap the first feed's row). " + WAIT,
        "Drag the scrubber to the very end and let it play to the end.",
        CLOSE_PLAYER,
        "Open the same video's page again (from Archive or Up next) and look at its title and picture.",
        RESTART,
        "Watch the Up next row for 20 seconds after the app opens.",
        "On **Race Weekend**, tap a tile under **Continue watching** and play its first feed (or **Play**). " +
          WAIT,
        PIP_BUTTON,
        "Watch the Up next row on Race Weekend for 10 seconds.",
        "Click the small window and click its ✕ to stop picture in picture. Watch the Up next row for 10 more seconds.",
      ],
      expect:
        "Up next's tiles never show a result. An unwatched race of this season shows its plain title on a plain block; once watched to the end, its page shows F1 TV's own title and picture. At a cold start the row fills once (it may change one more time at most). Starting or ending picture in picture doesn't reshuffle the row.",
      wrong:
        "Write the tile's title if it named a result, or how many times the row changed. Note too whether the row looks too bare. " +
        SHOT,
    },

    // ---------------- Beta 5 ----------------

    "s5-mirror": {
      before: NEED,
      steps: fold("Book").concat(multi(), [
        "Tap **Switch layout** (circling arrows, top right) until each screen shows one onboard with a small header above it, a strip down the middle, and the buttons **Racing** and **Lap against lap** under the right onboard (this is Mirror Lap).",
        'If a hint shows ("Both cars reach each corner together…"), read it; it shows only the first time.',
        "Check **Racing** is selected, then tap **Pick two cars**.",
        "In the list, tap **#16** (Leclerc) and **#41** (LIN) so both have a tick. Tap **Done**.",
        "Watch two laps. Each time the onboards turn into Turn 1 (the Senna S, the first left-hand corner after the start line), check whether both turn in at the same moment.",
        "Watch the small pill on the strip between the screens: it shows the gap (for example +0.84) and changes as one car gains.",
        "Tap **Lap against lap**.",
        "Tap **Fastest laps**.",
        "Watch the start of the lap: both onboards leave the line together and stay level round the lap.",
        "Timing offset check: tap **Map**. As an onboard turns into Turn 1, look at that car's dot on the map and note whether it is there at the same moment.",
        "If not, tap **−1 s** or **+1 s** in the map's header until they match, and write down the number shown between them (it starts at −7 s).",
      ]),
      expect:
        "Mirror Lap shows LEC's and LIN's onboards. Both turn into the Senna S together, within about a quarter of a second, every lap. The pill changes as one gains. In Lap against lap with Fastest laps, both leave the line together and stay level. The onboards match the map at the same −7 s as the main feed.",
      wrong:
        "Write how far apart the turn-ins looked (for example 'LIN half a second late at Turn 1, lap 23') and the offset that matched the map, if not −7 s. " +
        SHOT,
    },

    "s5-mirror-more": {
      before: NEED + ' Do the row "Mirror Lap at Turn 1" first.',
      steps: fold("Book").concat(
        multi(),
        [
          "Tap **Switch layout** until Mirror Lap shows (two onboards, **Racing** and **Lap against lap** under the right one).",
          "Tap **Lap against lap**, then **Pick two laps**.",
          "Pick two laps in the list and tap **Done**.",
          "Watch the jump: the picture goes to about 3 seconds before the later lap. Note how long until the pill shows.",
          "Look at the buttons under the right onboard: are they drawn over its bottom edge? With a pause line and the hint as well, do they still fit?",
          "Tap **Racing**.",
          'Drag the scrubber to a moment when one of the two cars is in the pits, until a line "Mirror paused — … in the pits" shows under the right onboard.',
          "Drag the scrubber back a little. Watch the pause line, the headers and the colour of the strip.",
          "Tap **Pick two cars**, choose a different pair and tap **Done**. Watch whether the picture jumps back.",
          "Tap once on the right onboard's picture.",
          CLOSE_PLAYER,
        ],
        fold("Closed"),
        multi(),
        [
          CONTROLS,
          "Tap the Mirror Lap icon in the top bar (two stacked rectangles; it turns red when on).",
          "Look at the pill over the line between the two stacked feeds, and check the top bar still fits.",
        ],
      ),
      expect:
        "Lap against lap jumps to about 3 s before the later lap, and the pill appears once the held car has come as far round. After a drag back, the pause line goes at once, the headers go blank for a moment then show the earlier lap, and the strip's colour drops to neutral without a fade. A new pair causes no jump back in the picture. A tap on the right onboard does nothing. Closed: the pill sits over the seam and the top bar fits.",
      wrong:
        "Write the step and what happened instead (buttons cut off, a jump back, something left over after the rewind). " +
        SHOT,
    },

    "s5-strategy": {
      before: NEED,
      steps: fold("Flat").concat(
        multi(),
        [
          "Tap **Switch layout** (circling arrows) until the Strategy Lab shows: the feeds on one side, and a panel with **Stints**, **Pace** and **Pit now?** on the other.",
          "Tap **Map** to show the tower too.",
          "Pick three cars and compare each car's current stint in the Lab (tyre and number of laps) with the tower's tyre letter and age.",
          "Tap a car's row in the Lab. Read the first line under **Pit now?** (for example Out P7 · 1.4 s behind ALO).",
          'In the map panel\'s header, tap **Pit circle**, then tap the same car. Read the line "If {CODE} stops now, out … behind …" and compare.',
          "Check that all 22 rows, with their stop laps, can be read on half the screen.",
          "Drag the scrubber to the start of the safety car (the yellow bar under the scrubber) and read **Pit now?** for a car that hasn't stopped under it.",
          HOME,
          "Open the simulator's **Settings** app › **Accessibility › Display & Text Size › Larger Text**, turn it on and drag the slider to the right.",
          RETURN + " See how far down **Pace** and **Pit now?** have moved in the Lab.",
          CLOSE_PLAYER,
        ],
        fold("Book"),
        multi(),
        [
          CONTROLS,
          "Tap **Strategy** in the top bar: the Lab opens as a floating panel. Note where it opens and its size, and scroll inside it.",
          CLOSE_PLAYER,
        ],
        fold("Closed"),
        multi(),
        [
          CONTROLS,
          "Tap the Strategy icon in the narrow top bar. Note where the panel opens and whether the top bar fits.",
          CLOSE_PLAYER,
        ],
        fold("Flat"),
        single(),
        [
          CONTROLS + " Check the single-feed player's top bar fits with the Strategy icon.",
          PIP_BUTTON,
          GEAR,
          'Find the section **Strategy**: a line "Pit loss … s (…)" and **Reset**. Write the line down, then tap **Reset**.',
          DONE,
          RESTORE,
          HOME,
          "In the simulator's **Settings** app, turn **Larger Text** off again.",
        ],
      ),
      expect:
        "Every car's stints match the tower's tyre and age at that moment. Pit now?'s first line gives the same place, car and gap as the pit circle's line. 22 rows fit on half the screen. Under the safety car the note \"A stop now costs less (safety car)\" shows before any stop under it. The panel opens in a sensible place and scrolls. The top bars fit. Settings › Strategy shows the pit loss in use, with Reset.",
      wrong:
        "Write the car, lap and the two values that differ (for example 'NOR: Lab says M 12 laps, tower says M 13'). " +
        SHOT,
    },

    "s5-fuel": {
      before:
        NEED + " Best on a dry race. If the São Paulo race was wet, use another dry 2026 race.",
      steps: fold("Flat").concat(multi(), [
        "Tap **Switch layout** until the Strategy Lab shows (**Stints**, **Pace**, **Pit now?**).",
        "Drag the scrubber into a long stretch with no safety car (no yellow bar under the scrubber nearby), for example about two thirds into the race.",
        "Tap a car that has been on the same tyres for at least 10 laps.",
        'Read the line under **Pace**: for example "+0.07 s a lap (estimate)".',
        "Do the same for four more cars, and write down all five numbers with the car and lap.",
      ]),
      expect:
        "On long dry runs the trend is usually a small plus number (the tyres wearing out), not a clear minus. Many cars showing a clear minus on long runs would suggest the 51.2 ms a lap fuel allowance is too large; large plus numbers on every car would suggest it is too small.",
      wrong:
        "Write the five cars, laps and numbers in the note even if they look fine: this check is a record for Claude to judge. " +
        SHOT,
    },

    "s5-tn": {
      before: NEED,
      steps: fold("Book").concat(multi(), [
        "Tap **Then and Now** (clock icon, top right).",
        'A list "Races at Autódromo José Carlos Pace" opens. Wait until the spinners stop: each race reads **Watch** or **No video on F1 TV**.',
        "Write down which years say **Watch** (this is the 'which classics F1 TV has' check), and whether the names look like the right races.",
        "Tap a race that says **Watch**.",
        "Check today's race plays on the left screen and the classic on the right.",
        "Tap **Line up the starts** (in the classic's pane).",
        'If instead the right screen shows a card with "F1 TV won\'t play two races at once on this account", write that down.',
      ]),
      expect:
        "The list shows the classic Interlagos races F1 TV has; one picked plays on the right with today's race on the left. Line up the starts puts both at lights out, both at normal speed. If F1 TV refuses two videos at once, the right screen shows the card with the refusal line instead (an accepted outcome, but write it down).",
      wrong:
        "Write the years with Watch, whether the card showed, and what happened when lining up. If the card showed, note what you were doing just before: only F1 TV's own refusal should bring it. " +
        SHOT,
    },

    "s5-tn-more": {
      before:
        NEED +
        ' Do the row "Then and Now" first. This row walks through Then and Now in each posture.',
      steps: fold("Book").concat(
        multi(),
        [
          "Tap **Then and Now** (clock icon). Note whether the list opens with one race marked and scrolled to (the default pick).",
          "Tap a race with **Watch**.",
          "Find the two speaker buttons, one for Now and one for Then. Tap the classic's: the sound moves to the classic.",
          "Tap the other speaker: the sound moves back.",
          "Tap **Radio**, play a clip, and move the sound between the two again while it plays.",
          "Look at the drawing of the circuit in the classic's pane.",
          "In the classic's pane, drag its scrubber, then tap **Mark lights out**.",
          "Tap **Map**, then tap a car on the map while the pane shows: its onboard comes up without breaking Then and Now.",
          "Turn the simulator: **Device › Rotate Left** (Command (⌘) + Left Arrow). Note where the pane goes. Rotate back (Command (⌘) + Right Arrow).",
          "Tap **Then and Now** to close it.",
          CLOSE_PLAYER,
        ],
        fold("Laptop"),
        multi(),
        [
          "Tap **Then and Now** and pick a race with **Watch**. Note where the pane sits (the bottom half) and whether the buttons fit.",
          CLOSE_PLAYER,
        ],
        fold("Closed"),
        multi(),
        [
          "Tap the Then and Now icon and pick a race with **Watch**. Note whether the pane sits under the picture or shows as a sheet.",
          "If it is a sheet, swipe it down: Then and Now should close.",
          CLOSE_PLAYER,
        ],
        fold("Flat"),
        single(),
        [
          "Tap the Then and Now icon and pick a race with **Watch**. Note whether it fits or shows as a sheet.",
          "Turn the simulator (Command (⌘) + Left Arrow). If it was a sheet, note whether the pane moved out of the sheet into its place. Turn it back (Command (⌘) + Right Arrow).",
          CLOSE_PLAYER,
          "On the Mac, turn Wi-Fi off. Open the race's first feed again (it may not load: if so, skip to the next step after turning Wi-Fi on) and tap **Then and Now**: rows may show ⟳.",
          "Turn the Mac's Wi-Fi on and tap a row with ⟳: its season loads once.",
          "If any race showed the refusal card earlier, tap the same race again in the list (asking again) and note what happens to the session's video.",
          CLOSE_PLAYER,
          GEAR,
          "Check the section **Then and Now** has **Forget lights-out marks**, and the sections **About** and **Credits and licences** name F1DB.",
          DONE,
        ],
      ),
      expect:
        "The pane fits each posture or becomes a sheet; closing the sheet closes Then and Now; picking a race moves the pane into its place, also when the phone unfolds or turns. The sound moves between the two cleanly. A ⟳ row loads its season once back online. Asking again after a refusal gets the session's video playing again from the same place. A protected classic shows the card with nothing remembered. Settings has the marks button and the F1DB credits.",
      wrong:
        "Write the posture and the step, and what went wrong (pane cut off, sound stuck, Then and Now closed by itself). " +
        SHOT,
    },

    "s5-plain": {
      before:
        NEED +
        " Do this before opening Then and Now in this run of the app. If you already opened it, restart the app first: click the Xcode window, press Command (⌘) + . then Command (⌘) + R.",
      steps: fold("Flat").concat(single(), [
        "Check the picture fills the screen and the buttons sit at the top and bottom.",
        PIP_BUTTON,
        RESTORE,
        "Turn the simulator: **Device › Rotate Left** (Command (⌘) + Left Arrow). Check the picture and the controls.",
        "Turn it back: Command (⌘) + Right Arrow.",
        CONTROLS,
        "Tap **Map**, then tap a car's dot: check the driver card and the map sit at the top, under the top bar.",
      ]),
      expect:
        "The plain player looks as before: full screen, picture in picture starts and comes back to full screen, rotation keeps the picture full, and the overlays sit at the top.",
      wrong:
        "Write which part looked wrong (black bars, the picture off-centre, overlays in the wrong place). " +
        SHOT,
    },

    "s5-timing-rewind": {
      before: NEED,
      steps: fold("Laptop").concat(
        multi(),
        toLap(20),
        [
          "Tap **Switch layout** until the top half shows an onboard and the bottom half shows Race Engineer's console (a small map and that car's data).",
          "Drag the scrubber back to about lap 15 and let go. Watch the console.",
          "Tap **Map** (if it shows). Drag back a few more laps and watch the tower.",
          "Tap a car's dot on the map to open its driver card. Drag back again and watch the card.",
          CLOSE_PLAYER,
        ],
        fold("Flat"),
        single(),
        toLap(20),
        [
          "Tap a car's dot on the map to open its driver card.",
          "Drag the scrubber back to about lap 15. Watch the tower and the driver card.",
        ],
      ),
      expect:
        "In both players, after a drag back, the tower, the driver cards and Race Engineer's console show the earlier moment at once (within a quarter of a second): nothing from the later lap stays on screen.",
      wrong: "Write which view kept a later lap, and for how long. " + SHOT,
    },

    "s5-pad": {
      before: NEED,
      steps: [
        GEAR,
        "In the section **Predictions**, check the switch **Predictions** is on.",
        DEBUG,
        "Turn on **Simulate fold** if it is off, then tap **Posture** and choose **Laptop**.",
        DONE,
      ].concat(
        multi(),
        [
          "Drag the scrubber to just before the small white tick under it (lights out): the formation lap.",
          "Tap **Switch layout** until the bottom half shows the pad: **Predictions**, **Replay**, the points, and the rows **Winner**, **Podium**, **Fastest lap**, **Safety car?**.",
          "Tap **Winner** and tap a car in the grid.",
          "Tap **Podium** and tap three cars in order.",
          "Make the other calls the same way (Fastest lap, Safety car?, and your driver's finish if shown).",
          "Check each row says **Locks at lights out**.",
          "Let it play past lights out (the white tick): the rows now say **Locked**.",
          "Drag the scrubber past the safety car and on to the end, past the small black-and-white square. Watch ticks or crosses and points appear as each answer is passed.",
          "Drag back to before the answers: the rows go back to **Locked**.",
          RESTART,
        ],
        fold("Laptop"),
        multi(),
        [
          "Tap **Switch layout** until the pad shows again: your calls are still there.",
          HOME,
          "In the simulator's **Settings** app, open **Accessibility › Display & Text Size › Larger Text**, turn it on and drag the slider right.",
          RETURN + " Check the grid's cells and the call rows are still easy to tap.",
          HOME,
          "Turn **Larger Text** off again.",
          RETURN,
          CLOSE_PLAYER,
          GEAR,
          "In **Predictions**, tap **Your calls** and check this race is listed with its points. Go back.",
          "Tap **Clear my calls**, then **Clear**.",
          DONE,
        ],
      ),
      expect:
        "Calls can be made before lights out and lock at lights out. Ticks, crosses and points come as the picture passes each answer, and go back to Locked on a rewind. After the restart the calls are still there. The targets stay easy to tap at larger text. Your calls lists the race; Clear my calls empties it.",
      wrong: "Write which call, what you picked and what the pad showed. " + SHOT,
    },

    // ---------------- Beta 4 ----------------

    "b4-sim-close": {
      before: NEED,
      steps: fold("Flat").concat(
        single(),
        ["Let it play for 10 seconds.", CLOSE_PLAYER],
        single(QUALI),
        [
          CONTROLS,
          "Tap **Map**, then tap a car's dot on the map: that car's onboard starts playing.",
          "Wait 10 seconds.",
          CLOSE_PLAYER,
        ],
      ),
      expect: "Both closes go back to the app's rooms without a crash.",
      wrong:
        "If closing crashed, write 'crash on close' and which close (the first or the second). " +
        LOG +
        " The CHANGELOG names the suspect line for Claude.",
    },

    "b4-sim-radio": {
      before: NEED,
      steps: [
        GEAR,
        "In **Track map**, check **Show the whole race** is **off**.",
        "In **Team radio**, check **Transcripts** and **Play radio as it happens** are on.",
        DEBUG,
        "Turn on **Simulate fold** if it is off, then tap **Posture** and choose **Flat**.",
        DONE,
      ].concat(single(), toLap(17), [
        "Tap **Radio** (top right). The Radio panel opens, with chips **All**, **My driver** and a driver menu.",
        "Let it play to lap 23 (about 8 minutes). Watch new clips appear only as the picture reaches them, under a **Lap** heading.",
        "Tap a clip to play it: the race's sound goes quiet while it plays and comes back at its end.",
        "Tap a clip, then tap it again while it plays: the sound comes back at once.",
        "Tap the speed button at the bottom (it reads **1×**) and choose **2×**. Play a clip.",
        "Set the speed back to **1×**.",
        "Play a clip and drag the scrubber back past it: the sound comes back.",
        "Play a clip and close the player while it plays: the sound stops with the player.",
        "Open the race's first feed again. " + WAIT,
        PIP_BUTTON,
        GEAR,
        "In **Track map**, turn **Show the whole race** on.",
        DONE,
        RESTORE,
        CONTROLS,
        "Tap **Radio**, open the driver menu and choose **ANT**. Count ANT's clips.",
        CLOSE_PLAYER,
        "In Settings › **Track map**, turn **Show the whole race** off again.",
      ]),
      expect:
        "With Show the whole race off, clips appear only as the picture reaches them, under their lap. A clip silences the feeds while it plays, at the feeds' speed, and the sound comes back at its end, on a second tap, on a rewind past it and on closing the player. With Show the whole race on, ANT has 8 clips over the race. Words (transcripts) show only once the picture reaches the clip.",
      wrong:
        "Write the lap, the clip's driver and what was wrong (a clip early, the sound not back). " +
        SHOT,
    },

    "s4-closed": {
      before: NEED + " The closed phone's pages are only in multiview. " + CHIP,
      steps: fold("Closed").concat(
        multi(),
        toLap(18),
        [
          "Find the three dots on the right edge of the screen. Tap the middle dot: the **Radio Scanner** page.",
          "Swipe left or right on the page until the code at the top is **ANT**.",
          "Let it play through laps 19 to 22: ANT's clips play by themselves as the picture reaches them.",
          "Tap the bottom dot on the right edge: the **Gap Thermometer** page. Watch the gap and its colour as the two cars close up or pull apart.",
        ],
        toLap(16),
        [
          'Let it play to lap 17: a card "Yellow flag · Lap 17" slides in at the top, with "Unfold to see".',
          "Tap the top dot on the right edge to go back to the **Picture** page.",
          'Let it play on to lap 20: another card "Yellow flag · Lap 20" slides in. While it shows, open the phone with the next three steps.',
        ],
        chip("Book"),
        [
          'Look at the videos and the top of the screen straight away: every feed jumps back, and a chip "Rewound to … — Back to where you were" shows for 15 seconds.',
          "Before the 15 seconds are up, tap that chip.",
          "Look at where the videos are now.",
        ],
      ),
      expect:
        'The Scanner plays ANT\'s clips on laps 19, 20 and 22 as the picture reaches them. The Thermometer\'s colour follows the gap. Each yellow flag (laps 17 and 20) brings its card, with "Unfold to see". Opening the phone (Book on the chip) while a card shows makes every feed jump to 5 seconds before the flag, and a chip "Rewound to Yellow flag · Lap … — Back to where you were" shows for 15 seconds; tapping it brings every feed back to where it was before the jump.',
      wrong:
        "Write the lap and what was missing. If nothing jumped when you tapped Book, say whether the card was still showing. " +
        SHOT,
    },

    "s4-haptics": {
      before: NEED,
      steps: [
        GEAR,
        "In **Track map**, turn on **Show the whole race** (so the red flags show under the scrubber).",
        DEBUG,
        "Turn on **Show haptics on screen**.",
        "Turn on **Simulate fold** if it is off, then tap **Posture** and choose **Flat**.",
        DONE,
      ].concat(
        single(),
        toLap(16),
        ['Let it play to lap 17 and watch for a label "Haptic: Yellow flag".'],
        toLap(19),
        [
          "In one movement, drag the scrubber about two laps to the right (to about lap 21) and let go, without stopping on the way.",
          "Watch for 5 seconds after letting go: no label should show for the lap 20 yellow you scrubbed across.",
          CLOSE_PLAYER,
        ],
        single(QUALI),
        [
          CONTROLS,
          "Drag the scrubber to just before the first red bar under it and let it play into the red flag.",
          "Drag the scrubber to just before the second red bar and let it play into that red flag.",
          CLOSE_PLAYER,
          GEAR,
          "Turn **Show the whole race** (in **Track map**) and **Show haptics on screen** (in **Debug**) off again.",
          DONE,
        ],
      ),
      expect:
        'Each yellow flag and each of the two qualifying red flags shows "Haptic: …" (for example Haptic: Yellow flag, Haptic: Red flag) as the picture reaches it. Nothing shows when you scrub across one, nor in the 2 seconds after letting go.',
      wrong:
        "Write the lap or red flag, and whether the label came late, twice or on a scrub. " + SHOT,
    },

    "s4-book": {
      before: NEED + " Headphones plugged into the Mac are needed for the last part only.",
      steps: [GEAR, "In **Team radio**, turn on **Hinge mixer**.", DONE].concat(
        fold("Book", 70),
        multi(),
        [
          "Tap **Switch layout** (circling arrows) until the right screen shows the logbook: a header with the driver's code, P and tyres, then the headings Radio, Laps, Stops and Race control.",
          "In the logbook header, tap the car marked **Ahead** (▲) or the one marked **Behind** (▼): both screens switch to that car.",
          'Tap **Switch layout** until each screen shows an onboard with a strip under it reading "Left ear · …" and "Right ear · …" (Ear-Matched Rivals).',
          "Tap a strip's header and pick another driver from the running order.",
          'Look for the mixer bar "Commentary ◀━━●━━▶ Radio" (or "No radio to mix yet"). Note where the ● sits at 70°.',
          "Optional, with headphones plugged into the Mac: tap ▶ on a strip's clip: it should come from that side only. Unplug them and play it again: centred.",
          CLOSE_PLAYER,
        ],
        fold("Book", 160),
        multi(),
        ["Find the mixer bar again and note where the ● sits at 160°.", CLOSE_PLAYER],
        fold("Closed"),
        multi(),
        [
          "Tap the bottom dot on the right edge: the **Gap Thermometer** page.",
          "Press and hold on the page: a list of drivers opens.",
          "Pick a car that never ran (one that has no laps, if the race has one) and one other car, then tap **Done**.",
          "Swipe left, then right, on the page.",
          CLOSE_PLAYER,
          GEAR,
          "In **Team radio**, turn **Hinge mixer** off.",
          DONE,
        ],
      ),
      expect:
        "Both book layouts show. The logbook follows a tap on the car ahead or behind. Rivals' header lets you pick a driver. The mixer bar differs between 70° and 160°: more radio when folded more, more commentary when opened. The Gap page with a car that never ran shows a line (for example \"… is out — swipe for another pair\") and swipes on without trouble. With headphones, each rival's clip plays in its own ear.",
      wrong: "Write the layout or angle and what was wrong. " + SHOT,
    },
  });
})();
