//
//  MacPermissions.swift
//  DevDeckMac
//

import AppKit
import CoreGraphics
import Observation
import SwiftUI

/// The optional macOS permissions some default buttons need. DevDeck only
/// asks after explaining why, from a Continue button the user presses, and
/// each permission covers only what its button does.
enum MacPermission: String, Identifiable {
    /// Automation for Music and Spotify, for Play/Pause and Next Track.
    case media
    /// Screen Recording, for Screenshot.
    case screenCapture

    var id: String { rawValue }

    var title: String {
        switch self {
        case .media: "Media Controls"
        case .screenCapture: "Screenshots"
        }
    }

    var symbol: String {
        switch self {
        case .media: "playpause.fill"
        case .screenCapture: "camera.viewfinder"
        }
    }

    var explanation: String {
        switch self {
        case .media:
            "Play/Pause and Next Track send those commands to Music, or to Spotify when it is open. DevDeck does not read your library, playlists or listening history."
        case .screenCapture:
            "Screenshot saves a picture of your screen to your Desktop when you tap it on your phone. Nothing is recorded at any other time, and the picture never leaves this Mac."
        }
    }

    var nextStep: String {
        switch self {
        case .media:
            "macOS asks next whether DevDeck may control Music, and Spotify if it is installed. Music may open in the background. You can change this later in System Settings > Privacy & Security > Automation."
        case .screenCapture:
            "macOS asks next. If it opens System Settings, turn on DevDeck there, then reopen DevDeck. You can change this later in System Settings > Privacy & Security > Screen & System Audio Recording."
        }
    }

    static func needed(for actionID: String) -> MacPermission? {
        if DefaultScripts.mediaActionIDs.contains(actionID) { return .media }
        if DefaultScripts.screenCaptureActionIDs.contains(actionID) { return .screenCapture }
        return nil
    }
}

@Observable
final class MacPermissions {
    private(set) var screenCaptureAllowed = CGPreflightScreenCaptureAccess()
    /// macOS has no way to check Automation without asking, so this only
    /// records that the user went through the request on this Mac.
    private(set) var mediaRequested = UserDefaults.standard.bool(forKey: mediaRequestedKey)
    private static let mediaRequestedKey = "mediaPermissionRequested"

    func isSettled(_ permission: MacPermission) -> Bool {
        switch permission {
        case .media: mediaRequested
        case .screenCapture: screenCaptureAllowed
        }
    }

    func request(_ permission: MacPermission) async {
        switch permission {
        case .screenCapture:
            screenCaptureAllowed = CGRequestScreenCaptureAccess()
        case .media:
            // The prompt comes from the same osascript path the buttons
            // use, so what the user allows here is exactly what they run.
            var apps = ["Music"]
            if NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.spotify.client") != nil {
                apps.append("Spotify")
            }
            for app in apps {
                await Self.askToControl(app)
            }
            UserDefaults.standard.set(true, forKey: Self.mediaRequestedKey)
            mediaRequested = true
        }
    }

    func refresh() {
        screenCaptureAllowed = CGPreflightScreenCaptureAccess()
    }

    private nonisolated static func askToControl(_ app: String) async {
        await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            process.arguments = ["-e", "tell application \"\(app)\" to get player state"]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try? process.run()
            process.waitUntilExit()
        }.value
    }
}

/// Explains one permission, then Continue leads to the system prompt,
/// where the user decides. Opened only when the user asks for it, so it
/// can also be cancelled.
struct PermissionExplainerView: View {
    let permission: MacPermission
    let permissions: MacPermissions
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Label {
                Text(permission.title).font(.title2.bold())
            } icon: {
                Image(systemName: permission.symbol).foregroundStyle(.tint)
            }
            Text(permission.explanation)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(permission.nextStep)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Continue") {
                    Task {
                        await permissions.request(permission)
                        dismiss()
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
        .padding(32)
        .frame(width: 440)
    }
}
