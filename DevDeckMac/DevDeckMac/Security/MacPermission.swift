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
    /// Accessibility, so Volume Up, Volume Down and Mute press the Mac's
    /// own volume keys and macOS shows its volume overlay.
    case volumeKeys

    var id: String { rawValue }

    var title: String {
        switch self {
        case .media: "Media Controls"
        case .screenCapture: "Screenshots"
        case .volumeKeys: "Volume Overlay"
        }
    }

    var symbol: String {
        switch self {
        case .media: "playpause.fill"
        case .screenCapture: "camera.viewfinder"
        case .volumeKeys: "speaker.wave.2.fill"
        }
    }

    var explanation: String {
        switch self {
        case .media:
            "Play/Pause and Next Track send those commands to Music, or to Spotify when it is open. DevDeck does not read your library, playlists or listening history."
        case .screenCapture:
            "Screenshot saves a picture of your screen to your Desktop when you tap it on your phone. Nothing is recorded at any other time, and the picture never leaves this Mac."
        case .volumeKeys:
            "Volume Up, Volume Down and Mute press your Mac's own volume keys, so macOS shows its volume overlay. DevDeck uses this only to press those three keys. Without it, the buttons still change the volume, without the overlay."
        }
    }

    var nextStep: String {
        switch self {
        case .media:
            "macOS asks next whether DevDeck may control Music, and Spotify if it is installed. Music may open in the background. You can change this later in System Settings > Privacy & Security > Automation."
        case .screenCapture:
            "macOS asks next. If it opens System Settings, turn on DevDeck there, then reopen DevDeck. You can change this later in System Settings > Privacy & Security > Screen & System Audio Recording."
        case .volumeKeys:
            "macOS asks next and leads you to System Settings > Privacy & Security > Accessibility. Turn on DevDeck there. You can turn it off again at any time."
        }
    }

    /// One line in a button's editor while the permission is not settled.
    var editorNote: String {
        switch self {
        case .media: "This button controls Music or Spotify, which macOS asks you to allow first."
        case .screenCapture: "This button captures the screen, which macOS asks you to allow first."
        case .volumeKeys: "This button works now. Allow it to show the macOS volume overlay as well."
        }
    }

    static func needed(for actionID: String) -> MacPermission? {
        if DefaultScripts.mediaActionIDs.contains(actionID) { return .media }
        if DefaultScripts.screenCaptureActionIDs.contains(actionID) { return .screenCapture }
        if VolumeKeys.keys[actionID] != nil { return .volumeKeys }
        return nil
    }
}
