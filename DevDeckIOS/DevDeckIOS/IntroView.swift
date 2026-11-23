//
//  IntroView.swift
//  DevDeckIOS
//

import DevDeckKit
import SwiftUI

/// Picks up where the static launch screen leaves off. The first time,
/// the mark settles into a short welcome with what is worth knowing up
/// front. After that, launches get a brief key press. Both end by flying
/// through the mark into the deck.
struct IntroView: View {
    enum Mode {
        case welcome
        case quick
    }

    let mode: Mode
    /// Called when the fly-through starts, so the deck can rise in under it.
    let onReveal: () -> Void
    /// Called when the fly-through has finished and the intro can go.
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Namespace private var markSpace

    @State private var settled = false
    @State private var showDetails = false
    @State private var pressed = false
    @State private var cursorOn = true
    @State private var exiting = false

    /// Matches the launch screen: the mark image is 110 points tall there.
    static let launchMarkHeight: CGFloat = 110

    var body: some View {
        ZStack {
            IntroBackground()
                .opacity(exiting ? 0 : 1)

            switch mode {
            case .quick:
                flyThrough(DeckMark(height: Self.launchMarkHeight, pressed: pressed, showsCursor: cursorOn))
            case .welcome:
                if settled {
                    welcome
                } else {
                    DeckMark(height: Self.launchMarkHeight, showsCursor: cursorOn)
                        .matchedGeometryEffect(id: "mark", in: markSpace)
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .allowsHitTesting(!exiting)
        .task { await play() }
        .task { await blinkCursor() }
    }

    /// Zooms the mark past the viewer while it fades, like passing
    /// through the key into the deck behind it.
    private func flyThrough(_ mark: some View) -> some View {
        mark
            .scaleEffect(exiting && !reduceMotion ? 7 : 1)
            .blur(radius: exiting && !reduceMotion ? 6 : 0)
            .opacity(exiting ? 0 : 1)
    }

    // MARK: Welcome layout

    @ViewBuilder
    private var welcome: some View {
        if verticalSizeClass == .compact {
            HStack(spacing: 48) {
                VStack(spacing: 24) {
                    hero(markHeight: 96)
                    getStarted
                }
                .frame(maxWidth: .infinity)

                ScrollView {
                    features
                        .padding(.vertical, 24)
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 24)
        } else {
            ScrollView {
                VStack(spacing: 40) {
                    hero(markHeight: 120)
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
            flyThrough(DeckMark(height: markHeight, pressed: pressed, showsCursor: cursorOn))
                .matchedGeometryEffect(id: "mark", in: markSpace)
                .zIndex(1)
            Group {
                Text("DevDeck")
                    .font(.largeTitle.bold())
                Text("Your Mac's commands, one tap away.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .modifier(Reveal(visible: showDetails && !exiting, index: 0))
        }
    }

    private static let featureRows: [(symbol: String, text: String)] = [
        ("macbook.and.iphone", "You set up actions on your Mac. Your phone only says which one to run."),
        ("qrcode.viewfinder", "Pair once with a QR code. Everything stays on your local network."),
        ("hand.raised.fill", "No accounts, no analytics, no servers."),
        ("rotate.right", "Best in landscape, with more of the deck in view."),
    ]

    private var features: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(Array(Self.featureRows.enumerated()), id: \.offset) { index, row in
                FeatureRow(symbol: row.symbol, text: row.text)
                    .modifier(Reveal(visible: showDetails && !exiting, index: index + 1))
            }
        }
        .frame(maxWidth: 440, alignment: .leading)
    }

    private var getStarted: some View {
        Button {
            Task { await exit() }
        } label: {
            Text("Get Started")
                .font(.headline)
                .padding(.horizontal, 24)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .tint(DeckMark.blue)
        .modifier(Reveal(visible: showDetails && !exiting, index: Self.featureRows.count + 1))
    }

    // MARK: Behaviour

    private func play() async {
        switch mode {
        case .quick:
            if !reduceMotion {
                try? await Task.sleep(for: .milliseconds(120))
                withAnimation(.spring(duration: 0.14)) { pressed = true }
                try? await Task.sleep(for: .milliseconds(140))
                withAnimation(.spring(duration: 0.3, bounce: 0.4)) { pressed = false }
                try? await Task.sleep(for: .milliseconds(120))
            }
            await exit()
        case .welcome:
            if reduceMotion {
                settled = true
                showDetails = true
                return
            }
            try? await Task.sleep(for: .milliseconds(300))
            withAnimation(.spring(duration: 0.7, bounce: 0.2)) { settled = true }
            try? await Task.sleep(for: .milliseconds(250))
            showDetails = true
        }
    }

    private func exit() async {
        onReveal()
        withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .easeIn(duration: 0.45)) {
            exiting = true
        }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 250 : 450))
        onFinish()
    }

    private func blinkCursor() async {
        guard !reduceMotion else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(530))
            cursorOn.toggle()
        }
    }
}

/// Fades and lifts an element in, staggered by its position.
private struct Reveal: ViewModifier {
    let visible: Bool
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 14)
            .animation(
                .spring(duration: 0.5, bounce: 0.2).delay(visible ? Double(index) * 0.07 : 0),
                value: visible
            )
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
                .font(.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(DeckMark.blue)
                .frame(width: 30)
        }
    }
}

#Preview("Welcome") {
    IntroView(mode: .welcome, onReveal: {}, onFinish: {})
}

#Preview("Quick") {
    IntroView(mode: .quick, onReveal: {}, onFinish: {})
}
