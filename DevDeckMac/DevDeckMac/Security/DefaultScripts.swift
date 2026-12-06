//
//  DefaultScripts.swift
//  DevDeckMac
//

import Foundation

import DevDeckKit

/// Ready-made commands for the deck's default buttons, so a fresh install
/// works as soon as a phone pairs. They live on the Mac only, fill in only
/// buttons that have no command yet, and stay editable. Project scripts
/// run inside the project folder and look at what is there to pick the
/// right tool; the Mac controls need no folder at all.
enum DefaultScripts {
    /// The buttons a new Mac starts with: Mac controls that work right
    /// after pairing, then project actions that need a folder.
    static let actions: [DeckAction] = [
        DeckAction(id: "play-pause", title: "Play/Pause", systemImage: "playpause.fill"),
        DeckAction(id: "next-track", title: "Next Track", systemImage: "forward.fill"),
        DeckAction(id: "mute", title: "Mute", systemImage: "speaker.slash.fill"),
        DeckAction(id: "volume-down", title: "Volume Down", systemImage: "speaker.wave.1.fill"),
        DeckAction(id: "volume-up", title: "Volume Up", systemImage: "speaker.wave.3.fill"),
        DeckAction(id: "keep-awake", title: "Keep Awake", systemImage: "cup.and.saucer.fill"),
        DeckAction(id: "screenshot", title: "Screenshot", systemImage: "camera.viewfinder"),
        DeckAction(id: "lock", title: "Lock Mac", systemImage: "lock"),
        DeckAction(id: "open-terminal", title: "Terminal", systemImage: "apple.terminal"),
        DeckAction(id: "open-finder", title: "Show in Finder", systemImage: "folder"),
        DeckAction(id: "build", title: "Build", systemImage: "hammer"),
        DeckAction(id: "test", title: "Test", systemImage: "checkmark.circle"),
        DeckAction(id: "git-pull", title: "Pull", systemImage: "arrow.down.circle"),
        DeckAction(id: "git-push", title: "Push", systemImage: "arrow.up.circle"),
        DeckAction(id: "clean", title: "Clean", systemImage: "trash", isDestructive: true),
    ]

    static let scripts: [String: String] = [
        "build": projectScript(
            swift: "swift build",
            xcode: "xcodebuild build -quiet",
            npm: "npm run build",
            make: "make"
        ),
        "test": projectScript(
            swift: "swift test",
            xcode: "xcodebuild test -quiet",
            npm: "npm test",
            make: "make test"
        ),
        "clean": projectScript(
            swift: "swift package clean",
            xcode: "xcodebuild clean -quiet",
            npm: "npm run clean --if-present",
            make: "make clean"
        ),
        "git-pull": "git pull --ff-only",
        "git-push": "git push",
        // Sleeps the display, which locks the Mac when it asks for the
        // password immediately after sleep. Needs no extra permission.
        "lock": "pmset displaysleepnow",
        // Volume and mute use AppleScript's built-in volume commands,
        // which control no other app and need no permission.
        "mute": "osascript -e 'set volume output muted (not (output muted of (get volume settings)))'",
        "volume-up": "osascript -e 'set volume output volume ((output volume of (get volume settings)) + 10)'",
        "volume-down": "osascript -e 'set volume output volume ((output volume of (get volume settings)) - 10)'",
        // Controls Spotify when it is running, otherwise Music. The first
        // use asks for Automation permission for that app.
        "play-pause": mediaScript("playpause"),
        "next-track": mediaScript("next track"),
        // Needs Screen Recording permission, which the Mac app explains
        // and asks for before the first screenshot.
        "screenshot": #"screencapture -x "$HOME/Desktop/DevDeck $(date '+%Y-%m-%d at %H.%M.%S').png""#,
        "keep-awake": keepAwakeScript,
        "open-terminal": "open -a Terminal .",
        "open-finder": "open .",
    ]

    /// Actions whose default script does not need a project folder.
    static let homeFolderActionIDs: Set<String> = [
        "lock", "mute", "volume-up", "volume-down", "play-pause", "next-track", "screenshot", "keep-awake",
    ]

    /// Actions that open the active project, or the home folder when there
    /// is no project yet, so they work right after pairing.
    static let projectOrHomeActionIDs: Set<String> = ["open-terminal", "open-finder"]

    /// Actions whose default script controls Music or Spotify.
    static let mediaActionIDs: Set<String> = ["play-pause", "next-track"]

    /// Actions whose default script captures the screen.
    static let screenCaptureActionIDs: Set<String> = ["screenshot"]

    private static func mediaScript(_ command: String) -> String {
        """
        if pgrep -xq Spotify; then
          osascript -e 'tell application "Spotify" to \(command)'
        else
          osascript -e 'tell application "Music" to \(command)'
        fi
        """
    }

    /// Toggles a caffeinate process that keeps the display and Mac awake.
    /// The process id is checked by name before it is stopped, so a reused
    /// id never kills anything else. It also ends by itself after 8 hours.
    private static let keepAwakeScript = """
        pidfile="$HOME/Library/Application Support/DevDeck/keep-awake.pid"
        pid=$(cat "$pidfile" 2>/dev/null)
        if [[ -n "$pid" && "$(ps -p "$pid" -o comm= 2>/dev/null)" == *caffeinate ]]; then
          kill "$pid"
          rm -f "$pidfile"
        else
          caffeinate -di -t 28800 >/dev/null 2>&1 &!
          echo $! > "$pidfile"
        fi
        """

    static func script(for actionID: String) -> String? {
        scripts[actionID]
    }

    /// One script for every kind of project, so the same button works for
    /// a Swift package, an Xcode project, an npm package or a Makefile.
    /// Xcode projects use their first scheme.
    private static func projectScript(swift: String, xcode: String, npm: String, make: String) -> String {
        """
        export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
        workspaces=(*.xcworkspace(N)); projects=(*.xcodeproj(N))
        if [[ -f Package.swift ]]; then
          \(swift)
        elif (( ${#workspaces} )); then
          scheme=$(xcodebuild -list -json -workspace "$workspaces[1]" | plutil -extract workspace.schemes.0 raw -o - -)
          \(xcode) -workspace "$workspaces[1]" -scheme "$scheme"
        elif (( ${#projects} )); then
          scheme=$(xcodebuild -list -json -project "$projects[1]" | plutil -extract project.schemes.0 raw -o - -)
          \(xcode) -project "$projects[1]" -scheme "$scheme"
        elif [[ -f package.json ]]; then
          \(npm)
        elif [[ -f Makefile ]]; then
          \(make)
        else
          echo "DevDeck: no Swift package, Xcode project, package.json or Makefile in this folder." >&2
          exit 1
        fi
        """
    }
}
