//
//  PermissionExplainerView.swift
//  DevDeckMac
//

import SwiftUI

/// Explains one permission, then Continue leads to the system prompt,
/// where the user decides. Opened only when the user asks for it, so it
/// can also be cancelled.
struct PermissionExplainerView: View {
    let permission: MacPermission
    let permissions: MacPermissions
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Label {
                Text(permission.title).font(.title2.bold())
            } icon: {
                Image(systemName: permission.symbol).foregroundStyle(.tint)
            }
            Text(permission.explanation)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(permission.nextStep)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Continue") {
                    Task {
                        await permissions.request(permission)
                        dismiss()
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
        .padding(32)
        .frame(width: 440)
    }
}
