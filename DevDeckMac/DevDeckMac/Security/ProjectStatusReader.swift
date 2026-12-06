//
//  ProjectStatusReader.swift
//  DevDeckMac
//

import DevDeckKit
import Foundation

/// Reads the active project's Git branch and uncommitted change count for
/// the phone's Home tile. Git runs read-only and offline: no fetch, and
/// `--no-optional-locks` so it never writes to the repository. It only
/// runs when developer tools are installed, so it can never trigger the
/// "install command line tools" prompt, and it gives up after 3 seconds.
/// Only the branch name and a count leave the Mac.
enum ProjectStatusReader {
    nonisolated static func status(for project: ProjectFolder?, lastAction: LastActionResult?) async -> ProjectStatus? {
        guard let project else { return nil }
        return await Task.detached(priority: .utility) {
            var status = ProjectStatus(projectName: project.name, lastAction: lastAction)
            let gitFolder = (project.path as NSString).appendingPathComponent(".git")
            guard FileManager.default.fileExists(atPath: gitFolder), hasDeveloperTools() else {
                return status
            }
            let git = ["--no-optional-locks", "-C", project.path]
            if let branch = run("/usr/bin/git", git + ["rev-parse", "--abbrev-ref", "HEAD"]) {
                let name = branch.trimmingCharacters(in: .whitespacesAndNewlines)
                status.branch = name.isEmpty ? nil : name
            }
            if let porcelain = run("/usr/bin/git", git + ["status", "--porcelain"]) {
                status.changedFiles = porcelain.split(separator: "\n").count
            }
            return status
        }.value
    }

    /// `xcode-select -p` is a real binary, unlike the /usr/bin/git shim,
    /// and fails without asking anything when no tools are installed.
    private nonisolated static func hasDeveloperTools() -> Bool {
        run("/usr/bin/xcode-select", ["-p"]) != nil
    }

    /// Runs a tool and returns its output, or nil if it fails or takes
    /// longer than 3 seconds.
    private nonisolated static func run(_ tool: String, _ arguments: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return nil
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
            if process.isRunning { process.terminate() }
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(decoding: data, as: UTF8.self)
    }
}
