//
//  WeatherWidget.swift
//  DevDeckIOS
//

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
        case .failed(let reason):
            prompt(symbol: "icloud.slash", text: "Weather is unavailable. \(reason)", button: "Try Again") {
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
                    .font(isLarge ? .largeTitle : .title)
                Text(degrees(snapshot.temperature))
                    .font(.system(isLarge ? .largeTitle : .title, design: .rounded, weight: .semibold).scaled(by: isLarge ? 1.5 : 1.2))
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
                .font(.title)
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
