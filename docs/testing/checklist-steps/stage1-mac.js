// 1 · On the Mac (the build): step-by-step instructions, keyed by the checklist row id.
Object.assign(window.STEPS, {
  "m7-e28-launch": {
    before:
      "You need the MacBook with the project open in Xcode (see Before you start: On the MacBook, then The simulator). **Two-audience tent** in the app's Settings › Experiments must be off; it is off unless you turned it on.",
    steps: [
      "In Xcode, click the device name at the top of the window (beside **DuoApp**) and choose **iPhone Duo**.",
      "Press Command (⌘) + R. Wait until the Simulator window shows the app. The first build can take a few minutes.",
      'Watch the simulator for 10 seconds: the opening (the logo and "Every lap, every angle."), then the welcome tour or the app\'s rooms.',
      "If the welcome tour shows, click **Skip** at the bottom left.",
      "Click the gear (**Settings**) at the top right. Scroll down to **Experiments** and check that **Two-audience tent** is off (its switch is grey). Click **Done** at the top right.",
      "Go to the simulator's home screen: press Shift (⇧) + Command (⌘) + H. The app is now in the background.",
      "Click the Xcode window and press Command (⌘) + . (the full stop key). This kills the app while it is in the background.",
      "Click the Simulator window. On the home screen, find the **Apex DuoView** icon (swipe left with the mouse if it isn't on the first page) and click it.",
      "Watch the simulator for 10 seconds.",
    ],
    expect:
      "Both times (from Xcode in step 2, and from the icon in step 8) the app opens and fills the screen: the opening, then the rooms with **Race Weekend**, **Paddock** and **Archive** along the bottom. No black or white empty screen, and the app does not close by itself.",
    wrong:
      "Mark **Problem**. In the note write which launch failed (from Xcode, or from the icon after the kill) and what the screen showed (black, white, the app closing). Take a screenshot of the simulator (click it, then Command (⌘) + S; it lands on the Desktop). In Xcode, show the console at the bottom (Shift (⇧) + Command (⌘) + C), click in it, select all (Command (⌘) + A), copy (Command (⌘) + C) and paste it into a message to Claude.",
  },
  "m7-e28-ext": {
    before:
      'The app running in the iPhone Duo simulator with **Two-audience tent** off: do steps 1 to 5 of the row "E28 off: the app launches and a window shows" first. You need to be signed in to F1 TV (see Before you start).',
    steps: [
      "Click the Simulator window so its menus show at the top of the Mac screen.",
      "In the menu bar click **I/O**, then **External Displays**, then the first screen size in the list.",
      "A second window opens: the external display. Wait 10 seconds and look at it, and at the phone window.",
      "In the app, open the São Paulo race replay (see Before you start: Signing in to F1 TV) and click **Watch multiview**.",
      "Wait 15 seconds. Look at both windows again.",
      "Click **I/O**, then **External Displays**, then **Disabled**. The second window closes.",
      "Watch the phone window for 10 seconds.",
    ],
    expect:
      "With the tent off, the external display does what iOS does for an app that doesn't use it, as before beta 7 (usually a copy of the phone's screen, or a plain screen). It never shows the tent's pages (Picture, Radio, Gap) on their own. The phone window keeps working: the feeds play, nothing freezes, and the app doesn't close when the display is added or removed.",
    wrong:
      "Mark **Problem**. Write what the second window showed, and at which step anything froze or closed. Take a screenshot of the whole Mac screen with Shift (⇧) + Command (⌘) + 3 (it lands on the Desktop), and copy the Xcode console as in the row above.",
  },
  "m7-deprec": {
    before: "On the MacBook. Nothing needs to be open except Terminal.",
    steps: [
      "Open Terminal: press Command (⌘) + Space, type Terminal and press Return.",
      "Type this line and press Return: cd ~/apexview-duo && git pull && bash scripts/check-build.sh",
      "Wait until it stops printing (a few minutes). Do not close the window.",
      'Find the line that starts "==> BUILD OK. Warnings:" and read the number after it.',
      'If the number is not 0, read the warning lines printed under it. Look for any of these words: SFSpeechRecognizer, SFSpeechAudioBufferRecognitionRequest, recordPermission, requestRecordPermission, installTap, configurationForConnecting, UISceneConfiguration, windowExternalDisplayNonInteractive, requestSceneSessionDestruction, and the word "deprecated".',
    ],
    expect:
      'The last lines read "==> BUILD OK. Warnings: 0." and no warning lines follow. (The owner\'s Mac gave 0 warnings on 2026-12-02.)',
    wrong:
      "Mark **Problem**. Select the warning lines in Terminal with the mouse, copy them (Command (⌘) + C) and paste them into the note and into a message to Claude. Keep the full log, build/sim/build.log in the apexview-duo folder, in case Claude asks for it.",
  },
  "m7-typecheck": {
    before:
      'On the MacBook. You can use the same build as the row "Deprecation warnings on Speech and the scene API"; you don\'t need to build twice.',
    steps: [
      "Open Terminal (Command (⌘) + Space, type Terminal, press Return).",
      "Type this line and press Return: cd ~/apexview-duo && bash scripts/check-build.sh",
      "Wait until it stops printing.",
      'If it ends with "Stopped: The build failed", read the lines above it and look for one that names DuoApp/Multiview/MultiviewView.swift and says the compiler is "unable to type-check this expression in reasonable time".',
    ],
    expect:
      'The build ends with "==> BUILD OK. Warnings: 0.": MultiviewView type-checks in time, and there is no "unable to type-check" line.',
    wrong:
      "Mark **Problem**. Copy the error lines (Command (⌘) + C) and send them to Claude, saying it is the MultiviewView type-check. The fix (moving the covered: expression into a computed property) is Claude's to make; don't edit the code yourself.",
  },
  "m7-e24-ekb": {
    before:
      "The app running in the iPhone Duo simulator and signed in (see Before you start). It needs a session with timing: the São Paulo race replay. This row keeps the hinge still while the board shows (the Mac half of the check); the real hinge is tried on the phone in T-E1 and T-E7.",
    steps: [
      "Click the gear (**Settings**) at the top right of the app.",
      "Scroll to **Team radio** and check that **Hinge mixer** is off. If it is on, click it to switch it off.",
      "Scroll down to **Experiments**. Switch on **Hinge dial**.",
      "Switch on **Kitchen Board starts by itself**.",
      "Scroll to the bottom, to **Debug**. Switch on **Simulate fold**.",
      "Click **Posture** (under Simulate fold) and choose **Book**.",
      "Drag the **Hinge angle** slider to about 115°.",
      "Scroll back up to **Experiments**. Under **Kitchen Board starts by itself**, click **More**, then click **Pretend the phone is standing**. From now you have 5 minutes to start the video.",
      "Go back and click **Done** at the top right.",
      "Open the São Paulo race replay (see Before you start) and click **Watch multiview**.",
      'Wait for the pictures and the timing to load. A small chip names the dial\'s stop for 2 seconds ("Picture and data" at 115°). Write down what each half of the screen shows.',
      "Don't touch anything. About 15 seconds after the timing loads, the Kitchen Board opens by itself over the video.",
      "Leave the board up for 30 seconds.",
      "Click the board once to show its controls, then click **Close**.",
      "Look at the multiview's layout for 10 seconds.",
    ],
    expect:
      'When the board closes, the multiview shows the same layout you wrote down in step 11, and no dial chip ("Picture", "Picture and data" or "Data") flashes up as it closes. The board opened once, about 15 seconds after the timing loaded.',
    wrong:
      "Mark **Problem**. Write the layout before the board and after it, whether a chip showed and which one, and how long the board took to open. Take a screenshot before step 12 and after step 14 (click the simulator, Command (⌘) + S).",
  },
  "m7-build": {
    before: "On the MacBook, with Terminal (see Before you start: On the MacBook).",
    steps: [
      "Open Terminal (Command (⌘) + Space, type Terminal, press Return).",
      "Type this line and press Return: cd ~/apexview-duo && git pull",
      "Type xcodegen generate and press Return. It finishes in a few seconds.",
      "Type ls DuoApp/Experiments and press Return. Read the names it prints.",
      "Type bash scripts/check-build.sh and press Return.",
      "Wait until it stops printing (a few minutes), then read the last lines.",
    ],
    expect:
      'Step 3 prints no error. Step 4 lists seven folders (BoardAutoStart, HingeDial, MoreFeeds, RaceTable, Tent, VoiceQuestions, WatchThisCorner) and two files (ExperimentGate.swift, ExperimentsSettingsSection.swift). The build ends with "==> BUILD OK. Warnings: 0."',
    wrong:
      'Mark **Problem**. If it printed "Stopped: The build failed", select the lines above that line, copy them (Command (⌘) + C) and send them to Claude. Any warnings: copy the warning lines the same way. If step 3 said "XcodeGen isn\'t installed", type brew install xcodegen, press Return, then do steps 3 to 6 again.',
  },
  "m7-views": {
    before:
      "On the MacBook, with the project open in Xcode (see Before you start: On the MacBook).",
    steps: [
      "In Xcode, choose **iPhone Duo** in the device menu at the top of the window.",
      "Press Command (⌘) + B (or choose **Product** › **Build** in the menu bar).",
      'Wait until the bar at the top of Xcode says "Build Succeeded" or shows a red or yellow count.',
      "Open the Issue navigator: press Command (⌘) + 5. It lists every error (red) and warning (yellow) by file.",
      "Look for any line under these files: ExperimentsSettingsSection, HingeDialOverlay, HeatNote, CornerPicker, CornerChip, CornerButton, AskButton, AnswerCard, VoiceMorePage, TentOuterView, TentPanel, TentButton, PlayerLayerView, RaceTableHalfOverlay, RaceTableOverlays, BoardAutoMorePage, MultiviewView, MultiviewControls, PlayerControls.",
      "Press Command (⌘) + R to run the app in the simulator.",
      "In the app, click the gear (**Settings**), scroll down to **Experiments** and look at its rows.",
    ],
    expect:
      '"Build Succeeded" and an empty Issue navigator. In the app, **Experiments** has seven rows, all off, each with a one-line footer: **Hinge dial**, **More than four feeds**, **Watch This Corner**, **Voice questions**, **Two-audience tent**, **Race Table** and **Kitchen Board starts by itself**, and under them "Experiments are off until you turn them on. Each is tried on the Duo, then kept or dropped."',
    wrong:
      "Mark **Problem**. In the Issue navigator, click the first problem, then press Command (⌘) + A and Command (⌘) + C to copy the list, and paste it into a message to Claude. Or run bash scripts/check-build.sh in Terminal and copy the lines it prints.",
  },
  "m6-build": {
    before: "On the MacBook, with Terminal and Xcode (see Before you start: On the MacBook).",
    steps: [
      "Open Terminal, type cd ~/apexview-duo && bash scripts/check-build.sh and press Return.",
      'Wait until it stops printing. Read the "==> BUILD OK. Warnings:" line.',
      "If there are warnings, look for these words in them: brightness, isIdleTimerDisabled, preventsDisplaySleepDuringVideoPlayback, Glass, tint, F1TV.",
      "In Xcode, press Command (⌘) + B to build the app there too.",
      "Open the Report navigator: press Command (⌘) + 9. Click the newest **Build** at the top of the list.",
      "In the build report, look for the two targets: **DuoApp** and **DuoWidgets** (the widget extension).",
    ],
    expect:
      '"==> BUILD OK. Warnings: 0." in Terminal, "Build Succeeded" in Xcode, and the build report shows both DuoApp and DuoWidgets built with no red or yellow marks.',
    wrong:
      'Mark **Problem**. Copy the error or warning lines from Terminal (or from the Issue navigator, Command (⌘) + 5) and send them to Claude. Say whether they are in DuoWidgets (the widget extension): if so, see the row "If the widget extension fails: drop it".',
  },
  "m6-views": {
    before:
      'On the MacBook, with the project open in Xcode. You can use the build from the row "Beta 6: both targets build".',
    steps: [
      'In Xcode, press Command (⌘) + B and wait for "Build Succeeded".',
      "Press Command (⌘) + 5 to open the Issue navigator.",
      "Look for any error or warning in the folders Calendar, Standing, Atlas, Island, Recap, Vote and UpNext, and in DuoWidgets.",
      "Press Command (⌘) + R to run the app in the iPhone Duo simulator.",
      "In the app, click **Race Weekend** at the bottom. Click **Calendar** at the top left: the Calendar opens. Click the back arrow.",
      "Click **Countdown Lamp**: the lamp opens. Click the lamp once to show its controls, then click **Close**.",
      "Click **Archive** at the bottom, then **Atlas** at the top: the Atlas opens.",
    ],
    expect:
      '"Build Succeeded" and no issues in those folders. The Calendar, the Countdown Lamp and the Atlas each open without the app closing.',
    wrong:
      "Mark **Problem**. Copy the issue lines (click one in the Issue navigator, then Command (⌘) + A, Command (⌘) + C) and send them to Claude. If a screen closed the app, say which one and copy the Xcode console (Shift (⇧) + Command (⌘) + C shows it).",
  },
  "m6-targets": {
    before: "On the MacBook, with the project open in Xcode.",
    steps: [
      "Press Command (⌘) + 1 to show the Project navigator on the left.",
      "Open the folders **DuoApp**, then **Island**, and click **FlagRingAttributes.swift**.",
      "Press Option (⌥) + Command (⌘) + 1 to show the File inspector on the right.",
      "Find **Target Membership** in the inspector and read which boxes are ticked.",
      "Do the same for **WidgetShare.swift** in the same folder.",
      "At the top of the Project navigator, click the blue **DuoApp** project icon. Under **TARGETS**, click **DuoWidgets**, then the **General** tab.",
      "Scroll to **Frameworks and Libraries** and read the list.",
      "Press Command (⌘) + B and wait for the result.",
    ],
    expect:
      'Both files are ticked for **DuoApp** and **DuoWidgets**. DuoWidgets\' Frameworks and Libraries lists F1TV and LiveTiming. The build ends with "Build Succeeded".',
    wrong:
      "Mark **Problem**. Write which box is not ticked or which library is missing; don't tick it by hand (the project is made by xcodegen generate). Take a screenshot of the Xcode window with Shift (⇧) + Command (⌘) + 3 and send it to Claude with any error lines.",
  },
  "m6-group": {
    before:
      "You need the iPhone Duo plugged into the MacBook with a cable, unlocked, with **Trust** tapped (see Before you start: The phone). The simulator build doesn't sign the app, so only the phone install tests this. A free personal Apple ID may refuse App Groups.",
    steps: [
      "Open Terminal (Command (⌘) + Space, type Terminal, press Return).",
      "Type bash ~/apexview-duo/scripts/install-on-duo.sh and press Return. It asks no questions.",
      'Check the line "Found your phone: …" names your iPhone Duo.',
      'Wait for "Building for the phone (the first time takes a few minutes)…" to finish.',
      "Read the lines it prints after that, to the end.",
    ],
    expect:
      'It prints "Built. Warnings: …" (this count includes a harmless App Intents line, so it may not be 0), then "Installing on the phone…", "Opening Apex DuoView…" and "Done: Apex DuoView is open on your phone." (or the note that the phone wouldn\'t open it yet, which is normal the first time: see Before you start: The phone). No line mentions App Groups, provisioning or signing. The App Group (group.<app id>.widgets, for the app and for the widget extension <app id>.widgets) was registered by Xcode without you setting anything.',
    wrong:
      'Mark **Problem**. If it printed "Stopped: The build failed", copy the lines above it (they already hide your team and app id) and send them to Claude. Say whether they mention App Groups. Then see the row "If the widget extension fails: drop it".',
  },
  "m6-drop": {
    before:
      'Only needed if the widget extension (DuoWidgets) or its App Group failed in the rows above. If both built and installed, tick this row and write "not needed" in its note.',
    steps: [
      "Decide which case you have: only the App Group failed (the lines name App Groups), or anything else about DuoWidgets failed.",
      "Open Terminal and type cd ~/apexview-duo then press Return.",
      "Type this line and press Return: git log --oneline --grep='^Widgets extension:'",
      "It prints the extension's commits (three lines). Select and copy them (Command (⌘) + C).",
      "Send them to Claude with the failing lines, and say which case you have. Claude reverts the App Group commit only, or all three newest first, runs xcodegen generate and adds the CHANGELOG line. Don't revert anything yourself unless Claude asks you to.",
      "When Claude says it's pushed, type cd ~/apexview-duo && git pull && bash scripts/check-build.sh and press Return.",
      "Run bash ~/apexview-duo/scripts/install-on-duo.sh again with the phone plugged in.",
    ],
    expect:
      'Nothing to do when the widget built. After a drop: "==> BUILD OK. Warnings: 0.", the phone install ends with "Done: Apex DuoView is open on your phone.", and if all three commits went, the app\'s Settings no longer shows the **Dynamic Island** section.',
    wrong:
      "Mark **Problem** and paste into the note the git log lines and the build's last lines. Send the same to Claude.",
  },
  "m5-build": {
    before: "On the MacBook, with the project open in Xcode.",
    steps: [
      'In Xcode, press Command (⌘) + B and wait for "Build Succeeded".',
      "Press Command (⌘) + 5 and look for errors or warnings in the folders Mirror, Strategy, ThenAndNow and Predictions.",
      "Press Command (⌘) + 1. Click the blue **DuoApp** project icon at the top, then the **DuoApp** target under **TARGETS**, then the **Build Phases** tab.",
      "Open **Copy Bundle Resources** and look for **RaceHistory.json** in the list.",
      "Press Command (⌘) + R to run the app in the iPhone Duo simulator.",
      "In the app, click **Archive** at the bottom, then **Atlas**, then pick any circuit (São Paulo's is Interlagos).",
    ],
    expect:
      '"Build Succeeded" with no issues in those folders; RaceHistory.json is listed under Copy Bundle Resources; the Atlas shows that circuit\'s races from the race history.',
    wrong:
      "Mark **Problem**. Copy the issue lines (Issue navigator, Command (⌘) + A, Command (⌘) + C) or the Terminal lines from bash scripts/check-build.sh, and send them to Claude. If RaceHistory.json is missing or the Atlas is empty, say so in the note.",
  },
  "b4-mac": {
    before:
      "On the MacBook, with the project open in Xcode (see Before you start: On the MacBook).",
    steps: [
      "In Xcode, choose **iPhone Duo** in the device menu at the top of the window.",
      "In the menu bar choose **Product** › **Build** (or press Command (⌘) + B).",
      'Wait for the bar at the top of Xcode to say "Build Succeeded" or to show a red or yellow count.',
      "Press Command (⌘) + 5 to open the Issue navigator and read it.",
      "Look especially for files in the folders Closed, Haptics, Book and Radio (Transcriber, the Now Playing and audio route code).",
      "To keep a build log for Claude: in Terminal, type cd ~/apexview-duo && bash scripts/check-build.sh and press Return. It writes the whole log to build/sim/build.log in the apexview-duo folder.",
    ],
    expect: '"Build Succeeded" with 0 warnings: the Issue navigator is empty.',
    wrong:
      "Mark **Problem**. Send Claude the file build/sim/build.log (from step 6) with the issue lines copied from the Issue navigator (click one, Command (⌘) + A, Command (⌘) + C).",
  },
});
