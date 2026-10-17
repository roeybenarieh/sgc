//
//  AppSettings.swift
//  sgc
//

import Foundation
import Security

/// Values from the Settings tab. The Dexcom username and password are kept in the Keychain, the rest in UserDefaults.
final class AppSettings {

    static let shared = AppSettings()

    private let defaults = UserDefaults.standard
    private let keychainService = "roeyswift.sgc.dexcom"

    /// the keys the Bluetooth reset puts back to their defaults
    private static let bluetoothKeys = ["ble.serviceUUID", "ble.characteristicUUID", "ble.connectTimeout"]

    private init() {
        defaults.register(defaults: [
            "dexcom.outsideUSA": true,
            "ble.serviceUUID": "FFE0",
            "ble.characteristicUUID": "FFE1",
            "ble.connectTimeout": 15,
            "glucose.targetLow": 90,
            "glucose.targetHigh": 130,
            "dosing.dropPerUnit": 10,
            "dosing.highGlucoseFrom": 180,
            "dosing.highDropPerUnit": 7,
        ])
        // the username used to be saved in UserDefaults, move it into the Keychain
        if let oldUsername = defaults.string(forKey: "dexcom.username") {
            if dexcomUsername.isEmpty {
                dexcomUsername = oldUsername
            }
            defaults.removeObject(forKey: "dexcom.username")
        }
    }

    // MARK: Dexcom Share

    var dexcomUsername: String {
        get { keychainValue(account: "username") }
        set { setKeychainValue(newValue, account: "username") }
    }

    var dexcomPassword: String {
        get { keychainValue(account: "password") }
        set { setKeychainValue(newValue, account: "password") }
    }

    var dexcomOutsideUSA: Bool {
        get { defaults.bool(forKey: "dexcom.outsideUSA") }
        set { defaults.set(newValue, forKey: "dexcom.outsideUSA") }
    }

    // MARK: Keychain

    private func keychainQuery(account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: keychainService,
         kSecAttrAccount as String: account]
    }

    private func keychainValue(account: String) -> String {
        var query = keychainQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    private func setKeychainValue(_ value: String, account: String) {
        SecItemDelete(keychainQuery(account: account) as CFDictionary)
        guard !value.isEmpty else { return }
        var item = keychainQuery(account: account)
        item[kSecValueData as String] = Data(value.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(item as CFDictionary, nil)
        if status != errSecSuccess {
            print("could not save \(account) to the keychain, status \(status)")
        }
    }

    // MARK: Bluetooth (HM-10)

    var serviceUUID: String {
        get { defaults.string(forKey: "ble.serviceUUID") ?? "FFE0" }
        set { defaults.set(newValue, forKey: "ble.serviceUUID") }
    }

    var characteristicUUID: String {
        get { defaults.string(forKey: "ble.characteristicUUID") ?? "FFE1" }
        set { defaults.set(newValue, forKey: "ble.characteristicUUID") }
    }

    /// seconds to wait for the module before scanning again
    var connectTimeout: Int {
        get { defaults.integer(forKey: "ble.connectTimeout") }
        set { defaults.set(newValue, forKey: "ble.connectTimeout") }
    }

    /// puts the Bluetooth settings back to their defaults (the Dexcom login is not touched)
    func resetBluetoothSettings() {
        for key in AppSettings.bluetoothKeys {
            defaults.removeObject(forKey: key)
        }
    }

    // MARK: Glucose target and dosing

    /// the limits the Settings fields enforce. A stored value outside them is clamped when it is read, so it never reaches the dosing.
    static let targetLowLimits: ClosedRange<Int> = 70...150
    static let targetHighLimits: ClosedRange<Int> = 100...250
    static let dropPerUnitLimits: ClosedRange<Int> = 5...150
    static let highGlucoseFromLimits: ClosedRange<Int> = 150...300
    static let highDropPerUnitLimits: ClosedRange<Int> = 5...150

    /// low end of the target range in mg/dL, shaded on the Home graph
    var targetLow: Int {
        get { clamped(defaults.integer(forKey: "glucose.targetLow"), AppSettings.targetLowLimits) }
        set { defaults.set(newValue, forKey: "glucose.targetLow") }
    }

    /// high end of the target range in mg/dL, shaded on the Home graph
    var targetHigh: Int {
        get { clamped(defaults.integer(forKey: "glucose.targetHigh"), AppSettings.targetHighLimits) }
        set { defaults.set(newValue, forKey: "glucose.targetHigh") }
    }

    /// how many mg/dL one unit of insulin lowers the glucose
    var dropPerUnit: Int {
        get { clamped(defaults.integer(forKey: "dosing.dropPerUnit"), AppSettings.dropPerUnitLimits) }
        set { defaults.set(newValue, forKey: "dosing.dropPerUnit") }
    }

    /// from this glucose level up the drop when high is used instead of the drop per unit
    var highGlucoseFrom: Int {
        get { clamped(defaults.integer(forKey: "dosing.highGlucoseFrom"), AppSettings.highGlucoseFromLimits) }
        set { defaults.set(newValue, forKey: "dosing.highGlucoseFrom") }
    }

    /// how many mg/dL one unit of insulin lowers the glucose from the high glucose level up
    var highDropPerUnit: Int {
        get { clamped(defaults.integer(forKey: "dosing.highDropPerUnit"), AppSettings.highDropPerUnitLimits) }
        set { defaults.set(newValue, forKey: "dosing.highDropPerUnit") }
    }

    private func clamped(_ value: Int, _ limits: ClosedRange<Int>) -> Int {
        min(max(value, limits.lowerBound), limits.upperBound)
    }

    // MARK: Validation

    /// a 16-bit or 32-bit UUID written in hex (like FFE0), or a full 128-bit UUID
    static func isValidUUID(_ text: String) -> Bool {
        if text.count == 4 || text.count == 8 {
            return text.allSatisfy { $0.isHexDigit }
        }
        return UUID(uuidString: text) != nil
    }
}
