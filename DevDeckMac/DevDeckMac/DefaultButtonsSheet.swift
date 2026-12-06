//
//  DefaultButtonsSheet.swift
//  DevDeckMac
//

import DevDeckKit
import SwiftUI

/// The picker as a sheet, opened from the sidebar.
struct DefaultButtonsSheet: View {
    /// Set once the user has chosen their buttons, in setup or here.
    static let chosenKey = "hasChosenDefaultButtons"

    let store: DeckStore
    @State private var chosen: Set<String>
    @Environment(\.dismiss) private var dismiss

    init(store: DeckStore) {
        self.store = store
        _chosen = State(initialValue: store.chosenDefaultIDs)
    }

    var body: some View {
        NavigationStack {
            DefaultButtonsPicker(chosen: $chosen)
                .navigationTitle("Default Buttons")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            UserDefaults.standard.set(true, forKey: Self.chosenKey)
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            store.applyDefaults(chosen)
                            UserDefaults.standard.set(true, forKey: Self.chosenKey)
                            dismiss()
                        }
                    }
                }
        }
        .frame(width: 460, height: 620)
    }
}
