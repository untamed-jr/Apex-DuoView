// "Before you start": the first-time guide shown above the checklist. One HTML string.
window.BASICS =
  "<h3>What this page is, and how to use it</h3>" +
  "<p>This is the test list for Apex DuoView betas 4 to 7. Each row is one thing to try. Under most rows, <b>Step by step</b> opens numbered steps, then <b>What you should see</b>, then <b>If it's different</b>. When a row says \"see Before you start\", it means this section.</p>" +
  "<ul>" +
  "<li><b>The tick box</b> on the left of a row: tick it once you have tried the row, whether it worked or not.</li>" +
  "<li><b>Problem</b> on the right of a row: press it if something went wrong. A box called <b>What went wrong?</b> opens under the row: write what you did and what you saw. Press <b>Problem</b> again to take the mark off.</li>" +
  "<li><b>Add a note</b> under a row opens a note box for anything else you want to say.</li>" +
  "<li><b>Keep</b> and <b>Drop</b>: only the eight experiment rows in stage 4 have them. Press one, then write one line of why in <b>Why keep or drop?</b>.</li>" +
  "<li>The buttons at the top, <b>All</b>, <b>To try</b>, <b>Problems</b> and <b>Experiments</b>, show only those rows. The bar above them counts what you have ticked.</li>" +
  "<li>At the bottom of the page, <b>Copy problems as text</b> copies every row marked Problem with its note, ready to paste to Claude. <b>Copy keep or drop as text</b> copies the experiments' table.</li>" +
  "<li>Your marks are saved <b>in this browser only</b>, on this computer. The top bar says <b>Saved in this browser</b>. If you open the page in another browser or on another device, it starts empty, and clearing the browser's data wipes it. Copy your problems before you do either.</li>" +
  "</ul>" +

  "<h3>The four stages</h3>" +
  "<ol>" +
  "<li><b>On the Mac (the build)</b>: the MacBook only. You build the app and read its warnings.</li>" +
  "<li><b>In the simulator</b>: the MacBook. Xcode's <b>iPhone Duo</b> simulator, a pretend phone in a window on the Mac. The app's <b>Simulate fold</b> stands in for the hinge.</li>" +
  "<li><b>On the phone (the real Duo)</b>: the iPhone Duo, plugged into the MacBook to put the app on it. <b>Simulate fold</b> stays off.</li>" +
  "<li><b>On a live race weekend</b>: the iPhone Duo during practice, qualifying and the race, watched live on F1 TV. Each row says which session to use.</li>" +
  "</ol>" +

  "<h3>On the MacBook</h3>" +
  "<ol>" +
  "<li>Open Terminal: press Command (⌘) + Space, type <code>Terminal</code> and press Return. A window with a text prompt opens.</li>" +
  "<li>Type this line (or copy and paste it) and press Return: <code>cd ~/apexview-duo &amp;&amp; git pull &amp;&amp; bash scripts/check-build.sh</code></li>" +
  "<li>Wait. It prints <code>==&gt; Code: …</code>, then <code>==&gt; Building for the simulator…</code>, and after a few minutes <code>==&gt; BUILD OK. Warnings: 0.</code></li>" +
  "<li>If it ends with <code>Stopped: The build failed</code>, select the lines above that line with the mouse, copy them (Command (⌘) + C) and send them to Claude. The whole log is in <code>build/sim/build.log</code> in the apexview-duo folder. If it says XcodeGen isn't installed, type <code>brew install xcodegen</code>, press Return, then run the line in step 2 again.</li>" +
  "<li>Make the Xcode project: in the same window, type <code>xcodegen generate</code> and press Return. It takes a few seconds.</li>" +
  "<li>Open it in Xcode: type <code>open DuoApp.xcodeproj</code> and press Return. Xcode opens <code>DuoApp.xcodeproj</code>. The first time, wait until the bar at the top stops saying it is loading packages.</li>" +
  "</ol>" +
  "<p>Run <code>xcodegen generate</code> again after every <code>git pull</code>, before building in Xcode.</p>" +

  "<h3>The simulator</h3>" +
  "<ol>" +
  "<li>At the top of the Xcode window, beside <b>DuoApp</b>, click the device name and choose <b>iPhone Duo</b> from the list of simulators.</li>" +
  "<li>Press Command (⌘) + R to build and run. The Simulator app opens with a phone in a window, and the app starts on it. The first time takes a few minutes.</li>" +
  "<li>In the simulator, a click is a tap, click and drag is a swipe, and holding the mouse button down is a press and hold.</li>" +
  "<li>The first time the app opens you see the opening, then a welcome tour: click <b>Next</b> through it, or <b>Skip</b>. After you sign in, <b>Pick your driver</b> may show: pick one, or click <b>Skip</b>.</li>" +
  "<li>To stop the app, click the Xcode window and press Command (⌘) + . (the full stop key), or click the square Stop button at the top left of Xcode.</li>" +
  "<li>To turn the simulator sideways, click its window and press Command (⌘) + Left Arrow or Command (⌘) + Right Arrow. The home screen is Shift (⇧) + Command (⌘) + H.</li>" +
  "</ol>" +
  "<p><b>Simulate fold</b>, the pretend hinge:</p>" +
  "<ol>" +
  "<li>In the app, click the gear (<b>Settings</b>) at the top right of any room (<b>Race Weekend</b>, <b>Paddock</b> or <b>Archive</b>, the three buttons at the bottom).</li>" +
  "<li>Scroll to the very bottom, past <b>Experiments</b>, to <b>Debug</b>.</li>" +
  "<li>Switch on <b>Simulate fold</b>.</li>" +
  "<li>Click <b>Posture</b> just under it and choose <b>Closed</b>, <b>Flat</b>, <b>Book</b> or <b>Laptop</b>. The <b>Hinge angle</b> slider under it goes from 0° to 180°.</li>" +
  "<li>Click <b>Done</b> at the top right to close Settings. On a wide screen Settings is a panel at the side: <b>Done</b> or a click on the dimmed part closes it.</li>" +
  "</ol>" +
  "<p>While Simulate fold is on, a small chip floats over every screen, the videos included: <b>Fold:</b>, then the posture and the hinge angle (for example <b>Fold: Book 95°</b>). Tap it to change the posture or the hinge angle without opening Settings, even while a multiview plays; the ✕ at its top right folds it back. Press on it and drag to move it out of the way. It goes when Simulate fold is turned off.</p>" +
  "<p>Higher up, the <b>Fold</b> section also has a <b>Posture</b> line: that one only shows what the app thinks, and its <b>Source</b> line says <b>Simulated</b> while Simulate fold is on and <b>Device</b> when it is off.</p>" +

  "<h3>The phone</h3>" +
  "<p>Once, before the first time:</p>" +
  "<ul>" +
  "<li>In Xcode, open <b>Xcode</b> › <b>Settings…</b> › <b>Accounts</b> and check your Apple ID is listed. A free Personal Team works.</li>" +
  "<li>Plug the iPhone Duo into the MacBook with a cable and unlock it. When the phone asks whether to trust this computer, tap <b>Trust</b> and enter the phone's passcode.</li>" +
  "</ul>" +
  "<p>Each time you put a new build on the phone:</p>" +
  "<ol>" +
  "<li>With the phone plugged in and unlocked, type this in Terminal and press Return: <code>bash ~/apexview-duo/scripts/install-on-duo.sh</code></li>" +
  "<li>It asks no questions. Check the line <code>Found your phone: …</code> names your iPhone Duo; if it names another phone, unplug that one and run it again.</li>" +
  "<li>Wait for <code>Building for the phone (the first time takes a few minutes)…</code>, then <code>Installing on the phone…</code>, and at the end <code>Done: Apex DuoView is open on your phone.</code></li>" +
  "<li>If it says <code>Developer Mode is off on the phone</code>: on the phone open <b>Settings</b> › <b>Privacy &amp; Security</b> › <b>Developer Mode</b> (at the bottom), switch it on, let the phone restart, tap <b>Turn On</b>, then run the script again.</li>" +
  "<li>If it says the app is installed but the phone wouldn't open it yet: on the phone open <b>Settings</b> › <b>General</b> › <b>VPN &amp; Device Management</b>, tap your Apple ID under <b>Developer App</b>, tap <b>Trust</b>, then tap the Apex DuoView icon on the home screen.</li>" +
  "<li>If it ends with <code>Stopped:</code>, copy the lines above it and send them to Claude. They hide your team and app id, so they are safe to share.</li>" +
  "</ol>" +
  "<p>With a free Apple ID the app stops opening after 7 days: run the script again. On the phone, <b>Simulate fold</b> stays <b>off</b>: in the app's Settings, the <b>Fold</b> section's <b>Source</b> must read <b>Device</b>.</p>" +

  "<h3>The poses</h3>" +
  "<p>The app knows four poses. You can see which one it thinks you are in at Settings › <b>Fold</b> › <b>Posture</b>.</p>" +
  "<ul>" +
  "<li><b>Closed</b>: folded shut. You use the outer screen on the back, like a normal phone.</li>" +
  "<li><b>Flat</b>: opened all the way, both halves in one flat plane, like a small tablet. Hold it in both hands or lay it on a table.</li>" +
  "<li><b>Book</b>: opened half-way with the fold running up and down, one half in each hand, like an open paperback.</li>" +
  "<li><b>Laptop</b>: opened half-way with the fold running left to right. Rest the bottom half on a table and let the top half stand up, like a small laptop.</li>" +
  "</ul>" +
  "<p>Two more ways to hold it that some rows use. The app shows them as one of the four above:</p>" +
  "<ul>" +
  "<li><b>Tent</b>: laptop (or book) set on a table so that the outer screen, on the back of the upright half, faces someone sitting opposite you. The app shows <b>Laptop</b> (or <b>Book</b>). Used by the <b>Two-audience tent</b> experiment.</li>" +
  "<li><b>Standing</b>: half-open like a book and stood on its edges on a table, left still. The app shows <b>Book</b>. Used by the <b>Kitchen Board</b> and <b>Kitchen Board starts by itself</b>.</li>" +
  "</ul>" +
  "<p>In the simulator you choose the pose in Settings › <b>Debug</b> › <b>Posture</b> (Closed, Flat, Book or Laptop). There is no tent or standing there. The list also has <b>Unknown</b>, and the Fold section can read Unknown before you pick a pose (the simulator has no hinge): that is normal, but don't use it for a test.</p>" +

  "<h3>Signing in to F1 TV, and finding the São Paulo replay</h3>" +
  "<ol>" +
  "<li>Open the app. While you are signed out, a <b>Sign in</b> button shows at the top right of each room. Tap it.</li>" +
  "<li>Tap <b>Sign in with F1 TV</b>. A <b>Sign in</b> page opens with F1's own sign-in form.</li>" +
  "<li>Type your F1 TV email and password there. Google sign-in doesn't work inside apps.</li>" +
  "<li>The page closes by itself once you are in. Settings › <b>Account</b> now shows <b>Signed in</b> with your plan. Multiview needs F1 TV Premium.</li>" +
  "</ol>" +
  "<p>Type your password only into that F1 page, never anywhere else.</p>" +
  "<p>The São Paulo replay (the standard one for these tests):</p>" +
  "<ol>" +
  "<li>Tap <b>Archive</b> at the bottom.</li>" +
  "<li>Scroll down to <b>Seasons</b> and tap <b>2026</b>.</li>" +
  "<li>Tap the São Paulo weekend. Its name comes from F1 TV and has São Paulo in it; the line under it gives the round, the place and the date.</li>" +
  "<li>Under <b>Sessions</b>, tap the race's tile. (For qualifying, tap the qualifying tile.)</li>" +
  "<li>On the race's page, tap <b>Watch multiview</b> for several feeds at once, or one feed's row (or <b>Play</b>) for one feed.</li>" +
  "</ol>" +
  "<p>A live session: tap <b>Race Weekend</b> at the bottom, then the session's tile under <b>Live now</b>, then <b>Watch multiview</b>. If it asks, tap <b>Watch live</b> (or <b>From the start</b>).</p>" +

  "<h3>Taking a screenshot</h3>" +
  "<ul>" +
  "<li><b>In the simulator</b>: click the simulator window and press Command (⌘) + S. The picture is saved on the Mac's Desktop.</li>" +
  "<li><b>On the phone</b>, with Face ID (no Home button): press the side button and the volume up button together, then let go.</li>" +
  "<li><b>On the phone</b>, with Touch ID (a Home button): press the Home button and the side (or top) button together, then let go.</li>" +
  "<li>On the phone a small picture shows at the bottom left; the screenshot is saved in Photos. Send it to the Mac with AirDrop to attach it for Claude.</li>" +
  "</ul>" +

  "<h3>Sending a problem to Claude</h3>" +
  "<ol>" +
  "<li>Mark the row <b>Problem</b> and write in its box what you did and what you saw.</li>" +
  "<li>At the bottom of this page, click <b>Copy problems as text</b>. The button says <b>Copied</b>. If your browser won't copy, the text shows beside the button: select it and press Command (⌘) + C.</li>" +
  "<li>In the chat with Claude, press Command (⌘) + V to paste it, and attach any screenshots or build log (<code>build/sim/build.log</code>, or <code>build/device/build.log</code> after a phone install).</li>" +
  "<li>Never paste a password, a cookie or a sign-in token into the chat.</li>" +
  "</ol>";
