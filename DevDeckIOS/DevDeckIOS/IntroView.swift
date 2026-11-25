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

    /// Global centers of the full screen and of the welcome's mark, used
    /// to start the mark exactly where the launch screen drew it. Each is
    /// taken once: they only matter before the mark settles, and updating
    /// them continuously inside the scroll view loops layout.
    @State private var screenCenter: CGPoint?
    @State private var heroCenter: CGPoint?
    @State private var settled = false
    @State private var showDetails = false
    @State private var pressed = false
    @State private var cursorOn = true
    @State private var exiting = false
    /// The welcome's second step, explaining local network access just
    /// before the deck starts and iOS asks for it.
    @State private var showsLocalNetwork = false

    /// Matches the launch screen: the mark image is 110 points tall there.
    static let launchMarkHeight: CGFloat = 110

    var body: some View {
        ZStack {
            IntroBackground()
                .opacity(exiting ? 0 : 1)

            switch mode {
            case .quick:
                // Centered on the whole screen, like the launch screen.
                flyThrough(DeckMark(height: Self.launchMarkHeight, pressed: pressed, showsCursor: cursorOn))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .ignoresSafeArea()
            case .welcome:
                welcome
            }
        }
        .background {
            Color.clear
                .ignoresSafeArea()
                .onGeometryChange(for: CGPoint.self) { proxy in
                    let frame = proxy.frame(in: .global)
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: { if screenCenter == nil { screenCenter = $0 } }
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
                .onGeometryChange(for: CGPoint.self) { proxy in
                    let frame = proxy.frame(in: .global)
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: { if heroCenter == nil { heroCenter = $0 } }
                // Until settled, sit exactly over the launch screen's mark.
                .scaleEffect(settled ? 1 : Self.launchMarkHeight / markHeight)
                .offset(settled ? .zero : launchOffset)
                .opacity(heroCenter == nil ? 0 : 1)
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

    private var launchOffset: CGSize {
        guard let screenCenter, let heroCenter else { return .zero }
        return CGSize(width: screenCenter.x - heroCenter.x, height: screenCenter.y - heroCenter.y)
    }

    private static let featureRows: [(symbol: String, text: String)] = [
        ("macbook.and.iphone", "You set up actions on your Mac. Your phone only says which one to run."),
        ("qrcode.viewfinder", "Pair once with a QR code. Everything stays on your local network."),
        ("hand.raised.fill", "No accounts, no analytics, no servers."),
        ("rotate.right", "Best in landscape, with more of the deck in view."),
    ]

    private static let localNetworkRows: [(symbol: String, text: String)] = [
        ("network", "DevDeck uses your local network to find your Mac, pair with it and send it the buttons you tap."),
        ("lock.shield", "That traffic is encrypted and stays on your network. It is not used for anything else."),
        ("gearshape", "iOS asks next. You can change this later in Settings > Privacy & Security > Local Network."),
    ]

    private var features: some View {
        let rows = showsLocalNetwork ? Self.localNetworkRows : Self.featureRows
        return VStack(alignment: .leading, spacing: 18) {
            if showsLocalNetwork {
                Text("Local Network")
                    .font(.title2.bold())
                    .modifier(Reveal(visible: showDetails && !exiting, index: 0))
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                FeatureRow(symbol: row.symbol, text: row.text)
                    .modifier(Reveal(visible: showDetails && !exiting, index: index + 1))
            }
        }
        .frame(maxWidth: 440, alignment: .leading)
        .id(showsLocalNetwork)
        .transition(.opacity)
    }

    private var getStarted: some View {
        Button {
            if showsLocalNetwork {
                Task { await exit() }
            } else {
                withAnimation(.easeInOut(duration: 0.3)) { showsLocalNetwork = true }
            }
        } label: {
            Text(showsLocalNetwork ? "Continue" : "Get Started")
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
