//
//  ScriptLibrary.swift
//  DevDeckMac
//

import DevDeckKit
import Foundation

/// One ready-made script the user can copy or turn into a button.
struct LibraryScript: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String
    let category: String
    let summary: String
    let script: String
    /// "home" or "project": where the button runs once added.
    let folder: String
    let destructive: Bool
}

/// The script library shipped inside the Mac app. The same file is copied
/// to website/assets/scripts.json for the website, and a test keeps the two
/// identical. Nothing here runs until the user adds a script as a button,
/// and then it runs exactly like a command they typed themselves.
enum ScriptLibrary {
    static let all: [LibraryScript] = {
        guard let url = Bundle.main.url(forResource: "ScriptLibrary", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let scripts = try? JSONDecoder().decode([LibraryScript].self, from: data) else { return [] }
        return scripts
    }()

    /// Categories in the order they first appear in the file.
    static func categories(of scripts: [LibraryScript]) -> [String] {
        var seen = Set<String>()
        return scripts.map(\.category).filter { seen.insert($0).inserted }
    }

    /// Adds the script as a new button with its own id, command and folder.
    /// The new id means adding the same script twice gives two buttons.
    @discardableResult
    static func addButton(
        for script: LibraryScript,
        store: DeckStore,
        commandStore: ActionCommandStore,
        projectStore: ProjectStore
    ) -> String {
        let id = UUID().uuidString
        store.actions.append(
            DeckAction(id: id, title: script.title, systemImage: script.symbol, isDestructive: script.destructive)
        )
        commandStore.setCommand(script.script, for: id)
        projectStore.setFolder(script.folder == "home" ? .home : .activeProject, for: id)
        return id
    }
}
