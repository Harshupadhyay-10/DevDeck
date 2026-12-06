//
//  MacPermission.swift
//  DevDeckMac
//

import Foundation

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
