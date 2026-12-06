//
//  HomeLights.swift
//  DevDeckIOS
//

import Foundation
import HomeKit
import Observation

/// The lights in the user's Home app, for the Home widget. HomeKit talks
/// to the accessories directly; nothing goes to the Mac or anywhere else.
/// The Home manager, which is what makes iOS ask, is only created after
/// the user taps Continue on the explanation, or on later launches once
/// they have been asked.
@Observable
final class HomeLights: NSObject {
    enum Access {
        case notAsked
        case denied
        case allowed
    }

    struct Light: Identifiable, Hashable {
        let id: UUID
        let name: String
        let room: String?
        var isOn: Bool
    }

    private(set) var access: Access = .notAsked
    private(set) var lights: [Light] = []

    private var manager: HMHomeManager?
    /// Power switches by light id. Kept out of `Light` so it stays a plain
    /// value.
    @ObservationIgnored private var powerStates: [UUID: HMCharacteristic] = [:]
    private static let requestedKey = "homeAccessRequested"

    override init() {
        super.init()
        if UserDefaults.standard.bool(forKey: Self.requestedKey) {
            startManager()
        }
    }

    /// Shows the system prompt. Called only from the explanation's
    /// Continue button.
    func requestAccess() {
        UserDefaults.standard.set(true, forKey: Self.requestedKey)
        startManager()
    }

    #if DEBUG
    /// Screenshot data for the website, in Debug builds only.
    func loadDemo() {
        access = .allowed
        lights = [
            Light(id: UUID(), name: "Desk Lamp", room: "Office", isOn: true),
            Light(id: UUID(), name: "Ceiling", room: "Office", isOn: false),
            Light(id: UUID(), name: "Shelf Strip", room: "Office", isOn: true),
            Light(id: UUID(), name: "Hallway", room: "Hall", isOn: false),
        ]
    }
    #endif

    func toggle(_ light: Light) {
        #if DEBUG
        if powerStates[light.id] == nil { setLight(light.id, isOn: !light.isOn); return }
        #endif
        guard let power = powerStates[light.id] else { return }
        let newValue = !light.isOn
        setLight(light.id, isOn: newValue)
        power.writeValue(newValue) { [weak self] error in
            guard error != nil, let self else { return }
            Task { @MainActor in self.setLight(light.id, isOn: !newValue) }
        }
    }

    private func startManager() {
        guard manager == nil else { return }
        let manager = HMHomeManager()
        manager.delegate = self
        self.manager = manager
    }

    private func setLight(_ id: UUID, isOn: Bool) {
        guard let index = lights.firstIndex(where: { $0.id == id }) else { return }
        lights[index].isOn = isOn
    }

    private func reload() {
        guard let manager else { return }
        let status = manager.authorizationStatus
        guard status.contains(.authorized) else {
            access = status.contains(.determined) ? .denied : .notAsked
            lights = []
            return
        }
        access = .allowed

        var found: [Light] = []
        var states: [UUID: HMCharacteristic] = [:]
        for home in manager.homes {
            for accessory in home.accessories {
                accessory.delegate = self
                for service in accessory.services where service.serviceType == HMServiceTypeLightbulb {
                    guard let power = service.characteristics.first(where: {
                        $0.characteristicType == HMCharacteristicTypePowerState
                    }) else { continue }
                    let id = service.uniqueIdentifier
                    states[id] = power
                    found.append(Light(
                        id: id,
                        name: service.name,
                        room: accessory.room?.name,
                        isOn: power.value as? Bool ?? false
                    ))
                    power.enableNotification(true) { _ in }
                    power.readValue { [weak self] _ in
                        guard let self else { return }
                        let isOn = power.value as? Bool ?? false
                        Task { @MainActor in self.setLight(id, isOn: isOn) }
                    }
                }
            }
        }
        powerStates = states
        lights = found.sorted { ($0.room ?? "", $0.name) < ($1.room ?? "", $1.name) }
    }
}

extension HomeLights: HMHomeManagerDelegate {
    nonisolated func homeManagerDidUpdateHomes(_ manager: HMHomeManager) {
        Task { @MainActor in self.reload() }
    }

    nonisolated func homeManager(_ manager: HMHomeManager, didUpdate status: HMHomeManagerAuthorizationStatus) {
        Task { @MainActor in self.reload() }
    }
}

extension HomeLights: HMAccessoryDelegate {
    nonisolated func accessory(_ accessory: HMAccessory, service: HMService, didUpdateValueFor characteristic: HMCharacteristic) {
        guard characteristic.characteristicType == HMCharacteristicTypePowerState else { return }
        let id = service.uniqueIdentifier
        let isOn = characteristic.value as? Bool ?? false
        Task { @MainActor in self.setLight(id, isOn: isOn) }
    }
}
