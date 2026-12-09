//
//  WeatherProvider.swift
//  DevDeckIOS
//

import CoreLocation
import Foundation
import Observation
import OSLog
import WeatherKit

/// Local weather for the Weather widget. The only network call DevDeck
/// makes outside the local network: Apple Weather, which receives an
/// approximate location (iOS gives this app reduced accuracy only, and it
/// is rounded further to about 1 km) and nothing that identifies the user.
/// Nothing is asked until the user taps Continue on the explanation.
@Observable
final class WeatherProvider: NSObject {
    enum State {
        /// iOS has not asked for location yet.
        case needsPermission
        case denied
        case loading
        case ready(Snapshot)
        /// With the reason, so a WeatherKit setup problem is visible on
        /// the tile instead of a bare "unavailable".
        case failed(String)
    }

    struct Snapshot {
        let temperature: Measurement<UnitTemperature>
        let high: Measurement<UnitTemperature>?
        let low: Measurement<UnitTemperature>?
        let symbolName: String
        let condition: String
        let attribution: Attribution
    }

    /// Apple requires the Weather mark and a link to its legal page
    /// wherever its data is shown.
    struct Attribution {
        let lightMarkURL: URL
        let darkMarkURL: URL
        let legalPageURL: URL
    }

    private(set) var state: State = .needsPermission
    private let manager = CLLocationManager()
    private var lastFetch: Date?
    private static let refreshInterval: TimeInterval = 30 * 60
    private static let log = Logger(subsystem: "com.byHarshu.DevDeckIOS", category: "Weather")

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyReduced
        applyAuthorization(manager.authorizationStatus)
    }

    /// Shows the system prompt. Called only from the explanation's
    /// Continue button.
    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    /// Fetches again if the last forecast is older than 30 minutes.
    func refreshIfNeeded() {
        guard isAuthorized(manager.authorizationStatus) else { return }
        if let lastFetch, Date.now.timeIntervalSince(lastFetch) < Self.refreshInterval, case .ready = state {
            return
        }
        if case .ready = state {} else { state = .loading }
        manager.requestLocation()
    }

    #if DEBUG
    /// Screenshot data for the website, in Debug builds only.
    func loadDemo() {
        state = .ready(Snapshot(
            temperature: Measurement(value: 14, unit: .celsius),
            high: Measurement(value: 16, unit: .celsius),
            low: Measurement(value: 8, unit: .celsius),
            symbolName: "cloud.sun.fill",
            condition: "Partly Cloudy",
            attribution: Attribution(
                lightMarkURL: URL(string: "https://weatherkit.apple.com/assets/branding/en/Apple_Weather_blk_en_3X_090122.png")!,
                darkMarkURL: URL(string: "https://weatherkit.apple.com/assets/branding/en/Apple_Weather_wht_en_3X_090122.png")!,
                legalPageURL: URL(string: "https://weatherkit.apple.com/legal-attribution.html")!
            )
        ))
    }
    #endif

    private func isAuthorized(_ status: CLAuthorizationStatus) -> Bool {
        status == .authorizedWhenInUse || status == .authorizedAlways
    }

    private func applyAuthorization(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined:
            state = .needsPermission
        case .denied, .restricted:
            state = .denied
        default:
            refreshIfNeeded()
        }
    }

    private func fetch(near location: CLLocation) async {
        // Round to two decimal places, about 1 km, before it leaves the
        // phone.
        let rounded = CLLocation(
            latitude: (location.coordinate.latitude * 100).rounded() / 100,
            longitude: (location.coordinate.longitude * 100).rounded() / 100
        )
        do {
            let service = WeatherService.shared
            let (current, daily) = try await service.weather(for: rounded, including: .current, .daily)
            let attribution = try await service.attribution
            let today = daily.forecast.first
            state = .ready(Snapshot(
                temperature: current.temperature,
                high: today?.highTemperature,
                low: today?.lowTemperature,
                symbolName: current.symbolName,
                condition: current.condition.description,
                attribution: Attribution(
                    lightMarkURL: attribution.combinedMarkLightURL,
                    darkMarkURL: attribution.combinedMarkDarkURL,
                    legalPageURL: attribution.legalPageURL
                )
            ))
            lastFetch = .now
        } catch {
            // The full reason goes to the device log; the tile says it
            // plainly.
            Self.log.error("Weather request failed: \(String(describing: error), privacy: .public)")
            if case .ready = state { return }
            state = .failed("Apple Weather is not available right now. Try again later.")
        }
    }
}

extension WeatherProvider: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in self.applyAuthorization(status) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in await self.fetch(near: location) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        Task { @MainActor in
            if case .ready = self.state { return }
            self.state = .failed("Could not find your location.")
        }
    }
}
