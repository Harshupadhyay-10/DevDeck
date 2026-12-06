# Changelog

Every TestFlight build and Mac release is listed here, newest first, as
`## <version> (<build>)`. The text under each heading is what goes into
TestFlight's "What to Test" for that build. `scripts/testflight-ios.sh`
refuses to upload a build that has no entry.

Betas are 0.x. The first App Store release will be 1.0.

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
