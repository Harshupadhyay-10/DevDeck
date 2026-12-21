# DevDeck

A customizable button deck for developers. Run it on an iPhone or iPad and
trigger actions on your Mac over the local network: git commands, scripts,
launching and quitting apps.

Status: public beta, version 0.2. Get the iPhone app from
[TestFlight](https://testflight.apple.com/join/NvRZdNfX) and the Mac app
from the [latest release](https://github.com/Harshupadhyay-10/DevDeck/releases/latest).

## Features

- 16 preset buttons you pick at setup: media, volume, Keep Awake,
  Screenshot, Lock, Terminal, Finder, Build, Test, Pull, Push and Clean.
- Media buttons for any app. With Accessibility allowed on the Mac,
  Play/Pause, Next Track and Previous Track press the Mac's media keys, so
  they control whatever is playing, Netflix and YouTube in a browser
  included. Without it they control Music or Spotify.
- Script Library: 100 ready-made scripts in the Mac app, for media, apps,
  system, network, files, Git and developer tools. Add one as a button in
  one click, or copy it. The same list is on the
  [website](https://devdeck.harsh-upadhyay.com/scripts.html).
- Your own buttons: any zsh command, with a symbol and colour, run in a
  project folder or your home folder.
- Kiosk mode: a desk clock with Weather, Home lights and project status.

## Principles

- No accounts, no analytics, no servers. Everything stays on your local network.
- The phone sends action identifiers, never raw commands. Actions are defined
  and stored on the Mac.
- Native Apple frameworks only, with no third-party dependencies by default.
- Requires iOS 26, iPadOS 26 and macOS 26 or later.

## Layout

- `DevDeckMac/`: the Mac app, where buttons and their commands are defined.
- `DevDeckIOS/`: the iPhone and iPad app.
- `Packages/DevDeckKit`: shared protocol and model code, kept small and tested.
- `DevDeckMac/DevDeckMac/ScriptLibrary.json`: the Script Library. Copy it to
  `website/assets/scripts.json` after editing; a test checks they match.
- `website/`: the project website.
- `scripts/`: release scripts for the Mac app and TestFlight.
- `docs/`: threat model and TestFlight notes.
- `SECURITY.md`: security policy.

## License

Apache License 2.0. See `LICENSE`. The license does not grant rights to
the DevDeck name or icon.
