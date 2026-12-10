# Privacy

This page lists every place Apex DuoView talks to, and everything it keeps on your phone.

## Where the app connects

The app talks to F1's servers with your own sign-in, and to MultiViewer for circuit maps. There
are no analytics, no accounts of its own and no servers in between. Your F1 TV sign-in stays on
your phone.

- **F1 TV** for the catalogue, the season calendar and the video.
- **F1's live timing** (`livetiming.formula1.com`) for the track map and the rest of the race
  data, from beta.3. It takes the same F1 TV sign-in as the video; besides F1 TV, the sign-in
  is sent only to that host, never to anyone else, and is never written into a file or a log.
  Team radio clips come from the same host. They are turned into text on your phone by iOS's own
  speech recognition; the audio is never sent anywhere. The first time, iOS may download its
  English speech model from Apple: a system download shared by all apps, not a request from this
  app.
- Voice questions (an experiment, off until you turn it on in Settings › Experiments) use the
  microphone only while you hold Ask. iOS turns your question into text on the phone, with no
  server; the audio is never saved or sent, and the answer comes from the race data the app
  already has.
- **MultiViewer's circuit data** (`api.multiviewer.app`) for each track's outline, corners and
  marshal sectors, from beta.3. Those requests carry nothing about you or your sign-in.
- **Watch together** (beta.8, SharePlay) goes through Apple's FaceTime, not a server of ours. It
  shares only which F1 TV video you're watching (its content ID), where the picture is, and
  pause, play and speed. Never your sign-in, your account, a stream address or anything you
  marked. Each person plays the video from their own F1 TV account.
- **The Apple Watch app** (beta.8) gets its flags from your iPhone over Apple's own phone-to-watch
  link: the flag, the lap and the session's name, as the picture reaches them. Nothing goes
  anywhere else.
- **F1's Driver of the Day page** (`https://www.formula1.com/en/page/vote`), from beta.6: the only
  new address, opened only when you tap "Vote", in an in-app Safari sheet. The app sends it
  nothing and reads nothing from it.

## What stays on your phone

Reminders, the Lock Screen and the Dynamic Island are handled on your phone. The app has no server
and sends nothing to Apple's push service. The next sessions are saved on your phone for the app's
own widget, in a space only the app and its widget share. My moments (beta.8) are kept on
the phone only. The Lock Screen and the widget show race
data only (sessions, the flag, laps, codes and positions), never your account. Your reminder
choices and the Kitchen Board's TV delay are kept on the phone too.

The race history behind Then and Now and the Archive Atlas (every race since 1981, its result and
each circuit's drawing, from F1DB) is a file in the app. It is never fetched: it changes only
with an app update.

Circuit outlines are kept in the app's caches on your phone, so each track is fetched once. The
timing is loaded when you watch and holds timing only. The live timing the app records (so you
can rewind a live session) and the car data it loads for speed readouts are kept in the same
caches and deleted after 7 days; they hold F1's timing messages only, nothing about you. Team
radio clips and their transcripts (so a replay isn't transcribed twice) are kept there too and
deleted after 7 days.

## Testers

TestFlight shares your email, device model, iOS version and any feedback you send with the
maintainer. That is Apple's, not the app's. See [TESTING.md](TESTING.md#privacy).
