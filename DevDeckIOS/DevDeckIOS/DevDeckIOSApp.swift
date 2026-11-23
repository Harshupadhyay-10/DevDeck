//
//  DevDeckIOSApp.swift
//  DevDeckIOS
//
//  Created by Harsh Upadhyay on 24/10/2026.
//

import SwiftUI

@main
struct DevDeckIOSApp: App {
    @AppStorage("hasSeenIntro") private var hasSeenIntro = false
    @State private var introVisible = true
    // Fixed for the life of the process, so finishing the welcome does
    // not swap it for the quick variant while it fades out.
    @State private var introMode: IntroView.Mode =
        UserDefaults.standard.bool(forKey: "hasSeenIntro") ? .quick : .welcome

    var body: some Scene {
        WindowGroup {
            ZStack {
                // On first run the deck is not created until the welcome
                // ends, so the local network prompt does not cover it.
                if hasSeenIntro {
                    ContentView()
                }
                if introVisible {
                    IntroView(mode: introMode) {
                        withAnimation(.smooth(duration: 0.45)) {
                            hasSeenIntro = true
                            introVisible = false
                        }
                    }
                    .transition(.opacity.combined(with: .scale(scale: 1.08)))
                    .zIndex(1)
                }
            }
        }
    }
}
