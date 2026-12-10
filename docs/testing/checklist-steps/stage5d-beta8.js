// Stage 5d, on the phone and the Apple Watch, Beta 8's Apple Watch flags (B8-WCH): step-by-step instructions, keyed by the checklist row id.
// Everything here runs on the real iPhone Duo (Settings › Debug › Simulate fold OFF) with the owner's Apple Watch paired to it.
(function () {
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

  var SHOT =
    "A photo of the watch (taken with another phone) or a screenshot of the iPhone helps. On the watch, a screenshot is the side button and the Digital Crown pressed together, if screenshots are on in the Watch app on the iPhone (My Watch › General › Enable Screenshots).";

  function wrong(extra) {
    return (
      "Write in the note what you did (which step) and what you saw instead. " +
      SHOT +
      (extra ? " " + extra : "")
    );
  }

  var BEFORE =
    "You need the iPhone Duo with Apex DuoView installed with the watch app (`bash scripts/install-on-duo.sh --watch`, row **s8-watch-install**) and signed in to F1 TV, and your Apple Watch paired with it, on your wrist and unlocked. Do the row **s8-watch-install** first. The watch only hears the phone while Apex DuoView is open on the watch's screen: with the app closed, or the watch showing its clock, flags are not sent (this is how Apple Watch apps work).";

  var OPEN_SETTINGS = [
    "Open the Apex DuoView app on the Duo.",
    "If a video is playing, close it: show its buttons (in a single video, tap the picture once; in the multiview, tap the small **•••** at the top edge), then tap the **X** at the top left.",
    "Tap **Settings** (the gear, top right).",
  ];
  var TO_BETA8 =
    "In Settings, scroll down to the section **New in beta 8** (above **Experiments**). Find the row **Apple Watch flags**.";
  var DONE = "Tap **Done** (top right) to close Settings.";
  var OPEN_WATCH_APP = [
    "On the watch, press the Digital Crown once to see your apps, and tap **Apex DuoView** (the same red icon as on the iPhone).",
    "Keep the watch app on screen for the rest of the row: raise your wrist to look at it, and if the watch goes back to its clock, open the app again.",
  ];
  var SP_REPLAY = [
    "On the iPhone, tap **Archive** in the app's tab bar.",
    "Scroll down to **Seasons** and tap **2026**.",
    "Tap the São Paulo weekend (its name has São Paulo in it).",
    "In the **Sessions** row, tap the **Race** tile.",
  ];
  var SINGLE =
    "On the race's page, tap the first feed in the list under **Watch multiview** (the main broadcast). It plays full screen.";
  var MULTI = "On the race's page, tap **Watch multiview**. Wait until the pictures move.";
  var LAP16 =
    "Move the video to just before lap 17: drag the scrubber at the bottom (tap the picture once to show it) and let go, until the tower reads **Lap 16**, near its end (if the tower isn't showing, tap **Map** at the top right to show the map and the tower). Let it play. São Paulo 2026 has a yellow flag on lap 17 and another on lap 20.";

  Object.assign(window.STEPS, {
    // ===== B8-WCH Apple Watch flags =====

    "s8-watch-install": {
      before:
        "You need a Mac with Xcode, the iPhone Duo plugged into it (as for `scripts/install-on-duo.sh`), and your Apple Watch paired with the Duo, on your wrist and unlocked. The watch app is only in a build made with `--watch`; a build without it works as before.",
      steps: [
        "On the Mac, open Xcode › **Settings** › **Components** and install **watchOS 27** (click **Get** next to it and wait). Only needed once; without it the `--watch` build stops and says so.",
        "On the watch, open **Settings** › **Privacy & Security** › **Developer Mode** and turn it on (the watch restarts). Only needed once.",
        "On the Mac, in the project's folder, run `bash scripts/install-on-duo.sh --watch`. It builds the iPhone app with the watch app inside, installs it on the Duo and opens it. (A plain `bash scripts/install-on-duo.sh` installs the iPhone app without the watch app.)",
        "If it stops with lines about signing that name the watch: open **DuoApp.xcodeproj** in Xcode, choose the **DuoWatch** scheme and your watch as the destination, run it once (the ▶ button), then run `bash scripts/install-on-duo.sh --watch` again.",
        "On the iPhone, open the **Watch** app (Apple's, not Apex DuoView). Tap **My Watch**, scroll down to **Available Apps** (or **Installed on Apple Watch**), find **Apex DuoView** and tap **Install** if it isn't installed yet. Wait until it says it is installed.",
        "On the watch, set it to stay in the app: open **Settings** › **General** › **Return to Clock**, tap **Apex DuoView** and choose **After 1 hour**.",
      ].concat(OPEN_SETTINGS, [
        TO_BETA8,
        "Read the lines under the switch. Then open **Apex DuoView** on the watch (press the Digital Crown, tap its icon) and look at it.",
        DONE,
      ]),
      expect:
        'The switch **Apple Watch flags** is on (green), with "A tap on your wrist for flags and the safety car, timed to the picture." under it and, in white, "Keep Apex DuoView open on your watch while you watch: flags reach it only then." (Before the watch app is installed that line reads "Install Apex DuoView on your watch from the Watch app on this iPhone."; with no watch paired, "No Apple Watch is paired with this iPhone."; in a build made without `--watch`, "This build has no watch app. Install watchOS 27 in Xcode › Settings › Components, then build with scripts/install-on-duo.sh --watch.") The watch app opens on **Nothing playing** and "Play a session on your iPhone. Flags show here when the picture reaches them.", and below it **Your driver** with two switches, **Pit stops** and **Fastest laps**, both on.',
      wrong: wrong(
        "If the script stopped, copy the lines it printed. If the watch app never appeared under Available Apps in the Watch app, say so: the watch app's link to the iPhone app (its companion ID) may be wrong. If the white line says something else, write it down.",
      ),
    },

    "s8-watch-status": {
      before: BEFORE,
      steps: S(
        OPEN_WATCH_APP,
        SP_REPLAY,
        [SINGLE],
        [
          "Look at the watch while the race plays.",
          "Pause the video on the iPhone (tap the picture once, then the pause button). Look at the watch.",
          "Play again. Then close the video (the **X** at the top left). Look at the watch.",
        ],
      ),
      expect:
        "While the race plays the watch shows the Grand Prix's name (small, grey, for example **São Paulo Grand Prix**), **Race**, and the lap the picture is on (for example **Lap 3/71**), the same lap as the iPhone's timing, going up as the picture reaches the next lap, never ahead of it. Paused, the lap stays and **Paused** shows under it. After you close the video it goes back to **Nothing playing**.",
      wrong: wrong(
        "Write down the lap the watch showed and the lap the iPhone's timing showed at the same moment.",
      ),
    },

    "s8-watch-flag": {
      before: BEFORE,
      steps: S(
        OPEN_WATCH_APP,
        SP_REPLAY,
        [SINGLE, LAP16],
        [
          "Watch the iPhone's picture and feel the watch. When the yellow flag comes in the picture (the timing's map shows yellow sectors), look at the watch at once.",
          "Count how long the watch shows it.",
        ],
      ),
      expect:
        "When the picture shows the yellow flag (not before), the watch taps your wrist (one short click) and fills its screen yellow with **YELLOW** (or **DOUBLE YELLOW** if a sector already shows a double yellow as the track goes yellow; a double yellow shown later, while the track is already yellow, brings no second screen in this build), **Yellow flag** under it and the lap (**Lap 17**). After about 5 seconds it goes back to the race and lap screen. When the track clears, the watch shows a green screen, **GREEN**, **Track clear**, with a different tap. A safety car, virtual safety car, red flag or the chequered flag, if the picture reaches one, each show their own colour and word with their own tap.",
      wrong: wrong(
        "Say whether the watch came before the picture showed the flag, after it (and about how many seconds), or not at all.",
      ),
    },

    "s8-watch-seek": {
      before: BEFORE,
      steps: S(
        OPEN_WATCH_APP,
        SP_REPLAY,
        [SINGLE, LAP16],
        [
          "As soon as the watch shows **YELLOW**, drag the scrubber back on the iPhone to lap 15. Look at the watch at once.",
          "Let it play for a minute without reaching lap 17 again, and watch the watch.",
          "Drag the scrubber forward past lap 20 (past both yellows), and watch the watch for 10 seconds.",
        ],
      ),
      expect:
        "The yellow screen goes the moment you drag back (well within a second), and the lap on the watch goes back to **Lap 15**. Nothing yellow comes while the picture plays lap 15 and 16. Jumping forward past both yellows shows no flag either (the watch only shows a flag the picture plays through), and the lap jumps to where the picture is.",
      wrong: wrong("Say which flag the watch showed and where the picture was at that moment."),
    },

    "s8-watch-driver": {
      before:
        BEFORE +
        " This row needs **My driver** set on the iPhone: Settings › **Multiview** › **My driver** (pick a driver who pits in the race, for example the race winner).",
      steps: S(
        OPEN_WATCH_APP,
        [
          "On the watch, scroll down below the race to **Your driver**. Check that **Pit stops** and **Fastest laps** are both on (green).",
        ],
        SP_REPLAY,
        [
          MULTI,
          "Move the video to a minute before your driver's first pit stop (the scrubber's marks show the pit stops; or use the timing's tower, where **PIT** shows next to the driver).",
          "Let it play until your driver enters the pit lane. Look at the watch.",
          "On the watch, turn **Pit stops** off. Drag back to a minute before the same pit stop and play through it again.",
          "Turn **Pit stops** back on.",
        ],
      ),
      expect:
        "When the picture shows your driver entering the pit lane, the watch taps and fills white with your driver's three letters (for example **VER**), **PIT STOP**, **Your driver pits** and the lap. With **Pit stops** off, the same pit stop brings nothing. If your driver sets the race's fastest lap while you watch, the watch shows a purple **FASTEST LAP** screen with their letters (only with **Fastest laps** on). Another driver's pit stop never shows.",
      wrong: wrong("Say which driver was set as My driver, and the lap of the pit stop."),
    },

    "s8-watch-off": {
      before: BEFORE,
      steps: S(
        OPEN_WATCH_APP,
        SP_REPLAY,
        [SINGLE, "Check the watch shows the race and its lap."],
        ["Close the video (the **X** at the top left)."],
        OPEN_SETTINGS.slice(2),
        [TO_BETA8, "Turn **Apple Watch flags** off (grey).", DONE],
        SP_REPLAY,
        [
          SINGLE,
          LAP16,
          "Watch the watch through lap 17.",
          "Turn the switch back on afterwards (Settings › New in beta 8 › Apple Watch flags).",
        ],
      ),
      expect:
        "With the switch off the watch stays on **Nothing playing**: no race, no lap, no yellow and no tap, while the iPhone plays the race as before (its own haptics and the Island still work as in beta 7). Back on, the watch shows the race and lap again the next time a video plays.",
      wrong: wrong("Say what the watch showed while the switch was off."),
    },
  });
})();
