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
    /// Accessibility, so the volume and media buttons press the Mac's own
    /// keys: volume shows the overlay, media controls any app.
    case volumeKeys

    var id: String { rawValue }

    var title: String {
        switch self {
        case .media: "Media Controls"
        case .screenCapture: "Screenshots"
        case .volumeKeys: "Media and Volume Keys"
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
            "The volume and media buttons press your Mac's own keys. Play/Pause, Next and Previous then control whatever is playing, such as Netflix or YouTube in a browser, and the volume buttons show the macOS overlay. DevDeck uses this only to press those six keys. Without it, volume still works without the overlay, and media buttons control only Music or Spotify."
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
        case .volumeKeys: "This button works now. Allow it so media buttons control any app and volume shows the overlay."
        }
    }

    static func needed(for actionID: String) -> MacPermission? {
        // Media buttons ask for key access first: it covers every app,
        // while Automation (.media) only covers the Music/Spotify fallback.
        if DefaultScripts.screenCaptureActionIDs.contains(actionID) { return .screenCapture }
        if VolumeKeys.keys[actionID] != nil { return .volumeKeys }
        if DefaultScripts.mediaActionIDs.contains(actionID) { return .media }
        return nil
    }
}
