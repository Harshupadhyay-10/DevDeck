//
//  ActionRunner.swift
//  DevDeckIOS
//
//  Created by Harsh Upadhyay on 02/11/2026.
//

import CryptoKit
import DevDeckKit
import Foundation
import Observation
import UIKit

/// Talks to the paired Mac's always-on run service: syncs the deck on
/// every connection and, when asked, runs one action. Rediscovers the
/// Mac fresh each time via Bonjour rather than reusing a cached address,
/// since the Mac's host and port can change between launches.
@Observable
final class ActionRunner {
    enum RunStatus: Equatable {
        case idle
        case running(String)
        case failed(String)
    }

    private(set) var actions: [DeckAction] = []
    private(set) var background: TileStyle.Background = .none
    private(set) var layout: DeckLayout = .default
    private(set) var projects: [DeckProject] = []
    private(set) var activeProjectID: String?
    private(set) var projectStatus: ProjectStatus?
    /// iOS refused to look for the Mac because Local Network access is off.
    private(set) var localNetworkDenied = false
    /// The Mac's permissions for its default buttons, from the last sync.
    /// Nil when the Mac is older and does not send them.
    private(set) var macPermissions: MacPermissionStatus?
    private(set) var runStatus: RunStatus = .idle

    private let macStore: PairedDeviceStore
    private let browser = BonjourBrowser()

    init(macStore: PairedDeviceStore) {
        self.macStore = macStore
    }

    func refreshDeck() async {
        #if DEBUG
        if isDemo { return }
        #endif
        guard let mac = macStore.devices.first else {
            runStatus = .failed("No paired Mac on this phone.")
            return
        }
        do {
            try await withSession(expectedPeerPublicKey: mac.publicKeyData) { connection, key in
                let sync = try await RunSession.receive(DeckSyncMessage.self, from: connection, using: key)
                self.apply(sync)
            }
            runStatus = .idle
        } catch {
            runStatus = .failed("Could not load the deck: \(error)")
        }
    }

    func run(_ action: DeckAction) async {
        #if DEBUG
        if isDemo {
            runStatus = .running(action.id)
            try? await Task.sleep(for: .milliseconds(900))
            runStatus = .idle
            return
        }
        #endif
        guard let mac = macStore.devices.first else {
            runStatus = .failed("No paired Mac.")
            return
        }
        runStatus = .running(action.id)

        let result: RunActionResult? = try? await withSession(expectedPeerPublicKey: mac.publicKeyData) { connection, key in
            let sync = try await RunSession.receive(DeckSyncMessage.self, from: connection, using: key)
            self.apply(sync)
            try await RunSession.send(RunActionRequest(actionID: action.id), on: connection, using: key)
            return try await RunSession.receive(RunActionResult.self, from: connection, using: key)
        }

        if let result, result.succeeded {
            runStatus = .idle
        } else {
            runStatus = .failed(result?.errorMessage ?? "Could not reach the Mac.")
        }
    }

    /// Asks the Mac to switch to one of its own project folders, by id.
    func selectProject(_ project: DeckProject) async {
        guard let mac = macStore.devices.first else {
            runStatus = .failed("No paired Mac.")
            return
        }
        let result: SelectProjectResult? = try? await withSession(expectedPeerPublicKey: mac.publicKeyData) { connection, key in
            let sync = try await RunSession.receive(DeckSyncMessage.self, from: connection, using: key)
            self.apply(sync)
            try await RunSession.send(SelectProjectRequest(projectID: project.id), on: connection, using: key)
            return try await RunSession.receive(SelectProjectResult.self, from: connection, using: key)
        }

        if let result, result.succeeded {
            activeProjectID = result.projectID
            runStatus = .idle
        } else {
            runStatus = .failed(result?.errorMessage ?? "Could not reach the Mac.")
        }
    }

    #if DEBUG
    private var isDemo = false

