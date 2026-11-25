//
//  DefaultScripts.swift
//  DevDeckMac
//

import Foundation

/// Ready-made commands for the deck's default buttons, so a fresh install
/// works as soon as a project folder is chosen. They live on the Mac only,
/// fill in only buttons that have no command yet, and stay editable.
/// Project scripts run inside the project folder and look at what is
/// there to pick the right tool.
enum DefaultScripts {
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
    ]

    /// Actions whose default script does not need a project folder.
    static let homeFolderActionIDs: Set<String> = ["lock"]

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
