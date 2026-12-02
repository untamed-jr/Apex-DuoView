// Stage 3a, on the phone (the real Duo), Beta 7 and Beta 6: step-by-step instructions, keyed by the checklist row id.
// Everything here runs on the real iPhone Duo with Settings › Debug › Simulate fold OFF.
(function () {
  // Shared openings, so every row can start from a known place.
  var OPEN_SETTINGS = "Open the Apex DuoView app on the Duo. If a video is playing, close it first (tap the video once so the controls show, then tap the **X** at the top left). Tap **Settings** (the gear, top right).";
  var FOLD_OFF = "In Settings, scroll to the very bottom, to **Debug**. Check that **Simulate fold** is off (grey). If it is green, tap it so it goes grey.";
  var EXPERIMENTS = "In Settings, scroll down to **Experiments** (just above **Debug**, near the bottom).";
  var SP_REPLAY = "Open the São Paulo race replay: tap **Archive** in the bar at the bottom of the screen, scroll to **Seasons**, tap **2026**, tap the São Paulo weekend (its name has São Paulo in it), then tap the **Race** tile in the row of sessions.";
  var MULTI = "On the race's page, tap **Watch multiview**. Wait until the pictures move.";
  var SINGLE = "On the race's page, tap the first feed in the list under **Watch multiview** (the main broadcast). It plays full screen.";
  var CONTROLS = "If the buttons at the top aren't showing, tap the video once (in the multiview you can also tap the small **•••** at the top edge).";
  var SCREENSHOT = "To take a screenshot: press the side button and the volume-up button together, then let go.";
  var BOOK = "Book pose: hold the phone open part-way like a book you are reading, the hinge running up and down between your hands.";
  var LAPTOP = "Laptop pose: put the phone on a table with one half flat on the table and the other half standing up behind it like a laptop's screen, the hinge running left to right.";
  var NLC = "On the iPhone (not in the app), open the grey **Settings** app, tap **Developer**, then **Network Link Conditioner**. Turn on **Enable** and pick the **3G** profile. (The Developer menu is there because the app was installed from Xcode.)";
  var NLC_OFF = "When you're done, turn **Network Link Conditioner** off again (iPhone Settings › **Developer** › **Network Link Conditioner** › **Enable** off). Leaving it on slows every app.";

  Object.assign(window.STEPS, {

    // ───────────── Beta 7 ─────────────

    "p7-hinge": {
      before: "Phone only, Simulate fold off. Part 1 needs nothing playing. Parts 2 to 4 need the São Paulo race replay. Have something with a square corner (a book or a box) and, if you have one, a protractor.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Scroll back up to the **Fold** section. It shows **Posture**, **Hinge**, **Hinge angle**, **Fold**, **Screen**, **Safe edges** and **Source**. **Source** must read **Device**; if it reads **Simulated**, go back to step 2.",
        "Accuracy, flat: open the phone fully and lay it flat on a table. Write down the **Hinge angle** (it should be close to 180°) and the **Posture** (it should read **Flat**).",
        "Accuracy, right angle: leave one half flat on the table and lift the other half until it stands straight up, at a right angle. Check it against the square corner of a book. Hold it still for 3 seconds and write down the **Hinge angle** (it should be close to 90°).",
        "If you have a protractor, do the same at about 135° (half-way between straight up and flat) and at about 45°. Write down the real angle and the number on screen each time.",
        "Report rate: start with the phone nearly closed and open it slowly to flat, taking about 5 seconds, while you watch the **Hinge angle** number. Write down whether it changes smoothly (a degree or two at a time, several times a second) or in big jumps (10° or more at a time), and whether it keeps changing right up to the moment you stop.",
        "Hold the phone open at about 100° in your hand, as still as you can, for 10 seconds. Write down whether the number moves by itself, and by how much.",
        "Standing detector: stand the phone half-open like a book on the table (hinge upright, about 90°) and let go. Watch **Hinge angle** for 15 seconds. Write down the lowest and highest numbers you see. (The Kitchen Board's standing detector needs it to stay within 3° for 15 seconds.)",
        "The hinge mixer: still in Settings, find **Team radio** and turn on **Hinge mixer**. Tap **Done** (top right).",
        SP_REPLAY,
        MULTI,
        "Hold the phone in book pose. Open it slowly from about 70° to about 160° and back over 10 seconds. A small bar appears near the top each time the mix changes, for 2 seconds: either **Commentary ◀━━●━━▶ Radio** with the dot moving, or **No radio to mix yet**. Write down whether it follows your hand smoothly, lags, or jumps.",
        "Close the video (tap it once, then the **X** top left). Tap **Settings**, and in **Team radio** turn **Hinge mixer** off again (the dial in the next steps does nothing while the mixer is on).",
        EXPERIMENTS + " Turn on **Hinge dial**. Tap **Done**.",
        SP_REPLAY,
        MULTI,
        "The dial's feel: hold the phone in book pose and press play. Open it slowly from about 80° to nearly flat (170°), taking about 10 seconds. The layout changes in steps and a small label names each one for 2 seconds: **Data**, then **Picture and data**, then **Picture**. Then close it slowly back.",
        "Write down whether each change of layout while the race plays feels good or jarring.",
        "The resting hand: open to where **Data** turned into **Picture and data** (about 100°) and hold it there in your hand for 30 seconds, as you would while watching. Then do the same where **Picture and data** turned into **Picture** (about 130°).",
        "Do the same in laptop pose: " + LAPTOP + " Move the upper half slowly back and forth through the same angles."
      ],
      expect: "Hinge angle within about 5° of the real angle at flat, 90° and the others; it updates several times a second while the phone moves and stays still when the phone is still; standing on the table it stays within 3° for 15 seconds. The mixer bar follows your hand without big jumps. The dial changes layout at roughly 95° to 105° and 125° to 135°, names each stop for 2 seconds, and doesn't flick back and forth while your hand rests near a change point. If you tap **Switch layout** yourself, the label **Dial paused** shows and the dial stops until you change pose.",
      wrong: "Write down the real angle and the angle on screen for each pose, whether the number jumps or lags (how many degrees, how long), the lowest and highest numbers while standing still, and for the dial which change felt jarring or which stop flicked back and forth at what angle. A screen recording helps: swipe down from the top-right corner for Control Center and tap the record button (round dot) before you start; tap the red indicator at the top to stop."
    },

    "p7-feeds": {
      before: "Takes about 1 hour 30 minutes (a race's length). Charge the phone to 100%, then unplug it. A replay is fine; a live session is better if one is on. Have a notepad and a clock.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        EXPERIMENTS + " Turn on **More than four feeds**. Tap **Done**.",
        SP_REPLAY,
        MULTI,
        "Write down the time, the battery percentage (top right of the screen, or in Control Center: swipe down from the top-right corner), and how warm the back of the phone feels (cool, warm or hot).",
        CONTROLS + " Tap **Feeds** (top right). You see a list of slots: **Main**, **2**, **3** and so on up to **9**.",
        "Tap the first slot that says **Pick a feed**, then tap a feed in the list (any onboard). Repeat until slots **Main** to **6** each have a feed. Tap **Done**.",
        "Lay the phone open flat on a table (or hold it in the pose you'd use to watch). Watch for 10 minutes. Count stalls: a tile that freezes, spins, or shows **Paused to keep the main feed smooth**.",
        "Tap **Feeds** again and fill slots **7**, **8** and **9** the same way. Tap **Done**. Watch for another 10 minutes and count stalls again.",
        "Every 15 minutes from the start, write down: the time, how many feeds are showing pictures, the battery percentage, how warm the phone feels, and whether the line **The phone is warm — showing four feeds** shows at the top of the screen.",
        "If that line shows, write down the time. Feeds 5 to 9 should stop on their last picture. Keep watching: write down the time they start moving again (they should come back about 2 minutes after the phone has cooled down).",
        "If iOS itself shows a temperature warning (a screen saying the iPhone needs to cool down), stop the test and write down the time.",
        "Keep going until the end of the race replay (about 1 hour 30 minutes). Write down the final battery percentage."
      ],
      expect: "You end with a short table of time, feeds playing, battery and warmth. From the app: up to nine feeds play; when the phone gets hot enough, the line **The phone is warm — showing four feeds** shows and feeds 5 to 9 freeze on their last picture, while the main feed and the one marked **SOUND** keep playing; they come back once the phone has stayed cool for 2 minutes.",
      wrong: "Write down how many feeds were playing when stalls started, the times the warm line came and went, the battery at each check, and anything iOS showed. " + SCREENSHOT + " Take one of the warm line. If the app closes by itself, write down the time (the crash log can be collected later from the Mac in Xcode › Window › Devices and Simulators)."
    },

    "p7-cuts": {
      before: "Needs the São Paulo race replay and good Wi-Fi for part 1. Part 2 slows the network on purpose with iPhone's Network Link Conditioner. Have a stopwatch (the Clock app on another phone is fine).",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        EXPERIMENTS + " Turn on **Watch This Corner**. Tap **Done**.",
        SP_REPLAY,
        MULTI,
        CONTROLS + " Tap **Feeds**. Put an onboard in each of the four slots (**Main**, **2**, **3**, **4**): tap a slot, then tap an onboard (a feed with a driver's name and number). Choose four drivers who start near each other at the front. Tap **Done**.",
        "Drag the round handle of the progress bar at the bottom to the very start of the race, just before the lights go out.",
        "Tap **Watch This Corner** in the top bar. In the sheet **Pick a corner**, tap **Turn 1**.",
        "Press play. A label shows at the top, such as **HAM into Turn 1** or **Waiting for a car at Turn 1**, with **Only cars with an onboard playing** and a **Stop** button.",
        "Watch the first lap. Each time one of your four cars reaches Turn 1, the big tile should jump to that car's onboard. For each cut, time how many seconds it takes until the new big picture looks sharp (not blurry or blocky).",
        "Write down whether each cut is a straight jump (expected: no sliding) and whether a run of cuts is comfortable to watch.",
        "Tap **Stop**. The tiles go back to where they were before the cuts.",
        "Part 2, a struggling phone: leave the app. " + NLC,
        "Go back to Apex DuoView. Drag back to just before the lights go out, tap **Watch This Corner**, tap **Turn 1**, and press play.",
        "Watch the first lap again. Look for the big picture stuttering or freezing during the run of cuts, and for small tiles showing **Paused to keep the main feed smooth**. Write down what you see and when.",
        NLC_OFF
      ],
      expect: "Each cut is a straight jump with no slide; the new big picture is blurry for a moment and sharp within a few seconds (write down how many). Tapping **Stop** puts the tiles back. On the slow network, either the small tiles pause with **Paused to keep the main feed smooth** and the big picture keeps playing, or (the risk being checked) the big picture stalls while cuts keep coming, because every cut restarts the 10-second wait before the app counts a struggle.",
      wrong: "Write down the seconds to sharpen for each cut, any cut that slid instead of jumping, and on the slow network whether the big picture froze and for how long. A screen recording is the best record (Control Center › the record button)."
    },

    "p7-english": {
      before: "Voice questions must be off at the start. Phone only, Simulate fold off.",
      steps: [
        "On the iPhone, open the grey **Settings** app (not the app's own Settings). Tap **Privacy & Security**, then **Speech Recognition**.",
        "If **Apex DuoView** is in the list, turn its switch off and write down that it was listed. If it isn't listed, write that down (the app hasn't asked yet, which is fine for this test).",
        "Open Apex DuoView. " + OPEN_SETTINGS.replace("Open the Apex DuoView app on the Duo. ", ""),
        FOLD_OFF,
        EXPERIMENTS + " Tap the **Voice questions** switch to turn it on.",
        "Watch what happens and write down exactly what you see. One of these: a line under the switch saying **Voice questions need on-device English speech on this iPhone** (the switch goes back off); or iOS asks for the microphone (tap **Allow**), and then either iOS asks for speech recognition, or the switch goes back off with **Microphone or speech recognition is off for Apex DuoView — turn them on in Settings**.",
        "Go back to the grey iPhone **Settings** app › **Privacy & Security** › **Speech Recognition** and turn **Apex DuoView** on (if it's listed).",
        "Back in Apex DuoView's Settings, turn **Voice questions** on again. Allow anything iOS asks. Write down whether the switch stays on.",
        "Tap **Done**. " + SP_REPLAY,
        MULTI,
        CONTROLS + " Press and hold **Ask** in the top bar (it turns into **Listening…**). Keep holding and say clearly: Where is Hamilton? Then let go.",
        "Look at the card near the top: it shows the words it heard in quotes, and an answer under them."
      ],
      expect: "On-device English is offered: the switch is not refused with the on-device English line, either time. The first time (speech recognition not allowed), the refusal, if any, is about the microphone or speech recognition, not English. Once allowed, the switch stays on, the words appear while you speak, and an answer such as **Hamilton is P5, …** shows under them.",
      wrong: "Copy the exact line shown under the switch each time and whether it was the first or second try. " + SCREENSHOT + " Take one of the Experiments row. If holding **Ask** shows no words at all, write down what the card said."
    },

    "p7-airplane": {
      before: "Voice questions must already be on and allowed (do the row 'On-device English on the Duo' first). Needs the São Paulo race replay.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Tap **Done**. " + SP_REPLAY,
        MULTI,
        "Drag the round handle of the progress bar at the bottom to about the middle of the race (around lap 30). Let it play for 10 seconds, then tap pause (the play/pause button at the bottom).",
        "Swipe down from the top-right corner of the screen to open Control Center. Tap the aeroplane icon so it turns orange. If the Wi-Fi icon is still blue, tap it too so it goes grey. Swipe up to close Control Center.",
        CONTROLS + " Press and hold **Ask**, say: Where is Hamilton? Let go. Read the card.",
        "Do the same for each of these, one at a time: Gap between Norris and Piastri? / What tyres is Verstappen on? / How many laps to go? / When is the next race?",
        "Ask one thing that isn't a race question (for example: What's the weather?).",
        "Open Control Center again and turn aeroplane mode off (and Wi-Fi back on)."
      ],
      expect: "Every example still answers with aeroplane mode on: a position (**Hamilton is P…**), a gap (**… is … behind …**), tyres (**Verstappen is on … softs/mediums/hards …**), laps (**Lap 30 of 71, 41 to go.**) and the next race from the calendar. The non-race question gets the help line **Ask about positions, gaps, tyres, stops, the lap, the flag, the fastest lap or the next session.**",
      wrong: "For each question, write down what the card showed in quotes (what it heard) and the answer, or that nothing came. " + SCREENSHOT
    },

    "p7-route": {
      before: "Voice questions must already be on and allowed. You need AirPods (paired with the Duo), and for the last part an Apple TV or AirPlay TV on the same Wi-Fi. For the call part, a second phone that can call the Duo.",
      steps: [
        "Put your AirPods in and check they're connected (swipe down from the top-right corner: the music tile shows AirPods).",
        OPEN_SETTINGS,
        FOLD_OFF,
        "Tap **Done**. " + SP_REPLAY,
        SINGLE,
        "Press play. Listen in the AirPods: the commentary should sound full and clear (music quality).",
        CONTROLS + " Press and hold the microphone button in the top bar (that's **Ask**; it turns red while it listens). Speak towards the phone: Where is Hamilton? Let go.",
        "While you held it, the race sound should have gone quiet. Write down whether the words appeared on the card (the phone's own microphone heard you).",
        "After you let go, write down: did the race sound come back in the AirPods within about a second, and does it sound as good as before, or thin and muffled like a phone call?",
        "Siri while held: press and hold **Ask**, and while still holding it, press and hold the phone's side button until Siri appears. Let go of everything, swipe Siri away. Write down whether the race sound comes back, in the AirPods, at full quality.",
        "A call while held: ask someone to call the Duo. While it rings, press and hold **Ask**. Answer the call, talk for a few seconds, hang up. Go back to Apex DuoView. Write down whether the race sound comes back and whether **Ask** still works (try it once).",
        "AirPlay: take the AirPods out. Tap the video so the controls show, tap the AirPlay button (the screen with a triangle, top right) and pick your TV. The race plays on the TV.",
        "Press and hold **Ask** on the phone and ask a question. Write down where the sound is while you hold it (TV, phone, nowhere) and whether the TV keeps the picture.",
        "Let go. Write down whether the sound goes back to the TV.",
        "To finish, tap the AirPlay button again and pick the iPhone."
      ],
      expect: "With AirPods: your question is heard by the phone's own microphone, the AirPods stay in music quality (no switch to call quality), and the race sound comes back on release, also after Siri or a call. With AirPlay: the TV keeps the picture; the open question is whether the sound leaves the TV while **Ask** is held, and it should come back to the TV on release.",
      wrong: "Write down, for each part, where the sound came out, whether it sounded like a phone call, and whether it came back by itself. A video of the phone and TV taken with another phone helps (screen recordings don't capture AirPods)."
    },

    "p7-outer": {
      before: "Do this row BEFORE the row 'FairPlay, a TV, heat with both screens'. Connecting a TV or AirPlay display makes the app forget that the outer screen wasn't offered, which would hide this row's answer. Disconnect any AirPlay or screen mirroring now. You need a table, and ideally a second person sitting opposite.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        EXPERIMENTS + " Turn on **Two-audience tent**. Tap **Done**.",
        SP_REPLAY,
        MULTI,
        LAPTOP + " Open it to about 110°.",
        "Walk round to the other side of the table (or ask the person there). Look at the small outer screen on the back of the phone. Write down: is it on? What does it show (the race picture, black, the Lock Screen, nothing)? Which half is it on: the half standing up, or the half lying on the table? Which way up is it for someone sitting opposite?",
        "Back on your side: " + CONTROLS + " Tap **Tent** in the top bar. A small panel opens with **Outer screen** (◀ **Picture** ▶) and **Driver** (◀ a code ▶).",
        "Tap ▶ next to **Picture** to step to **Radio**, then to **Gap**. Each time, check the outer screen follows. Step back to **Picture**. Swipe the panel down to close it.",
        "Turn the phone round so the other half lies on the table (the outer screen's half now stands up, or the other way). Look at the outer screen again and write down what you see.",
        BOOK + " Stand it on the table like that, the inner screens facing you. Look at the outer screen from the other side and write down what you see and which way up.",
        "The 'not offered' line: keep the multiview open, playing, in book or laptop pose, without touching anything, for 70 seconds (count with a clock).",
        CONTROLS + " Tap **Tent**. Write down whether the line **The outer screen isn't offered to apps while the phone is open** shows in the panel.",
        "Close the multiview (tap the **X** top left). Tap **Settings**, scroll to **Experiments**, and write down whether the same line shows under **Two-audience tent**."
      ],
      expect: "One of two answers, both useful. Either the outer screen shows the race to the person opposite (Picture is the main feed; Radio and Gap follow the panel) and you've noted which half and which way up, in laptop and in book; or the outer screen isn't offered, and after about a minute the line **The outer screen isn't offered to apps while the phone is open** shows in the Tent panel and under the switch.",
      wrong: "A problem is: nothing on the outer screen AND no line after 70 seconds, or the outer screen showing the tent upside-down for the person opposite. Take a photo of the outer screen with another phone, and write down the pose, which half, and what it showed. " + SCREENSHOT + " Take one of the Experiments row."
    },

    "p7-outer-more": {
      before: "Do 'The outer screen while open' first. Two-audience tent must be on. For the TV part: an Apple TV or AirPlay TV on the same Wi-Fi, or a USB-C to HDMI adapter and a TV. For the heat part: about 1 hour 30 minutes, phone charged to 100% and unplugged.",
      steps: [
        "FairPlay (only if the outer screen showed the tent in the previous row): " + SP_REPLAY.charAt(0).toLowerCase() + SP_REPLAY.slice(1),
        MULTI,
        LAPTOP + " " + CONTROLS + " Tap **Tent** and set **Outer screen** to **Picture**.",
        "From the other side, write down: does the outer screen show the moving race picture, or a black box where the picture should be?",
        "If a live session is on F1 TV, repeat with it (live video is protected by FairPlay): tap **Race Weekend** at the bottom, tap the tile under **Live now**, tap **Watch multiview**, and check the outer screen's Picture page again.",
        "A TV as the outer screen: close the multiview. Swipe down from the top-right corner for Control Center, tap **Screen Mirroring** (two overlapping rectangles) and pick your TV, or plug in the HDMI adapter.",
        "Open the replay's multiview again (Watch multiview) and hold the phone in book or laptop pose. Look at the TV: it should show the tent's page (the race picture on Picture). Lay the phone flat: the TV goes black. Close the multiview: the TV goes black.",
        "Disconnect the TV (Control Center › **Screen Mirroring** › **Stop Mirroring**, or unplug).",
        "Tap **Settings**, scroll to **Experiments**: write down whether the line **The outer screen isn't offered to apps while the phone is open** is gone from under **Two-audience tent** (expected: gone, for good).",
        "Heat with both screens (only if the outer screen showed the tent): open the replay's multiview from the start of the race, laptop pose on a table, Tent on **Picture**. Write down the time, battery percentage and how warm the phone feels.",
        "Every 15 minutes, write down the battery and the warmth, until the end of the race."
      ],
      expect: "The outer Picture page shows the moving video (if it's black, FairPlay is blocking it on the second display: note it). A TV or AirPlay display gets the tent in book or laptop with a multiview open, and is black otherwise; once it has connected, the 'not offered' line is gone. Battery and warmth figures written down for a whole race.",
      wrong: "Write down which part failed, replay or live, TV or AirPlay. Take a photo of the black outer screen or TV with another phone. If the phone gets hot enough that iOS warns you, stop and write down the time."
    },

    "p7-turned": {
      before: "Race Table needs the phone open flat and sideways (wider than tall). Two people at the two short ends of the phone is best; alone, walk round the table.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        EXPERIMENTS + " Turn on **Race Table**. Tap **Done**.",
        "Open the phone fully and hold it sideways, so the crease runs from the top of the screen to the bottom and the screen is wider than tall. Wait until the app turns to fit.",
        SP_REPLAY,
        MULTI,
        CONTROLS + " Tap **Feeds**. Make sure at least slots **Main** and **2** have a feed (two onboards are best). Tap **Done**.",
        "Lay the phone flat on the table, still sideways. Watch for 10 seconds: write down whether the whole screen turns round by itself. Then turn the phone a quarter turn on the table and back, and write down whether the screen turns.",
        CONTROLS + " Tap **Switch layout** again and again until the two halves each turn to face outwards, towards the two short ends (the Race Table is the last layout before it starts again).",
        "Stand at the left end. Your half should read the right way up for you: a picture, and under it a strip like **HAM P4 · 1.2 to NOR** with **Change car** and **Sound here**.",
        "Tap **Sound here** on your half. The **SOUND** badge should move to your picture and you hear your car.",
        "Tap **Change car** on your half. Your half's car should change to the next car in the running order (the code on your strip changes).",
        "Tap each button near its edges and corners. Write down any tap that did nothing or hit the wrong thing.",
        "Tap once on the other half's picture. The two halves' cars should swap (the main feed changes).",
        "Put one finger on your half's picture and drag it onto the other half's picture, then lift. The two cars should trade places.",
        "Walk to the right end (or ask the other person) and repeat the last five steps from that side."
      ],
      expect: "Every button answers exactly where it is drawn on both halves; a tap on a picture swaps the two halves' feeds; a drag from one picture onto the other trades them. You have written down whether the whole screen turned when the phone lay flat or was turned on the table.",
      wrong: "Write down which half, which button or gesture, and what happened instead (nothing, the wrong button, the wrong half). A screen recording shows where the taps landed (Control Center › the record button). If the screen turned by itself, write down when."
    },

    "p7-foldframe": {
      before: "Race Table must be on (see 'Touch on a turned half'). Phone open flat and sideways on a table.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Open the phone fully and hold it sideways (the crease from top to bottom). Scroll to the **Fold** section and write down what **Fold** says: either **None**, or numbers like x 456, y 0, 40 × 600. Write down **Screen** too.",
        "Lay the phone flat on the table and write down **Fold** again.",
        "Tap **Done**. " + SP_REPLAY,
        MULTI,
        CONTROLS + " Tap **Switch layout** until the Race Table shows (the two halves face outwards).",
        "Look closely at the gap between the two halves. Write down whether the gap sits exactly over the crease, and whether any picture, text or button lies across the crease.",
        CONTROLS + " Tap **Switch layout** until the Strategy Lab shows (or tap **Strategy** in the top bar). Write down whether its middle gap lines up with the crease too, and whether any numbers or lines lie across it.",
        "Switch back to the Race Table. Stand at one short end at arm's length (about 1 metre), as someone across a table would. Write down whether you can read the strip's driver code, position and gap.",
        "Go to the other end and read the other half's strip from there."
      ],
      expect: "If **Fold** gave numbers, the two halves split exactly at the crease. If it said **None**, they split at the middle with a strip of about 40 points (roughly 6 mm) left clear over the crease. Strategy's gap sits in the same place. Each strip is readable from its own end at arm's length.",
      wrong: "Write down the **Fold** value, where the gap sat compared with the crease, and what lay across it. Take a photo of the crease up close with another phone. Write down which strip was hard to read and from how far."
    },

    "p7-refresh": {
      before: "Best done during a live session (a live feed refreshes when its connection drops). Race Table must be on. The second part uses iPhone's Network Link Conditioner. This is a bug check: it may be hard to set up; if nothing happens, say so.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Tap **Done**. Open the phone fully, sideways, and lay it flat on the table.",
        "If a session is live: tap **Race Weekend** at the bottom, tap the tile under **Live now**, then tap **Watch multiview** (pick **Watch live** if asked). If nothing is live, use the São Paulo race replay instead: " + SP_REPLAY.charAt(0).toLowerCase() + SP_REPLAY.slice(1) + " Then tap **Watch multiview**.",
        CONTROLS + " Tap **Feeds** and put feeds in slots **Main**, **2** and **3**. Tap **Done**. Tap **Switch layout** until the Race Table shows.",
        "Write down the car on the right half's strip. Tap **Change car** on that half, and straight away swipe down from the top-right corner and tap the aeroplane icon (aeroplane mode on). Wait 10 seconds, then turn aeroplane mode off and close Control Center.",
        "Watch the right half for 1 minute. Write down whether the new car arrives once the feeds come back, and how long it took.",
        "Part 2, paused feeds: leave the app. " + NLC,
        "Go back to the multiview. Wait until a picture shows **Paused to keep the main feed smooth** (it can take a minute or two).",
        "While it shows, tap **Change car** on a half. Write down what happens: the paused pictures should start moving again (any feed pick brings them back), and the new car should arrive.",
        "Watch for 1 minute. What must NOT happen: while a picture shows **Paused to keep the main feed smooth**, a car you picked earlier suddenly lands on a half.",
        NLC_OFF
      ],
      expect: "A car picked with **Change car** waits while the feeds refresh, then lands on its half once they are back. No car lands on a half while pictures show **Paused to keep the main feed smooth**.",
      wrong: "Write down the time, live or replay, what you tapped, which car you picked, and when (or whether) it landed. If a car landed while a picture was paused, that's the bug: note it. A screen recording is the best record (Control Center › the record button)."
    },

    "p7-motion": {
      before: "Do the row 'The standing pose' (Beta 6, below) first: the board only starts by itself when the app reads the phone as Book. Needs the São Paulo race replay and a steady table. Have a stopwatch.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        EXPERIMENTS + " Turn on **Kitchen Board starts by itself**. Write down whether iOS asks for any permission (it shouldn't: no pop-up at all).",
        "Tap **Done**. " + SP_REPLAY,
        SINGLE,
        "Press play and wait until the timing has loaded (tap the video: the **Kitchen Board** button shows in the top bar).",
        "Stand the phone on the table half-open like a book: hinge upright, the two halves at about 90°, the inner screens facing you. Let go. Don't touch it or the table.",
        "Start the stopwatch as you let go. After about 15 seconds the Kitchen Board should open by itself over the video: the running order in big type on one side, the lap, flag and leader on the other. Write down the seconds.",
        "Pick the phone up. The board should close and the video show again.",
        "Repeat at about 70° (more closed), then about 120°, then about 145° (nearly flat). Write down the seconds each time, or that it didn't open within 30 seconds.",
        "Turn the phone round so the other half faces you, stand it at about 90° and repeat once.",
        "Write down whether any permission pop-up appeared at any point."
      ],
      expect: "No permission prompt ever. The board opens about 15 seconds after you let go, at every angle between about 60° and 150°, whichever half faces you, and closes when you pick the phone up. (If it never opens, the phone's motion readings may not say the screen is upright, which is the open item O7.)",
      wrong: "Write down each angle tried and whether and when the board opened. If it never opens, also write down what **Settings › Fold › Posture** said while it stood (it must be **Book**). A video of the phone standing, taken with another phone, helps."
    },

    "p7-false": {
      before: "Kitchen Board starts by itself must be on and working on a table (do 'CoreMotion on the Duo' first). Needs the São Paulo race replay playing, a second phone for the call, and if you have them a phone stand and a desk fan. Never test in a car while you are driving: be a passenger, or parked.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Tap **Done**. " + SP_REPLAY,
        SINGLE,
        "Press play and wait 10 seconds for the timing to load.",
        "Phone stand: put the phone half-open in a phone stand for 30 seconds. Write down whether the board opened (and after how many seconds).",
        "Lap: sit down and rest the phone half-open on your lap for 30 seconds. Write down whether the board opened.",
        "Dashboard (as a passenger, or parked with the engine running): put it half-open in a car holder or on the dashboard for 30 seconds. Write down whether it opened.",
        "Shaking: stand it on a table while someone taps the table now and then, or next to a fan blowing on it, for 60 seconds. Write down whether it opened.",
        "Pick-up after the side button: stand it on a steady table, let the board open by itself, then press the side button (the screen goes dark). Pick the phone up, keep it in your hand, wake and unlock it. Write down whether the board is closed (video showing).",
        "Pick-up after Control Center: stand it again, let the board open, swipe down from the top-right corner for Control Center, pick the phone up, swipe Control Center away. Write down whether the board is closed.",
        "Pick-up after a call: stand it again, let the board open, ask someone to call the Duo, pick the phone up and answer, hang up after a few seconds, go back to Apex DuoView. Write down whether the board is closed.",
        "Closing by hand: stand it again and let the board open. Tap the board once (buttons appear for 4 seconds) and tap **Close** (low on the right-hand side). Leave the phone standing for 60 seconds. The board must not open again.",
        "Now pick the phone up, stand it again and let go. After about 15 seconds the board should open again."
      ],
      expect: "Write down which of the stand, lap and dashboard opened the board (that's the finding; a stand that holds the phone still may well open it). A shaking table or a fan never counts as still: no board. After the side button, Control Center or a call, picking the phone up closes the board. After **Close**, it stays closed while the phone keeps standing, and opens again only after you pick the phone up and stand it again.",
      wrong: "Write down which case, what happened, and how many seconds after you set the phone down. If the board stayed open after a pick-up, or opened again after **Close** without a pick-up, that's a bug: write down the exact order of what you did."
    },

    "p-struggle-seek": {
      before: "This is a known, parked gap: you are measuring it for the owner, not expecting it to be fixed. Needs the São Paulo race replay and a slow network (Network Link Conditioner). Have a stopwatch.",
      steps: [
        NLC,
        "Open Apex DuoView. " + OPEN_SETTINGS.replace("Open the Apex DuoView app on the Duo. ", ""),
        FOLD_OFF,
        "Tap **Done**. " + SP_REPLAY,
        MULTI,
        CONTROLS + " Tap **Feeds** and fill all four slots (**Main**, **2**, **3**, **4**). Tap **Done**.",
        "Drag the progress bar to about the middle of the race and press play. If nothing struggles after 2 minutes, tap the speed button at the bottom (it shows **1×**) and pick **2×**.",
        "Wait until one or more small pictures show **Paused to keep the main feed smooth**. Look at what the paused picture shows (which car, where).",
        "Drag the round handle of the progress bar back by about 5 minutes and let go. Start the stopwatch.",
        "Watch the paused picture without touching it. Write down how many seconds it keeps showing the later moment (from before you dragged back) before it changes to the earlier moment or starts moving.",
        "Do it once more, and this time tap the paused picture right after dragging back. Write down what happens (the tap brings paused pictures back).",
        NLC_OFF
      ],
      expect: "After dragging back, a paused picture may keep the later frame for up to 30 seconds, or until you tap it; then it shows the earlier moment. Write down the seconds; the owner decides for rc.1 whether to fix it.",
      wrong: "If a paused picture keeps the later frame for more than 30 seconds, or never changes, write down how long and take a screen recording (Control Center › the record button)."
    },

    // ───────────── Beta 6 ─────────────

    "p6-standing": {
      before: "Phone only, Simulate fold off, a steady table. The second part needs the São Paulo race replay.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Scroll up to the **Fold** section, so you can see **Posture** and **Hinge angle**.",
        "Stand the Duo half-open like a book on the table: hinge upright (straight up and down), the two halves at about 90° to 120°, the inner screens facing you (the room). Let go.",
        "Read **Posture**. Write it down (expected: **Book**), with the **Hinge angle**.",
        "Write down which screen is lit: the inner screens facing you, or the small outer screen.",
        "Pick the phone up. Tap **Done**. " + SP_REPLAY,
        SINGLE,
        "Press play. Tap the video so the controls show, and tap **Kitchen Board** in the top bar.",
        "Stand the phone on the table again the same way. Look at the board.",
        "Write down where things are: the running order (P1 to P10 with team bars, codes and gaps) and the facts (the lap, the flag's word, the leader, your driver).",
        "Tap the board once and tap **Close** (low on the right)."
      ],
      expect: "**Posture** reads **Book**. On the board, the running order is on the left screen half and the facts on the right, with nothing across the fold.",
      wrong: "Write down what **Posture** said (Flat, Laptop, Closed or Unknown) and the **Hinge angle**. If the board showed on the outer screen instead, write that down: it means iOS doesn't treat the standing pose as book. Take a photo of the phone standing with another phone."
    },

    "p6-island": {
      before: "Phone only. Needs the São Paulo race replay.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Scroll to the **Dynamic Island** section. If there is no such section, write that down and stop (it means the Island can't run at all). Check **Show on the Lock Screen and Dynamic Island** is on (green).",
        "Tap **Done**. " + SP_REPLAY,
        SINGLE,
        "Drag the round handle of the progress bar to around lap 15 and press play.",
        "Swipe up from the bottom edge of the screen to go to the Home Screen. The video keeps playing in a small floating window.",
        "With the phone open, look at the top of the inner screen around the camera: is there a black pill with a small coloured ring on the left and something like **P4** or **L16/71** on the right? Write down yes or no.",
        "Close the phone. Look at the top of the outer screen for the same pill. Write down yes or no.",
        "Press the side button to lock, then press it again (or tap the screen) to wake it without unlocking. Look at the Lock Screen on the outer screen: write down whether a banner shows the flag, the lap and a position.",
        "Open the phone. Lock and wake it the same way and look at the inner screen's Lock Screen. Write down whether the banner shows.",
        "Unlock, go back to Apex DuoView and close the video."
      ],
      expect: "You've written down which screens have a Dynamic Island, open and closed. If neither has one, the Lock Screen banner (flag, lap, position) is what the Duo shows, and that's fine.",
      wrong: SCREENSHOT + " Take one of each Island or Lock Screen banner you see. If there is no Island and no Lock Screen banner anywhere, that's a problem: write down whether **Show on the Lock Screen and Dynamic Island** was on."
    },

    "p6-outer": {
      before: "Phone only. Needs the São Paulo race replay. Check **Settings › Closed phone › Recap after the flag** is on (it is by default).",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Tap **Done**. " + SP_REPLAY,
        SINGLE,
        "Press play, with the phone open.",
        "Close the phone fully. Watch the outer screen for 10 seconds.",
        "Write down what it does: stays on showing the app (the race picture, or the closed phone's pages: Picture, Radio Scanner, Gap Thermometer), or turns off, or shows the Lock Screen or Home Screen.",
        "If it stayed on, leave it closed for 2 minutes and write down whether it is still on with the app in front.",
        "If it turned off, press the side button once and write down what the outer screen shows, and whether the race sound kept playing.",
        "The recap: open the phone. Drag the progress bar near the end, past the chequered flag (after the race finishes), and let it play.",
        "Close the phone. Watch the outer screen.",
        "If the outer screen turned off in step 6, wake it with the side button within 30 minutes and write down whether the recap plays then."
      ],
      expect: "Best case: the outer screen stays on with the app in front, and after the flag the recap plays on it: six silent cards, about 10 seconds each. If the outer screen turns off instead, the recap waits and plays the next time the outer screen shows the app, within 30 minutes.",
      wrong: "Write down exactly what the outer screen did after closing, and whether the recap played (now, later, or never). Take a photo of the outer screen with another phone."
    },

    "p6-bg": {
      before: "Takes about 2 hours for the long part (do it while charging). Needs the São Paulo race replay. Check **Settings › Dynamic Island**: both **Show on the Lock Screen and Dynamic Island** and **Alerts for red flags and safety cars** are on.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Tap **Done**. " + SP_REPLAY,
        SINGLE,
        "Drag the progress bar to around lap 14 and press play.",
        "Swipe up from the bottom edge to go to the Home Screen. The video keeps playing in a small floating window.",
        "Press the side button to lock, then wake the screen without unlocking. On the Lock Screen, find the app's banner: it shows the flag ring, the lap (for example **Lap 14/71**) and a position.",
        "Check the Lock Screen every 2 minutes for 10 minutes. Write down whether the lap number goes up (a lap takes about 1 minute 15 seconds).",
        "At lap 17 there is a yellow flag: write down whether the ring turns yellow. Later in the race there is a safety car: write down whether an alert (a sound or a banner) comes.",
        "Paused: unlock, tap the floating video window and tap pause. Lock the phone and wait 90 seconds. Wake it: the banner should say **Paused**.",
        "Unlock, press play in the floating window. Lock and wake again: **Paused** should be gone within a few seconds.",
        "The longest run: plug the phone in. Start the race replay from the very beginning, go to the Home Screen so it plays in the floating window, and leave it for the whole race (about 1 hour 40 minutes). Every 30 minutes, write down whether the Lock Screen banner is still there and still updating.",
        "Reminders: open Apex DuoView, close the video, tap **Settings**. In **Calendar**, turn on **Session reminders** (tap **Allow** if iOS asks) and leave **Only qualifying, sprints and races** off.",
        "Scroll to **Debug** and tap **Test reminder in 1 minute**. Lock the phone and wait. Write down whether the reminder arrives about 1 minute later."
      ],
      expect: "While the video plays in the background, the banner's lap and flag keep updating; the yellow at lap 17 shows; an alert comes at the safety car. After a long pause in the background the banner says **Paused** (each update goes stale after 60 seconds). The long run: write down when, if ever, the banner stopped updating or disappeared. The test reminder still arrives with all season reminders on (the app keeps at most 60 waiting, under iOS's limit of 64).",
      wrong: "Write down the times the banner stopped updating, any missing alert, and whether **Paused** showed. " + SCREENSHOT + " Take one of the Lock Screen when it looks wrong."
    },

    "p6-vote": {
      before: "Phone only. Needs the São Paulo race replay. Don't sign in on F1's page as part of this test; just note whether it asks.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "In **Debug**, tap **Show the Driver of the Day note**. Tap **Done**.",
        SP_REPLAY,
        SINGLE,
        "Press play. At the top right, under the top buttons, a note shows: **Driver of the Day — vote on F1's site**, with **Vote**, **Not now** and **Don't ask again**.",
        "Tap **Vote**. A sheet with F1's page slides up to half the screen.",
        "Write down: is the race still moving and its sound still playing behind the sheet?",
        "Write down what F1's page shows: the vote list, or a request to sign in (or a cookie notice first).",
        "Drag the sheet's top edge up so it fills the screen. Wait 10 seconds and write down whether the race sound is still playing.",
        "Tap **Done** at the top of the sheet. The sheet closes and the race is still there.",
        "Repeat once in the multiview: close the video, tap **Settings** › **Debug** › **Show the Driver of the Day note**, **Done**, open the race again and tap **Watch multiview**, then do the same steps."
      ],
      expect: "The note shows, **Vote** opens F1's page in a sheet, half height and full, and the race keeps playing behind it both ways. You've written down whether F1's page asks you to sign in (it doesn't share Safari's sign-in).",
      wrong: SCREENSHOT + " Take one of F1's page. Write down whether the race stopped, and at which sheet height."
    },

    "p6-misc": {
      before: "Four short checks; the last one takes a whole race (about 2 hours). Needs a charger, the São Paulo race replay, and space to stand 3 metres away.",
      steps: [
        "StandBy widget: open Apex DuoView once so it saves the calendar, then plug the Duo in to charge. Lock it, and stand it on its long side (landscape) against something so it stays still. Wait 10 seconds: StandBy shows a big clock.",
        "Swipe left on StandBy to the widgets. Press and hold a widget, tap the **+**, find the countdown widget listed under **Apex DuoView**, and add it. Tap **Done**. Write down whether it shows the next session and counts down.",
        "Readability: open Apex DuoView. If a video is playing, close it. Tap **Settings** (the gear, top right), scroll to **Debug** at the bottom and check **Simulate fold** is off (grey). Tap **Done**.",
        SP_REPLAY,
        SINGLE,
        "Press play. Tap the video and tap **Kitchen Board**. Stand the phone half-open like a book on a table.",
        "Walk 3 metres away. Write down whether you can read the drivers' codes, the gaps, the team colour bars and the tyre letters.",
        "Go back, tap the board, tap **Close**. Drag to lap 17 (a yellow flag) and open **Kitchen Board** again: from 3 metres, can you still read it on yellow?",
        "The lamp's brightness: close the video. Swipe down from the top-right corner and note where the brightness slider is. Close Control Center.",
        "Tap **Race Weekend** at the bottom, then **Countdown Lamp**. The screen dims. Tap the screen and tap **Close**. Open Control Center: the brightness should be back where it was.",
        "Open **Countdown Lamp** again. Press the side button to lock, then wake and unlock: the lamp should dim the screen again. Tap **Close**: brightness back to normal.",
        "Open **Countdown Lamp** again. Swipe up from the bottom edge to go to the Home Screen: the brightness should be normal there. Go back to the app: it dims again. Tap **Close**: back to normal.",
        "Over a race: check **Settings › Kitchen Board › Keep the screen on** is on. Charge to 100% and unplug. Open the race replay from the start, tap **Kitchen Board**, stand the phone and leave it for the whole race. Every 15 minutes write down the battery and how warm it feels.",
        "About 10 minutes after the chequered flag the board dims. Write down whether that dim level is comfortable.",
        "Close the board and the video, and look at a plain light screen (for example the grey iPhone Settings app) for faint shapes of the board left behind (burn-in). Write down what you see."
      ],
      expect: "The countdown widget shows in StandBy and counts down. The board reads from 3 metres, on black and on yellow. The brightness always goes back to what you had when the lamp closes, also after locking or going Home. Over a race: the battery and warmth are written down, the board dims about 10 minutes after the flag, and no shapes are left on the screen.",
      wrong: "Write down which check failed and what you saw. " + SCREENSHOT + " Take a photo from 3 metres with another phone for readability, and a photo of any burn-in."
    },

    "p6-cover": {
      before: "Three checks. Needs the São Paulo race replay. The podium part needs the outer screen to stay on when closed (see 'The outer screen when closed'). The last part needs an Android phone with Apex DuoView for Android 0.99.9.",
      steps: [
        OPEN_SETTINGS,
        FOLD_OFF,
        "Tap **Done**. " + SP_REPLAY,
        SINGLE,
        "Open the phone flat and press play. Tap the video and tap **Map**. Write down where the map and tower panels sit.",
        "Without closing the video, fold the phone to the book pose. " + BOOK + " The panels and controls should move to fit; nothing should sit across the fold. Write down what moved.",
        LAPTOP + " Write down where the panels and the bottom controls are.",
        "Close the phone fully: the outer screen shows the closed phone's pages. Open it flat again: the layout goes back to how it was in step 5.",
        "Tap the video and tap the Then and Now button (top bar). Its pane opens. Fold to book and back to flat: write down whether the pane and the controls follow, and whether the controls end at the fold in book.",
        "Podium: close the video. In **Settings › Closed phone**, check **Recap after the flag** is on. Tap **Done**, open the race again (tap the first feed), and drag the progress bar near the end, after the chequered flag, where the podium ceremony plays. Press play.",
        "Close the phone. The recap cards play on the outer screen over a dark layer. Write down whether you can see the podium video moving underneath, or whether it is too dark.",
        "Up next: open the phone, close the video, tap **Race Weekend**. Write down the order of the tiles in **Up next** at the top.",
        "On the same day, open Apex DuoView 0.99.9 on the Android phone and write down the order of its Up next. Compare the two lists."
      ],
      expect: "The single player's layout (map panels, the Then and Now pane, where the controls end) follows every real open and close made while it is playing. Under the recap, the podium video is either faintly visible or too dim: write down which. Up next's order is the same as Android 0.99.9's on the same day.",
      wrong: "Write down which pose the layout didn't follow and what stayed wrong. " + SCREENSHOT + " Take one in each pose that looks wrong, and a photo of the outer screen during the recap. For Up next, write both lists side by side."
    }
  });
})();
