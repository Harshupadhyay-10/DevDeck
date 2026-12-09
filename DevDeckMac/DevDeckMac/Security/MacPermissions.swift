//
//  MacPermissions.swift
//  DevDeckMac
//

import AppKit
import CoreGraphics
import Observation

/// Tracks and requests the optional permissions in `MacPermission`.
@Observable
final class MacPermissions {
    private(set) var screenCaptureAllowed = CGPreflightScreenCaptureAccess()
    private(set) var volumeKeysAllowed = VolumeKeys.isAllowed
    /// macOS has no way to check Automation without asking, so this only
    /// records that the user went through the request on this Mac.
    private(set) var mediaRequested = UserDefaults.standard.bool(forKey: mediaRequestedKey)
    private static let mediaRequestedKey = "mediaPermissionRequested"

    func isSettled(_ permission: MacPermission) -> Bool {
        switch permission {
        case .media: mediaRequested
        case .screenCapture: screenCaptureAllowed
        case .volumeKeys: volumeKeysAllowed
        }
    }

    func request(_ permission: MacPermission) async {
        switch permission {
        case .screenCapture:
            screenCaptureAllowed = CGRequestScreenCaptureAccess()
        case .volumeKeys:
            // The answer is given in System Settings, so this is read
            // again when DevDeck becomes active.
            VolumeKeys.requestAccess()
            volumeKeysAllowed = VolumeKeys.isAllowed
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
        volumeKeysAllowed = VolumeKeys.isAllowed
    }

    private static func askToControl(_ app: String) async {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", "tell application \"\(app)\" to get player state"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        await withCheckedContinuation { continuation in
            process.terminationHandler = { _ in continuation.resume() }
            do {
                try process.run()
            } catch {
                continuation.resume()
            }
        }
    }
}
