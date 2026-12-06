//
//  WidgetPermissionView.swift
//  DevDeckIOS
//

import SwiftUI

/// Explains one widget permission right before iOS asks; one Continue
/// button always leads to the system prompt.
struct WidgetPermissionView: View {
    let permission: WidgetPermission
    let onContinue: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: permission.symbol)
                    .font(.largeTitle.scaled(by: 1.6))
                    .foregroundStyle(.tint)
                VStack(spacing: 16) {
                    Text(permission.title)
                        .font(.title2.bold())
                    Text(permission.explanation)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                    Text(permission.nextStep)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                    Button {
                        dismiss()
                        onContinue()
                    } label: {
                        Text("Continue")
                            .font(.headline)
                            .padding(.horizontal, 24)
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                }
            }
            .padding(24)
            .frame(maxWidth: 480)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
