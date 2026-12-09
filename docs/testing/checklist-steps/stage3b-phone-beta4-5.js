// Stage 3b, on the phone (the real Duo), Beta 5 and Beta 4: step-by-step instructions, keyed by the checklist row id.
// Wrapped in a function so the shared step lists below don't clash with the other steps files.
(function () {
  // The phone and the account every row here needs.
  var PHONE =
    "The real iPhone Duo with this beta installed, signed in to an F1 TV account with Premium (multiview). In the app's Settings \u203a Debug, **Simulate fold** must be OFF (the switch grey).";

  // Open the S\u00e3o Paulo race replay in multiview, from the phone unlocked.
  var OPEN_MV = [
    "Unlock the phone and open it fully, so both halves lie flat side by side like one big screen.",
    "Tap the **Apex DuoView** icon to open the app.",
    "Tap **Archive** in the bar along the bottom of the screen.",
    "Under **Seasons**, tap **2026**.",
    "Tap **S\u00e3o Paulo Grand Prix**.",
    "Under **Sessions**, tap the race itself (the session tile for the Grand Prix race, not a practice, qualifying or sprint).",
    "Tap the red **Watch multiview** button. Wait about 10 seconds until the videos play.",
  ];

  // The same, but the single-feed player (one video, the app's own controls).
  var OPEN_SINGLE = [
    "Unlock the phone and open it fully, so both halves lie flat side by side like one big screen.",
    "Tap the **Apex DuoView** icon to open the app.",
    "Tap **Archive** in the bar along the bottom of the screen.",
    "Under **Seasons**, tap **2026**.",
    "Tap **S\u00e3o Paulo Grand Prix**.",
    "Under **Sessions**, tap the race itself (the session tile for the Grand Prix race, not a practice, qualifying or sprint).",
    "Below the red **Watch multiview** button is a list of feeds. Tap the first one in that list (the main race feed, with a \u25b6 in front of it). Wait about 10 seconds until the video plays.",
  ];

  // Open Settings from any of the app's main screens (not from inside a video).
  var SETTINGS =
    "If a video is open, tap the \u2715 at the top left of it to close it (tap the picture once first if you can't see any buttons). Then tap the gear icon at the top right of the screen: **Settings** opens.";

  // Unlock and open the app (the first two steps of OPEN_MV).
  var START = [
    "Unlock the phone and open it fully, so both halves lie flat side by side like one big screen.",
    "Tap the **Apex DuoView** icon to open the app.",
  ];

  // Pick Antonelli (ANT, car 12) as your driver.
  var MY_DRIVER = [
    SETTINGS,
    "Under **Multiview**, tap **My driver**.",
    "Tap the row for Antonelli. The list closes by itself and **My driver** now shows Antonelli.",
    "Tap **Done** (top right) to close Settings.",
  ];

  // Find a lap in a replay: the tower's top line.
  var SHOW_LAP =
    'Tap the picture once so the buttons show, then tap **Map** in the bar along the top. A map and a timing list (the tower) appear; the first line of the tower says the lap, for example "Lap 15/71".';
  function goToLap(n) {
    return (
      "Go to Lap " +
      n +
      ": drag the dot on the long bar along the bottom of the screen (the scrubber) a little to the right and let go (the video only jumps when you let go). Wait 2 seconds and read the tower's top line. Repeat, dragging right or left, until it says **Lap " +
      n +
      "** (or one lap before it)."
    );
  }

  // The poses, in plain words.
  var BOOK =
    "Hold the phone upright (tall, not sideways) and fold it half-way, so the fold runs straight down the middle from top to bottom and the two halves face you like the pages of an open book (about the angle of a book you are reading).";
  var LAPTOP =
    "Turn the phone sideways, then fold it half-way so the fold runs left to right: lay the bottom half flat on a table and let the top half stand up, like a small laptop.";
  var CLOSE = "Fold the phone shut, screens inside, so you are looking at the small outer screen.";
  var FLAT = "Open the phone fully, so both halves lie flat side by side like one big screen.";

  var SCREENSHOT =
    "To take a screenshot, press the side button and the volume-up button at the same time.";
  var RECORD =
    "To record the screen, swipe down from the top right corner to open Control Centre and tap the record button (a filled circle inside a ring); tap the red bar at the top to stop.";

  Object.assign(window.STEPS, {
    // ------------------------------------------------------------------ Beta 5

    "p5-jitter": {
      before:
        PHONE +
        " Settings \u203a Mirror Lap \u203a **Gap on the hinge** must be ON (it is on unless someone turned it off).",
      steps: OPEN_MV.concat([
        BOOK,
        'Tap the picture once so the buttons show. Tap **Switch layout** (the two circling arrows) in the top bar. Keep tapping it, one tap at a time, until you see one onboard (in-car) video on each half and a coloured strip running down the fold between them, with a small number like "+0.84" at its top. Under the right-hand video there is a two-part switch, **Racing** | **Lap against lap**, and a button **Pick two cars**.',
        'If a line says "Mirror Lap needs two onboards and timing \u2014 not available for this race", stop and write that down.',
        "Make sure **Racing** is selected. Tap **Pick two cars**.",
        "In the list, tap **#16** (Leclerc) and **#41** so both have a tick, then tap **Done** (top right).",
        SHOW_LAP + " Then tap **Map** again to hide it.",
        goToLap(2) + " Tap the \u25b6 play button at the bottom if the video is paused.",
        "Watch the two onboards for 2 minutes at normal speed. Look at the one that is held back to stay level with the other: does it move smoothly, or does it stutter or jump?",
        "Tap the speed button at the bottom (it says **1\u00d7**) and choose **2\u00d7**. Watch the same thing for 1 more minute.",
        "Tap the speed button again and choose **1\u00d7**.",
        "Look at the coloured strip in the fold: can you read the number at its top, and see its colour (blue, amber or red), or does the crease hide it? Look straight on and from a slight angle.",
        "Check that both onboards are moving at the same time (both pictures changing), not one frozen while the other plays.",
      ]),
      expect:
        'Both onboards play at the same time, and each time one car turns into a corner the other does too. The held-back onboard moves smoothly at 1\u00d7 (a tiny catch-up now and then is fine); at 2\u00d7 it may be a little rougher. The strip down the fold shows a colour and a number like "+0.84" that you can read in the crease.',
      wrong:
        'Write what you saw: which onboard stuttered, at 1\u00d7 or 2\u00d7, how often (for example "a jump every 5 seconds"), and whether the number in the fold was hidden or hard to read. Make a screen recording of the stutter if you can (' +
        RECORD +
        ") and a screenshot of the fold (" +
        SCREENSHOT +
        "). If one onboard stayed frozen, say which and for how long.",
    },

    "p5-crease": {
      before: PHONE,
      steps: OPEN_MV.concat([
        "Keep the phone fully open and flat. Tap the picture once so the buttons show.",
        "Tap **Switch layout** (the two circling arrows) in the top bar, one tap at a time, until the right half shows the Strategy Lab: a list titled **Stints** with one row per car, then **Pace** and **Pit now?** further down.",
        "Look closely at the fold line down the middle. The videos' right edge and the Lab's left edge sit very close to it. Can you still see the edge of the videos, and does every word in the Lab start clear of the crease?",
        "Tap 5 different car rows in **Stints**, one at a time. After each tap, check that **Pace** and **Pit now?** below now talk about the car you tapped.",
        'Now tap **Then and Now** in the top bar. A list titled "Races at \u2026" opens. Tap **Watch** on any race that has it.',
        "The Then and Now pane opens on the right half. Check its left edge against the crease the same way: does its content start clear of the fold?",
        BOOK,
        "Tap the picture once so the buttons show. Look at the buttons along the top and the bar along the bottom: they should stay on the left half and stop at the fold, never run across it.",
        "Tap the \u2715 on the Then and Now pane to close it.",
      ]),
      expect:
        "In flat, the crease covers only a sliver of the videos' edge and of the Lab's border; all the Lab's words and the pane's content start clear of it. Each of the 5 taps picks the car you tapped (Pace and Pit now? change to it). In book, the top and bottom controls end at the fold.",
      wrong:
        "Write which part the crease hides (videos, Lab text, pane) and take a screenshot (" +
        SCREENSHOT +
        "). For the rows, write how many of your 5 taps picked the wrong car, and whether the rows felt too small to hit. If a control crosses the fold in book, say which one.",
    },

    "p5-classic": {
      before:
        PHONE +
        " You need a second phone to call this one, and if you have one, an Apple TV or AirPlay speaker. Wired headphones help for the unplug check.",
      steps: OPEN_MV.concat([
        "Tap the picture once so the buttons show. Tap **Then and Now** in the top bar. Tap **Watch** on any race that has it. Wait until the old race (the classic) plays in the pane.",
        "In the pane, find the two speaker icons (one for the old race, one for today's). Tap the crossed-out speaker on the old race's side so it gets the sound; its speaker now shows sound waves.",
        "Picture in picture: swipe up from the bottom edge of the screen to go to the home screen. Watch what plays in the small window, then tap the app icon to come back.",
        "Background: swipe up to the home screen again, wait 10 seconds, come back.",
        "AirPlay (skip if you have none): swipe down from the top right corner for Control Centre, tap the AirPlay icon on the music tile and pick your Apple TV or speaker. Listen, then switch back to the iPhone.",
        "A call: give the old race the sound again, then have someone call this phone. Decline the call.",
        "The lock screen: give the old race the sound again. Press the side button to lock the phone, press it again to wake it, and tap pause then play on the lock screen's player. Unlock.",
        "Headphones out (skip if you have none): plug in headphones, give the old race the sound, then pull the headphones out.",
        "A session error cannot be forced: if one happens while the old race plays, note it.",
      ]),
      expect:
        "Picture in picture, the background, the call and pulling the headphones out: iOS pauses the old race, its pane shows it paused (\u25b6; one tap plays it again) and the sound goes back to today's race; picture in picture shows today's race with sound, never silent. AirPlay: the old race stays on the phone (only today's race goes to the TV or speaker). Lock screen: its player controls today's race only, not the old one. Nothing crashes. Each of these is to be recorded as it behaves.",
      wrong:
        'For each interruption that went differently, write which one and what you saw and heard (for example "after the call the old race kept playing silently" or "picture in picture played with no sound"). Take a screenshot of the pane afterwards (' +
        SCREENSHOT +
        ").",
    },

    "p5-laptop": {
      before:
        PHONE +
        " Charge the phone to 100% first. Settings \u203a Predictions \u203a **Predictions** must be ON. This row takes about an hour.",
      steps: [
        "Unlock the phone. On the home screen, open the iPhone's own Settings app (grey gears).",
        "Tap **General**, then **iPhone Storage**. Wait for the list to fill in.",
        "Find Apex DuoView in the list and write down the size it shows.",
        "Close every app: swipe up from the bottom edge and pause, then flick each app card up and away.",
        "Tap the **Apex DuoView** icon and count the seconds until the first screen with videos and rows shows. Write it down.",
      ]
        .concat(OPEN_MV.slice(2))
        .concat([
          LAPTOP,
          "Tap the picture once so the buttons show. Tap **Switch layout** (the two circling arrows) until the flat bottom half shows the Prediction Pad (a grid for your calls, titled **Predictions**) and the video stands on the upright top half.",
          "Check: the pad is on the half lying flat, the video on the half standing up, and the video is upright (not sideways or upside down).",
          "Write down the battery level (top right corner) and how warm the back of the phone feels (cool, warm, hot).",
          "Let the race play for 30 minutes with the pad on screen. Write down the battery level and warmth again.",
          "Tap **Switch layout** until the bottom half shows the Scrub Deck or Race Engineer, then tap **Strategy** in the top bar to open the Strategy Lab panel. Let it play another 30 minutes. Write down the battery level and warmth again.",
          "Open the race's **Then and Now** once (top bar) and note whether the list of old races takes more than 2 seconds to appear the first time.",
        ]),
      expect:
        "In laptop pose the pad lies on the flat half and the video stands upright on the top half. The app opens in a few seconds and the Then and Now list appears quickly. The battery and warmth readings are for the owner to judge: record them.",
      wrong:
        "Write the numbers: the app size, the seconds to open, the battery level and warmth at the start, at 30 minutes and at 60 minutes. If the pad or video was on the wrong half or sideways, say so and take a screenshot (" +
        SCREENSHOT +
        "). If the phone got hot or showed a temperature warning, write when.",
    },

    // ------------------------------------------------------------------ Beta 4: team radio

    "b4-r-clips": {
      before: PHONE + " Settings \u203a Track map \u203a **Show the whole race** must be OFF.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(15),
        "Tap **Radio** in the top bar. A panel opens with small buttons at its top: **All**, maybe **My driver**, and **Driver** with a small arrow.",
        "Tap **Driver** and choose **ANT** from the list.",
        'The panel should say "No radio from ANT yet." or show only clips from earlier laps. Write down the laps you see.',
        "Tap \u25b6 at the bottom to play if paused. Let the race play at normal speed up to Lap 23 (about 10 minutes), keeping an eye on the panel and the tower.",
        "Each time a clip appears, check the lap in the small header above it against the tower's lap.",
        "Now drag the scrubber back until the tower says Lap 18 and let go. Look at the panel.",
        "Play on to Lap 23 again.",
        "To count them: " + SETTINGS,
        "Under **Track map**, turn **Show the whole race** ON. Tap **Done**.",
        "Open the race in multiview again: tap **Archive**, **2026**, **S\u00e3o Paulo Grand Prix**, the race, **Watch multiview**.",
        "Tap **Radio**, tap **Driver**, choose **ANT**. Count the clips.",
        "Close the video, open Settings again, and turn **Show the whole race** OFF.",
      ]),
      expect:
        'A clip only shows once the picture has reached it, under a small header with its lap (for example "Lap 19"), never for a lap the tower hasn\'t reached yet. After dragging back to Lap 18, the clips from later laps disappear and come back as the picture reaches them again. With Show the whole race on, ANT has 8 clips over the race.',
      wrong:
        "Write the clip that came too early: its lap header and what the tower said at that moment, or how many clips ANT had if not 8. Take a screenshot showing the panel and the tower together (" +
        SCREENSHOT +
        ").",
    },

    "b4-r-play": {
      before: PHONE + " Settings \u203a Track map \u203a **Show the whole race** OFF.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(19),
        "Tap **Radio** in the top bar, tap **Driver** and choose **ANT**. Wait until at least one clip shows.",
        "Tap a clip row. Listen: the videos' sound goes quiet and the clip plays. Wait until it ends: the videos' sound comes back.",
        "Tap the speed button at the bottom (it says **1\u00d7**) and choose **2\u00d7**. Tap the clip again: it plays fast, at the same speed as the videos. Set the speed back to **1\u00d7**.",
        "Tap the clip, and while it plays tap the same row again: it stops and the videos' sound comes back.",
        "Tap the clip, and while it plays drag the scrubber back to an earlier lap (before the clip) and let go: the clip stops and the sound comes back. Drag forward again to Lap 20.",
        "Tap the clip, and while it plays tap the \u2715 at the top left to close the player: no clip sound carries on after it closes. Open the race in multiview again (steps 3 to 7).",
        "Moving the sound: each video tile has a small speaker button in its top right corner; the tile with the sound has a red **SOUND** tag by its name. Open **Radio**, pick **ANT**, tap a clip, and while it plays tap the crossed-out speaker on a different tile.",
        "Keep listening until the clip ends.",
      ]),
      expect:
        "A clip silences the videos and plays at their speed (fast at 2\u00d7). The videos' sound comes back when the clip ends, on a second tap, after dragging back past it, and closing the player stops everything. When you move the sound to another tile mid-clip, that tile stays quiet until the clip ends, then its sound comes in.",
      wrong:
        'Write which case went wrong (end, second tap, drag back, close, 2\u00d7, moving the sound) and what you heard: for example "after the drag back the videos stayed silent" or "the new tile\'s sound played over the clip".',
    },

    "b4-r-flash": {
      before: PHONE + " Settings \u203a Track map \u203a **Show the whole race** OFF.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(18),
        "Tap **Radio** in the top bar, tap **Driver** and choose **ANT**. Play at normal speed.",
        "Watch the panel as Lap 19 comes: when ANT's new clip appears, its row should light up once, softly, for about 3 seconds.",
        "Now drag the scrubber back to Lap 18 and then forward past Lap 20 in one go, and let go. Watch the rows that appear.",
        "Fold the phone like a laptop (" +
          LAPTOP +
          ") and tap **Switch layout** until the bottom half shows the Scrub Deck (a strip of event marks with small blue ticks for radio). Tap a blue tick: every video jumps to just before it. Watch the panel.",
        "Open the phone flat again. Drag back to Lap 18 and play. About 10 seconds before the Lap 19 clip is due, change the speed (bottom, **1\u00d7**) to **1.5\u00d7**. Watch for the flash.",
        "For the \u00b110 s buttons you need the single-feed player. Tap the \u2715 at the top left to close this player.",
      ])
        .concat(OPEN_SINGLE.slice(2))
        .concat([
          SHOW_LAP,
          goToLap(19),
          "Tap **Radio**, tap **Driver**, choose **ANT**.",
          "Tap the back-10 button (a round arrow with 10, left of play/pause) a few times, then the forward-10 button (right of play/pause), crossing a clip. Watch the panel.",
        ]),
      expect:
        "One soft flash on a new row only when the picture plays normally into it, also after the speed change. No flash after a drag of the scrubber, a tap on the Scrub Deck, or the \u00b110 s buttons.",
      wrong:
        "Write which action gave a flash that shouldn't be there, or which normal-play clip didn't flash (with its lap). A screen recording helps (" +
        RECORD +
        ").",
    },

    "b4-r-ticks": {
      before:
        PHONE +
        " Settings \u203a Track map \u203a **Show the whole race** OFF. Pick Antonelli as your driver first (Settings \u203a Multiview \u203a **My driver**).",
      steps: OPEN_MV.concat([
        SHOW_LAP + " Tap **Map** again to hide it.",
        goToLap(25),
        LAPTOP,
        "Tap the picture once so the buttons show. Tap **Switch layout** (the two circling arrows) until the flat bottom half shows the Scrub Deck: a strip of event marks, a key that includes **Radio**, and for this race a lap chart with one line per driver.",
        "Look at the strip: team radio is small blue ticks hanging from the top. Find a few that are taller (your driver's).",
        "Look to the right of the current moment: the part the picture hasn't reached is greyed out (fog), and no ticks should be in it.",
        "Tap one blue tick. Every video should jump to about 5 seconds before it.",
        "Tap **Switch layout** again until the bottom half shows Race Engineer: speed, throttle and brake bars, gaps, laps, and a **Team radio** spot near the bottom.",
        "Check the **Team radio** spot lists the last clips (up to three) of the driver in the top video, each with its lap and \u25b6. Tap one \u25b6: it plays.",
      ]),
      expect:
        "Blue radio ticks hang from the top of the strip, taller for ANT, none in the greyed part ahead of the picture. A tap on a tick jumps every video to about 5 s before that clip. Race Engineer's Team radio spot shows the top onboard driver's last clips and plays one on tap.",
      wrong:
        "Write what was off (a tick in the fog, no taller ticks, a tap that jumped to the wrong place or nowhere, an empty or wrong Team radio spot) and take a screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-r-bar": {
      before: PHONE,
      steps: OPEN_MV.concat([
        "Tap the picture once so the buttons show. Look at the top bar: the race's title, then buttons such as **Switch layout**, **Map**, **Radio** and **Feeds**.",
        CLOSE,
        "Tap the outer screen once so the buttons show. Look at the top bar: some buttons are icons only here. Is the **Radio** button there, and is every button whole?",
        BOOK,
        "Tap the picture once so the buttons show. Look at the top bar again.",
      ]),
      expect:
        'Closed and in book, every button in the top bar shows in full, **Radio** included. If space is short, the title gets shorter first (it ends in "\u2026"); no button is cut in half or pushed off the screen.',
      wrong:
        "Write in which pose (closed or book) something was cut off and which button. Take a screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-r-fail": {
      before: PHONE + " Only write this one up if it happens by itself. Don't try to force it.",
      steps: [
        "During every radio row, keep an eye on the Radio panel when you tap a clip.",
        "If a clip doesn't play, look for a yellow line under the clip list.",
        "If you see it, check the video: is it still playing?",
        "Then close the video (\u2715 top left), tap the gear icon top right, and look at the top of **Settings** under **Account**.",
      ],
      expect:
        'If F1 refuses to send a clip, the line "Couldn\'t load this clip" shows under the list, the video plays on, and Settings \u203a Account still says **Signed in** (you are not signed out).',
      wrong:
        "Write the clip (driver and lap), the exact words you saw, whether the video stopped, and whether Settings showed **Sign in** instead of **Signed in**. Screenshot the panel (" +
        SCREENSHOT +
        '). If it never happened, write "didn\'t happen".',
    },

    "b4-r-interrupt": {
      before:
        PHONE + " You need headphones (AirPods or wired) and a second phone to call this one.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(19),
        "Tap **Radio**, tap **Driver**, choose **ANT**. Wait for at least two clips.",
        "Headphones: tap a clip. While it plays, put the headphones in (or connect AirPods). Listen.",
        "Tap another clip and listen to where it plays.",
        "Tap a clip again. While it plays, take the headphones out. Listen, then tap another clip.",
        "A call: tap a clip, and while it plays have someone call this phone. Decline the call. Listen.",
        "An alarm: in the Clock app set an alarm for 1 minute from now, come back, and tap a clip just before the minute is up. Stop the alarm when it rings. Listen.",
        "Siri: tap a clip, and while it plays press and hold the side button until Siri appears, then let go and swipe Siri away. Listen.",
      ]),
      expect:
        "Headphones in or out during a clip: that clip ends, and the next clip you tap plays normally through the new route (headphones or speaker). A call, an alarm or Siri during a clip: the clip ends and the videos' sound comes back by itself afterwards.",
      wrong:
        'Write which interruption it was and what you heard after it: for example "after Siri the videos stayed silent" or "the clip carried on in the speaker after the headphones went in".',
    },

    "b4-r-probe": {
      before: PHONE + " This checks owner items O4 and O7. Do it on the Duo, on Wi-Fi.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(20),
        'Tap **Radio** and tap any clip so it plays to the end. (The test uses the first clip the phone has saved; without one it says "No clip cached yet \u2014 play a team radio clip first.")',
        SETTINGS,
        "Scroll all the way down to **Debug**. Tap **Transcribe a test clip**.",
        "A row **Transcribing** with a spinner shows. Wait; the first time it can take several minutes while iOS downloads its speech model.",
        "If iOS shows a box asking to allow speech recognition, tap Allow, and note it. If the app closes when you tap, that is an answer too: note it and open the app again.",
        "When it finishes, copy every line it shows into the note.",
      ]),
      expect:
        'Rows appear: **Clip**, **SpeechTranscriber available** (Yes or No), **Engine**, **Locale** (the language), **Model** (for example "Downloading \u2192 Ready"), **Took** (seconds, like "2.4 s"), then the clip\'s words. Any of these is a valid answer; the point is to record them.',
      wrong:
        "There is no wrong answer here: write down every row exactly (Clip, SpeechTranscriber available, Engine, Locale, Model, Took and the text). Also write whether a speech-recognition box appeared and whether the app closed. Take a screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-r-speed": {
      before:
        PHONE +
        " Settings \u203a Team radio \u203a **Transcripts** ON. Best done the first time transcripts run on this phone. Have a stopwatch ready (the Clock app on another phone, or count seconds).",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(15),
        "Tap **Radio**. Leave the chip on **All** so every driver's clips show.",
        'Look under the list: the first time, a line "Getting the speech model ready\u2026" may show. Note whether it shows and how long it stays.',
        "Note whether a system box asking to allow speech recognition appeared, and at which step.",
        'Play at normal speed. Each time a new clip appears, it shows "Transcribing\u2026" under it. Start the stopwatch when the row appears and stop it when the words (in quotes) replace "Transcribing\u2026".',
        "Do this for about 10 clips and write each time down.",
      ]),
      expect:
        'Each clip shows "Transcribing\u2026" and then its words in quotes, a few seconds later. "Getting the speech model ready\u2026" shows only the first time, until the model is ready.',
      wrong:
        'Write the 10 times in seconds, whether "Getting the speech model ready\u2026" showed and for how long, and whether a speech-recognition box appeared (and when). If a line "Transcripts aren\'t available on this iPhone \u2014 clips still play" shows, write that.',
    },

    "b4-r-text": {
      before:
        PHONE +
        " Settings \u203a Team radio \u203a **Transcripts** ON; Settings \u203a Track map \u203a **Show the whole race** OFF.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(18),
        "Tap **Radio**, tap **Driver**, choose **ANT**.",
        "Play. Check that no words show for a clip before the picture reaches it (the row itself shouldn't exist yet).",
        'When a new clip row appears and still says "Transcribing\u2026", tap **Radio** in the top bar to close the panel. Wait 5 seconds, tap **Radio** again to open it.',
        'Look at that clip: it should say "Transcribing\u2026" again and then get its words. Check no clip was left without words.',
        "Drag the scrubber back to Lap 18: the later clips and their words disappear. Play on: they come back as the picture reaches them.",
        SETTINGS,
        "Under **Track map**, turn **Show the whole race** ON. Tap **Done**.",
        "Open the race in multiview again: tap **Archive**, **2026**, **S\u00e3o Paulo Grand Prix**, the race, **Watch multiview**.",
        "Tap **Radio**, tap **Driver**, choose **ANT**: every clip of the race shows, and their words fill in.",
        "Close the video, open Settings again, and turn **Show the whole race** OFF.",
      ]),
      expect:
        "Words show only for clips the picture has reached (or for all, with Show the whole race on). After closing and reopening the panel mid-clip, that same clip is transcribed again and none is skipped. After a rewind, later words go away and come back with the picture.",
      wrong:
        "Write which clip showed words too early, or which clip was left without words after closing and reopening the panel (driver and lap). Screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-r-switch": {
      before: PHONE,
      steps: START.concat([
        SETTINGS,
        "Under **Team radio**, turn **Transcripts** OFF. Tap **Done**.",
      ])
        .concat(OPEN_MV.slice(2))
        .concat([
          SHOW_LAP,
          goToLap(20),
          "Tap **Radio**. Look at the clips and under the list: there should be no words and no line about transcripts.",
          SETTINGS,
          "Under **Team radio**, turn **Transcripts** ON again. Tap **Done**.",
          "Open the race in multiview again: tap **Archive**, **2026**, **S\u00e3o Paulo Grand Prix**, the race, **Watch multiview**. Tap **Radio**: the words come back.",
          "Swipe up from the bottom edge to go to the home screen.",
          "Open the iPhone's own Settings app (grey gears). Tap **Privacy & Security**, then **Speech Recognition**.",
          "Turn the switch for Apex DuoView OFF. (iOS may close the app when you do this; that is normal.)",
          "Tap the **Apex DuoView** icon. Open the race in multiview again (**Archive**, **2026**, **S\u00e3o Paulo Grand Prix**, the race, **Watch multiview**) and tap **Radio**. Read the line under the list.",
          "Go to the home screen again, open the iPhone's Settings \u203a **Privacy & Security** \u203a **Speech Recognition**, and turn Apex DuoView ON again.",
          "Open Apex DuoView, the race and **Radio** again, and play on to new clips.",
        ]),
      expect:
        'Transcripts off: clips show with no words and no transcript line. On again: words come back. Speech recognition denied in iOS Settings: the line "Allow speech recognition in Settings to see transcripts" shows under the list (clips still play). Allowed again: new clips get their words.',
      wrong:
        "Write which of the four cases was wrong and what you saw (the exact line under the list if any). Screenshot it (" +
        SCREENSHOT +
        ").",
    },

    "b4-r-warm": {
      before:
        PHONE +
        " Settings \u203a Team radio \u203a **Transcripts** ON. Charge the phone above 80%. This row takes about 30 minutes.",
      steps: OPEN_SINGLE.concat([
        "Write down the battery level and how warm the back of the phone feels.",
        SHOW_LAP + " Tap **Map** again to hide it.",
        goToLap(10),
        "Tap **Radio** in the top bar and leave the panel on screen, chip on **All**. Play at normal speed for 20 minutes.",
        "After 10 and 20 minutes, feel the back of the phone and write down the battery level.",
        "Picture in picture: tap the picture-in-picture button in the top bar (a rectangle with a small arrow). Go to the home screen (swipe up from the bottom edge) and wait 3 minutes while the race plays in the small window.",
        'Tap the small window, then its button to return to the app. Look at the Radio panel straight away: the clips that arrived while you were away should still say "Transcribing\u2026" and get their words only now.',
        "Screen off: press the side button to lock the phone while the race plays (keep listening). Wait 3 minutes. Unlock and look at the panel the same way.",
      ]),
      expect:
        'The phone gets warm at most, not hot, over 20 minutes. Clips that arrived while picture in picture was showing or the screen was off are not transcribed yet when you come back: they show "Transcribing\u2026" and only then fill in.',
      wrong:
        "Write the battery levels and warmth at 0, 10 and 20 minutes. If clips from the time away already had their words the moment you came back, write that (it means transcription ran in the background), with how many clips.",
    },

    "b4-r-t1": {
      before: PHONE + " This answers owner check T-R1. Use headphones or a quiet room.",
      steps: [
        "Unlock the phone and open it fully flat.",
        "Tap the **Apex DuoView** icon.",
        "Tap **Archive**, then **2026** under **Seasons**, then **S\u00e3o Paulo Grand Prix**.",
        "Under **Sessions**, tap the race.",
        "In the list of feeds under **Watch multiview**, tap an onboard (a driver's name with a coloured team bar in front of it). Wait for it to play.",
        "Tap the picture once so the buttons show. At the bottom right, tap the menu with the sound-wave icon (it shows the commentary's name). If there is only a **Subtitles** button, the onboard has only one sound track: write that.",
        "Under **Commentary**, write down every option's name exactly.",
        "Pick each option in turn and listen for 1 to 2 minutes. Use the scrubber to land on a busy part of the race (around Lap 19 to 22).",
        "For the option that sounds like team radio, decide: is it continuous radio (the radio channel open all the time, with hiss between messages), clips only (silence between messages), or just the car's engine sound?",
      ],
      expect:
        "A list of the onboard's sound tracks. One of them may be team radio. This row records what it is; there is no pass or fail.",
      wrong:
        "Write in the note: the onboard's driver, every option name, and for the team-radio one: continuous radio, clips only, or car sound only. If you weren't sure, describe what you heard.",
    },

    // ------------------------------------------------------------------ Beta 4: the closed phone

    "b4-c-size": {
      before: PHONE,
      steps: [
        "Unlock the phone and open the **Apex DuoView** app.",
        CLOSE,
        "On the outer screen, tap the gear icon at the top right to open **Settings**.",
        'Scroll all the way down to **Debug**. Find the row **Screen** (the one ending in "pt", for example "466 \u00d7 678 pt"). Write it down. Tap **Done**.',
        FLAT,
      ]
        .concat(OPEN_MV.slice(2))
        .concat([
          CLOSE,
          'The first time, a hint says "Swipe up or down for Picture, Radio and Gap". The page you see is Picture (the videos).',
          "Swipe up once on the screen: the Radio Scanner page shows. Swipe up again: the Gap Thermometer page. Swipe down twice to get back to Picture.",
          "Look at the right edge: three small dots. Tap the middle dot: Radio Scanner. Tap the bottom dot: Gap Thermometer.",
          "Leave it on the Gap Thermometer. Open the phone flat, wait 5 seconds, then close it again.",
        ]),
      expect:
        "Debug's **Screen** row shows a size in pt. Closed, swipes up and down move through Picture, Radio Scanner and Gap Thermometer; the dots on the right show which page is on and take a tap. After opening and closing again, the Gap Thermometer (the page you used last) shows.",
      wrong:
        "Write the Screen size anyway. If a swipe or a dot did nothing or went to the wrong page, write which. If closing again showed a different page, say which. Screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-c-picture": {
      before: PHONE,
      steps: OPEN_MV.concat([
        CLOSE,
        "On the Picture page (swipe down until the videos show) there should be two videos stacked, each the full width. The main one is on top.",
        "Swipe left on the top video, then right: the top video changes to another feed each time.",
        "Tap the bottom video once: the two should swap places.",
        "Press and hold the bottom video for about 1 second, then drag it onto the top one and let go: they trade places.",
        "Now make it one feed: tap the outer screen to show the buttons, tap **Feeds**. Tap **2**, choose **Empty**; do the same for **3** and **4** if they have a feed. Tap **Done**.",
        "With one feed, the timing tower fills the space under the video. Swipe up and down on the tower.",
        "Afterwards, tap **Feeds** \u203a **Reset to default** \u203a **Done** to get the feeds back.",
      ]),
      expect:
        "Two or more feeds: two stacked, full width, the main on top; left and right swipes change the main feed; a tap swaps; hold and drag trades. One feed: the tower fills the space below, and swiping up and down on it scrolls the tower instead of changing the page.",
      wrong:
        'Write which gesture didn\'t do what it should (for example "swipe up on the tower went to the Radio Scanner"). Screenshot (' +
        SCREENSHOT +
        ").",
    },

    "b4-c-scanner": {
      before:
        PHONE +
        " Settings \u203a Team radio \u203a **Play radio as it happens** ON and **Transcripts** ON. Settings \u203a Track map \u203a **Show the whole race** OFF.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(18),
        CLOSE,
        "Swipe up once to the Radio Scanner page (title **RADIO SCANNER**). The driver's code is large at the top, with position and lap on the right.",
        "If the code isn't **ANT**, swipe left or right (sideways) until it is. Note that each swipe goes to the next driver in race order.",
        "Let the race play. At Laps 19, 20 and 22, ANT's clip should play by itself, and its words appear in large type, newest at the bottom.",
        "Hold the phone at arm's length: can you read the code, lap and words?",
      ]),
      expect:
        "ANT's clips on laps 19, 20 and 22 play by themselves as the picture reaches them, with the words scrolling up as new ones come. Sideways swipes change driver. The page is readable at arm's length.",
      wrong:
        "Write which lap's clip didn't play by itself (or played too early), whether the words showed, and whether it was readable. Screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-c-gap": {
      before:
        PHONE +
        " Charge the phone and note the battery level. Pick Antonelli as your driver (Settings \u203a Multiview \u203a **My driver**) so the pair follows him.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(5),
        CLOSE,
        "Swipe up twice to the Gap Thermometer page (title **GAP THERMOMETER**). Write down the battery level.",
        "You see two drivers' codes, one above a tall coloured bar and one below, and the gap in large digits, with \u25bc (closing) or \u25b2 (growing) beside it.",
        "Watch the colour as the gap changes: blue when it is 3 s or more, amber around 2 s, red at 1 s or less.",
        "Swipe left, then right: the pair moves along the race order.",
        "Press and hold the page for about 1 second: a list opens. Tap two drivers so both have a tick, then tap **Done**: those two show.",
        "Let the race play for 30 minutes on this page. Write down the battery level again.",
      ]),
      expect:
        "Two codes and the gap in large digits; the bar goes blue (3 s or more), amber (2 s), red (1 s or less), with \u25bc or \u25b2 showing closing or growing. Swipes move the pair; press and hold lets you pick both. It updates smoothly about twice a second.",
      wrong:
        "Write if the colour didn't match the gap (the number and the colour), if the arrow was the wrong way, or if swipes or the picker failed. Write the battery levels at the start and after 30 minutes, and whether it felt smooth or jumpy.",
    },

    "b4-c-cards": {
      before:
        PHONE +
        " In Settings \u203a **Closed phone**, all four switches under **Event cards** (**Flags**, **My driver's stops and radio**, **My driver's position changes**, **Chequered flag**) ON. Pick Antonelli as your driver (Settings \u203a Multiview \u203a **My driver**) so his radio makes cards too.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(16),
        CLOSE,
        "Stay on any page and let the race play. Watch the top of the screen.",
        'At Lap 17 a card should slide in at the top: "Yellow flag \u00b7 Lap 17", with "Unfold to see" under it.',
        'Keep playing to Lap 21. More cards come (ANT on the radio, the Lap 20 yellow). With older cards behind the top one, a small tag "+1", "+2" \u2026 shows on the right of the card.',
        "Switch pages (swipe up or down): the card stays at the top of every page.",
        "Swipe the top card sideways, off the screen. Repeat until no card is left.",
        "Open the phone (to book or flat).",
      ]),
      expect:
        'A card slides in at the top of any page as each event is reached, for example "Yellow flag \u00b7 Lap 17" with "Unfold to see". Cards stack, with "+1", "+2" and so on. A swiped card goes away; with no card left, opening the phone simply carries on playing, with no jump.',
      wrong:
        'Write which card didn\'t come (or came at the wrong lap), the exact words on the card, whether the "+" count was wrong, and whether opening jumped the video after you had swiped the cards away. Screenshot (' +
        SCREENSHOT +
        ").",
    },

    "b4-c-unfold": {
      before:
        PHONE +
        " Settings \u203a Closed phone \u203a **Rewind when opening** is **5 s** and **Flags** is ON.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(16),
        CLOSE,
        'Let it play until the "Yellow flag \u00b7 Lap 17" card slides in at the top. Leave it there.',
        "Open the phone slowly (take about 3 seconds) into the book pose: " + BOOK,
        "Watch the videos and the top of the screen.",
        'Tap the chip at the top that says "Rewound to \u2026 \u2014 Back to where you were" (if it is still there): you go back to where you were.',
        "Open the phone flat. " + goToLap(16),
        CLOSE +
          ' Wait for the "Yellow flag \u00b7 Lap 17" card again. This time open the phone quickly (in under 1 second) to book.',
        "Open the phone flat, go back to Lap 16 the same way, close it, and wait for the card. Open slowly (about 3 seconds) all the way to flat.",
        "Once more: go back to Lap 16 with the phone open, close it, wait for the card, and open quickly all the way to flat.",
        'If one time it didn\'t jump, write down in what order the phone went (for example "closed, then half open, then book"). Afterwards, close the video, open Settings and look at the **Fold** section: its **Posture** line shows what the phone reports live. Fold the phone through the same moves and write what **Posture** said at each.',
      ]),
      expect:
        'Each of the 4 times, every video jumps to 5 seconds before the yellow flag, the card goes, and the chip "Rewound to Yellow flag \u00b7 Lap 17 \u2014 Back to where you were" shows at the top for 15 seconds; tapping it goes back.',
      wrong:
        "Write which of the 4 openings (book slow, book quick, flat slow, flat quick) didn't jump, and the order of postures you noted. (There is no separate debug log in the app: Settings \u203a Fold \u203a **Posture** is the readout.) If the chip text was different, write it exactly.",
    },

    "b4-c-unknown": {
      before: PHONE + " Settings \u203a Closed phone \u203a **Flags** ON.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(16),
        CLOSE,
        'Wait for the "Yellow flag \u00b7 Lap 17" card at the top.',
        "Open the phone only a little (a gap of about two fingers) and hold it still there for 2 seconds.",
        "Then carry on opening into book: " + BOOK,
        "Watch: does the jump still happen? Is the app still on screen (not the home screen)? Count the seconds from opening until the layout changes.",
      ]),
      expect:
        'Even with the pause part-open, the jump still happens once the phone is open: every video goes to 5 seconds before the flag, with the "Back to where you were" chip. The app stays in front, and the layout changes within a second or two.',
      wrong:
        "Write whether it jumped, whether the app left the screen, and how many seconds the layout took. Say if opening felt wrong (for example the picture flashing or jumping twice).",
    },

    "b4-c-off": {
      before:
        PHONE +
        " Settings \u203a Team radio \u203a **Play radio as it happens** ON. Pick Antonelli as your driver. This checks owner items O6 and Q10.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(16),
        CLOSE,
        "Swipe up once to the Radio Scanner (it shows ANT if he is your driver). Make sure you can hear the race.",
        "Press the side button once to turn the outer screen off. Keep listening for 5 minutes (through Lap 17 to about Lap 20): do the race sound and ANT's radio clips carry on?",
        "Open the phone (or press the side button and unlock). Look at the race's lap on the tower (tap **Map**) and at the top of the screen for cards.",
      ]),
      expect:
        "This row records what happens, for the owner to judge. Note whether the sound kept playing, whether ANT's clips played by themselves while the screen was off, whether the race moved on by about 5 minutes, and whether any card was waiting when you came back.",
      wrong:
        "Write all four answers: sound kept playing (yes or no), radio clips played (yes or no), race time moved on (which lap when you came back), cards waiting (which).",
    },

    // ------------------------------------------------------------------ Beta 4: haptics

    "b4-h-feel": {
      before: PHONE,
      steps: [
        "Unlock the phone and open the **Apex DuoView** app.",
        "Tap the gear icon at the top right to open **Settings**.",
        "Scroll down to the section **Haptics**. Make sure the top switch **Haptics** is ON.",
        "Hold the phone in your hand. Tap **Feel it** on the **Yellow flag** row and feel the buzz.",
        "Do the same for **Safety car**, **Virtual safety car**, **Red flag**, **Your driver pits**, **Purple sector** and **Chequered flag**.",
        "Go through all seven again, in any order, and see if you can tell which is which without looking.",
      ],
      expect:
        "Seven different feels: yellow flag two short soft taps; safety car three firm pulses; virtual safety car three soft pulses; red flag one long strong buzz; your driver pits a rising buzz; purple sector one crisp tick; chequered flag a slow triple tap.",
      wrong:
        "Write which ones felt the same as each other, any that you couldn't feel, and if the Haptics section wasn't in Settings at all.",
    },

    "b4-h-replay": {
      before:
        PHONE +
        " Settings \u203a Haptics: all switches ON. Settings \u203a Debug \u203a **Show haptics on screen** ON helps (a label shows with each buzz).",
      steps: START.concat(MY_DRIVER)
        .concat(OPEN_MV.slice(2))
        .concat([
          SHOW_LAP + " Tap **Map** again to hide it.",
          goToLap(15),
          'Hold the phone and play at normal speed to about Lap 25. Each time a label "Haptic: \u2026" shows on screen, you should feel a buzz at the same time (yellow flags at Laps 17 and 20, ANT\'s pit stop if he stops, a purple sector of his).',
          "Now drag the scrubber from Lap 16 to Lap 18 in one go (across the Lap 17 yellow) and let go. Keep holding the phone still for 2 seconds.",
          "For the red flag: close the video, open S\u00e3o Paulo's qualifying session the same way (Archive \u203a 2026 \u203a S\u00e3o Paulo Grand Prix \u203a qualifying \u203a **Watch multiview**), and play through the two red flags.",
        ]),
      expect:
        "Each event buzzes as the picture reaches it. Nothing buzzes when you drag across an event, nor in the 2 seconds after letting go.",
      wrong:
        "Write which event didn't buzz (and its lap), or which buzz came on a drag or within 2 seconds after one.",
    },

    "b4-h-nag": {
      before:
        PHONE +
        " Settings \u203a Haptics: **Yellow flag** ON. Settings \u203a Debug \u203a **Show haptics on screen** ON.",
      steps: OPEN_MV.concat([
        SHOW_LAP + " Tap **Map** again to hide it.",
        goToLap(15),
        "Hold the phone and play at normal speed for 10 minutes, through the yellow flags of Laps 17 and 20.",
        'Each time "Haptic: Yellow flag" shows, note the race time on the scrubber.',
        "Decide: is it too much, or just right?",
      ]),
      expect:
        "Yellow-flag buzzes come at most once a minute of race time, however many yellow flags there are.",
      wrong:
        'Write the times of yellow buzzes that came less than a minute apart. Either way, write your opinion: "too much" or "just right" and why.',
    },

    "b4-h-label": {
      before: PHONE,
      steps: START.concat([
        SETTINGS,
        "Scroll down to **Debug** and turn **Show haptics on screen** ON. Tap **Done**.",
      ])
        .concat(OPEN_MV.slice(2))
        .concat([
          SHOW_LAP + " Tap **Map** again to hide it.",
          goToLap(15),
          'Hold the phone and play at normal speed. Each time a label "Haptic: \u2026" shows (for about 2 seconds), check that you feel a buzz with it.',
          "Then leave the phone with nothing happening for at least 5 minutes (keep the race playing; a quiet stretch). The first label after the quiet spell: did it buzz too?",
        ]),
      expect:
        'Every "Haptic: \u2026" label comes with a buzz, the first one after a quiet spell included.',
      wrong:
        "Write each label that came without a buzz (its words and the lap), and whether it was the first after a quiet spell.",
    },

    "b4-h-off": {
      before:
        PHONE +
        " Settings \u203a Haptics all ON; Settings \u203a Debug \u203a **Show haptics on screen** ON. This checks owner item O2.",
      steps: OPEN_MV.concat([
        SHOW_LAP + " Tap **Map** again to hide it.",
        goToLap(16),
        "Press the side button to turn the screen off while the race plays. Hold the phone through Lap 17's yellow flag (about 1 to 2 minutes).",
        "Unlock the phone and come back to the race. Drag back to Lap 19 and play through the Lap 20 yellow.",
        "Now swipe up to the home screen while it plays (picture in picture may start), wait a minute, and come back. Play on to the next event.",
      ]),
      expect:
        'With the screen off or the app in the background, no buzz is expected. After coming back, the next event buzzes as normal (with its "Haptic: \u2026" label).',
      wrong:
        "Write whether you felt anything with the screen off (fine either way, just note it), and whether the first event after coming back failed to buzz.",
    },

    // ------------------------------------------------------------------ Beta 4: book layouts and the hinge mixer

    "b4-b-onboard": {
      before: PHONE + " Settings \u203a Track map \u203a **Show the whole race** OFF.",
      steps: OPEN_MV.concat([
        SHOW_LAP + " Tap **Map** again to hide it.",
        goToLap(25),
        BOOK,
        "Tap the picture once so the buttons show. Tap **Switch layout** (the two circling arrows), one tap at a time, until the left half shows one onboard (in-car) video and the right half shows that driver's logbook.",
        'Look at the logbook from top to bottom: a header (the driver\'s code, position like "P4", tyre, "Last lap", and the cars ahead and behind), then sections **Radio**, **Laps**, **Stops** and **Race control** (they may be in capitals).',
        "Check the onboard fills the whole left half, edge to edge, and the logbook the whole right half.",
        "In the header, tap the car ahead (\u25b2 and a code). Then tap the car behind (\u25bc and a code).",
      ]),
      expect:
        "One onboard on the left half, as wide as the half; its driver's logbook on the right with the header and Radio, Laps, Stops, Race control. A tap on the car ahead or behind switches both halves: that car's onboard on the left, its logbook on the right.",
      wrong:
        "Write what was missing or wrong (a section, the width, a tap that changed only one half). Screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-b-logbook": {
      before: PHONE + " Settings \u203a Track map \u203a **Show the whole race** OFF.",
      steps: OPEN_MV.concat([
        SHOW_LAP + " Tap **Map** again to hide it.",
        goToLap(30),
        BOOK,
        'Tap **Switch layout** until the left half shows an onboard and the right half its logbook (as in the row "Onboard and Logbook").',
        "Note the last lap in **Laps**, the stops in **Stops** and the newest clip in **Radio**.",
        "Drag the scrubber back to Lap 10 and let go. Look at the logbook again.",
        "Now remove every onboard: tap **Feeds**, and for each slot (**Main**, **2**, **3**, **4**) that shows a driver's onboard, tap it and pick a feed that isn't an onboard, or **Empty**. Tap **Done**.",
        "Look at the right half.",
        "Afterwards, tap **Feeds** \u203a **Reset to default** \u203a **Done**.",
      ]),
      expect:
        'After the rewind to Lap 10, the laps, stops and radio go back with it: nothing from after Lap 10 shows. With no onboard among the feeds, the right half says "Tap a car to pick an onboard".',
      wrong:
        'Write what stayed from after the picture (for example "a stop on Lap 23 still listed at Lap 10"), or what the right half said with no onboard. Screenshot (' +
        SCREENSHOT +
        ").",
    },

    "b4-b-rivals": {
      before:
        PHONE +
        " You need AirPods (or other Bluetooth headphones). Settings \u203a Team radio \u203a **Play radio as it happens** ON.",
      steps: OPEN_MV.concat([
        SHOW_LAP + " Tap **Map** again to hide it.",
        goToLap(18),
        BOOK,
        'Tap **Switch layout** until each half shows one onboard, with a strip under it saying "Left ear \u00b7 " and a code on the left half, and "Right ear \u00b7 " and a code on the right half.',
        "Put both AirPods in and wait until they connect.",
        "Play. When a clip comes for the left driver, listen: it should be only in your left ear. For the right driver, only in the right ear. The race commentary stays in both ears.",
        "You can also tap \u25b6 in a strip to play that driver's last clip.",
        'Tap the left strip\'s header ("Left ear \u00b7 \u2026" with a small arrow). A list of drivers opens: pick another driver. The left half changes to that driver.',
        "Tap the right strip's header and pick the driver who is now on the left: the two should trade sides.",
      ]),
      expect:
        "Two onboards, one per half, each with its strip \"Left ear \u00b7 CODE\" / \"Right ear \u00b7 CODE\". With AirPods in, the left driver's radio plays in the left ear only, the right driver's in the right ear only, commentary in both. Tapping a strip's header changes that half's driver.",
      wrong:
        "Write which ear each clip came from if it was wrong, or whether the commentary left one ear. Write if the header list didn't open or didn't change the driver.",
    },

    "b4-b-nopods": {
      before:
        PHONE +
        " You need AirPods (or other Bluetooth headphones). Settings \u203a Team radio \u203a **Play radio as it happens** ON.",
      steps: OPEN_MV.concat([
        SHOW_LAP + " Tap **Map** again to hide it.",
        goToLap(18),
        BOOK,
        'Tap **Switch layout** until you see the two onboards with "Left ear \u00b7 \u2026" and "Right ear \u00b7 \u2026" strips (as in the row "Rivals, with AirPods in").',
        "With no headphones connected, read the left strip.",
        "Tap \u25b6 in each strip: listen to where the clip plays.",
        "Put the AirPods in. Tap \u25b6 in the left strip, and while the clip plays take one AirPod out (or both). Listen.",
        "Tap \u25b6 again (or wait for the next clip): listen to where it plays.",
        "Take the AirPods out completely, tap \u25b6, and while it plays put them back in. Then play the next clip.",
      ]),
      expect:
        'With no headphones, clips play from the phone\'s speakers, centred, and the left strip says "Put on headphones to hear each driver in one ear". Taking headphones out or putting them in during a clip ends that clip; the next one plays in the right place (centred without headphones, in its own ear with them).',
      wrong:
        'Write what the left strip said, and where the next clip played after each change (for example "after putting AirPods in, the left driver\'s next clip was in both ears").',
    },

    "b4-b-leave": {
      before: PHONE,
      steps: OPEN_MV.concat([
        SHOW_LAP + " Tap **Map** again to hide it.",
        goToLap(20),
        BOOK,
        'Tap **Switch layout** until you see the two onboards with "Left ear \u00b7 \u2026" and "Right ear \u00b7 \u2026" strips. Write down the two drivers\' codes.',
        "Tap **Switch layout** once more to go on to another layout.",
        "Tap **Feeds**: **Main** and **2** should be those two drivers' onboards. Tap **Done**.",
        "Now make room for a feed: tap **Feeds**, tap **4** and choose **Empty** (also **3** if you have four feeds). Tap **Done**.",
        "Tap **Switch layout** until the left half shows an onboard and the right half its logbook.",
        "In the logbook's header, tap the car ahead (\u25b2 and a code), choosing one whose onboard isn't already playing.",
        "Afterwards, tap **Feeds** \u203a **Reset to default** \u203a **Done**.",
      ]),
      expect:
        "After leaving the two-onboard layout, those two onboards stay at the front of the feeds (Main and 2). In the onboard-and-logbook layout, tapping a car ahead adds its onboard and the layout stays the same (onboard left, logbook right).",
      wrong:
        "Write what the Feeds list showed after leaving (which feeds were Main and 2), or which layout came after the tap in the logbook. Screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-b-mixer-on": {
      before:
        PHONE +
        " Settings \u203a Experiments \u203a **Hinge dial** must be OFF (it is off unless someone turned it on).",
      steps: START.concat([
        SETTINGS,
        'Under **Team radio**, turn **Hinge mixer** ON (the row says "Hinge mixer \u2014 fold to hear more radio, open for more commentary"). Tap **Done**.',
      ])
        .concat(OPEN_MV.slice(2))
        .concat([
          SHOW_LAP,
          goToLap(20),
          BOOK,
          "Tap the picture once so the buttons show, then tap **Radio**.",
          "Tap a clip so it plays.",
          "While the clip plays, move the hinge a little (open or close it by a few centimetres) and watch the middle of the screen. Clips are short: when it ends, tap it again.",
          LAPTOP,
          "Tap a clip again and move the hinge a little the same way.",
        ]),
      expect:
        'In book (and in laptop), while a clip plays, a bar "Commentary \u25c0\u2501\u2501\u25cf\u2501\u2501\u25b6 Radio" shows for about 2 seconds each time the mix changes, its dot moving as you fold. If the race has no clip yet at this point, it says "No radio to mix yet" instead.',
      wrong:
        "Write whether the bar showed at all, in which pose, and what it said. Screenshot it (" +
        SCREENSHOT +
        ").",
    },

    "b4-b-mixer-ends": {
      before:
        PHONE +
        ' Settings \u203a Team radio \u203a **Hinge mixer** ON; Settings \u203a Experiments \u203a **Hinge dial** OFF. Do the row "Hinge mixer: turn it on" first.',
      steps: START.concat([
        SETTINGS,
        "Scroll down to the **Fold** section. Hold the phone upright and fold it slowly, watching **Hinge angle** and **Posture** change.",
        "Find what 70\u00b0 looks like (more closed than a right angle), then 160\u00b0 (nearly flat).",
        "At 160\u00b0, write down what **Posture** says (Book, Laptop or Flat). Tap **Done**.",
      ])
        .concat(OPEN_MV.slice(2))
        .concat([
          SHOW_LAP,
          goToLap(20),
          BOOK,
          "Tap the picture once so the buttons show, then tap **Radio**.",
          "Fold to about 70\u00b0 or less and hold still. Tap a long clip and listen until it ends.",
          "Open to about 160\u00b0 or more (nearly flat, but not fully) and hold still. Tap the clip again and listen.",
          "Tap the clip again. While it plays, move slowly from 70\u00b0 to 160\u00b0 and back: listen to the mix and watch the bar's dot.",
          "Try small moves of a few degrees: does the mix change in steps you can hear?",
        ]),
      expect:
        "At 70\u00b0 or less only the radio clip is heard (the dot at the Radio end). At 160\u00b0 or more only the commentary (the dot at the Commentary end). In between a smooth mix. Small moves under about 5\u00b0 don't change it.",
      wrong:
        "Write what you heard at each end, and what Posture said at 160\u00b0: if it said Flat, the mixer switches off there (write that). Say whether the in-between felt smooth or steppy.",
    },

    "b4-b-mixer-settle": {
      before:
        PHONE +
        " Settings \u203a Team radio \u203a **Hinge mixer** ON; Settings \u203a Experiments \u203a **Hinge dial** OFF.",
      steps: OPEN_MV.concat([
        SHOW_LAP,
        goToLap(20),
        BOOK,
        "Tap the picture once so the buttons show, then tap **Radio**.",
        "Tap a long clip so it plays. Clips are short: each time it ends, tap it again before the next step.",
        "Fold the phone quickly from wide open to more closed (about half a second), then stop and hold it still. Count the seconds until the bar's dot stops moving.",
        "Tap the clip again. Quickly open wider, then stop and count the same way.",
        "Tap the clip again. Hold the phone still in book for 10 seconds. Watch the bar and listen to the mix.",
      ]),
      expect:
        "After a quick fold, the bar settles at the hinge's angle within about 1.5 seconds. Holding still, the mix doesn't waver (the bar doesn't keep popping up, the sound doesn't wobble).",
      wrong:
        "Write how many seconds it took to settle, or whether the mix wavered while you held still. A screen recording helps (" +
        RECORD +
        ").",
    },

    // ------------------------------------------------------------------ Beta 4: the single-feed player

    "b4-s-controls": {
      before: PHONE,
      steps: OPEN_SINGLE.concat([
        "Tap the picture once so the controls show (they hide after 4 seconds; tap again any time).",
        "Top bar, left to right: the \u2715 (close), a speaker (mute), **Map**, maybe some other icons, **Radio**, maybe another icon, a picture-in-picture icon (a rectangle with a small arrow) and the AirPlay icon (a screen with a triangle). Check each is there.",
        "Bottom: the scrubber (long bar), play/pause, back 10 s and forward 10 s (round arrows with 10), the speed (says **1\u00d7**), and a menu with a speech-bubble or sound-wave icon. **LIVE** shows only on a live session, so on this replay it is expected to be missing.",
        "Try each: pause and play; back 10 s and forward 10 s; drag the scrubber; change the speed to **2\u00d7** and back to **1\u00d7**; open and close **Map** and **Radio**; open the menu and look at its choices.",
        "Tap the \u2715 last: the player closes.",
      ]),
      expect:
        "Every control is there (LIVE only on a live session) and does what it says: pause/play, \u00b110 s jump by 10 seconds, the scrubber moves the video, the speed changes, Map and Radio open and close their panels, \u2715 closes the player.",
      wrong:
        "Write which control was missing or did something else. Screenshot the controls (" +
        SCREENSHOT +
        ").",
    },

    "b4-s-subs": {
      before: PHONE,
      steps: OPEN_SINGLE.concat([
        "Tap the picture once so the controls show.",
        "At the bottom right, tap the menu with a speech-bubble icon (**Subtitles**) or a sound-wave icon (the commentary's name).",
        "Under **Subtitles**, pick a language. Wait 30 seconds while people talk.",
        "Open the menu again and pick **Off**. Wait 30 seconds.",
      ]),
      expect:
        "With a subtitle language picked, words show on the picture when people speak. With **Off**, they go away.",
      wrong:
        'If there was no menu or no **Subtitles** section, write "no subtitles offered on this video". Otherwise write what happened (no words, or words that stayed). Screenshot (' +
        SCREENSHOT +
        ").",
    },

    "b4-s-mute": {
      before: PHONE + " Settings \u203a Track map \u203a **Show the whole race** OFF.",
      steps: OPEN_SINGLE.concat([
        SHOW_LAP,
        goToLap(20),
        "Tap the speaker icon in the top bar (mute). The icon shows a crossed-out speaker; the race sound stops.",
        "Tap **Radio** and tap a clip.",
        "Tap the crossed-out speaker again.",
      ]),
      expect:
        "Mute stops the race sound. A radio clip still plays and you hear it while muted. Tapping again brings the race sound back.",
      wrong: 'Write which step didn\'t do that (for example "the clip was silent while muted").',
    },

    "b4-s-pip": {
      before: PHONE,
      steps: OPEN_SINGLE.concat([
        "Tap the picture once so the controls show. Tap the picture-in-picture icon in the top bar (a rectangle with a small arrow).",
        "A small window plays the race. Look at it.",
        "Tap the small window once to show its buttons, then tap the button that brings it back to full screen (a rectangle with an arrow, top corner of the window).",
        "Now, with the race playing in the app, swipe up from the bottom edge to go to the home screen.",
        "Tap the small window, then its return button.",
      ]),
      expect:
        "The picture-in-picture button opens a small playing window. Leaving the app also starts it by itself. The window's return button brings you back to the app with the race full screen.",
      wrong:
        "Write which way failed (the button, leaving the app, or coming back), and what you saw instead.",
    },

    "b4-s-pip-close": {
      before: PHONE,
      steps: OPEN_SINGLE.concat([
        "Tap the picture once so the controls show. Tap the picture-in-picture icon in the top bar. The small window shows.",
        "Tap the \u2715 at the top left of the player to close it. Look around the screen for the small window.",
        "Open the single-feed player again (repeat the opening steps). Start picture in picture again.",
        "Tap **Map**, then tap a car on the map: the player switches to that car's onboard. Look for the small window.",
        "Go to the home screen (swipe up from the bottom edge) and look there too.",
      ]),
      expect:
        "After closing the player, or tapping a car, while the small window shows, no window is left behind (not in the app, not on the home screen).",
      wrong:
        "Write which action left a window, and whether it was playing, black, or frozen. Screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-s-lock": {
      before: PHONE,
      steps: OPEN_SINGLE.concat([
        "Let it play for 10 seconds.",
        "Press the side button once to lock the phone. Press it again to wake the screen (don't unlock).",
        "Look at the lock screen's player: it should say Apex DuoView. Tap pause, then play, then the skip buttons.",
        "Unlock. Swipe down from the top right corner to open Control Centre and do the same on its player tile.",
      ]),
      expect:
        "The lock screen and Control Centre show Apex DuoView with play, pause and skip, and each works on the race.",
      wrong:
        "Write where it was missing (lock screen or Control Centre) and which button did nothing. Screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-s-lock-gone": {
      before: PHONE,
      steps: OPEN_SINGLE.concat([
        "Let it play for 10 seconds, then tap the \u2715 at the top left to close the player.",
        "Press the side button to lock, press it again to wake the screen: look for an Apex DuoView player on the lock screen.",
        "Unlock and swipe down from the top right corner for Control Centre: look at the music tile.",
        "Open the single-feed player again. Tap **Map**, tap a car on the map; tap **Map** again if needed and tap another car (two car taps in all).",
        "Close the player with the \u2715. Check the lock screen and Control Centre again.",
      ]),
      expect:
        "After closing the player, no Apex DuoView entry is on the lock screen or in Control Centre, also after the two car taps.",
      wrong:
        "Write when the entry was still there (after a plain close, or after the car taps) and whether its buttons did anything. Screenshot (" +
        SCREENSHOT +
        ").",
    },

    "b4-s-tap": {
      before: PHONE + " Settings \u203a Track map \u203a **Show the whole race** OFF.",
      steps: OPEN_SINGLE.concat([
        SHOW_LAP,
        goToLap(20),
        "Tap **Radio** in the top bar and tap a clip so it plays.",
        "While the clip plays, tap a car on the map.",
        "Watch the Radio panel for 10 seconds.",
      ]),
      expect:
        'The clip stops, the player switches to that car\'s onboard, and the radio list is empty for a moment while the new feed loads ("Radio shows up here as it happens."). That is expected; then it fills again.',
      wrong:
        "Write if the clip kept playing, or if the list stayed empty after the new feed was playing for more than 10 seconds.",
    },
  });
})();
