//
//  PermissionIssuesButton.swift
//  DevDeckIOS
//

import SwiftUI

/// One declined permission and what stops working without it.
struct PermissionIssue: Identifiable, Hashable {
    let id: String
    let permission: String
    let symbol: String
    let effect: String
}

/// Sits beside the connect button when something is turned off, and
/// lists which features will not work and how to turn them back on.
struct PermissionIssuesButton: View {
    let issues: [PermissionIssue]
    @State private var showing = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            showing = true
        } label: {
            // Toolbars show only a label's icon, so build the text in.
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text(issues.count == 1 ? "\(issues[0].permission) Off" : "\(issues.count) Off")
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(.yellow)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .glassEffect(.regular, in: .capsule)
        }
        .accessibilityLabel("\(issues.count) permissions off")
        .accessibilityHint("Shows which features will not work.")
        .popover(isPresented: $showing) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Some features are off")
                    .font(.headline)
                ForEach(issues) { issue in
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(issue.permission).font(.subheadline.weight(.semibold))
                            Text(issue.effect)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } icon: {
                        Image(systemName: issue.symbol).foregroundStyle(.yellow)
                    }
                }
                Button("Open Settings", systemImage: "gear") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(.glassProminent)
                .frame(maxWidth: .infinity)
            }
            .padding(20)
            .frame(idealWidth: 340)
            .presentationCompactAdaptation(.popover)
        }
    }
}
