//
//  PermissionIssuesButton.swift
//  DevDeckIOS
//

import SwiftUI

/// One declined permission and what stops working without it.
struct PermissionIssue: Identifiable, Hashable {
    enum Device {
        case phone
        case mac
    }

    let id: String
    let permission: String
    let symbol: String
    let effect: String
    var device: Device = .phone
}

/// The i button beside the connect button. Always there, and yellow when
/// something is turned off; it lists which features will not work on the
/// phone or the Mac, and where to turn them back on.
struct PermissionIssuesButton: View {
    let issues: [PermissionIssue]
    @State private var showing = false
    @Environment(\.openURL) private var openURL

    private var phoneIssues: [PermissionIssue] { issues.filter { $0.device == .phone } }
    private var macIssues: [PermissionIssue] { issues.filter { $0.device == .mac } }

    var body: some View {
        Button {
            showing = true
        } label: {
            Label("Permissions", systemImage: issues.isEmpty ? "info.circle" : "exclamationmark.circle.fill")
        }
        .tint(issues.isEmpty ? nil : .yellow)
        .accessibilityLabel(issues.isEmpty ? "Permissions" : "\(issues.count) permissions off")
        .accessibilityHint("Shows which features will not work without a permission.")
        .popover(isPresented: $showing) {
            VStack(alignment: .leading, spacing: 16) {
                if issues.isEmpty {
                    Label("Everything is allowed", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.green)
                    Text("Every feature can work. If you turn a permission off later, it shows here with what stops working.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Some features are off")
                        .font(.headline)
                    if !phoneIssues.isEmpty {
                        section("On this iPhone", phoneIssues)
                        Button("Open Settings", systemImage: "gear") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                        .buttonStyle(.glassProminent)
                        .frame(maxWidth: .infinity)
                    }
                    if !macIssues.isEmpty {
                        section("On your Mac", macIssues)
                        Text("Allow these in DevDeck on your Mac: select the button in the sidebar and choose Allow.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(20)
            .frame(idealWidth: 340)
            .presentationCompactAdaptation(.popover)
        }
    }

    private func section(_ title: String, _ rows: [PermissionIssue]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(rows) { issue in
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
        }
    }
}
