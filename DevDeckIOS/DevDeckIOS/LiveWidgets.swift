//
//  LiveWidgets.swift
//  DevDeckIOS
//

import DevDeckKit
import SwiftUI

/// The weather tile: the forecast once allowed, otherwise a way to allow
/// it, with Apple Weather's required mark and legal link.
struct WeatherWidget: View {
    let weather: WeatherProvider
    let isLarge: Bool
    let onExplain: (WidgetPermission) -> Void
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        switch weather.state {
        case .needsPermission:
            prompt(
                symbol: "cloud.sun.fill",
                text: "See the weather where you are.",
                button: "Show Weather"
            ) { onExplain(.location) }
        case .denied:
            prompt(
                symbol: "location.slash",
                text: "Location is off for DevDeck.",
                button: "Open Settings"
            ) {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        case .loading:
            ProgressView()
        case .failed:
            prompt(symbol: "icloud.slash", text: "Weather is unavailable.", button: "Try Again") {
                weather.refreshIfNeeded()
            }
        case .ready(let snapshot):
            forecast(snapshot)
        }
    }

    private func forecast(_ snapshot: WeatherProvider.Snapshot) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: snapshot.symbolName)
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: isLarge ? 44 : 32))
                Text(degrees(snapshot.temperature))
                    .font(.system(size: isLarge ? 56 : 36, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
            Text(snapshot.condition)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let high = snapshot.high, let low = snapshot.low {
                Text("H \(degrees(high))  L \(degrees(low))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Link(destination: snapshot.attribution.legalPageURL) {
                AsyncImage(url: colorScheme == .dark ? snapshot.attribution.darkMarkURL : snapshot.attribution.lightMarkURL) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Text("Apple Weather").font(.caption2)
                }
                .frame(height: 12)
            }
            .accessibilityLabel("Apple Weather, legal information")
        }
        .lineLimit(1)
    }

    private func degrees(_ value: Measurement<UnitTemperature>) -> String {
        value.formatted(.measurement(width: .narrow, usage: .weather, numberFormatStyle: .number.precision(.fractionLength(0))))
    }

    private func prompt(symbol: String, text: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 30))
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(button, action: action)
                .buttonStyle(.glass)
                .controlSize(.small)
        }
    }
}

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
