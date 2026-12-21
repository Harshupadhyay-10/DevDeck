//
//  SetupView.swift
//  DevDeckMac
//

import DevDeckKit
import SwiftUI
import UniformTypeIdentifiers

/// First-launch setup. Says what DevDeck does with this Mac, then
/// explains each permission right before macOS asks for it. Each
/// explanation has one Continue button that always leads to the system
/// prompt, where the user decides; DevDeck never asks on its own.
struct SetupView: View {
    let projectStore: ProjectStore
    let deckStore: DeckStore
    let permissions: MacPermissions
    /// Starts the run server, which is what makes macOS ask for local
    /// network access.
    let onStartServer: () -> Void
    let onFinish: () -> Void

    private enum Step {
        case privacy
        case localNetwork
        case buttons
        case projectFolder
        case extras
    }

    @State private var step = Step.privacy
    @State private var showingFolderPicker = false
    @State private var explainedPermission: MacPermission?
    @State private var chosenButtons = Set(DefaultScripts.actions.map(\.id))

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            switch step {
            case .privacy: privacy
            case .localNetwork: localNetwork
            case .buttons: buttons
            case .projectFolder: projectFolder
            case .extras: extras
            }
        }
        .padding(32)
        .frame(width: 480)
        .animation(.default, value: step)
        .sheet(item: $explainedPermission) { permission in
            PermissionExplainerView(permission: permission, permissions: permissions)
        }
        .fileImporter(isPresented: $showingFolderPicker, allowedContentTypes: [.folder]) { result in
            guard case .success(let url) = result else { return }
            projectStore.add(url)
            // Opening the folder now means that, if it sits in Desktop,
            // Documents or Downloads, macOS asks here, right after the
            // explanation, instead of later when a phone runs an action.
            _ = try? FileManager.default.contentsOfDirectory(atPath: url.path)
        }
    }

    // MARK: Steps

    private var privacy: some View {
        Group {
            header("Welcome to DevDeck", symbol: "hand.raised.fill")
            row("macbook", "Your phone can only run actions you set up here. It sends which button was tapped, never a command.")
            row("wifi", "Your phone and Mac talk directly over your local network, encrypted. Nothing goes to the internet.")
            row("person.crop.circle.badge.xmark", "No accounts, analytics, tracking or servers. DevDeck collects no data.")
            row("internaldrive", "Your commands, project folders and paired devices stay in files on this Mac that only you can read.")
            row("lock.shield", "Remove a paired device at any time, and actions never run while this Mac is locked.")
            continueButton { step = .localNetwork }
        }
    }

    private var localNetwork: some View {
        Group {
            header("Local Network", symbol: "network")
            Text("DevDeck uses your local network so your iPhone or iPad can find this Mac, pair with it and ask it to run actions. It is not used for anything else, and no data leaves your network.")
                .foregroundStyle(.secondary)
            Text("macOS will ask next. You can change this later in System Settings > Privacy & Security > Local Network.")
                .font(.callout)
                .foregroundStyle(.secondary)
            continueButton {
                onStartServer()
                step = .buttons
            }
        }
    }

    private var buttons: some View {
        Group {
            header("Choose Your Buttons", symbol: "square.grid.2x2.fill")
            Text("Pick the ready-made buttons your phone shows. Each one already works; you can change any of them, or add your own, later.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            DefaultButtonsPicker(chosen: $chosenButtons)
                .frame(height: 360)
                .padding(.horizontal, -20)
            continueButton {
                deckStore.applyDefaults(chosenButtons)
                UserDefaults.standard.set(true, forKey: DefaultButtonsSheet.chosenKey)
                step = .projectFolder
            }
        }
    }

    private var projectFolder: some View {
        Group {
            header("Project Folder", symbol: "folder")
            Text("Build, Test, Clean, Pull and Push run inside a project folder you choose. The volume, media, Keep Awake, Lock and Screenshot buttons work without one. DevDeck only opens the folders you add, and only to run your actions there.")
                .foregroundStyle(.secondary)
            Text("If the folder is in Desktop, Documents or Downloads, macOS asks once whether DevDeck may open it. You can add more folders, or change this one, from the sidebar.")
                .font(.callout)
                .foregroundStyle(.secondary)

            if let project = projectStore.activeProject {
                Label(project.name, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .help(project.path)
            }

            HStack {
                Button(projectStore.projects.isEmpty ? "Choose Folder..." : "Choose Another...") {
                    showingFolderPicker = true
                }
                Spacer()
                Button(projectStore.projects.isEmpty ? "Skip for Now" : "Continue") {
                    step = .extras
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
    }

    /// Optional permissions for the media and screenshot buttons. Each one
    /// is explained in its own sheet before macOS asks.
    private var extras: some View {
        Group {
            header("Media and Screenshots", symbol: "sparkles")
            Text("Most buttons work right away. A few need your OK first, and only if you want to use them.")
                .foregroundStyle(.secondary)
            extraRow(.media, detail: "Media buttons for Music or Spotify, when key access is off.")
            extraRow(.screenCapture, detail: "Screenshot saves your screen to the Desktop.")
            extraRow(.volumeKeys, detail: "Media buttons control any app, and volume shows the overlay.")
            Text("You can also allow these later from each button in the sidebar.")
                .font(.callout)
                .foregroundStyle(.secondary)
            HStack {
                Spacer()
                Button("Done") { onFinish() }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    private func extraRow(_ permission: MacPermission, detail: String) -> some View {
        HStack {
            Label {
                VStack(alignment: .leading, spacing: 4) {
                    Text(permission.title)
                    Text(detail).font(.callout).foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: permission.symbol).foregroundStyle(.tint).frame(width: 24)
            }
            Spacer()
            if permissions.isSettled(permission) {
                Image(systemName: "checkmark")
                    .foregroundStyle(.green)
                    .accessibilityLabel("Done")
            } else {
                Button("Allow...") { explainedPermission = permission }
            }
        }
    }

    // MARK: Pieces

    private func header(_ title: String, symbol: String) -> some View {
        Label {
            Text(title).font(.title2.bold())
        } icon: {
            Image(systemName: symbol).foregroundStyle(.tint)
        }
    }

    private func row(_ symbol: String, _ text: String) -> some View {
        Label {
            Text(text).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol).foregroundStyle(.tint).frame(width: 24)
        }
    }

    private func continueButton(_ action: @escaping () -> Void) -> some View {
        HStack {
            Spacer()
            Button("Continue", action: action)
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
        }
    }
}
