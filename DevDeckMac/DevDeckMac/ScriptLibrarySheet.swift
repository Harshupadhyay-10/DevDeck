//
//  ScriptLibrarySheet.swift
//  DevDeckMac
//

import AppKit
import SwiftUI

/// Browses the ready-made scripts. Each one can be copied, or added as a
/// new button with its command and folder already filled in.
struct ScriptLibrarySheet: View {
    let store: DeckStore
    let commandStore: ActionCommandStore
    let projectStore: ProjectStore
    var onAdd: (String) -> Void = { _ in }

    @State private var query = ""
    @State private var added: Set<String> = []
    @Environment(\.dismiss) private var dismiss

    private var matches: [LibraryScript] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return ScriptLibrary.all }
        return ScriptLibrary.all.filter {
            $0.title.localizedCaseInsensitiveContains(q)
                || $0.summary.localizedCaseInsensitiveContains(q)
                || $0.category.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Scripts run as you on this Mac when you tap their button. Read one before adding it, and edit it like any other button afterwards.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(ScriptLibrary.categories(of: matches), id: \.self) { category in
                    Section(category) {
                        ForEach(matches.filter { $0.category == category }) { script in
                            row(script)
                        }
                    }
                }
            }
            .overlay {
                if matches.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, prompt: "Search 100 scripts")
            .navigationTitle("Script Library")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(width: 560, height: 620)
    }

    private func row(_ script: LibraryScript) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Label(script.title, systemImage: script.symbol)
                    .font(.headline)
                if script.destructive {
                    Text("Asks to confirm")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                Spacer()
                Button("Copy") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(script.script, forType: .string)
                }
                Button(added.contains(script.id) ? "Added" : "Add Button") {
                    let id = ScriptLibrary.addButton(
                        for: script, store: store, commandStore: commandStore, projectStore: projectStore
                    )
                    added.insert(script.id)
                    onAdd(id)
                }
                .buttonStyle(.borderedProminent)
            }
            Text(script.summary)
                .foregroundStyle(.secondary)
            Text(script.script)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(4)
                .textSelection(.enabled)
        }
        .padding(.vertical, 4)
    }
}
