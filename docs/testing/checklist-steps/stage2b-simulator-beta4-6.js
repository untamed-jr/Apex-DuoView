// Stage 2b, in the simulator (betas 6, 5 and 4): step-by-step instructions, keyed by the checklist row id.
// The shared steps below (opening Settings, setting a fold pose, opening the São Paulo replay, moving
// to a lap, picture in picture) are plain strings joined into each row, so every row reads on its own.
(function () {
  var NEED = "You need the iPhone Duo simulator open on the MacBook, with Apex DuoView running and signed in to F1 TV (see Before you start).";
  var GEAR = "Tap the **Settings** button: the gear at the top right of the **Race Weekend**, **Paddock** or **Archive** screen. (It is not there while a video is playing: close the video first, or use picture in picture.)";
  var DONE = "Tap **Done** (top right) to close Settings.";

  // Settings › Debug › Simulate fold › Posture.
  function fold(posture) {
    return [
      GEAR,
      "Scroll all the way down to the section **Debug**.",
      "If the switch **Simulate fold** is off, tap it to turn it on (it is on when it is coloured).",
      "Tap **Posture** and choose **" + posture + "**.",
      DONE
    ];
  }

  // Archive › 2026 › São Paulo Grand Prix › a session.
  function session(name) {
    return [
      "Tap **Archive** in the bar of tabs (at the bottom of the screen; on a wide screen it can be at the top).",
      "Under **Seasons**, tap **2026**.",
      "Tap **São Paulo Grand Prix**.",
      "Under **Sessions**, tap the tile for the " + name + "."
    ];
  }
  var WAIT = "Wait until the picture plays and the **Map** button shows at the top right: that means the timing has loaded (up to about 30 seconds). If the buttons have gone, tap the picture once to bring them back (in multiview, tap the small ••• at the top edge of the screen).";
  function single(name) {
    return session(name || "race (the one named Race)").concat([
      "On the video's page, tap the first feed in the list under **Watch multiview** (the main broadcast). If the page shows only a **Play** button, tap **Play**. If the video starts by itself, that is fine.",
      WAIT
    ]);
  }
  function multi(name) {
    return session(name || "race (the one named Race)").concat([
      "On the video's page, tap **Watch multiview**.",
      "If a question about fewer feeds comes up, choose **Keep four spots**.",
      WAIT
    ]);
  }

  // Moving the picture to a lap with the tower's "Lap n/total" line.
  function toLap(n) {
    return [
      "If the timing tower is not showing, tap **Map** (top right) to show the map and the tower.",
      "Find the tower's top line: it reads **Lap** and two numbers, for example Lap 12/71.",
      "Drag the round handle of the bar at the bottom of the screen (the scrubber) left or right and let go. Read the tower's lap again, and repeat until it reads **Lap " + n + "**."
    ];
  }

  var HOME = "Go to the Home Screen: in the Simulator's menu bar choose **Device › Home** (or press Shift + Command (⌘) + H).";
  var PIP_OUT = "Go to the Home Screen: in the Simulator's menu bar choose **Device › Home** (or press Shift + Command (⌘) + H). The video goes on playing in a small floating window.";
  var BACK_TO_APP = "Click the **Apex DuoView** icon on the Home Screen to go back to the app. The small video window stays.";
  var RESTORE = "Click the small floating video window once to show its buttons, then click the button that sends it back to full screen (at the window's top). The player comes back.";
  var LOCK = "In the Simulator's menu bar choose **Device › Lock** (or press Command (⌘) + L).";
  var UNLOCK = "To unlock, click the Lock Screen and drag up from the bottom edge.";
  var CLOSE_PLAYER = "Tap the picture once to show the controls, then tap **✕** (Close) at the top left.";
  var SHOT = "Take a screenshot in the simulator: **File › Save Screen** (or Command (⌘) + S).";
  var LOG = "If Xcode stopped with a red line or a crash, copy the text of Xcode's console (the bottom pane: click in it, Command (⌘) + A, Command (⌘) + C) into a text file and keep it.";

  Object.assign(window.STEPS, {

    // ---------------- Beta 6 ----------------

    "s6-reminder": {
      before: NEED + " Close any video that is playing.",
      steps: [
        GEAR,
        "Scroll down to the section **Calendar**.",
        "Turn on the switch **Session reminders**.",
        "A box from iOS asks to allow notifications: click **Allow**.",
        "Scroll all the way down to the section **Debug**.",
        "Tap **Test reminder in 1 minute** once. Leave Settings open.",
        LOCK,
        "Wait 60 seconds, watching the Lock Screen (give it up to 2 minutes).",
        "A notification arrives: \"Test session starts in 15 minutes\" with \"Apex DuoView\" under it (the number is your **How early** choice; 15 minutes unless it was changed).",
        "Click the notification. " + UNLOCK
      ],
      expect: "The notification arrives about a minute after the tap. Clicking it opens the app: Settings closes by itself and the **Race Weekend** screen shows the **Calendar** page (title Calendar at the top). Nothing freezes.",
      wrong: "Note how long you waited and what showed. If no notification came after 2 minutes, open Settings › Calendar and note whether it says \"Notifications are off for Apex DuoView — turn them on in Settings\". If the app froze or stopped when you clicked the notification, write \"tap stalled\" (the CHANGELOG has a fallback for this). " + SHOT + " " + LOG
    },

    "s6-prompt": {
      before: NEED + " This check needs the app removed and put back, so that iOS asks about notifications again. You may need to sign in again.",
      steps: [
        HOME,
        "Press and hold the **Apex DuoView** icon, choose **Remove App**, then **Delete App**, then **Delete**.",
        "In Xcode, press Command (⌘) + R (Run) to put the app back and start it.",
        "Watch the app as it starts for 10 seconds: no box asking about notifications should appear. Sign in if asked.",
        GEAR,
        "Scroll down to **Debug** and tap **Test reminder in 1 minute**: no box should appear.",
        "Scroll up to **Calendar** and turn on **Session reminders**: the box asking to allow notifications appears now. Click **Allow**.",
        "Scroll down to **Debug** and tap **Test reminder in 1 minute** again.",
        DONE,
        "In Xcode, click the Stop button (the square at the top left, or Command (⌘) + .). The app is no longer running.",
        "Wait up to 2 minutes for the notification on the simulator's Home Screen, then click it.",
        "Check what opens, then go back to the app's **Race Weekend** screen.",
        GEAR + " Scroll to **Debug**, tap **Test reminder in 1 minute**, then tap **Done**.",
        "Stay in the app on the **Race Weekend** screen and wait about a minute."
      ],
      expect: "No notification question at start-up and none from Debug's button; it comes only when you turn on Session reminders. With the app not running, clicking the notification starts the app on Race Weekend › **Calendar**. With the app in front, the reminder shows as a banner at the top of the screen; clicking it opens the Calendar.",
      wrong: "Note which step showed the question (or which never did), and what opened after clicking the notification. " + SHOT
    },

    "s6-slow": {
      before: NEED + " The Debug test reminder can't be used here (it skips the live check), so this needs a real reminder: a real session in the Calendar's **Upcoming** list starting within the next day or so. It also needs a way to slow the Mac's connection, such as Apple's Network Link Conditioner (from Xcode's Additional Tools); it then shows in the Mac's System Settings.",
      steps: [
        "Open the app. On **Race Weekend**, tap **Calendar** (top left, with a bell).",
        "Under **Upcoming**, write down the next session and its time.",
        GEAR,
        "In the **Calendar** section, turn on **Session reminders** (click **Allow** if asked).",
        "Tap **How early** and choose **5 minutes**.",
        DONE,
        "About 10 minutes before that session's reminder is due, open the Mac's **System Settings**, find **Network Link Conditioner**, choose a slow profile (for example 3G or Very Bad Network) and turn it **On**.",
        "When the reminder arrives on the simulator, click it at once and count the seconds until a page shows.",
        "For the second part, let the next session's reminder arrive but do not click it. Wait until that session has started (it shows as live in the app).",
        "Drag down from the top-left edge of the simulator's screen to open the notifications, then click that reminder and count the seconds.",
        "Turn the Network Link Conditioner **Off** when done."
      ],
      expect: "First part: the **Calendar** page shows about 3 seconds after the click, even on the slow connection. Second part (the session already live): the Calendar may show first, then the live session's own page replaces it.",
      wrong: "Write how many seconds each part took and which page showed in the end (and whether it never left a blank screen). If nothing opened after 10 seconds, write that. " + SHOT
    },

    "s6-zones": {
      before: NEED + " Close any video first.",
      steps: [
        "On **Race Weekend**, tap **Calendar** (top left).",
        "Under **Your time**, write down the line \"Times in your time zone (…)\" and one session's day and time.",
        HOME,
        "Open the simulator's own **Settings** app (the grey gears icon), then **General › Date & Time**.",
        "If there is a **Set Automatically** switch, turn it off. Tap **Time Zone**, type Los Angeles and choose it. (If the simulator will not change it, change the Mac's time zone in the Mac's System Settings › General › Date & Time instead, then quit and reopen the Simulator.)",
        "Click the **Apex DuoView** icon on the Home Screen to go back to the app." + " Open **Race Weekend › Calendar** again.",
        "Compare with what you wrote down.",
        "Tap **Archive**, then **2026** under Seasons. Read the date on a weekend's line (for example \"Round 21 · São Paulo · Nov 20\").",
        "Find the same weekend in the Calendar and compare its date.",
        "Go back to the simulator's **Settings** app › **General › Language & Region › Calendar** and choose **Buddhist**.",
        "Return to Apex DuoView. Check **Race Weekend** (this season's weekend shows), **Archive › 2026** (this season's weekends list) and the app's **Settings › Multiview › My driver** (the list titled **Pick your driver** shows this season's drivers).",
        "Repeat the last two steps with the **Japanese** calendar.",
        "Put everything back: the **Gregorian** calendar and your own time zone (or Set Automatically on)."
      ],
      expect: "After the time-zone change the zone line names the new zone (PST or similar) and the session times move by the time difference; their days follow the times. The weekends' own dates (Nov 20 and so on) stay the same. In Los Angeles, the Archive's 2026 list shows each weekend's first day as the Calendar does. With the Buddhist or Japanese calendar, Race Weekend, the Archive's 2026 list and Pick your driver all still find this season (nothing empty, no error).",
      wrong: "Write which screen was wrong, under which time zone or calendar, and what it showed (an empty list, a wrong day, an error). " + SHOT
    },

    "s6-calendar": {
      before: NEED + " Close any video first.",
      steps: fold("Book").concat([
        "On **Race Weekend**, tap **Calendar** (top left).",
        "Look at the page as it opens: on the left the list (Upcoming, then the months); on the right **Your time**, the marked weekend's row and its sessions.",
        "Check that the page opened scrolled to **Upcoming** (not to the top of the year).",
        "Pull the list down from its top and let go (pull to refresh). Wait 5 seconds.",
        "Tap the year button at the top right (it shows 2026) and choose **2017**.",
        "Check what shows under the title Calendar, then choose **2026** again.",
        "Tap **Race Weekend** in the tabs, open Settings, set **Posture** to **Closed**, tap **Done**, and open the Calendar again.",
        "Do the same with **Posture › Flat**, then once more with **Simulate fold** turned off.",
        "On the Thursday of the next race weekend, in the evening if you are in the Americas, open the Calendar and see whether that weekend is already marked as under way (a red bar beside it)."
      ]),
      expect: "Book: two panes, months on the left and the marked weekend's sessions on the right, nothing across the fold. Closed: one column, with the sessions listed under the marked weekend's row. Simulated Flat in the simulator gives one column too (the fake fold has no fold line when flat); with Simulate fold off, note what the simulator shows. Opens on Upcoming. Pull to refresh shows a spinner, then the same page. 2017 shows that season's videos under the Calendar's own title. A weekend counts as under way from midnight UTC on its first day (Thursday evening in the Americas).",
      wrong: "Note the posture, what was on each side and what looked wrong (cut off, across the fold, empty). " + SHOT
    },

    "s6-board": {
      before: NEED,
      steps: [
        GEAR,
        "Scroll to the section **Track map** and turn on **Show the whole race** (so the red flags show under the scrubber later).",
        DONE
      ].concat(single(), toLap(16), [
        "Tap the picture to show the controls, then tap **Kitchen Board** (top right, after **Radio**).",
        "Look at the board: the tower on the left, and on the right the lap (LAP 16/71), the flag's word (GREEN) and P1 with the leader's code.",
        "Let it play to lap 17 (2 to 3 minutes) and watch the background when the yellow flag comes, and when it ends.",
        "Tap the board once; the controls show for 4 seconds. Tap **Close**.",
        "Move to **Lap 19** with the scrubber (as above), open **Kitchen Board** again and let it play through lap 20.",
        "Close the board, then " + CLOSE_PLAYER.charAt(0).toLowerCase() + CLOSE_PLAYER.slice(1)
      ], single("qualifying session (the one named Qualifying)"), [
        "Look under the scrubber: red bars mark the two red flags, and small black-and-white squares mark the end of Q1, Q2 and Q3.",
        "Drag the scrubber to just before the first red bar, open **Kitchen Board**, and let it play until the red flag comes.",
        "Close the board, drag to just before the second red bar, open the board again and watch.",
        "Close the board, drag to just before the first black-and-white square (the end of Q1), open the board and watch. Do the same for the second square (the end of Q2).",
        "When done, turn **Show the whole race** off again in Settings › Track map."
      ]),
      expect: "The board fills the screen in very large type. At the lap 17 yellow the whole background turns yellow and the word reads YELLOW, then it goes back to black with GREEN; the same at lap 20. In qualifying each red flag turns it red with RED FLAG. At the end of Q1 and of Q2 the word reads CHEQUERED, not only at the very end.",
      wrong: "Write the lap (or the time on the scrubber) and what the board showed instead. " + SHOT
    },

    "s6-lamp": {
      before: NEED + " Close any video and make sure no video plays in picture in picture (the lamp's button is hidden then).",
      steps: [
        "On **Race Weekend**, tap **Countdown Lamp** (timer icon, under Continue watching).",
        "Read the lamp: \"Next:\" and a session, the weekend's name, the race day, \"Lights out in\" and a countdown.",
        "Tap the screen once, then tap **Close**.",
        GEAR,
        "Scroll down to **Debug** and tap **Pretend the next session is in 6 minutes**.",
        DONE,
        "Tap **Countdown Lamp** again.",
        "Watch for 6 minutes, noting the countdown each time a red light comes on.",
        "Tap the screen once and tap **Close**.",
        "On the Mac, turn Wi-Fi off (and unplug any network cable).",
        "Quit the app: in Xcode press Command (⌘) + . , then Command (⌘) + R to start it again (still offline).",
        "Tap **Countdown Lamp**. Note what shows.",
        "Turn the Mac's Wi-Fi back on and watch the lamp for 60 seconds."
      ],
      expect: "The lamp is nearly black and calm, showing the next session (or \"Next season's calendar isn't on F1 TV yet\" if F1 TV lists none). With the pretend session it counts from about 0:06:00; at 0:05:00 the first of five red lights comes on, one more each minute, and at 0:00:00 they go out and \"Live now\" shows. Offline it may show a spinner; once back online it counts down within a minute.",
      wrong: "Note the countdown when each light came on, and anything that stayed wrong (no lights, lights at the wrong minute, still a spinner after a minute online). " + SHOT
    },

    "s6-board-cover": {
      before: NEED + " This row has several short parts. Haptics can't be felt in the simulator, and the screen staying awake can't be seen there: those parts are for the phone.",
      steps: fold("Book").concat(multi(), [
        "Part 1, Mirror Lap under the board: tap **Switch layout** (the circling arrows, top right) until the two screens show one onboard each with a small header above it and the buttons **Racing** and **Lap against lap** under the right one (that is Mirror Lap). Wait until a gap number shows on the line between the screens.",
        "Tap **Kitchen Board**. Wait 30 seconds.",
        "Tap the board's top-left corner (where the player's ✕ was) and the bottom middle (where the scrubber was): neither should close the player or move the picture. Only the board's own buttons appear.",
        "Tap **Close** (tap the board first if it is hidden). Check that Mirror Lap is still running (the gap number is there and changes) and the tower or map still moves.",
        "Part 2, Then and Now under the board: tap **Then and Now** (clock icon, top right), pick a race that says **Watch**, and let both play for 10 seconds.",
        "Tap **Kitchen Board**, wait 30 seconds, then close it. Both races should still be playing, the classic not restarted.",
        "Part 3, picture in picture: open **Kitchen Board** again. " + PIP_OUT,
        BACK_TO_APP,
        RESTORE + " Check that the board is gone and the player shows as normal.",
        CLOSE_PLAYER,
        "Part 4, a tapped reminder over the lamp: " + GEAR.charAt(0).toLowerCase() + GEAR.slice(1),
        "In **Calendar**, make sure **Session reminders** is on. In **Debug**, tap **Test reminder in 1 minute**. Tap **Done**.",
        "Tap **Countdown Lamp** on Race Weekend and wait about a minute for the reminder banner. Click the banner.",
        "Part 5, a player coming back over the lamp: open the race replay again (Archive › 2026 › São Paulo Grand Prix › the race › the first feed). " + PIP_OUT,
        BACK_TO_APP + " Tap **Countdown Lamp**.",
        RESTORE,
        "Part 6, the top bars: with the player open, tap the picture and look at the top bar in Book, then (through Settings › Debug, with the video in picture in picture) in **Flat** and **Closed**, in the single-feed player and in multiview."
      ]),
      expect: "Under the board Mirror Lap and Then and Now keep going, and no tap reaches the player. Each way of closing leaves a normal player or screen: after Close the timing keeps moving; after picture in picture the board is gone; clicking the reminder closes the lamp and opens the Calendar; a player coming back from picture in picture closes the lamp. In every top bar, **Kitchen Board** and the other buttons fit without being cut off or overlapping.",
      wrong: "Write which part failed and what you saw (the player closed, a classic restarted, the board or lamp stayed, a button cut off). Not testable here, note it as such: closing because of an error or a sign-out, the idle timer and stay-awake. " + SHOT
    },

    "s6-atlas": {
      before: NEED,
      steps: fold("Book").concat([
        "Tap **Archive**, then **Atlas** (map icon, at the top of the page).",
        "Wait for the grid of circuits (a spinner shows first). Note how it looks: tiles grouped by country, line drawings of the tracks.",
        "Find the search field (pull the grid down a little if you can't see it) and check where it sits: does it span the fold?",
        "Type Interlagos in the search field, or scroll to **Brazil** and find **José Carlos Pace**. Tap the tile.",
        "On the right, read the header: \"Races at Autódromo José Carlos Pace\" and \"… races since 1981\".",
        "Write down how long the rows take to fill in (each shows a spinner, then **Watch** or **No video on F1 TV**).",
        "Tap **Watch** on one row. On the video's page, tap the first feed (or **Watch multiview**) and check it plays. Then close the player and go back.",
        "On an older row that has **Then and Now**, tap **Then and Now**. The newer race's page opens: play it, then tap **Then and Now** (clock icon) in the player and check which race it starts on. Close the player.",
        "Tap **Race Weekend** in the tabs, open Settings, set **Posture** to **Closed**, tap **Done**, go back to **Archive** and open **Atlas** again; pick a circuit (its races show on their own page).",
        "Tap **Race Weekend**, open Settings, set **Posture** to **Book**, tap **Done**, and go back to **Archive**."
      ]),
      expect: "Every race at Interlagos since 1981 is listed, newest first. Many rows, older ones most of all, read \"No video on F1 TV\" (expected). One with Watch plays. Book: circuits on the left, races on the right, nothing across the fold. After closed then opened: circuits on the left and that circuit's races on the right. Then and Now from a row opens the newer race, and Then and Now there starts on the row's race. The first time a circuit is picked, the rows fill in over a while (F1 TV is asked for each season, four at a time) without errors.",
      wrong: "Write the step, what showed, and any row that kept a spinner or a ⟳. Note whether the race titles look like they match. " + SHOT
    },

    "s6-atlas-results": {
      before: NEED,
      steps: [
        "Tap **Archive**, then **Atlas**.",
        "Pick **José Carlos Pace** (search Interlagos).",
        "Check the switch **Show results** at the top of the races list: it starts off. Look at the rows: no winners are shown.",
        "Turn **Show results** on.",
        "Look at the newest season's row (2026) and at an older row (for example 2019).",
        "On the 2026 row, tap **Show result**."
      ],
      expect: "With the switch off, no results anywhere. With it on, the older rows show lines such as \"Winner …\", \"Pole …\" and \"Fastest lap …\", but the 2026 row shows only a **Show result** button; its result appears only after that tap.",
      wrong: "Write which row showed a result too early (or never). " + SHOT
    },

    "s6-island": {
      before: NEED + " If the iPhone Duo simulator has no Dynamic Island, the Lock Screen part still counts; you can repeat the Island part on another iPhone simulator that has one (choose it in Xcode's toolbar, then Run).",
      steps: [
        GEAR,
        "Scroll down: check there is a section **Dynamic Island** with **Show on the Lock Screen and Dynamic Island** and **Alerts for red flags and safety cars**, both on.",
        "In **Multiview**, check **My driver** is a driver (if it says None, tap it and pick one).",
        DONE
      ].concat(single(), [
        "As soon as the picture plays: " + PIP_OUT,
        "Look at the top of the screen: the Dynamic Island shows a coloured ring with a car number and, on the right, your driver's place (P and a number) or the lap.",
        LOCK,
        "Read the Lock Screen: the ring, the session, the flag's word, Lap and a number, P and a number, and the gaps.",
        UNLOCK + " " + BACK_TO_APP,
        RESTORE
      ], toLap(16), [
        PIP_OUT + " Stay on the Home Screen and let it play to lap 17 (2 to 3 minutes), watching the ring.",
        BACK_TO_APP + " " + RESTORE,
        "Drag the scrubber back to about lap 10. " + PIP_OUT + " Check how fast the lap on the Island changes.",
        BACK_TO_APP + " " + RESTORE,
        CLOSE_PLAYER + " " + HOME + " Look at the Island and the Lock Screen."
      ]),
      expect: "Settings has the Dynamic Island section (this proves the widget extension was found). The Island and the Lock Screen show the flag, lap and your driver's place as soon as a player opens. At the lap 17 yellow the ring turns yellow. After dragging back, the Island and Lock Screen show the earlier lap within a second. Closing the player ends them at once.",
      wrong: "If the Dynamic Island section is missing from Settings, write that first (the Island can't run). Otherwise write what showed where, the lap and how long changes took. " + SHOT
    },

    "s6-widget-calls": {
      before: NEED + " Do this after the row 's6-island', with the Flag Ring on the Lock Screen.",
      steps: single().concat([
        PIP_OUT,
        LOCK,
        "Look at the Flag Ring on the Lock Screen: a black background, white text, the ring in the track's colour.",
        "Swipe the Flag Ring left on the Lock Screen and click **Clear** (or the ✕) to dismiss it.",
        UNLOCK + " " + BACK_TO_APP + " " + RESTORE,
        "Let it play for 30 seconds, then lock again and see whether a Flag Ring comes back. Note what happens; the app must not crash.",
        UNLOCK + " " + CLOSE_PLAYER,
        LOCK + " Click and hold on an empty part of the Lock Screen, then click **Customize** and choose the Lock Screen.",
        "Click the space under the clock to add a widget. Find **Apex DuoView** in the list (note the name it shows) and add the rectangle-shaped countdown.",
        "Click the date line above the clock and choose Apex DuoView for that one-line spot.",
        "Click **Done**, then look at both widgets.",
        "Optional: on the Home Screen, click and hold, click **Edit › Add Widget**, and add Apex DuoView's small widget."
      ]),
      expect: "The Flag Ring's Lock Screen view is black with white type. Dismissing it does not crash the app (note whether it returns). The widget gallery lists the countdown under the app's name. The rectangle shows \"Next:\" and a session, the weekend and its day and time (or a countdown). The one-line spot shows \"Next: {Session} · \" then the day and time, and the time is what gets cut off when it is too long. If the app hasn't been opened since the widget was added it may read \"Open Apex DuoView to load the calendar\": open the app once and check it updates.",
      wrong: "Write what each widget showed and where the line was cut. " + SHOT + " " + LOG
    },

    "s6-recap": {
      before: NEED + " On the simulator, Settings can't be opened over a playing video, so the phone is 'closed' through picture in picture: play, go to picture in picture, set Closed, then come back.",
      steps: [
        GEAR,
        "In **Closed phone**, check **Recap after the flag** is on. In **Debug**, check **Simulate fold** is on with **Posture** set to **Flat**.",
        DONE
      ].concat(single(), [
        "Drag the scrubber to just past the small black-and-white square under it near the end (the chequered flag). Let it play 20 seconds.",
        PIP_OUT,
        BACK_TO_APP,
        GEAR + " In **Debug**, set **Posture** to **Closed**. " + DONE,
        RESTORE,
        "Watch for 60 seconds without touching.",
        "Through picture in picture again, set **Posture** to **Flat**, come back, then set it to **Closed** again the same way.",
        CLOSE_PLAYER,
        "Under a cover: open the replay again (Posture Flat, as above) and drag past the chequered flag. Tap **Kitchen Board**.",
        "Through picture in picture, set **Posture** to **Closed**, then come back: the board is up and no recap should start under it.",
        "Tap the board and tap **Close**, with the phone still set to Closed. Watch.",
        "Before the flag: close the player, open the qualifying or race replay again in Flat, leave it well before the end, and 'close' the phone the same way."
      ]),
      expect: "After the flag, closing the phone plays the recap: six cards, about 10 seconds each, the first saying \"Swipe to skip\"; the video goes on underneath. Opening and closing again plays nothing (once per session). Under the board no recap starts; when the board closes with the phone still closed, the recap plays then. Closed before the flag: no recap.",
      wrong: "Write which part did not happen (no recap, a recap twice, a recap under the board, a recap before the flag). " + SHOT
    },

    "s6-recap-cards": {
      before: NEED + " Do the row 's6-recap' first so you know how to get the recap on screen; Settings › Debug › **Play the recap now** also starts it while a player is still holding the session past the flag (in picture in picture).",
      steps: [
        GEAR,
        "In **Team radio**, check **Transcripts** is on. " + DONE
      ].concat(single(), [
        "Tap **Radio** and leave the Radio panel open. Drag the scrubber past the chequered flag (the small black-and-white square near the end) and let it play 60 seconds, so any radio after the flag can be transcribed.",
        PIP_OUT,
        BACK_TO_APP,
        GEAR + " In **Debug**, tap **Play the recap now**. " + DONE,
        RESTORE,
        "Read each card as it comes: the podium (with places 4 to 10), your driver's race, the fastest lap, most places gained, team radio, and the story strip of the race.",
        "On the team radio card, check whether the clip has words or only the driver's code.",
        "While a card shows, drag the scrubber back a little."
      ]),
      expect: "Every card fits: no text cut off, the story strip's marks keep their size even with several safety cars, a long transcript wraps. On the radio card the words show if that clip was transcribed. When you drag back, the cards go at once, with no fade or slide.",
      wrong: "Write which card was cut or wrong and how. The simulated closed phone keeps the inner screen's size, so the real 466 × 678 outer screen can only be checked on the phone: note that if the cards look fine here. " + SHOT
    },

    "s6-dotd": {
      before: NEED + " The real note comes only in a live Grand Prix; here Debug shows it. Each press of the Debug button shows the note over the next player you open.",
      steps: fold("Flat").concat([
        GEAR + " In **Debug**, tap **Show the Driver of the Day note**. " + DONE
      ], single(), [
        "Look for the note at the top right, under the player's top buttons: \"Driver of the Day — vote on F1's site\" with **Vote** and **Not now** (and **Don't ask again** the first time ever).",
        "Tap **Vote**. F1's page opens in a sheet inside the app. Close the sheet (**Done** at its top).",
        "Tap **Kitchen Board**: the note is hidden under it. Close the board: the note is back.",
        "Tap **Then and Now** (clock icon): while its list is up the note is hidden. Close the list (✕).",
        "Tap **Not now**: the note goes.",
        CLOSE_PLAYER,
        "Repeat the Debug button and the player with **Posture** set to **Book**, **Laptop** and **Closed**, each time checking where the note sits.",
        "In multiview (Book, Mirror Lap: tap **Switch layout** until the two onboards with **Racing** and **Lap against lap** show), press the Debug button first, then tap **Pick two cars**: the note hides while the picker is up and comes back when it closes (**Cancel**).",
        "For the 'Back to where you were' stack: with Posture **Closed**, press the Debug button, open the race in multiview, wait for an event card (for example a yellow flag at lap 17), then set Posture **Book** through picture in picture and come back: a chip \"Rewound to … — Back to where you were\" shows. Check that the note sits under it and both can be tapped."
      ]),
      expect: "The note sits at the top right, under the top buttons, never across the fold, in every posture; its buttons are big enough to tap easily. It is never seen under the Kitchen Board, the recap, a player's sheet (Predictions, Then and Now, Feeds), the vote's own sheet or Mirror Lap's or Gap's pickers; one already up stays under them and comes back after. In multiview it sits under \"Back to where you were\". (The next-live prompt part needs a live session: leave it for the weekend.)",
      wrong: "Write the posture and layout, where the note was and what it covered or failed to show under. " + SHOT
    },

    "s6-upnext": {
      before: NEED,
      steps: [
        "Open the app on **Race Weekend**. Look at **Up next** at the top: up to 7 large tiles, each with a reason under it.",
        "Check every tile that is not live: a plain block with no picture and a plain title such as \"Race · 2026 São Paulo Grand Prix\", never a winner's name or a podium picture.",
        "Tap a tile of this season's race that you haven't watched to the end. Its page shows the same plain title on a plain block.",
        "Play it, drag the scrubber to the very end and let it reach the end. Close the player.",
        "Open the same video's page again (from Archive or Up next).",
        "In Xcode press Command (⌘) + . to stop the app, then Command (⌘) + R to start it again. Watch the Up next row for 20 seconds.",
        "Open any replay, then " + PIP_OUT.charAt(0).toLowerCase() + PIP_OUT.slice(1),
        BACK_TO_APP + " Watch the Up next row as picture in picture runs, then close the small window (its ✕) and keep watching for 10 seconds."
      ],
      expect: "Up next's tiles never show a result. An unwatched race of this season shows its plain title on a plain block; once watched to the end, its page shows F1 TV's own title and picture. At a cold start the row fills once (it may change one more time at most). Starting or ending picture in picture does not reshuffle the row.",
      wrong: "Write the tile's title if it named a result, or how many times the row changed. Note too whether the row looks too bare. " + SHOT
    },

    // ---------------- Beta 5 ----------------

    "s5-mirror": {
      before: NEED,
      steps: fold("Book").concat(multi(), [
        "Tap **Switch layout** (circling arrows, top right) until each screen shows one onboard with a small header above it, a strip down the middle, and the buttons **Racing** and **Lap against lap** under the right onboard (this is Mirror Lap).",
        "If a hint shows (\"Both cars reach each corner together…\"), read it; it shows only the first time.",
        "Check **Racing** is selected. Tap **Pick two cars**.",
        "In the list, tap **#16 Leclerc** and the row for **#41** (LIN), so both have a tick. Tap **Done**.",
        "Watch two laps. Each time the onboards turn into Turn 1 (the Senna S, the first left-hand corner after the start line), check that both turn in at the same moment.",
        "Watch the small pill on the strip between the screens: it shows the gap (for example +0.84) and changes as one car gains.",
        "Tap **Lap against lap**, then **Fastest laps**.",
        "Watch the start of the lap: both onboards leave the line together and stay level round the lap.",
        "Timing offset check: tap **Map**. As an onboard crosses the start line or turns into Turn 1, look at that car's dot on the map. Note whether the dot is there at the same moment. If not, use **−1 s** and **+1 s** in the map's header to find when they match, and write down the number shown between them (it starts at −7 s)."
      ]),
      expect: "Mirror Lap shows LEC and LIN's onboards. Both turn into the Senna S together, within about a quarter of a second, every lap. The pill changes as one gains. In Lap against lap with Fastest laps, both leave the line together and stay level. The onboards match the map at the same −7 s as the main feed.",
      wrong: "Write how far apart the turn-ins looked (for example 'LIN half a second late at Turn 1, lap 23') and the offset that matched the map, if not −7 s. " + SHOT
    },

    "s5-mirror-more": {
      before: NEED + " Do the row 's5-mirror' first (Mirror Lap open on LEC and LIN in Book).",
      steps: fold("Book").concat(multi(), [
        "Tap **Switch layout** until Mirror Lap shows (two onboards, **Racing** and **Lap against lap** under the right one).",
        "Tap **Lap against lap**, then **Pick two laps**; pick two laps and tap **Done**.",
        "Watch the jump: the picture goes to about 3 seconds before the later lap. Note how long until the pill shows.",
        "Look at the buttons under the right onboard: are they drawn over its bottom edge? With a pause line and the hint as well, do they still fit?",
        "Tap **Racing**. Drag the scrubber to a moment when one of the two cars is in the pits, until a line \"Mirror paused — … in the pits\" shows under the right onboard.",
        "Drag the scrubber back a little. Watch the pause line, the headers and the colour of the strip.",
        "While mirroring, tap **Pick two cars** and choose a different pair, then **Done**. Watch whether the picture jumps back.",
        "Tap once on the right onboard's picture.",
        "Closed phone: close the player, set **Posture** to **Closed** in Settings › Debug, open the race in multiview again. Tap the Mirror Lap icon in the top bar (two stacked rectangles). Look at the pill over the line between the two stacked feeds, and check the top bar still fits."
      ]),
      expect: "Lap against lap jumps to about 3 s before the later lap and the pill appears once the held car has come as far round. After a drag back, the pause line goes at once, the headers go blank for a moment then show the earlier lap, and the strip's colour drops to neutral without a fade. A new pair causes no jump back in the picture. A tap on the right onboard does nothing. Closed: the pill sits over the seam and the top bar fits.",
      wrong: "Write the step and what happened instead (controls cut off, a jump back, something left over after the rewind). " + SHOT
    },

    "s5-strategy": {
      before: NEED,
      steps: fold("Flat").concat(multi(), [
        "Tap **Switch layout** (circling arrows) until the Strategy Lab shows: the feeds on one side and a panel with **Stints**, **Pace** and **Pit now?** on the other.",
        "Tap **Map** to show the tower too. Pick three cars and compare each car's last stint in the Lab (compound and number of laps) with the tower's tyre letter and age.",
        "Tap a car's row in the Lab. Read the first line under **Pit now?** (for example Out P7 · 1.4 s behind ALO).",
        "In the map panel's header tap **Pit circle**, then tap the same car. Read the line \"If {CODE} stops now, out … behind …\" and compare.",
        "Check that all 22 rows, with their stop laps, can be read on half the screen.",
        "Drag the scrubber to the safety car (the yellow bar under the scrubber) and read **Pit now?** for a car: before any stop under it there is a note \"A stop now costs less (safety car)\".",
        "Larger text: go to the Home Screen, open the simulator's **Settings** app › **Accessibility › Display & Text Size › Larger Text**, turn it on and drag the slider right. Back in the app, see how far down **Pace** and **Pit now?** move.",
        "Floating panel: set **Posture** to **Book** (through picture in picture and Settings › Debug, or by closing and reopening), then tap **Strategy** in the top bar: the Lab opens as a floating panel. Note where it opens, its size, and scroll inside it. Do the same with **Posture** set to **Closed** (the Strategy button is an icon there).",
        "Check the top bars still fit with the Strategy button, closed and in the single-feed player.",
        "Pit loss: start picture in picture, go back to the app, open Settings and look at the section **Strategy**: a line \"Pit loss … s (…)\" and **Reset**. Tap **Reset**.",
        "Put Larger Text back to normal."
      ]),
      expect: "Every car's stints match the tower's compound and tyre age at that moment. Pit now?'s first line gives the same place, car and gap as the pit circle's line. 22 rows fit on half the screen. Under the safety car the note shows. The panel opens in a sensible place and scrolls. The top bars fit. Settings › Strategy shows the pit loss in use for Interlagos with Reset.",
      wrong: "Write the car, lap and the two values that differ (for example 'NOR: Lab says M 12 laps, tower says M 13'). " + SHOT
    },

    "s5-fuel": {
      before: NEED + " Best on a dry race. If the São Paulo race was wet, use another dry 2026 race.",
      steps: fold("Flat").concat(multi(), [
        "Tap **Switch layout** until the Strategy Lab shows (**Stints**, **Pace**, **Pit now?**).",
        "Drag the scrubber to the middle of a long stint with no safety car (no yellow bar under the scrubber nearby), for example about two thirds into the race.",
        "Tap a car that has been on the same tyres for at least 10 laps.",
        "Read the line under **Pace**: for example \"+0.07 s a lap (estimate)\".",
        "Do the same for four more cars and write down all five numbers with the car and lap."
      ]),
      expect: "On long dry runs the trend is usually a small plus number (the tyres wearing out), not a big minus. Many cars showing a clear minus on long runs would suggest the 51.2 ms a lap fuel allowance is too large; very large plus numbers on every car would suggest it is too small.",
      wrong: "Write the five cars, laps and numbers in the note even if they look fine; this check is a record for Claude to judge. " + SHOT
    },

    "s5-tn": {
      before: NEED,
      steps: fold("Book").concat(multi(), [
        "Tap **Then and Now** (clock icon, top right).",
        "A list \"Races at Autódromo José Carlos Pace\" opens. Wait until the spinners stop: each race reads **Watch** or **No video on F1 TV**.",
        "Write down which years say **Watch** (this is the 'which classics F1 TV has' check). Note whether the titles look like the right races.",
        "Tap a race that says **Watch**.",
        "Check today's race plays on the left screen and the classic on the right.",
        "Tap **Line up the starts** (in the classic's pane).",
        "If instead the right screen shows a card with \"F1 TV won't play two races at once on this account\", write that down."
      ]),
      expect: "The list shows the classic Interlagos races F1 TV has; one picked plays on the right with today's race on the left. Line up the starts puts both at lights out, both playing at normal speed. If F1 TV refuses two videos at once, the right screen shows the card with the refusal line instead (an accepted outcome, but write it down).",
      wrong: "Write the list of years with Watch, whether the card showed, and what happened when lining up. If the card showed, note what you were doing just before, since only F1 TV's own refusal should bring it. " + SHOT
    },

    "s5-tn-more": {
      before: NEED + " Do the row 's5-tn' first. This row walks through Then and Now in every posture.",
      steps: fold("Book").concat(multi(), [
        "Tap **Then and Now** and pick a race with **Watch**. Note whether the list opened with a race marked and scrolled to (the default pick).",
        "Find the two speaker buttons (one for Now, one for Then). Tap the classic's: the sound moves to the classic. Tap the other: it moves back. Try it while a team radio clip plays (tap **Radio**, then a clip).",
        "Look at the drawings of the circuit in the pane and on the card (if a card shows).",
        "In the classic's pane, try its scrubber and **Mark lights out**.",
        "Tap a car on the map (tap **Map** first) while the pane shows: its onboard should come up without breaking Then and Now.",
        "Switch postures through picture in picture and Settings › Debug: **Laptop** (the pane in the bottom half), **Flat**, **Closed** (under the picture). Note whether the pane fits or shows as a sheet, and whether the controls fit.",
        "Close Then and Now with its button. In the single-feed player (close multiview, open the race's first feed), open **Then and Now** again and pick a race.",
        "Offline: turn the Mac's Wi-Fi off, open **Then and Now** on a replay; rows may show ⟳. Turn Wi-Fi on and tap a ⟳ row.",
        "If a race refused (the card), tap the same race again in the list (asking again).",
        "Close the player. In the app's Settings, check the section **Then and Now** has **Forget lights-out marks**, and **About** and **Credits and licences** name F1DB."
      ]),
      expect: "The pane fits each posture or becomes a sheet; closing a sheet closes Then and Now; picking moves the pane into place, also when the phone unfolds or turns. The sound moves between the two cleanly. Asking again after a refusal gets the session's video playing again from the same place. A ⟳ row loads its season once back online. A protected classic shows the card with nothing remembered. Settings has the marks button and the F1DB credits.",
      wrong: "Write the posture and the step, and what went wrong (pane cut off, sound stuck, Then and Now closed by itself). " + SHOT
    },

    "s5-plain": {
      before: NEED + " Do this before opening Then and Now in this run of the app (if you already did, stop and start the app from Xcode first: Command (⌘) + . then Command (⌘) + R).",
      steps: fold("Flat").concat(single(), [
        "Check the picture fills the screen and the buttons sit at the top and bottom.",
        "Tap the picture-in-picture button (top right). The video shrinks to a small window.",
        RESTORE,
        "Rotate the simulator: **Device › Rotate Left** (Command (⌘) + Left Arrow). Check the picture and controls. Rotate back.",
        "Tap **Map**, then tap a car: the driver card and the map stay at the top, under the top bar."
      ]),
      expect: "The plain player looks as before: full screen, picture in picture starts and comes back to full screen, rotation keeps the picture full, and the overlays sit at the top.",
      wrong: "Write which part looked wrong (black bars, the picture off-centre, overlays in the wrong place). " + SHOT
    },

    "s5-timing-rewind": {
      before: NEED,
      steps: fold("Laptop").concat(multi(), toLap(20), [
        "Tap **Switch layout** until the top half shows an onboard and the bottom half shows Race Engineer's console (a mini map and the car's data).",
        "Drag the scrubber back to about lap 15 and let go. Watch the console.",
        "Tap **Map**. Drag back another few laps and watch the tower.",
        "Tap a car on the map to open its driver card, then drag back again and watch the card.",
        CLOSE_PLAYER
      ], single(), [
        "Tap **Map**, move to about lap 20, then drag back to about lap 15 and watch the tower and the driver card."
      ]),
      expect: "In both players, after a drag back the tower, the driver cards and Race Engineer's console show the earlier moment at once (within a quarter of a second): nothing from the later lap stays on screen.",
      wrong: "Write which view kept a later lap and for how long. " + SHOT
    },

    "s5-pad": {
      before: NEED,
      steps: [
        GEAR,
        "In **Predictions**, check the switch **Predictions** is on. " + DONE
      ].concat(fold("Laptop"), multi(), [
        "Drag the scrubber all the way left, before the small white tick under it (lights out): the formation lap.",
        "Tap **Switch layout** until the bottom half shows the pad: **Predictions**, **Replay**, points, and rows **Winner**, **Podium**, **Fastest lap**, **Safety car?**.",
        "Tap **Winner** and tap a car in the grid. Tap **Podium** and tap three cars in order. Make the other calls the same way.",
        "Check each row says **Locks at lights out**.",
        "Let it play past lights out (the white tick): the rows say **Locked**.",
        "Drag the scrubber past the safety car and on to the end, past the small black-and-white square. Watch ticks or crosses and points appear as each answer is passed.",
        "Drag back before the answers: the rows go back to **Locked**.",
        "In Xcode press Command (⌘) + . then Command (⌘) + R. Open the same race in multiview in Laptop and show the pad again.",
        "Check the tap targets at larger text (simulator Settings app › Accessibility › Display & Text Size › Larger Text), then put it back.",
        "Close the player. In the app's Settings › **Predictions**, open **Your calls** and check this race is listed with its points. Tap **Clear my calls** and confirm."
      ]),
      expect: "Calls can be made before lights out and lock at lights out. Ticks, crosses and points come as the picture passes each answer, and go back to Locked on a rewind. After the restart the calls are still there. Targets stay easy to tap at larger text. Your calls lists the race; Clear my calls empties it.",
      wrong: "Write which call, what you picked and what the pad showed. " + SHOT
    },

    // ---------------- Beta 4 ----------------

    "b4-sim-close": {
      before: NEED,
      steps: single().concat([
        "Let it play for 10 seconds.",
        CLOSE_PLAYER
      ], single("qualifying session (the one named Qualifying)"), [
        "Tap **Map**, then tap a car's dot on the map: that car's onboard starts playing.",
        "Wait 10 seconds.",
        CLOSE_PLAYER
      ]),
      expect: "Both closes go back to the app's screens without a crash.",
      wrong: "If closing crashed, write 'crash on close' and which close (first or second). " + LOG + " The CHANGELOG names the suspect line for Claude."
    },

    "b4-sim-radio": {
      before: NEED,
      steps: [
        GEAR,
        "In **Track map**, check **Show the whole race** is **off**. In **Team radio**, check **Transcripts** and **Play radio as it happens** are on. " + DONE
      ].concat(single(), toLap(17), [
        "Tap **Radio** (top right). The Radio panel opens with chips **All**, **My driver** and a driver menu.",
        "Let it play to lap 23 (about 8 minutes). Watch new clips appear only as the picture reaches them, under a **Lap** heading.",
        "Tap a clip to play it: the race's sound goes quiet while it plays and comes back at its end.",
        "Tap a clip and tap it again while it plays: the sound comes back at once.",
        "Set the speed (the **1×** button at the bottom) to **2×** and play a clip, then set it back to **1×**.",
        "Drag back past a playing clip, and close the player during another: the sound comes back each time.",
        "Open the race again. In Settings › Track map, turn **Show the whole race** on (with the video in picture in picture). Back in the player, open **Radio**, choose ANT in the driver menu and count ANT's clips. Turn **Show the whole race** off again afterwards."
      ]),
      expect: "Clips appear only as the picture reaches them, under their lap. A clip silences the feeds while it plays, at the feeds' speed, and the sound comes back at its end, on a second tap, on a rewind past it and on closing the player. With Show the whole race on, ANT has 8 clips over the race. Transcripts show only once the picture reaches the clip.",
      wrong: "Write the lap, the clip's driver and what was wrong (a clip early, the sound not back). " + SHOT
    },

    "s4-closed": {
      before: NEED + " On the simulator, opening the phone during a video is done through picture in picture: go to picture in picture, change Posture in Settings › Debug, then come back.",
      steps: fold("Closed").concat(multi(), toLap(18), [
        "Swipe up on the picture to go to the **Radio Scanner** page (the dots on the right edge show the page).",
        "Swipe left or right until the code at the top is **ANT**.",
        "Let it play through laps 19 to 22: ANT's clips play by themselves as the picture reaches them.",
        "Swipe up again to the **Gap Thermometer** page. Watch the gap and its colour as the cars close up or pull away.",
        "Drag back to lap 16 and let it play to lap 17: a card \"Yellow flag · Lap 17\" slides in at the top, with \"Unfold to see\".",
        PIP_OUT,
        BACK_TO_APP,
        GEAR + " In **Debug**, set **Posture** to **Book**. " + DONE,
        RESTORE,
        "Look for the chip \"Rewound to Yellow flag · Lap 17 — Back to where you were\" and tap it."
      ]),
      expect: "The Scanner plays ANT's clips on laps 19, 20 and 22 as the picture reaches them. The Thermometer's colour follows the gap. A yellow flag (laps 17 and 20) brings its card. Opening the phone makes every feed jump to 5 seconds before the flag, and Back to where you were returns to where you were.",
      wrong: "Write the lap and what was missing. If the jump didn't happen after coming back from picture in picture, write that too (the picture-in-picture route may not count as an unfold). " + SHOT
    },

    "s4-haptics": {
      before: NEED,
      steps: [
        GEAR,
        "In **Debug**, turn on **Show haptics on screen**.",
        "In **Track map**, turn on **Show the whole race** (so the red flags show under the scrubber). " + DONE
      ].concat(single(), toLap(16), [
        "Let it play to lap 17 and watch for a label \"Haptic: Yellow flag\".",
        "Drag the scrubber across lap 20's yellow (from lap 19 to lap 21) without letting it play. Watch for 5 seconds.",
        CLOSE_PLAYER
      ], single("qualifying session (the one named Qualifying)"), [
        "Drag to just before the first red bar under the scrubber and let it play into the red flag.",
        "Do the same for the second red bar.",
        "Turn **Show the whole race** and **Show haptics on screen** off afterwards."
      ]),
      expect: "Each yellow flag and each of the two qualifying red flags shows \"Haptic: …\" (for example Haptic: Yellow flag, Haptic: Red flag) as the picture reaches it. Nothing shows when you scrub across one, nor in the 2 seconds after letting go.",
      wrong: "Write the lap or red flag, and whether the label came late, twice or on a scrub. " + SHOT
    },

    "s4-book": {
      before: NEED,
      steps: [
        GEAR,
        "In **Team radio**, turn on **Hinge mixer**.",
        "In **Debug**, turn on **Simulate fold**, set **Posture** to **Book**, and drag **Hinge angle** to **70°**. " + DONE
      ].concat(multi(), [
        "Tap **Switch layout** until the right screen shows the logbook (headings Radio, Laps, Stops, Race control under a header with the driver's code, P and tyres).",
        "In the logbook header, tap the car marked **Ahead** (▲) or the one marked **Behind** (▼): both screens switch to that car.",
        "Tap **Switch layout** until each screen shows an onboard with a strip under it reading \"Left ear · …\" and \"Right ear · …\" (Ear-Matched Rivals).",
        "Tap a strip's header and pick another driver from the running order.",
        "Look for the mixer bar \"Commentary ◀━━●━━▶ Radio\" (or \"No radio to mix yet\"). Note where the ● sits at 70°.",
        PIP_OUT,
        BACK_TO_APP,
        GEAR + " In **Debug**, drag **Hinge angle** to **160°**. " + DONE,
        RESTORE + " Note where the ● sits now.",
        "Gap Thermometer: close the player, set **Posture** to **Closed**, open the race in multiview, swipe up twice to the Gap page. Press and hold the page, pick a car that never ran (one with no laps, if the race has one) and another car, tap **Done**, then swipe left and right.",
        "Optional: with headphones plugged into the Mac, play a clip in Rivals: it should come from one side. Without headphones, centred.",
        "Turn **Hinge mixer** off afterwards."
      ]),
      expect: "Both book layouts show. The logbook follows a tap on the car ahead or behind. Rivals' header lets you pick a driver. The mixer bar moves between 70° and 160°: more radio when folded more, more commentary when opened. The Gap page with a car that never ran shows a line (for example \"… is out — swipe for another pair\") and swipes on without trouble. With headphones, each rival's clip pans to its ear.",
      wrong: "Write the layout or angle and what was wrong. " + SHOT
    }
  });
})();
