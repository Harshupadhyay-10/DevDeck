//
//  PairingView.swift
//  DevDeckIOS
//
//  Created by Harsh Upadhyay on 29/10/2026.
//

import AVFoundation
import DevDeckKit
import SwiftUI

struct PairingView: View {
    let macStore: PairedDeviceStore
    @State private var client: PairingClient
    @State private var showingScanner = false
    @State private var cameraStatus: AVAuthorizationStatus?
    /// Opens the scanner once the camera sheet has fully closed, since
    /// presenting it while the sheet is still dismissing does nothing.
    @State private var scanAfterCameraSheet = false
    @State private var selectedMacServiceName: String?
    @State private var pinEntry = ""
    @Environment(\.dismiss) private var dismiss

    init(macStore: PairedDeviceStore) {
        self.macStore = macStore
        _client = State(initialValue: PairingClient(macStore: macStore))
    }

    var body: some View {
        NavigationStack {
            Form {
                if !macStore.devices.isEmpty {
                    Section("Already Paired") {
                        ForEach(macStore.devices) { device in
                            Label(device.displayName, systemImage: "laptopcomputer")
                                .swipeActions {
                                    Button("Remove", role: .destructive) {
                                        macStore.remove(device)
                                    }
                                }
                        }
                    }
                }

                statusSection

                Section("Scan") {
                    Button("Scan QR Code") {
                        let status = AVCaptureDevice.authorizationStatus(for: .video)
                        if status == .authorized {
                            showingScanner = true
                        } else {
                            cameraStatus = status
                        }
                    }
                }

                Section("Or Enter PIN") {
                    if client.discoveredMacs.isEmpty {
                        HStack {
                            ProgressView()
                            Text("Looking for nearby Macs...")
                        }
                    } else {
                        Picker("Mac", selection: $selectedMacServiceName) {
                            Text("Select a Mac").tag(String?.none)
                            ForEach(client.discoveredMacs, id: \.self) { name in
                                Text(name).tag(String?.some(name))
                            }
                        }
                    }
                    TextField("6-digit PIN", text: $pinEntry)
                        .keyboardType(.numberPad)
                    Button("Pair") {
                        guard let selectedMacServiceName else { return }
                        client.pair(serviceName: selectedMacServiceName, pin: pinEntry)
                    }
                    .disabled(selectedMacServiceName == nil || pinEntry.count != 6)
                }
            }
            .navigationTitle("Pair with Mac")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear { client.startBrowsing() }
            .onDisappear { client.stopBrowsing() }
            .sheet(isPresented: Binding(
                get: { cameraStatus != nil },
                set: { if !$0 { cameraStatus = nil } }
            ), onDismiss: {
                if scanAfterCameraSheet {
                    scanAfterCameraSheet = false
                    showingScanner = true
                }
            }) {
                if let cameraStatus {
                    CameraPermissionView(status: cameraStatus) { granted in
                        scanAfterCameraSheet = granted
                        self.cameraStatus = granted ? nil : AVCaptureDevice.authorizationStatus(for: .video)
                    }
                    .presentationDetents([.medium, .large])
                }
            }
            .fullScreenCover(isPresented: $showingScanner) {
                QRScannerView { scanned in
                    showingScanner = false
                    client.pair(qrString: scanned)
                }
                .ignoresSafeArea()
            }
        }
    }

    @ViewBuilder
    private var statusSection: some View {
        switch client.status {
        case .paired(let name):
            Section {
                Label("Paired with \(name)", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        case .failed(let message):
            Section {
                Label(message, systemImage: "xmark.octagon.fill")
                    .foregroundStyle(.red)
            }
        case .connecting(let step):
            Section {
                HStack {
                    ProgressView()
                    Text(step)
                }
            }
        case .idle, .browsing:
            EmptyView()
        }
    }
}
