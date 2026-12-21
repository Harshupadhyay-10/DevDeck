//
//  ContentView.swift
//  DevDeckMac
//
//  Created by Harsh Upadhyay on 24/10/2026.
//

import DevDeckKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var store = DeckStore()
    @State private var commandStore = ActionCommandStore()
    @State private var projectStore: ProjectStore
    @State private var selectedActionID: String?
    @State private var deviceStore: PairedDeviceStore
    @State private var pairingListener: PairingListener
    @State private var actionServer: ActionServer
    @State private var showingPairingSheet = false
    @State private var showingBackgroundSheet = false
    @State private var showingLayoutSheet = false
    @State private var showingFolderPicker = false
    @State private var permissions = MacPermissions()
    @State private var showingDefaultButtons = false
    @State private var showingScriptLibrary = false
    @AppStorage(DefaultButtonsSheet.chosenKey) private var hasChosenDefaultButtons = false
    @AppStorage("hasCompletedSetup") private var hasCompletedSetup = false

    init() {
        let deviceStore = PairedDeviceStore(service: MacIdentity.pairedDevicesService)
        let store = DeckStore()
        let commandStore = ActionCommandStore()
        let projectStore = ProjectStore()
        _projectStore = State(initialValue: projectStore)
        _deviceStore = State(initialValue: deviceStore)
        _store = State(initialValue: store)
        _commandStore = State(initialValue: commandStore)
        _pairingListener = State(initialValue: PairingListener(deviceStore: deviceStore))
        _actionServer = State(initialValue: ActionServer(deviceStore: deviceStore, deckStore: store, commandStore: commandStore, projectStore: projectStore))
    }

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            HStack(spacing: 0) {
                PhonePreview(
                    actions: store.actions,
                    background: store.background,
                    screen: deviceStore.devices.first?.screen,
                    layout: store.layout,
                    projects: projectStore.summaries,
                    activeProjectID: projectStore.activeProjectID
                )
                    .environment(\.deckProjectStatus, actionServer.projectStatus)
                    .frame(maxWidth: .infinity)

                Divider()

                Group {
                    if let selectedActionID {
                        ActionEditorView(
                            store: store,
                            commandStore: commandStore,
                            projectStore: projectStore,
                            permissions: permissions,
                            actionID: selectedActionID
                        )
                    } else {
                        ContentUnavailableView(
                            "No Action Selected",
                            systemImage: "square.grid.2x2",
                            description: Text("Choose an action from the sidebar, or add a new one.")
                        )
                    }
                }
                .frame(width: 320)
            }
        }
        .navigationTitle("DevDeck")
        .sheet(isPresented: $showingPairingSheet) {
            PairingSheet(listener: pairingListener)
        }
        .sheet(isPresented: $showingBackgroundSheet) {
            NavigationStack {
                Form {
                    BackgroundEditorView(background: $store.background)
                }
                .formStyle(.grouped)
                .frame(width: 360, height: 220)
                .navigationTitle("Deck Background")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showingBackgroundSheet = false }
                    }
                }
            }
        }
        .sheet(isPresented: $showingDefaultButtons) {
            DefaultButtonsSheet(store: store)
        }
        .sheet(isPresented: $showingScriptLibrary) {
            ScriptLibrarySheet(store: store, commandStore: commandStore, projectStore: projectStore) { id in
                selectedActionID = id
            }
        }
        .sheet(isPresented: $showingLayoutSheet) {
            LayoutEditorView(layout: $store.layout)
        }
        .sheet(isPresented: Binding(get: { !hasCompletedSetup }, set: { _ in })) {
            SetupView(projectStore: projectStore, deckStore: store, permissions: permissions) {
                actionServer.start()
            } onFinish: {
                hasCompletedSetup = true
            }
            .interactiveDismissDisabled()
        }
        .fileImporter(isPresented: $showingFolderPicker, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result {
                projectStore.add(url)
            }
        }
        // Until setup has explained local network access, the server does
        // not start, so the system prompt never appears unexplained.
        .onAppear {
            if hasCompletedSetup {
                actionServer.start()
                // Installs set up before the button picker existed get to
                // choose once.
                if !hasChosenDefaultButtons { showingDefaultButtons = true }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            store.writeNow()
        }
        .onDisappear { actionServer.stop() }
        .task(id: projectStore.activeProjectID) {
            await actionServer.refreshProjectStatus()
        }
        // Screen Recording is granted in System Settings, outside the app.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            permissions.refresh()
        }
    }

    private var sidebar: some View {
        List(selection: $selectedActionID) {
            Section("Device") {
                Button {
                    showingPairingSheet = true
                } label: {
                    Label("Connect to Device...", systemImage: "wifi")
                }
                .buttonStyle(.plain)

                ForEach(deviceStore.devices) { device in
                    Label(device.displayName, systemImage: "iphone")
                        .contextMenu {
                            Button("Remove", role: .destructive) {
                                deviceStore.remove(device)
                            }
                        }
                }
            }

            Section("Projects") {
                ForEach(projectStore.projects) { project in
                    Label {
                        Text(project.name)
                    } icon: {
                        Image(systemName: project.id == projectStore.activeProjectID ? "folder.fill" : "folder")
                    }
                    .help(project.path)
                    .contextMenu {
                        Button("Make Active") { projectStore.setActive(project.id) }
                            .disabled(project.id == projectStore.activeProjectID)
                        Button("Show in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([project.url])
                        }
                        Button("Remove", role: .destructive) { projectStore.remove(project) }
                    }
                }

                Button {
                    showingFolderPicker = true
                } label: {
                    Label("Add Project Folder...", systemImage: "folder.badge.plus")
                }
                .buttonStyle(.plain)
            }

            Section("Appearance") {
                Button {
                    showingBackgroundSheet = true
                } label: {
                    Label("Deck Background...", systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.plain)

                Button {
                    showingLayoutSheet = true
                } label: {
                    Label("Widgets and Kiosk...", systemImage: "rectangle.3.group")
                }
                .buttonStyle(.plain)
            }

            Section("Buttons") {
                ForEach(store.actions) { action in
                    Label {
                        Text(action.title)
                    } icon: {
                        ButtonBadge(action: action, size: 22)
                    }
                    .tag(action.id)
                }

                Button {
                    showingDefaultButtons = true
                } label: {
                    Label("Choose Default Buttons...", systemImage: "checklist")
                }
                .buttonStyle(.plain)

                Button {
                    showingScriptLibrary = true
                } label: {
                    Label("Script Library...", systemImage: "books.vertical")
                }
                .buttonStyle(.plain)
            }
        }
        .toolbar {
            ToolbarItem {
                Button(action: store.addAction) {
                    Label("Add Action", systemImage: "plus")
                }
            }
        }
        .navigationSplitViewColumnWidth(min: 200, ideal: 220)
    }
}

#Preview {
    ContentView()
}
