//
//  WidgetPermission.swift
//  DevDeckIOS
//

import Foundation

/// The permissions the kiosk widgets can use. Each is explained here right
/// before iOS asks; one Continue button always leads to the system prompt.
enum WidgetPermission: String, Identifiable {
    case location
    case home

    var id: String { rawValue }

    var title: String {
        switch self {
        case .location: "Local Weather"
        case .home: "Home Lights"
        }
    }

    var symbol: String {
        switch self {
        case .location: "location"
        case .home: "lightbulb.2"
        }
    }

    var explanation: String {
        switch self {
        case .location:
            "To show the weather where you are, DevDeck needs your approximate location while it is open. It is rounded to about a kilometre and sent only to Apple Weather. It is never stored, never sent to your Mac, and never sent to the developer."
        case .home:
            "To switch your lights from this tile, DevDeck needs access to the lights in your Home app. It only reads and switches lights. Nothing about your home is stored, sent to your Mac or sent anywhere else."
        }
    }

    var nextStep: String {
        switch self {
        case .location:
            "iOS asks next. You can change this later in Settings > Privacy & Security > Location Services."
        case .home:
            "iOS asks next. Without it, this tile shows your Mac's project status instead. You can change this later in Settings > Privacy & Security > HomeKit."
        }
    }
}
