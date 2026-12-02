# Testing Apex DuoView

Thanks for helping test Apex DuoView, an F1 TV app built around the iPhone Duo's fold. This page
covers how to get the app, what to try, and how to tell us when something goes wrong.

> **Unofficial.** The app isn't made, endorsed or supported by Formula 1 or F1 TV. It plays video
> through F1 TV with your own account. F1 TV's terms don't cover third-party apps, so you test it
> at your own risk.

## What you need

- **An iPhone Duo** with iOS 27 or later. (Most of the app is about folding, so another iPhone
  can't test most of it.)
- **Your own F1 TV account.** Live races and onboards need a video plan; watching several feeds at
  once needs **F1 TV Premium**.
- **The TestFlight app** from the App Store (it's free, made by Apple).
- **A GitHub account** if you want to file detailed bug reports (optional; see below).

## 1. Get the app

The app is shared through Apple's **TestFlight**, as an internal test (no App Store listing).

1. Send your **Apple Account email** to the maintainer ([untamed-jr](https://github.com/untamed-jr)).
   They add you to the test team in App Store Connect.
2. You get an email from Apple inviting you to the team. Accept it.
3. You get a second email: "You're invited to test Apex DuoView". Open it **on your iPhone Duo**
   and tap **View in TestFlight**.
   - *Placeholder: a public TestFlight link will go here if the test ever opens to more people.*
4. In TestFlight, tap **Accept**, then **Install**.
5. TestFlight updates the app when a new build comes out. Each build works for 90 days.

## 2. First run

1. Open **Apex DuoView**. A short welcome tour explains the poses. You can skip it.
2. Sign in with **your own** F1 TV account. The app keeps your sign-in on the phone only.
3. Try something you know: a recent race replay, first with one feed, then with several feeds at
   once.
4. Fold the phone into different poses while a video plays:
   - **Closed:** the outer screen.
   - **Open flat:** both halves flat, like a small tablet.
   - **Book:** half-open, held or stood like a book.
   - **Laptop:** propped up like a tiny laptop, bottom half flat on the table.

The layout should change with each pose without the video restarting.

## 3. What to test

The full list, with numbered steps for every check, is the
[test checklist](docs/testing/beta7-test-checklist.html). Download the repo, or ask the maintainer
for the file, and open it in a web browser; start with **"Before you start"** at the top. On the
phone you only need its stages **3 · On the phone** and **4 · On a live race weekend**.

If you only have a little time, these matter most:

- Several feeds at once, in every pose, for 10 minutes or more: do they stay in step? Does the
  phone get hot?
- Folding and unfolding while a video plays: does anything freeze, go black or restart?
- The closed phone: close it during a race and look at the outer screen.
- Rewinding a replay: the track map, timing and radio must never show anything from **after** the
  moment on screen. Anything that spoils what's coming is a bug.
- A live session, if you can: practice, qualifying or the race.

**Experiments.** Settings › Experiments has seven ideas behind switches, all **off** to start. Try
them one at a time. For each, tell us if you would **keep** it or **drop** it, and why. That's as
useful as a bug report.

## 4. Report a problem

Pick whichever is easier. Both reach the maintainer.

**A. In TestFlight (quickest)**

1. When something goes wrong, take a screenshot: press the **side button** and **volume up**
   together.
2. Tap the screenshot preview in the corner, then **Share Beta Feedback**.
3. Say in one or two sentences what you did and what you saw. Tap **Submit**.
4. If the app **crashed**, TestFlight asks to send a crash report next time you open it. Say yes.

**B. A GitHub issue (best for anything you can repeat)**

1. Go to the repo's **Issues** tab, tap **New issue**, then **Bug report**.
2. Fill in the form: the app version (copy it from the app's **Settings › About**), how the phone
   was held, what was playing, which experiments were on, and numbered steps to make it happen.
3. Add a screenshot or, better, a short **screen recording** (Control Center › Screen Recording).

**A good report** has steps someone else can follow exactly, what you expected, what happened
instead, and how often it happens. "The map was wrong" is hard to fix; "After rewinding 2 minutes
in book pose, the map still showed the cars where they were before" can be fixed the same day.

## Privacy

- Never send your F1 TV password, cookies, tokens, your email address, or any link copied from
  inside the app's video, in TestFlight feedback or on GitHub. GitHub issues are **public**.
- Crop your account name out of screenshots if it shows.
- The app has no analytics and no servers of its own: it talks only to F1 TV, F1's live timing
  and the public data sources the README names. Your sign-in, watch history, settings and
  predictions stay on the phone. Voice questions (an experiment, off by default) turn
  speech into text on the phone and never save or send the audio. The [README](README.md#privacy)
  has the full list.
- TestFlight shares your email, device model, iOS version and any feedback you send with the
  maintainer. That's Apple's, not the app's.

## Known limits

Every release lists what hasn't been tried yet in its notes and in the
[changelog](CHANGELOG.md) ("Untested — check later"). If something on that list breaks, it's still
worth reporting; it's exactly what the test is for.

---

## For the maintainer: setting up TestFlight

1. Join the **Apple Developer Program** ($99 a year) with the Apple Account that signs the app.
2. Put the bundle ID and team only in the git-ignored `Config/Signing.local.xcconfig` (never in a
   committed file).
3. In App Store Connect: **Apps › +** to create the app record with that bundle ID.
4. In Xcode: pick **Any iOS Device**, then **Product › Archive**, then **Distribute App › TestFlight
   & App Store › Upload**.
5. In App Store Connect › TestFlight: wait for the build to finish processing, answer the export
   compliance question, and add it to an **Internal Testing** group.
6. Add each tester under **Users and Access** (role: Customer Support or Developer is enough), then
   add them to the internal group. Internal testing allows up to 100 people and needs no Beta App
   Review.
7. External testing (a public link, up to 10,000 people) needs Beta App Review, which may refuse
   an unofficial F1 TV app.
