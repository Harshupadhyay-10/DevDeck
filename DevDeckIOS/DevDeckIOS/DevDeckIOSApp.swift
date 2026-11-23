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
    @State private var deckRevealed = false
    // Fixed for the life of the process, so finishing the welcome does
    // not swap it for the quick variant while it flies out.
    @State private var introMode: IntroView.Mode =
        UserDefaults.standard.bool(forKey: "hasSeenIntro") ? .quick : .welcome

    var body: some Scene {
        WindowGroup {
            ZStack {
                // On first run the deck is not created until the welcome
                // ends, so the local network prompt does not cover it.
                if hasSeenIntro {
                    ContentView()
                        .scaleEffect(deckRevealed ? 1 : 0.92)
                        .opacity(deckRevealed ? 1 : 0)
                }
                if introVisible {
                    IntroView(mode: introMode) {
                        hasSeenIntro = true
                        withAnimation(.spring(duration: 0.6, bounce: 0.15).delay(0.1)) {
                            deckRevealed = true
                        }
                    } onFinish: {
                        introVisible = false
                    }
                    .zIndex(1)
                }
            }
        }
    }
}
