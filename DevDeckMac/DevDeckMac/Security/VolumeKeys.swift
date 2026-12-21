//
//  VolumeKeys.swift
//  DevDeckMac
//

import AppKit
import ApplicationServices

/// Presses the Mac's own volume and media keys. Volume keys change the
/// volume in the usual steps and show the volume overlay; media keys go to
/// whatever is playing, in any app or browser tab. Only these six keys can
/// be pressed, and only for the matching default buttons. Needs
/// Accessibility permission; without it the buttons fall back to their
/// default script, which changes the volume without the overlay and
/// controls only Music or Spotify.
enum VolumeKeys {
    /// The key codes macOS uses for these keys (NX_KEYTYPE_*).
    enum Key: Int {
        case volumeUp = 0
        case volumeDown = 1
        case mute = 7
        case playPause = 16
        case nextTrack = 17
        case previousTrack = 18
    }

    /// Default buttons that press a key instead of running a script.
    static let keys: [String: Key] = [
        "volume-up": .volumeUp,
        "volume-down": .volumeDown,
        "mute": .mute,
        "play-pause": .playPause,
        "next-track": .nextTrack,
        "previous-track": .previousTrack,
    ]

    /// Whether macOS lets DevDeck press keys. Checking never prompts.
    static var isAllowed: Bool { AXIsProcessTrusted() }

    /// Shows the macOS prompt that leads to Accessibility in System
    /// Settings. Called only from the permission explanation's Continue.
    static func requestAccess() {
        let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
    }

    /// Presses and releases one key. Returns false if the event could not
    /// be made, so the caller can fall back to the script.
    @MainActor
    static func press(_ key: Key) -> Bool {
        guard let down = event(key, isDown: true), let up = event(key, isDown: false) else { return false }
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
        return true
    }

    /// A media key event: subtype 8 is the special-key subtype, and data1
    /// carries the key code with the down or up state.
    private static func event(_ key: Key, isDown: Bool) -> CGEvent? {
        let state = isDown ? 0xA : 0xB
        return NSEvent.otherEvent(
            with: .systemDefined,
            location: .zero,
            modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(state << 8)),
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: (key.rawValue << 16) | (state << 8),
            data2: -1
        )?.cgEvent
    }
}
