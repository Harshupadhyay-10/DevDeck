//
//  PermissionsSetupView.swift
//  DevDeckIOS
//

import AVFoundation
import DevDeckKit
import SwiftUI

/// Asks for everything DevDeck can use, once, right after install: the
/// camera, approximate location and Home. Each gets its own screen saying
/// what it is for, and one Continue button that always leads to the
/// system prompt, where the user decides. Anything already decided is
/// skipped. Declining only turns off that one feature.
struct PermissionsSetupView: View {
    let weather: WeatherProvider
    let homeLights: HomeLights
    let onFinish: () -> Void

    private enum Step: CaseIterable {
        case camera
        case location
        case home
    }

    @State private var steps: [Step] = []
    @State private var index = 0
    @State private var isAsking = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.086, green: 0.106, blue: 0.271), Color(red: 0.051, green: 0.063, blue: 0.161)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if steps.indices.contains(index) {
                page(for: steps[index])
                    .id(index)
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
            }
        }
        .environment(\.colorScheme, .dark)
        .onAppear {
            steps = Step.allCases.filter(needsAsking)
            if steps.isEmpty { onFinish() }
        }
    }

    private func page(for step: Step) -> some View {
        ScrollView {
            VStack(spacing: 24) {
                Image(systemName: symbol(step))
                    .font(.largeTitle.scaled(by: 1.8))
                    .foregroundStyle(DeckMark.blue)
                    .symbolRenderingMode(.hierarchical)
                VStack(spacing: 12) {
                    Text(title(step))
                        .font(.title.bold())
                    Text(explanation(step))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                    Label(withoutIt(step), systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                Text("Step \(index + 1) of \(steps.count). iOS asks next; you can change this later in Settings.")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                Button {
                    Task { await ask(step) }
                } label: {
                    Text("Continue")
                        .font(.headline)
                        .padding(.horizontal, 24)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .tint(DeckMark.blue)
                .disabled(isAsking)
            }
            .padding(32)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .defaultScrollAnchor(.center)
    }

    private func ask(_ step: Step) async {
        isAsking = true
        switch step {
        case .camera:
            _ = await AVCaptureDevice.requestAccess(for: .video)
        case .location:
            weather.requestPermission()
            await waitUntil { !needsAsking(.location) }
        case .home:
            homeLights.requestAccess()
            await waitUntil { !needsAsking(.home) }
        }
        isAsking = false
        if index + 1 < steps.count {
            withAnimation(.spring(duration: 0.45)) { index += 1 }
        } else {
            onFinish()
        }
    }

    /// Waits for the user to answer the system prompt, which reports back
    /// through a delegate rather than a return value.
    private func waitUntil(_ answered: () -> Bool) async {
        for _ in 0..<600 where !answered() {
            try? await Task.sleep(for: .milliseconds(200))
        }
    }

    private func needsAsking(_ step: Step) -> Bool {
        switch step {
        case .camera:
            return AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined
        case .location:
            if case .needsPermission = weather.state { return true }
            return false
        case .home:
            return homeLights.access == .notAsked
        }
    }

    private func symbol(_ step: Step) -> String {
        switch step {
        case .camera: "qrcode.viewfinder"
        case .location: "location.fill"
        case .home: "lightbulb.2.fill"
        }
    }

    private func title(_ step: Step) -> String {
        switch step {
        case .camera: "Camera"
        case .location: "Approximate Location"
        case .home: "Home"
        }
    }

    private func explanation(_ step: Step) -> String {
        switch step {
        case .camera:
            "Used only to scan the pairing QR code on your Mac. Nothing is recorded, saved or sent anywhere."
        case .location:
            "Used only for the Weather tile. Your approximate location, rounded to about a kilometre, goes to Apple Weather and nowhere else. It is never stored or sent to your Mac."
        case .home:
            "Used only to show and switch the lights from your Home app on the Home tile. Nothing about your home leaves this phone."
        }
    }

    private func withoutIt(_ step: Step) -> String {
        switch step {
        case .camera: "Without it, pair by typing the PIN instead."
        case .location: "Without it, the Weather tile stays empty."
        case .home: "Without it, the Home tile shows your project status instead."
        }
    }
}
