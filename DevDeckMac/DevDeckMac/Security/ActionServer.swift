//
//  ActionServer.swift
//  DevDeckMac
//
//  Created by Harsh Upadhyay on 02/11/2026.
//

import CoreGraphics
import CryptoKit
import DevDeckKit
import Foundation
import Observation

/// Listens continuously (while the app is running) for already-paired
/// devices to sync the deck or run an action. Unlike pairing, this never
/// trusts a new device on its own; every connection must present a
/// public key already in the paired device list, and is rejected
/// immediately otherwise. Refuses to run anything while the screen is
/// locked.
@Observable
final class ActionServer {
    private let tcpListener = TCPListener()
    private let advertiser = BonjourAdvertiser()
    private let deviceStore: PairedDeviceStore
    private let deckStore: DeckStore
    private let commandStore: ActionCommandStore
    private let projectStore: ProjectStore
    private(set) var isRunning = false
    /// The active project's status as last sent to a phone, also shown in
    /// the Mac's preview.
    private(set) var projectStatus: ProjectStatus?
    private var lastAction: LastActionResult?

    init(deviceStore: PairedDeviceStore, deckStore: DeckStore, commandStore: ActionCommandStore, projectStore: ProjectStore) {
        self.deviceStore = deviceStore
        self.deckStore = deckStore
        self.commandStore = commandStore
        self.projectStore = projectStore
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        guard let host = LocalNetwork.primaryIPv4Address() else { return }

        do {
            try tcpListener.start { [weak self] connection in
                self?.handle(connection)
            }
        } catch {
            return
        }

        let serviceName = "DevDeckRun-\(MacIdentity.privateKey.publicKey.rawRepresentation.prefix(4).map { String(format: "%02x", $0) }.joined())"
        let txtRecord = PairingTXTRecord.encode(host: host, port: tcpListener.port)
        advertiser.publish(name: serviceName, type: DevDeckService.runType, port: tcpListener.port, txtRecord: txtRecord)
    }

    func stop() {
        isRunning = false
        advertiser.stop()
        tcpListener.stop()
    }

    private func handle(_ connection: TCPConnection) {
        Task {
            do {
                try await withPairingTimeout(seconds: 15) {
                    try await self.runSession(connection)
                }
            } catch {
                print("DevDeck: run session failed or was rejected: \(error)")
                connection.close()
            }
        }
    }

    private func runSession(_ connection: TCPConnection) async throws {
        let (sessionKey, peerHello) = try await RunSession.authenticateAsServer(
            connection: connection,
            ourPrivateKey: MacIdentity.privateKey
        ) { [deviceStore] publicKey in
            deviceStore.devices.contains { $0.publicKeyData == publicKey }
        }

        // Only write when the size changed (the phone rotated): every
        // Keychain write can ask the user for their password.
        if let screen = peerHello.deviceScreen,
           var device = deviceStore.devices.first(where: { $0.publicKeyData == peerHello.publicKey }),
           device.screen != screen {
            device.screen = screen
            deviceStore.save(device)
        }

        await refreshProjectStatus()
        let sync = DeckSyncMessage(
            actions: deckStore.actions,
            background: deckStore.background,
            layout: deckStore.layout,
            projects: projectStore.summaries,
            activeProjectID: projectStore.activeProjectID,
            projectStatus: projectStatus,
            macPermissions: MacPermissionStatus(
                screenRecording: CGPreflightScreenCaptureAccess(),
                accessibility: VolumeKeys.isAllowed
            )
        )
        try await RunSession.send(sync, on: connection, using: sessionKey)

        guard let request = try? await RunSession.receive(RunRequest.self, from: connection, using: sessionKey) else {
            connection.close()
            return
        }

        switch request {
        case .runAction(let run):
            let result = await runAction(run.actionID)
            if let title = deckStore.actions.first(where: { $0.id == run.actionID })?.title {
                lastAction = LastActionResult(title: title, succeeded: result.succeeded, finishedAt: .now)
            }
            try await RunSession.send(result, on: connection, using: sessionKey)
        case .selectProject(let select):
            let switched = projectStore.setActive(select.projectID)
            let result = SelectProjectResult(
                projectID: select.projectID,
                succeeded: switched,
                errorMessage: switched ? nil : "That project is no longer on your Mac."
            )
            try await RunSession.send(result, on: connection, using: sessionKey)
        }
        connection.close()
    }

    /// Reads the active project's branch and changes again.
    func refreshProjectStatus() async {
        projectStatus = await ProjectStatusReader.status(for: projectStore.activeProject, lastAction: lastAction)
    }

    private func runAction(_ actionID: String) async -> RunActionResult {
        guard !Self.isScreenLocked() else {
            return RunActionResult(actionID: actionID, succeeded: false, errorMessage: "Mac is locked.")
        }
        guard let command = commandStore.command(for: actionID), !command.isEmpty else {
            return RunActionResult(actionID: actionID, succeeded: false, errorMessage: "No command set for this action.")
        }
        // Without Screen Recording access, screencapture saves only the
        // wallpaper; say what to do instead of saving a useless file.
        if DefaultScripts.screenCaptureActionIDs.contains(actionID), !CGPreflightScreenCaptureAccess() {
            return RunActionResult(
                actionID: actionID,
                succeeded: false,
                errorMessage: "Allow Screenshots for DevDeck on your Mac first."
            )
        }
        // The default volume and media buttons press the real keys when
        // allowed, so volume shows its overlay and media reaches any app.
        // An edited command always runs as written.
        if let key = VolumeKeys.keys[actionID],
           command == DefaultScripts.script(for: actionID),
           VolumeKeys.isAllowed,
           VolumeKeys.press(key) {
            return RunActionResult(actionID: actionID, succeeded: true, errorMessage: nil)
        }
        let directory: URL
        switch projectStore.workingDirectory(for: actionID) {
        case .success(let url):
            directory = url
        case .failure(let error):
            return RunActionResult(actionID: actionID, succeeded: false, errorMessage: error.message)
        }

        let succeeded = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/bin/zsh")
                process.arguments = ["-c", command]
                process.currentDirectoryURL = directory
                do {
                    try process.run()
                    process.waitUntilExit()
                    continuation.resume(returning: process.terminationStatus == 0)
                } catch {
                    continuation.resume(returning: false)
                }
            }
        }

        let failure = DefaultScripts.mediaActionIDs.contains(actionID)
            ? "Could not control Music or Spotify. Allow Media and Volume Keys on your Mac to control any app."
            : "The command failed."
        return RunActionResult(actionID: actionID, succeeded: succeeded, errorMessage: succeeded ? nil : failure)
    }

    private static func isScreenLocked() -> Bool {
        guard let info = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return info["CGSSessionScreenIsLocked"] as? Bool ?? false
    }
}
