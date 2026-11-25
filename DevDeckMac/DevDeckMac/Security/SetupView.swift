//
//  SetupView.swift
//  DevDeckMac
//

import SwiftUI
import UniformTypeIdentifiers

/// First-launch setup. Says what DevDeck does with this Mac, then
/// explains each permission right before macOS asks for it. Each
/// explanation has one Continue button that always leads to the system
/// prompt, where the user decides; DevDeck never asks on its own.
struct SetupView: View {
    let projectStore: ProjectStore
    /// Starts the run server, which is what makes macOS ask for local
    /// network access.
    let onStartServer: () -> Void
    let onFinish: () -> Void

    private enum Step {
        case privacy
        case localNetwork
        case projectFolder
    }

    @State private var step = Step.privacy
    @State private var showingFolderPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            switch step {
            case .privacy: privacy
            case .localNetwork: localNetwork
            case .projectFolder: projectFolder
            }
        }
        .padding(32)
        .frame(width: 480)
        .animation(.default, value: step)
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
                step = .projectFolder
            }
        }
    }

    private var projectFolder: some View {
        Group {
            header("Project Folder", symbol: "folder")
            Text("Build, Test, Clean, Pull and Push run inside a project folder you choose. DevDeck only opens the folders you add, and only to run your actions there.")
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
                Button(projectStore.projects.isEmpty ? "Skip for Now" : "Done") {
                    onFinish()
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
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
