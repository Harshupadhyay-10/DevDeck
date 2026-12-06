//
//  HomeWidget.swift
//  DevDeckIOS
//

import DevDeckKit
import SwiftUI

/// The Home tile: switches for the Home app's lights, or the Mac's project
/// status when there are none or Home access is off.
struct HomeWidget: View {
    let home: HomeLights
    let projectStatus: ProjectStatus?
    let isLarge: Bool
    let onExplain: (WidgetPermission) -> Void

    private let columns = [GridItem(.adaptive(minimum: 120), spacing: 8)]

    var body: some View {
        if home.access == .allowed, !home.lights.isEmpty {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(home.lights.prefix(isLarge ? 8 : 4)) { light in
                    Button {
                        home.toggle(light)
                    } label: {
                        Label {
                            Text(light.name).lineLimit(1)
                        } icon: {
                            Image(systemName: light.isOn ? "lightbulb.fill" : "lightbulb")
                                .foregroundStyle(light.isOn ? .yellow : .secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.glass)
                    .accessibilityValue(light.isOn ? "On" : "Off")
                }
            }
        } else {
            VStack(spacing: 12) {
                ProjectStatusView(status: projectStatus, isLarge: isLarge)
                if home.access == .notAsked {
                    Button("Show Home Lights", systemImage: "lightbulb") {
                        onExplain(.home)
                    }
                    .buttonStyle(.glass)
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
