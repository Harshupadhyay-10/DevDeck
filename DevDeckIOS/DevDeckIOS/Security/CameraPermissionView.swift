//
//  CameraPermissionView.swift
//  DevDeckIOS
//

import AVFoundation
import SwiftUI

/// Explains camera use right before iOS asks, or, once declined, how to
/// turn it on or pair with the PIN instead. One Continue button, which
/// always leads to the system prompt; the user decides there.
struct CameraPermissionView: View {
    let status: AVAuthorizationStatus
    /// Called with whether the camera may be used.
    let onDecision: (Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 56))
                    .foregroundStyle(.tint)

                if status == .notDetermined {
                    explanation
                } else {
                    declined
                }
            }
            .padding(24)
            .frame(maxWidth: 480)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var explanation: some View {
        VStack(spacing: 16) {
            Text("Camera")
                .font(.title2.bold())
            Text("DevDeck uses the camera only to scan the pairing QR code shown on your Mac. Nothing is recorded, saved or sent anywhere.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Text("iOS asks next. You can also pair by entering the PIN instead.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button {
                Task {
                    let granted = await AVCaptureDevice.requestAccess(for: .video)
                    onDecision(granted)
                }
            } label: {
                Text("Continue")
                    .font(.headline)
                    .padding(.horizontal, 24)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
        }
    }

    private var declined: some View {
        VStack(spacing: 16) {
            Text("Camera Is Off")
                .font(.title2.bold())
            Text("To scan the QR code, turn on Camera for DevDeck in Settings. Or close this and pair by entering the PIN shown on your Mac.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            if status == .denied {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .buttonStyle(.glass)
                .controlSize(.large)
            }
        }
    }
}
