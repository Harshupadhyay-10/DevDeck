//
//  MacStorage.swift
//  DevDeckMac
//

import Foundation

/// Where the Mac app keeps its local files: commands, project folders.
/// Every file is written with user-only permissions, per the threat
/// model's rule for action definitions.
enum MacStorage {
    static let directory: URL = {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DevDeck", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: url,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        return url
    }()

    /// The file's URL, copying it over once from the App Sandbox container
    /// that earlier, sandboxed builds wrote to.
    static func fileURL(named name: String) -> URL {
        let url = directory.appendingPathComponent(name)
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: url.path) {
            let legacy = fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Containers/com.byHarshu.DevDeckMac/Data/Library/Application Support/DevDeck")
                .appendingPathComponent(name)
            if fileManager.fileExists(atPath: legacy.path) {
                try? fileManager.copyItem(at: legacy, to: url)
                try? fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            }
        }
        return url
    }

    static func write(_ data: Data, to url: URL) {
        try? data.write(to: url, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
