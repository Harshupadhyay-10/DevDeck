# Changelog

Every TestFlight build and Mac release is listed here, newest first, as
`## <version> (<build>)`. The text under each heading is what goes into
TestFlight's "What to Test" for that build. `scripts/testflight-ios.sh`
refuses to upload a build that has no entry.

Betas are 0.x. The first App Store release will be 1.0.

## 0.2 (3)

Media buttons for any app, and a library of ready-made scripts. Use it
with the Mac app 0.2 (3), notarized, from
https://github.com/Harshupadhyay-10/DevDeck/releases/tag/v0.2.

What's new:
- Play/Pause, Next Track and Previous Track control whatever is playing on the Mac,
  including Netflix and YouTube in a browser, when Media and Volume Keys
  (Accessibility) is allowed in the Mac app. Without it they still
  control Music or Spotify.
- A new Previous Track button. Add it in the Mac app from Choose Default
  Buttons.
- The Mac app has a Script Library of 100 ready-made scripts. Add one as
  a button in one click, or copy it. The list is also at
  https://devdeck.harsh-upadhyay.com/scripts.html.
- Mac app: the Volume Overlay permission is now called Media and Volume
  Keys, since the same Accessibility permission covers both. Decks set up
  before 0.2 keep their buttons; Previous Track is not added on its own.

What to test:
- Play a video in Safari or Chrome on the Mac and tap Play/Pause, Next
  and Previous, with and without Media and Volume Keys allowed.
- Add a few scripts from the Script Library on the Mac and tap them on
  the phone.
- Check the i button lists Media and Volume Keys when it is off.

## 0.1 (2)

Fixes from testing the first beta. Use it with the Mac app 0.1 (2).

What's new:
- Volume Up, Volume Down and Mute now show the Mac's volume overlay.
  Allow Volume Overlay (Accessibility) in the Mac app to turn it on;
  without it the buttons still change the volume.
- An i button beside Pair with Mac lists every permission that is off,
  on the phone or on the Mac, and what stops working without it.
- The Weather tile shows a short message instead of a technical error
  when Apple Weather is not available.

What to test:
- Tap Volume Up, Volume Down and Mute with and without Volume Overlay
  allowed on the Mac.
- Turn a permission off in Settings and check the i button lists it.
- Check the Weather tile shows the weather.

## 0.1 (1)

The first numbered beta. It brings together everything from the earlier
test builds.

What's new:
- Ready-made buttons that work as soon as your phone connects: Play/Pause,
  Next Track, Mute, Volume, Keep Awake, Screenshot, Lock Mac, Terminal and
  Show in Finder, plus Build, Test, Pull, Push and Clean for projects.
- Choose which preset buttons you want on the Mac, or write your own.
- Kiosk mode: tap the clock at the top left for a StandBy-style display
  with a big clock, the weather and your Home lights. The screen stays
  awake. Tap the X to leave.
- Weather and Home light widgets, and a project status tile.
- Every permission is explained first, and a bar beside the connect
  button shows anything that is turned off.
- A dark deck with color-coded rounded buttons.

What to test:
- Pair with the Mac app (version 0.1) and tap each preset button.
- Turn kiosk mode on and off, in portrait and landscape.
- Allow location and Home, then check the weather and lights tiles.
- Decline a permission and check the bar explains what stops working.

## Earlier test builds (1.0, numbered by date)

These were uploaded before builds were numbered in sequence. Expire them
in App Store Connect.

- 1.0 (202612061508): Kiosk mode gets a StandBy layout; the project tile
  is a rounded square.
- 1.0 (202612061426): Permissions are asked once after install; a bar
  shows declined ones; Kiosk switch in the toolbar.
- 1.0 (202612061409): Dark look with colored buttons; the weather tile
  explains failures; the Mac saves the deck and offers preset buttons.
- 1.0 (202612051608): First TestFlight build: pairing, the deck, project
  folders, default scripts and permission explanations.
