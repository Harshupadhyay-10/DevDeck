//
//  ActionCommandStore.swift
//  DevDeckMac
//
//  Created by Harsh Upadhyay on 02/11/2026.
//

import Foundation
import Observation

/// The actual command behind each action id. Never sent to the phone or
/// anywhere over the network; the phone only ever sees the id. Stored as
/// a local file with user-only permissions, matching the threat model's
/// requirement for action definitions.
@Observable
final class ActionCommandStore {
    private(set) var commands: [String: String] = [:]

    private let fileURL = MacStorage.fileURL(named: "commands.json")

    init() {
        load()
        seedDefaults()
    }

    func command(for actionID: String) -> String? {
        commands[actionID]
    }

    func hasDefault(for actionID: String) -> Bool {
        DefaultScripts.script(for: actionID) != nil
    }

    func restoreDefault(for actionID: String) {
        guard let script = DefaultScripts.script(for: actionID) else { return }
        setCommand(script, for: actionID)
    }

    /// Gives the default buttons their ready-made scripts, but only where
    /// the command is missing or blank, so nothing the user wrote is
    /// replaced. Blank counts as unset because the editor's text field
    /// saves an empty string just from being shown.
    private func seedDefaults() {
        var changed = false
        for (actionID, script) in DefaultScripts.scripts
        where (commands[actionID] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            commands[actionID] = script
            changed = true
        }
        if changed { save() }
    }

    func setCommand(_ command: String, for actionID: String) {
        commands[actionID] = command
        save()
    }

    func removeCommand(for actionID: String) {
        commands.removeValue(forKey: actionID)
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([String: String].self, from: data) else { return }
        commands = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(commands) else { return }
        MacStorage.write(data, to: fileURL)
    }
}
