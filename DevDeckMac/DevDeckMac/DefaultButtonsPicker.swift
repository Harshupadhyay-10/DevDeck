//
//  DefaultButtonsPicker.swift
//  DevDeckMac
//

import DevDeckKit
import SwiftUI

/// Chooses which of DevDeck's ready-made buttons are on the deck, grouped
/// into Mac controls, which work straight away, and project actions,
/// which need a project folder.
struct DefaultButtonsPicker: View {
    @Binding var chosen: Set<String>

    private var macControls: [DeckAction] {
        DefaultScripts.actions.filter { DefaultScripts.macControlIDs.contains($0.id) }
    }

    private var projectActions: [DeckAction] {
        DefaultScripts.actions.filter { !DefaultScripts.macControlIDs.contains($0.id) }
    }

    var body: some View {
        Form {
            group("Mac Controls", footer: "Work as soon as your phone connects.", actions: macControls)
            group("Project", footer: "Run in a project folder you add on this Mac.", actions: projectActions)
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }

    private func group(_ title: String, footer: String, actions: [DeckAction]) -> some View {
        Section {
            ForEach(actions) { action in
                Toggle(isOn: binding(for: action.id)) {
                    HStack(spacing: 12) {
                        ButtonBadge(action: action)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(action.title)
                            Text(DefaultScripts.summaries[action.id] ?? "")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .toggleStyle(.switch)
            }
        } header: {
            HStack {
                Text(title)
                Spacer()
                let ids = Set(actions.map(\.id))
                Button(ids.isSubset(of: chosen) ? "Select None" : "Select All") {
                    if ids.isSubset(of: chosen) {
                        chosen.subtract(ids)
                    } else {
                        chosen.formUnion(ids)
                    }
                }
                .buttonStyle(.link)
                .font(.callout)
            }
        } footer: {
            Text(footer)
        }
    }

    private func binding(for id: String) -> Binding<Bool> {
        Binding(
            get: { chosen.contains(id) },
            set: { isOn in
                if isOn { chosen.insert(id) } else { chosen.remove(id) }
            }
        )
    }
}
