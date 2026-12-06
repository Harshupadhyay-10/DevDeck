//
//  DeckStore.swift
//  DevDeckMac
//
//  Created by Harsh Upadhyay on 24/10/2026.
//

import DevDeckKit
import Foundation
import Observation

/// Holds the deck edited on the Mac: its buttons, background and layout.
/// Saved to Application Support after every change, readable only by the
/// user, so the deck survives relaunches. Commands live separately in
/// `ActionCommandStore`.
@Observable
final class DeckStore {
    private struct Stored: Codable {
        var actions: [DeckAction]
        var background: TileStyle.Background
        var layout: DeckLayout
    }

    var actions: [DeckAction] = DefaultScripts.actions {
        didSet { save() }
    }
    var background: TileStyle.Background = .none {
        didSet { save() }
    }
    var layout: DeckLayout = .starter {
        didSet { save() }
    }

    @ObservationIgnored private let fileURL = MacStorage.fileURL(named: "deck.json")
    @ObservationIgnored private var isLoading = false
    @ObservationIgnored private var pendingSave: Task<Void, Never>?

    init() {
        load()
    }

    func addAction() {
        let newAction = DeckAction(id: UUID().uuidString, title: "New Action", systemImage: "star")
        actions.append(newAction)
    }

    func update(_ action: DeckAction) {
        guard let index = actions.firstIndex(where: { $0.id == action.id }) else { return }
        actions[index] = action
    }

    func remove(_ action: DeckAction) {
        actions.removeAll { $0.id == action.id }
    }

    /// The default buttons currently on the deck.
    var chosenDefaultIDs: Set<String> {
        let defaults = Set(DefaultScripts.actions.map(\.id))
        return Set(actions.map(\.id)).intersection(defaults)
    }

    /// Keeps exactly the chosen default buttons, in their usual order,
    /// followed by the user's own buttons. Defaults already on the deck
    /// keep any edits made to them.
    func applyDefaults(_ chosen: Set<String>) {
        let defaultIDs = Set(DefaultScripts.actions.map(\.id))
        let current = Dictionary(actions.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let defaults = DefaultScripts.actions
            .filter { chosen.contains($0.id) }
            .map { current[$0.id] ?? $0 }
        let custom = actions.filter { !defaultIDs.contains($0.id) }
        actions = defaults + custom
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return }
        isLoading = true
        actions = stored.actions
        background = stored.background
        layout = stored.layout
        isLoading = false
    }

    /// Waits half a second so typing a title writes the file once, not
    /// on every key.
    private func save() {
        guard !isLoading else { return }
        pendingSave?.cancel()
        pendingSave = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            writeNow()
        }
    }

    /// Writes immediately, for when the app is about to quit.
    func writeNow() {
        let stored = Stored(actions: actions, background: background, layout: layout)
        guard let data = try? JSONEncoder().encode(stored) else { return }
        MacStorage.write(data, to: fileURL)
    }
}
