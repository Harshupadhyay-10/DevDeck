//
//  LiveHomeWidget.swift
//  DevDeckIOS
//

import SwiftUI

/// Reads the project status from the runner inside the tile, so the tile
/// updates on each sync without remaking the widget renderer.
struct LiveHomeWidget: View {
    let home: HomeLights
    let runner: ActionRunner
    let isLarge: Bool
    let onExplain: (WidgetPermission) -> Void

    var body: some View {
        HomeWidget(home: home, projectStatus: runner.projectStatus, isLarge: isLarge, onExplain: onExplain)
    }
}
