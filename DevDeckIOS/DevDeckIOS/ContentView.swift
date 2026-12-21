//
//  ContentView.swift
//  DevDeckIOS
//
//  Created by Harsh Upadhyay on 24/10/2026.
//

import AVFoundation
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
    @State private var weather: WeatherProvider
    @State private var homeLights: HomeLights
    @State private var permissionPrompt: PermissionPrompt
    /// Draws the weather and Home tiles with this phone's own services.
    /// Made once, so the deck does not redraw on every update.
    @State private var liveWidgets: DeckLiveWidgets
    @Environment(\.scenePhase) private var scenePhase
    /// Kiosk mode switched on from this phone's toolbar, like StandBy:
    /// full screen, the clock and widgets first, and never sleeping.
    @AppStorage("phoneKiosk") private var phoneKiosk = false
    @AppStorage("hasRequestedPermissions") private var hasRequestedPermissions = false
    @State private var showingPermissionSetup = false
    @State private var cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var page: DeckGridView.Page = .buttons

    private var kiosk: KioskSettings { runner.layout.kiosk }
    private var macKiosk: Bool { kiosk.isEnabled && !kioskExited }
    private var isKiosk: Bool { phoneKiosk || macKiosk }
    private var keepsAwake: Bool { phoneKiosk || (macKiosk && kiosk.keepsScreenAwake) }
    private var hidesStatusBar: Bool { phoneKiosk || (macKiosk && kiosk.hidesStatusBar) }
    /// A kiosk always has something to show: the Mac's widgets, or the
    /// starter clock, date, weather and Home tiles if it has none.
    private var widgets: [DeckWidget] {
        isKiosk && runner.layout.widgets.isEmpty ? DeckLayout.starter.widgets : runner.layout.widgets
    }
    private var showsWeather: Bool { widgets.contains { $0.kind == .weather } }

    /// The buttons alone, for the kiosk's second page.
    private var buttonsOnly: DeckGridView {
        DeckGridView(
            actions: runner.actions,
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

    /// Declined permissions and what they turn off.
    private var permissionIssues: [PermissionIssue] {
        var issues: [PermissionIssue] = []
        if runner.localNetworkDenied {
            issues.append(PermissionIssue(id: "network", permission: "Local Network", symbol: "network.slash", effect: "DevDeck cannot find or reach your Mac, so no buttons work."))
        }
        if cameraStatus == .denied || cameraStatus == .restricted {
            issues.append(PermissionIssue(id: "camera", permission: "Camera", symbol: "camera", effect: "QR code pairing. Pair with the PIN instead."))
        }
        if case .denied = weather.state {
            issues.append(PermissionIssue(id: "location", permission: "Location", symbol: "location.slash", effect: "The Weather tile."))
        }
        if homeLights.access == .denied {
            issues.append(PermissionIssue(id: "home", permission: "Home", symbol: "lightbulb.slash", effect: "Home lights. The Home tile shows project status instead."))
        }
        let actionIDs = Set(runner.actions.map(\.id))
        if let mac = runner.macPermissions {
            if !mac.screenRecording, actionIDs.contains("screenshot") {
                issues.append(PermissionIssue(id: "mac-screen", permission: "Screenshots", symbol: "camera.viewfinder", effect: "The Screenshot button cannot capture your screen.", device: .mac))
            }
            if !mac.accessibility, !actionIDs.isDisjoint(with: ["volume-up", "volume-down", "mute", "play-pause", "next-track", "previous-track"]) {
                issues.append(PermissionIssue(id: "mac-volume", permission: "Media and Volume Keys", symbol: "speaker.wave.2", effect: "Media buttons control only Music or Spotify, and volume shows no overlay.", device: .mac))
            }
        }
        return issues
    }

    init() {
        let macStore = PairedDeviceStore(service: PhoneIdentity.pairedMacsService)
        _macStore = State(initialValue: macStore)
        let runner = ActionRunner(macStore: macStore)
        _runner = State(initialValue: runner)
        let weather = WeatherProvider()
        let homeLights = HomeLights()
        let prompt = PermissionPrompt()
        _weather = State(initialValue: weather)
        _homeLights = State(initialValue: homeLights)
        _permissionPrompt = State(initialValue: prompt)
        _liveWidgets = State(initialValue: DeckLiveWidgets { widget, isLarge in
            switch widget.kind {
            case .weather:
                AnyView(WeatherWidget(weather: weather, isLarge: isLarge) { prompt.shown = $0 })
            default:
                AnyView(LiveHomeWidget(home: homeLights, runner: runner, isLarge: isLarge) { prompt.shown = $0 })
            }
        })
    }

    var body: some View {
        NavigationStack {
            Group {
                if runner.actions.isEmpty && widgets.isEmpty {
                    ContentUnavailableView(
                        "No Deck Yet",
                        systemImage: "square.grid.2x2",
                        description: Text("Pair with your Mac to load its actions.")
                    )
                } else if isKiosk {
                    KioskView(widgets: widgets, buttons: buttonsOnly)
                } else {
                    DeckGridView(
                        actions: runner.actions,
                        widgets: widgets,
                        widgetsFirst: runner.layout.widgetsFirst,
                        page: $page,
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
            .environment(\.deckLiveWidgets, liveWidgets)
            .safeAreaInset(edge: .bottom) {
                // A kiosk stays calm: no error banners over the clock.
                if !isKiosk { statusBanner }
            }
            .sheet(item: $permissionPrompt.shown) { permission in
                WidgetPermissionView(permission: permission) {
                    switch permission {
                    case .location: weather.requestPermission()
                    case .home: homeLights.requestAccess()
                    }
                }
            }
            // A kiosk sits open for hours: keep the project status and
            // the weather current while the app is in front.
            .task(id: scenePhase == .active) {
                guard scenePhase == .active else { return }
                while !Task.isCancelled {
                    if showsWeather { weather.refreshIfNeeded() }
                    try? await Task.sleep(for: .seconds(60))
                    guard !Task.isCancelled else { return }
                    if runner.layout.widgets.contains(where: { $0.kind == .home }) {
                        await runner.refreshDeck()
                    }
                }
            }
            .navigationTitle("DevDeck")
            // The deck is a dark panel: glass tiles over DevDeck's navy
            // backdrop, the same on every phone and in the Mac preview.
            .preferredColorScheme(.dark)
            .toolbar(isKiosk ? .hidden : .automatic, for: .navigationBar)
            .statusBarHidden(hidesStatusBar)
            .persistentSystemOverlays(isKiosk ? .hidden : .automatic)
            .overlay(alignment: .bottomTrailing) {
                if phoneKiosk {
                    Button("Exit Kiosk", systemImage: "xmark") {
                        withAnimation(.spring(duration: 0.4)) {
                            phoneKiosk = false
                            if kiosk.isEnabled { kioskExited = true }
                        }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .opacity(0.6)
                    .padding(16)
                }
            }
            .overlay(alignment: .topTrailing) {
                if macKiosk && !phoneKiosk { kioskExitCorner }
            }
            .overlay(alignment: .top) {
                if showingKioskHint {
                    Label(
                        phoneKiosk ? "Kiosk on. The screen stays awake. Tap \u{00D7} to exit." : "Kiosk mode. Press and hold the top-right corner to exit.",
                        systemImage: "lock.display"
                    )
                        .font(.footnote.weight(.medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .glassEffect(.regular, in: .capsule)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .onChange(of: isKiosk, initial: true) { _, entered in
                guard entered else {
                    withAnimation { page = runner.layout.widgetsFirst ? .widgets : .buttons }
                    return
                }
                page = .widgets
                Task { await showKioskHint() }
            }
            .onChange(of: runner.layout.widgetsFirst, initial: true) { _, first in
                if !isKiosk { page = first ? .widgets : .buttons }
            }
            .onChange(of: keepsAwake, initial: true) { _, awake in
                UIApplication.shared.isIdleTimerDisabled = awake
            }
            // Kiosk phones sit open for hours; pick up Mac changes whenever
            // the app comes back to the foreground.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
                    Task { await runner.refreshDeck() }
                }
            }
            // Right after install, ask for everything DevDeck can use, each
            // explained first. Local network is asked by the deck itself.
            .fullScreenCover(isPresented: $showingPermissionSetup) {
                PermissionsSetupView(weather: weather, homeLights: homeLights) {
                    hasRequestedPermissions = true
                    cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
                    showingPermissionSetup = false
                }
            }
            .task {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-demo") {
                    runner.loadDemo()
                    weather.loadDemo()
                    homeLights.loadDemo()
                    hasRequestedPermissions = true
                    if ProcessInfo.processInfo.arguments.contains("-landscape"),
                       let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                        scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight))
                    }
                    return
                }
                #endif
                guard !hasRequestedPermissions else { return }
                // Let the local network prompt from the first sync come first.
                try? await Task.sleep(for: .seconds(1.5))
                showingPermissionSetup = true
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
                ToolbarItem(placement: .topBarLeading) {
                    Toggle("Kiosk", systemImage: "clock.fill", isOn: Binding(
                        get: { phoneKiosk },
                        set: { on in withAnimation(.spring(duration: 0.4)) { phoneKiosk = on } }
                    ))
                    .toggleStyle(.button)
                    .labelStyle(.titleAndIcon)
                    .accessibilityHint("Shows the clock and widgets full screen and keeps the phone awake.")
                }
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
                ToolbarItem(placement: .topBarTrailing) {
                    PermissionIssuesButton(issues: permissionIssues)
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