    /// Screenshot data for the website, in Debug builds only.
    func loadDemo() {
        isDemo = true
        func tinted(_ id: String, _ title: String, _ symbol: String, _ r: Double, _ g: Double, _ b: Double) -> DeckAction {
            DeckAction(id: id, title: title, systemImage: symbol, style: TileStyle(tintColor: TileColor(red: r, green: g, blue: b)))
        }
        actions = [
            tinted("play-pause", "Play/Pause", "playpause.fill", 1, 0.18, 0.33),
            tinted("next-track", "Next Track", "forward.fill", 1, 0.18, 0.33),
            tinted("mute", "Mute", "speaker.slash.fill", 0.35, 0.34, 0.84),
            tinted("volume-up", "Volume Up", "speaker.wave.3.fill", 0.35, 0.34, 0.84),
            tinted("keep-awake", "Keep Awake", "cup.and.saucer.fill", 1, 0.58, 0),
            tinted("screenshot", "Screenshot", "camera.viewfinder", 0.19, 0.69, 0.78),
            tinted("lock", "Lock Mac", "lock.fill", 0.56, 0.56, 0.58),
            tinted("open-terminal", "Terminal", "apple.terminal.fill", 0.2, 0.78, 0.35),
            tinted("build", "Build", "hammer.fill", 1, 0.58, 0),
            tinted("test", "Test", "checkmark.seal.fill", 0.2, 0.78, 0.35),
            tinted("git-pull", "Pull", "arrow.down.circle.fill", 0.69, 0.32, 0.87),
            tinted("git-push", "Push", "arrow.up.circle.fill", 0.69, 0.32, 0.87),
            DeckAction(id: "clean", title: "Clean", systemImage: "trash", isDestructive: true),
        ]
        layout = .starter
        projects = [DeckProject(id: "a", name: "DevDeck"), DeckProject(id: "b", name: "Portfolio")]
        activeProjectID = "a"
        projectStatus = ProjectStatus(
            projectName: "DevDeck",
            branch: "main",
            changedFiles: 3,
            lastAction: LastActionResult(title: "Build", succeeded: true, finishedAt: .now.addingTimeInterval(-240))
        )
        runStatus = .idle
    }
    #endif

    private func apply(_ sync: DeckSyncMessage) {
        actions = sync.actions
        background = sync.background
        layout = sync.layout ?? .default
        projects = sync.projects ?? []
        activeProjectID = sync.activeProjectID
        projectStatus = sync.projectStatus
        macPermissions = sync.macPermissions
        localNetworkDenied = false
    }

    private func withSession<T: Sendable>(
        expectedPeerPublicKey: Data,
        _ body: @escaping @Sendable (TCPConnection, SymmetricKey) async throws -> T
    ) async throws -> T {
        // Read on the caller's (main) context, not inside the Sendable
        // closure below, since UIScreen.main is actor-isolated.
        let screen = Self.currentScreenSize()

        return try await withPairingTimeout(seconds: 10) {
            let hostPort = try await self.discoverMac()
            let connection = try await TCPConnection.connect(host: hostPort.host, port: hostPort.port)
            defer { connection.close() }

            let sessionKey = try await RunSession.authenticateAsClient(
                connection: connection,
                ourPrivateKey: PhoneIdentity.privateKey,
                expectedPeerPublicKey: expectedPeerPublicKey,
                deviceScreen: DeviceScreenInfo(widthPoints: screen.width, heightPoints: screen.height)
            )

            return try await body(connection, sessionKey)
        }
    }

    /// A window's bounds reflect the current interface orientation;
    /// UIScreen's do not, always reporting the device's fixed native
    /// (portrait) size regardless of how it is actually held. We want
    /// the live one, so the Mac's preview shows the orientation the
    /// phone was actually in at the moment of the last sync.
    @MainActor
    private static func currentScreenSize() -> CGSize {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?.bounds.size ?? CGSize(width: 390, height: 844)
    }

    private func discoverMac() async throws -> (host: String, port: UInt16) {
        try await withCheckedThrowingContinuation { continuation in
            var didResume = false
            browser.onUpdate = { [weak self] hostPorts in
                guard !didResume, let first = hostPorts.values.first else { return }
                didResume = true
                self?.browser.stop()
                continuation.resume(returning: first)
            }
            browser.onDenied = { [weak self] in
                Task { @MainActor in self?.localNetworkDenied = true }
            }
            browser.start(type: DevDeckService.runType)
        }
    }
}
