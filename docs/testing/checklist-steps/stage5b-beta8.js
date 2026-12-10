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

  // Watch together needs two iPhones, each with its own Apple ID and the app signed in to its own
  // F1 TV account, on a FaceTime call with each other. "Your phone" is the Duo; "the friend's
  // phone" is the other one (any iPhone with this build). Every SharePlay row starts the same way.
  var CALL = [
    "On your phone, start a FaceTime **video or audio** call with the friend, and have them answer. Keep the call going for the whole row (you can leave the FaceTime screen: it shrinks to a small window or a green pill).",
  ];

  var FRIEND =
    "The friend's phone: an iPhone with this build installed, signed in to the friend's own F1 TV Premium account, with **Watch together** on in its Settings › New in beta 8.";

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

    // ===== B8-TV TV and Duo =====

    "s8-tv-chip": {
      before:
        "The simulator (or the phone) with the app running and signed in to F1 TV with a Premium account. No TV needed for this row.",
      steps: [].concat(setSwitch("TV and Duo", true), OPEN_RACE_MV, [
        CONTROLS,
        "Look along the buttons at the top for **AirPlay** (a screen with a triangle). If the buttons don't all fit, swipe the row of buttons sideways to see the rest.",
        "Tap **AirPlay**.",
        "Close the list that opened (tap outside it, or swipe it down).",
      ]),
      expect:
        "The top bar has a button **AirPlay** with its name, like the other buttons, its icon white. Tapping anywhere on it opens the iPhone's own AirPlay list (in the simulator the list may be empty or say no devices). Nothing else changes in the multiview.",
      wrong: wrong("Say whether the button was missing, or whether tapping it did nothing."),
    },

    "s8-tv-main": {
      before:
        "On the phone, with an AirPlay TV (or an Apple TV) on the same Wi-Fi and switched on, the app signed in to F1 TV with a Premium account. The simulator can't play to a TV.",
      steps: [].concat(
        setSwitch("TV and Duo", true),
        OPEN_RACE_MV,
        [
          MAIN_TILE,
          CONTROLS,
          "Tap a smaller tile's speaker button (top right of that tile), so the sound is on a tile that is not the main one. Its tile now shows a red **SOUND**.",
          "Tap **AirPlay** in the top bar and choose your TV in the list.",
          "Wait 10 seconds. Look at the TV, then at the phone's main tile, the other tiles, and listen.",
          CONTROLS,
          "Tap a smaller tile once (it swaps into the main spot). Wait 10 seconds. Look at the TV and the phone again.",
          "Tap a smaller tile's speaker button. Listen to the TV and the phone for 5 seconds, then tap the main tile's speaker button.",
          "Tap **Map** in the top bar, then close it. Open and close **Radio** the same way.",
          "Tap **Switch layout** until a tower (list of cars) and a map show beside the video. The TV keeps the main feed. For 30 seconds, compare the tower's top line (**Lap** and two numbers) and its order with the lap and the cars on the TV.",
          CONTROLS,
          "Drag the scrubber back about 2 minutes and let go. Compare the tower with the TV again for 30 seconds.",
          "Tap **Switch layout** until the tiles show again. Tap **Radio** and play a team radio clip if one is offered. Listen to where it plays, then close Radio.",
          "Tap **AirPlay** and choose **iPhone** (or the phone's name) in the list. Wait 10 seconds.",
          "Tap **Close**. Tap **Race Weekend** and open a session that is live now if there is one (if nothing is live, skip the next two steps). Tap **Watch multiview** and wait for the feeds. " +
            CONTROLS,
          "Tap **AirPlay** and choose your TV. Wait 20 seconds and look at the TV.",
          "Tap **AirPlay** and choose **iPhone** again.",
        ],
        [
          "Last part, with Watch This Corner. Tap **Close**. Open Settings again (Paddock, then the gear), scroll down to the section **Experiments** (just above **Debug**) and turn on **Watch This Corner** (green). Tap **Done**.",
        ],
        OPEN_RACE_MV,
        [
          CONTROLS,
          "Tap **Feeds** (top right of the multiview). Tap the slot **2**, then a driver's feed under **This session's feeds** (a feed named after a driver is an onboard). Do the same for slot **3** with another driver. Tap **Done**.",
          "Tap **AirPlay** and choose your TV. Wait until the TV plays the main feed.",
          "Tap **Watch This Corner** in the top bar, then **Turn 1**. Watch the phone's main tile and the TV for 3 minutes (about two laps).",
          "Tap **AirPlay** and choose **iPhone**. Watch the main tile for 3 more minutes, then tap **Stop** on the Watch This Corner chip.",
          "Tap **Close**. Open Settings and turn **Watch This Corner** off again (grey). Tap **Done**.",
        ],
      ),
      expect:
        "With the TV chosen, the TV plays the main feed with its sound, and the phone's main tile turns black with a red AirPlay icon, **On your TV** and the feed's name. The **SOUND** badge moves to the main tile (the TV is heard; the phone's other tiles stay silent and keep playing in step). The **AirPlay** icon turns red. After the swap the TV changes to the new main feed (its sound with it), that tile shows **On your TV**, and the tile that left the main spot shows its picture on the phone again. Map and Radio work on the phone as usual. With the tower showing, its lap and order stay with the TV's picture all the time, and after the seek too: it never shows a lap or a pass before the TV does. With the sound on a smaller tile, only that tile's sound is heard (note whether from the phone or the TV), and the main feed's sound is not heard anywhere; back on the main tile, the TV plays the main feed's sound again. A radio clip is heard (note whether on the TV or the phone) and the feed's sound comes back after it. Back to iPhone, the main tile shows its picture again, the AirPlay icon is white, and the multiview keeps playing. A live session's main feed plays on the TV the same way (protected live pictures may show black on some TVs: say so if it does). With Watch This Corner running while the TV plays the main feed, there are no cuts: the main tile keeps **On your TV**, the TV keeps the same feed without re-buffering, and the sound stays where it was (the chip may wait for a car the whole time). Back on **iPhone**, the cuts start: the main tile becomes each onboard as its car reaches Turn 1.",
      wrong: wrong(
        "Say what the TV showed (which feed, or nothing), whether the multiview paused by itself at any point, and where the sound came from. If the tower ran ahead of the TV (a lap or a pass before the TV showed it), say by how much and whether it was before or after the seek. If the multiview was opened with the TV already chosen (not this row's order), say so: the timing then has no date to keep and may run ahead. Say whether the TV kept its sound with the sound on a smaller tile, where the radio clip was heard, and what the TV showed for the live session (picture, black, or an error). If Watch This Corner cut while the TV had the main feed, say how often and what the TV and the sound did at each cut.",
        true,
      ),
    },

    "s8-tv-player": {
      before: "On the phone, with the same AirPlay TV as s8-tv-main.",
      steps: [].concat(setSwitch("TV and Duo", true), TO_RACE, [
        "On the race's page, tap the first feed in the list of feeds (not **Watch multiview**). The race plays full screen in the single player.",
        "If the buttons have gone, tap the picture once. Tap the AirPlay button (a screen with a triangle, top right) and choose your TV.",
        "Wait 10 seconds, then choose **iPhone** again the same way.",
      ]),
      expect:
        "The single player plays to the TV and back exactly as in beta 7 (it has its own AirPlay button, unchanged by this build).",
      wrong: wrong("Say what the TV and the phone showed.", true),
    },

    "s8-tv-off": {
      before: "On the phone, with the same AirPlay TV as s8-tv-main.",
      steps: [].concat(
        setSwitch("TV and Duo", false),
        OPEN_RACE_MV,
        [
          CONTROLS,
          "Look along the top bar for **AirPlay** (swipe the row of buttons sideways if they don't all fit).",
          "Open Control Centre (swipe down from the top right corner), long-press the music box or tap the screen-mirroring or AirPlay control, and choose your TV if it offers it. Wait 10 seconds and look at the TV and the phone's tiles.",
          "Choose **iPhone** again and close Control Centre.",
        ],
        setSwitch("TV and Duo", true),
      ),
      expect:
        "With **TV and Duo** off there is no **AirPlay** button in the multiview's top bar and no tile ever reads **On your TV**: the multiview behaves as in beta 7 (whatever iOS sends to the TV from Control Centre, the app does nothing special). The last steps turn the switch back on.",
      wrong: wrong("Say where you saw the AirPlay button or the note.", true),
    },

    // ===== B8-SP Watch together =====

    "s8-sp-button": {
      before:
        "Your phone with the app signed in to F1 TV Premium. You need someone to FaceTime with (any iPhone; they don't need the app for this row).",
      steps: [].concat(
        setSwitch("Watch together", true),
        TO_RACE,
        [
          "With **no** call going, tap the first feed in the list of feeds. If the buttons have gone, tap the picture once. Look along the top bar for a round button with the SharePlay icon (two people with waves).",
          "Tap **Close**.",
        ],
        CALL,
        [
          "Back in the app, on the race's page, tap the first feed again. Look at the top bar (tap the picture once if the buttons have gone).",
          "Tap **Close**, then **Watch multiview**. Wait for the feeds. " + CONTROLS,
          "Look along the top bar for **Watch together** (swipe the row of buttons sideways if they don't all fit).",
          "Tap **Close**. Tap **Race Weekend** and open a session that is live now if there is one (skip this step if nothing is live). Look at the top bar.",
          "Tap **Close**. Go back to the São Paulo weekend's page (Archive, 2026, São Paulo Grand Prix). Under **Highlights and shows**, tap a video. Tap the picture once and look at the top bar.",
          "End the call.",
        ],
      ),
      expect:
        "Without a call there is no SharePlay button. On the call, the single player shows a round SharePlay button in its top bar, and the multiview a **Watch together** button with its name. A live session shows neither, nor does a highlights video or a show (watch together is for a session's replay). After the call ends, the button goes within a couple of seconds.",
      wrong: wrong("Say where the button showed or was missing.", true),
    },

    "s8-sp-player": {
      before:
        "Your phone (the Duo) and the friend's phone. " +
        FRIEND +
        " Compare the two phones by the race, not by the scrubbers' times: each feed counts its own time from its own start, so two feeds at the same moment can show different times. Open **Map** or the timing tower on both phones and compare the lap, or watch for the same moment on screen (a car crossing the line).",
      steps: [].concat(setSwitch("Watch together", true), CALL, TO_RACE, [
        "On the race's page, tap the first feed in the list of feeds. The race plays in the single player. Drag the scrubber to about 20 minutes in.",
        "If the buttons have gone, tap the picture once. Tap the round SharePlay button in the top bar.",
        "If iOS asks whether to share with the call, choose to share (**SharePlay**).",
        "On the friend's phone: tap the SharePlay notice that appears (or **Open** in the FaceTime controls) to join. Wait up to 20 seconds.",
        "Compare both phones: the same moment of the race?",
        "On your phone, tap pause. Wait 5 seconds. On the friend's phone, tap play.",
        "On the friend's phone, drag the scrubber back about 5 minutes and let go.",
        "On your phone, choose the speed **1.5×** (the speed button right of the scrubber's controls). Then **1×** again.",
        "On your phone, tap a car on the map (**Map**, then a car's dot) to switch to its onboard, if the race has onboards. Watch both phones for 20 seconds.",
        "On the friend's phone, tap pause, then play. Watch your phone.",
        "On your phone, tap the SharePlay button (now red) and tap **Stop watching together**.",
        "On your phone, pause. Look at the friend's phone.",
        "End the call. Close the player on both phones.",
      ]),
      expect:
        "The friend's phone opens the same race in its single player by itself and jumps to your moment (within about a second). Pause, play, the seek back and the speed change on either phone happen on both. Each phone plays from its own F1 TV account. After tap-a-car, your phone shows the onboard at the same moment as the friend's main feed (its scrubber time may differ), the friend's phone doesn't pause or jump, and the friend's pause and play still reach your onboard. While together the SharePlay button is red, and its menu reads **Watching with 1 other**. After **Stop watching together**, your pause no longer pauses the friend.",
      wrong: wrong(
        "Say which phone did what, how far apart the two pictures were (in seconds of the race), and any message either phone showed.",
        true,
      ),
    },

    "s8-sp-multiview": {
      before:
        "Your phone (the Duo) and the friend's phone. " +
        FRIEND +
        " Before you start, on the friend's phone, open any race's multiview once and use **Feeds** to put a driver's onboard in the slot **Main** and other feeds in the other slots, so the two phones' main feeds differ. Compare the phones by the race (the lap in the tower or on the map, a car crossing the line), not by the scrubbers' times, which differ between feeds.",
      steps: [].concat(setSwitch("Watch together", true), CALL, OPEN_RACE_MV, [
        CONTROLS,
        "Drag the scrubber to about 30 minutes in. Tap **Watch together** in the top bar (swipe the row sideways if needed). If iOS asks, choose to share (**SharePlay**).",
        "On the friend's phone: join from the SharePlay notice (or **Open** in the FaceTime controls). Wait up to 30 seconds for its multiview's feeds.",
        "Compare the two phones: the feeds in each slot, and the moment of the race (the lap in the tower or on **Map**).",
        "On the friend's phone, pause. Then on your phone, play.",
        "On your phone, drag the scrubber forward about 5 minutes and let go. Compare the moment on both phones again, and watch both phones' smaller tiles for 10 seconds.",
        "On the friend's phone, choose speed **1.5×**, then **1×**.",
        "On your phone, tap a smaller tile to swap it into the main spot. Watch both phones for 20 seconds.",
        "On your phone, swipe up from the bottom edge to go to the FaceTime call (or the Home Screen) while the friend's phone keeps playing. After 10 seconds, come back to the app.",
        "On your phone, tap **Together** in the top bar and then **Stop watching together**. Pause on your phone and look at the friend's.",
        "End the call. Close the multiview on both phones.",
      ]),
      expect:
        "The friend's phone opens the same race's multiview by itself, with the friend's own feeds in the slots (its onboard stays main, not your main feed), and lands at your moment of the race: the same lap, within about a second, even though the main feeds differ. Pause, play, the seek and the speed from either phone happen on both, and both stay at the same moment; on each phone the smaller tiles follow its main feed as usual. The swap changes nothing on the friend's phone. Back from FaceTime, your multiview plays on by itself at the friend's moment (within a few seconds), without a tap. **Together** is lit while watching together and its menu reads **Watching with 1 other**. After **Stop watching together**, your pause no longer pauses the friend.",
      wrong: wrong(
        "Say which phone did what, how far apart the two phones were in the race (in seconds, or the laps shown), and whether any phone jumped to the start or paused by itself.",
        true,
      ),
    },

    "s8-sp-access": {
      before:
        "Your phone (the Duo) and the friend's phone with this build. On the friend's phone, sign out of F1 TV first (Settings, section **Account**, **Sign out**), or use an account without Premium.",
      steps: [].concat(setSwitch("Watch together", true), CALL, OPEN_RACE_MV, [
        CONTROLS,
        "Tap **Watch together** in the top bar. If iOS asks, choose to share (**SharePlay**).",
        "On the friend's phone: join from the SharePlay notice (or **Open** in the FaceTime controls). Look at the friend's screen for 10 seconds.",
        "On your phone, pause and play once.",
        "End the call. On the friend's phone, sign in to F1 TV again.",
      ]),
      expect:
        "The friend's phone opens the app and shows **This needs your own F1 TV Premium**; it plays nothing. Your multiview carries on as normal, and your pause and play work on your phone.",
      wrong: wrong("Say what the friend's phone showed.", true),
    },

    "s8-sp-off": {
      before: "Your phone (the Duo) and the friend's phone. " + FRIEND,
      steps: [].concat(
        setSwitch("Watch together", false),
        CALL,
        TO_RACE,
        [
          "On the race's page, tap the first feed. Tap the picture once and look at the top bar.",
          "Tap **Close**, then **Watch multiview**, wait for the feeds, and look along the top bar.",
          "On the friend's phone: open the same race's single player and tap its SharePlay button (it shows on the friend's phone, where the switch is on). If iOS asks, choose **SharePlay**.",
          "On your phone, look for 20 seconds at what the app does.",
          "End the call.",
        ],
        setSwitch("Watch together", true),
      ),
      expect:
        "With **Watch together** off on your phone, neither player shows a SharePlay or **Watch together** button, and the friend's shared race doesn't open or move anything in your app (iOS may still show its own SharePlay notice). Your app behaves as in beta 7. The last steps turn the switch back on.",
      wrong: wrong("Say what your phone showed or did.", true),
    },
  });
})();
