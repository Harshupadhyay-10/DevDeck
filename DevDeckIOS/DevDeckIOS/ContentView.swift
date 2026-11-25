//
//  ContentView.swift
//  DevDeckIOS
//
//  Created by Harsh Upadhyay on 24/10/2026.
//

import DevDeckKit
import SwiftUI

struct ContentView: View {
    @State private var macStore: PairedDeviceStore
    @State private var runner: ActionRunner
    @State private var showingPairing = false
    @State private var pendingDestructiveAction: DeckAction?
    @State private var isLandscape: Bool?
    /// Kiosk mode exited on this phone; it returns on the next launch.
    @State private var kioskExited = false
    @State private var showingExitKiosk = false
    @State private var showingKioskHint = false
    @Environment(\.scenePhase) private var scenePhase

    private var kiosk: KioskSettings { runner.layout.kiosk }
    private var isKiosk: Bool { kiosk.isEnabled && !kioskExited }
    private var keepsAwake: Bool { isKiosk && kiosk.keepsScreenAwake }

    init() {
        let macStore = PairedDeviceStore(service: PhoneIdentity.pairedMacsService)
        _macStore = State(initialValue: macStore)
        _runner = State(initialValue: ActionRunner(macStore: macStore))
    }

    var body: some View {
        NavigationStack {
            Group {
                if runner.actions.isEmpty && runner.layout.widgets.isEmpty {
                    ContentUnavailableView(
                        "No Deck Yet",
                        systemImage: "square.grid.2x2",
                        description: Text("Pair with your Mac to load its actions.")
                    )
                } else {
                    DeckGridView(
                        actions: runner.actions,
                        widgets: runner.layout.widgets,
                        widgetsFirst: runner.layout.widgetsFirst,
                        projects: runner.projects,
                        activeProjectID: runner.activeProjectID
                    ) { action in
                        if action.isDestructive {
                            pendingDestructiveAction = action
                        } else {
                            Task { await runner.run(action) }
                        }
                    } onSelectProject: { project in
                        Task { await runner.selectProject(project) }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                statusBanner
            }
            .navigationTitle("DevDeck")
            .toolbar(isKiosk ? .hidden : .automatic, for: .navigationBar)
            .statusBarHidden(isKiosk && kiosk.hidesStatusBar)
            .persistentSystemOverlays(isKiosk ? .hidden : .automatic)
            .overlay(alignment: .topTrailing) {
                if isKiosk { kioskExitCorner }
            }
            .overlay(alignment: .top) {
                if showingKioskHint {
                    Label("Kiosk mode. Press and hold the top-right corner to exit.", systemImage: "lock.display")
                        .font(.footnote.weight(.medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .glassEffect(.regular, in: .capsule)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .onChange(of: isKiosk) { _, entered in
                guard entered else { return }
                Task { await showKioskHint() }
            }
            .onChange(of: keepsAwake, initial: true) { _, awake in
                UIApplication.shared.isIdleTimerDisabled = awake
            }
            // Kiosk phones sit open for hours; pick up Mac changes whenever
            // the app comes back to the foreground.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task { await runner.refreshDeck() }
                }
            }
            .confirmationDialog("Exit Kiosk Mode?", isPresented: $showingExitKiosk, titleVisibility: .visible) {
                Button("Exit Kiosk Mode") {
                    withAnimation { kioskExited = true }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Kiosk mode comes back the next time DevDeck opens. To turn it off for good, change it on your Mac.")
            }
            .background {
                ZStack {
                    Color(.systemBackground)
                    DeckBackgroundView(runner.background)
                }
                .ignoresSafeArea()
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await runner.refreshDeck() }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingPairing = true
                    } label: {
                        Label("Pair with Mac", systemImage: "wifi")
                    }
                }
            }
            .sheet(isPresented: $showingPairing, onDismiss: {
                Task { await runner.refreshDeck() }
            }) {
                PairingView(macStore: macStore)
            }
            .task {
                await runner.refreshDeck()
            }
            // The Mac's preview mirrors this phone's orientation. Every
            // sync carries the current screen size, so re-sync on rotation.
            .onGeometryChange(for: Bool.self) { proxy in
                proxy.size.width > proxy.size.height
            } action: { landscape in
                let rotated = isLandscape != nil && isLandscape != landscape
                isLandscape = landscape
                if rotated {
                    Task { await runner.refreshDeck() }
                }
            }
            .confirmationDialog(
                "Run \(pendingDestructiveAction?.title ?? "")?",
                isPresented: Binding(
                    get: { pendingDestructiveAction != nil },
                    set: { if !$0 { pendingDestructiveAction = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Run", role: .destructive) {
                    if let action = pendingDestructiveAction {
                        Task { await runner.run(action) }
                    }
                    pendingDestructiveAction = nil
                }
                Button("Cancel", role: .cancel) {
                    pendingDestructiveAction = nil
                }
            }
        }
    }

    /// An invisible corner target, so a kiosk cannot be left by a stray
    /// tap but the owner can still get out without the Mac.
    private var kioskExitCorner: some View {
        Color.clear
            .frame(width: 64, height: 64)
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: 2) {
                showingExitKiosk = true
            }
            .accessibilityElement()
            .accessibilityLabel("Exit Kiosk Mode")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { showingExitKiosk = true }
            .ignoresSafeArea()
    }

    private func showKioskHint() async {
        withAnimation(.spring(duration: 0.4)) { showingKioskHint = true }
        try? await Task.sleep(for: .seconds(4))
        withAnimation(.easeOut(duration: 0.3)) { showingKioskHint = false }
    }

    @ViewBuilder
    private var statusBanner: some View {
        switch runner.runStatus {
        case .running(let id):
            if let title = runner.actions.first(where: { $0.id == id })?.title {
                Label("Running \(title)...", systemImage: "ellipsis.circle")
                    .padding(8)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.bottom, 8)
            }
        case .failed(let message):
            Label(message, systemImage: "xmark.octagon.fill")
                .foregroundStyle(.red)
                .padding(8)
                .background(.thinMaterial, in: Capsule())
                .padding(.bottom, 8)
        case .idle:
            EmptyView()
        }
    }
}

#Preview {
    ContentView()
}
