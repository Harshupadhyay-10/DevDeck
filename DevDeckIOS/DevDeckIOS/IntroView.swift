//
//  IntroView.swift
//  DevDeckIOS
//

import DevDeckKit
import SwiftUI

/// Picks up where the static launch screen leaves off. The first time,
/// it is a short hands-on welcome: a demo key to tap, a pop-up showing
/// what tapping a key does, and the few facts worth knowing up front.
/// After that, launches get a brief key-press animation and nothing else.
struct IntroView: View {
    enum Mode {
        case welcome
        case quick
    }

    let mode: Mode
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Namespace private var markSpace

    @State private var settled = false
    @State private var pressed = false
    @State private var cursorOn = true
    @State private var demoRuns = 0
    @State private var showingDemoResult = false

    /// Matches the launch screen: the mark image is 196 points tall there.
    private let launchMarkHeight: CGFloat = 196

    var body: some View {
        ZStack {
            IntroBackground()

            switch mode {
            case .quick:
                DeckMark(height: launchMarkHeight, pressed: pressed, showsCursor: cursorOn)
            case .welcome:
                if settled {
                    welcome
                } else {
                    DeckMark(height: launchMarkHeight, showsCursor: cursorOn)
                        .matchedGeometryEffect(id: "mark", in: markSpace)
                }
            }
        }
        .overlay(alignment: .top) {
            if showingDemoResult {
                DemoResultPopup()
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
        }
        .environment(\.colorScheme, .dark)
        .sensoryFeedback(.impact(weight: .medium), trigger: demoRuns)
        .task { await play() }
        .task { await blinkCursor() }
    }

    // MARK: Welcome layout

    @ViewBuilder
    private var welcome: some View {
        if verticalSizeClass == .compact {
            HStack(spacing: 40) {
                VStack(spacing: 20) {
                    hero(markHeight: 96)
                    getStarted
                }
                .frame(maxWidth: .infinity)

                ScrollView {
                    VStack(spacing: 24) {
                        demo(keySize: 96)
                        features
                    }
                    .padding(.vertical, 24)
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 24)
        } else {
            ScrollView {
                VStack(spacing: 32) {
                    hero(markHeight: 120)
                    demo(keySize: 120)
                    features
                    getStarted
                }
                .padding(24)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .defaultScrollAnchor(.center)
        }
    }

    private func hero(markHeight: CGFloat) -> some View {
        VStack(spacing: 14) {
            DeckMark(height: markHeight, pressed: pressed, showsCursor: cursorOn)
                .matchedGeometryEffect(id: "mark", in: markSpace)
            Text("DevDeck")
                .font(.largeTitle.bold())
            Text("Your Mac's commands, one tap away.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private func demo(keySize: CGFloat) -> some View {
        VStack(spacing: 14) {
            Text(demoRuns == 0 ? "Try it. Tap the key." : "That's DevDeck. Tap again if you like.")
                .font(.headline)
                .contentTransition(.opacity)

            Button(action: runDemo) {
                VStack(spacing: 10) {
                    Image(systemName: "arrow.down.circle")
                        .font(.system(size: keySize * 0.26, weight: .medium))
                    Text("git pull")
                        .font(.subheadline.weight(.medium))
                }
                .frame(width: keySize, height: keySize)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.roundedRectangle(radius: keySize * 0.22))
            .tint(DeckMark.blue)
            .phaseAnimator([false, true]) { content, phase in
                content.scaleEffect(phase && demoRuns == 0 && !reduceMotion ? 1.06 : 1)
            } animation: { _ in
                .easeInOut(duration: 0.9)
            }
            .accessibilityLabel("Demo key, git pull")
            .accessibilityHint("Shows what happens when you tap a key. Nothing runs.")
        }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 16) {
            FeatureRow(
                symbol: "macbook.and.iphone",
                text: "You set up actions on your Mac. Your phone only says which one to run."
            )
            FeatureRow(
                symbol: "qrcode.viewfinder",
                text: "Pair once with a QR code. Everything stays on your local network."
            )
            FeatureRow(
                symbol: "hand.raised.fill",
                text: "No accounts, no analytics, no servers."
            )
            FeatureRow(
                symbol: "rotate.right",
                text: "Best in landscape, with more of the deck in view."
            )
        }
        .frame(maxWidth: 440, alignment: .leading)
    }

    private var getStarted: some View {
        Button(action: onFinish) {
            Text("Get Started")
                .font(.headline)
                .padding(.horizontal, 24)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .tint(DeckMark.blue)
    }

    // MARK: Behaviour

    private func runDemo() {
        demoRuns += 1
        Task {
            withAnimation(.spring(duration: 0.15)) { pressed = true }
            try? await Task.sleep(for: .milliseconds(140))
            withAnimation(.spring(duration: 0.4, bounce: 0.5)) { pressed = false }
        }
        withAnimation(.spring(duration: 0.5, bounce: 0.3)) { showingDemoResult = true }
        let run = demoRuns
        Task {
            try? await Task.sleep(for: .seconds(3))
            if run == demoRuns {
                withAnimation(.easeOut(duration: 0.3)) { showingDemoResult = false }
            }
        }
    }

    private func play() async {
        switch mode {
        case .quick:
            if reduceMotion {
                try? await Task.sleep(for: .milliseconds(250))
                onFinish()
                return
            }
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.spring(duration: 0.15)) { pressed = true }
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.spring(duration: 0.45, bounce: 0.55)) { pressed = false }
            try? await Task.sleep(for: .milliseconds(350))
            onFinish()
        case .welcome:
            if reduceMotion {
                settled = true
                return
            }
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.spring(duration: 0.7, bounce: 0.25)) { settled = true }
        }
    }

    private func blinkCursor() async {
        guard !reduceMotion else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(530))
            cursorOn.toggle()
        }
    }
}

private struct IntroBackground: View {
    var body: some View {
        // Centered on the launch screen's solid color so the hand-off
        // from the static launch screen does not flash.
        LinearGradient(
            colors: [
                Color(red: 0.086, green: 0.106, blue: 0.271),
                Color(red: 0.051, green: 0.063, blue: 0.161),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

private struct FeatureRow: View {
    let symbol: String
    let text: String

    var body: some View {
        Label {
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(DeckMark.blue)
                .frame(width: 28)
        }
    }
}

/// Mimics the confirmation a real run shows, clearly marked as a demo.
private struct DemoResultPopup: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(.green)
            VStack(alignment: .leading, spacing: 2) {
                Text("git pull ran on your Mac")
                    .font(.subheadline.weight(.semibold))
                Text("Demo only. Pair your Mac to set up real keys.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: 440)
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Welcome") {
    IntroView(mode: .welcome) {}
}

#Preview("Quick") {
    IntroView(mode: .quick) {}
}
