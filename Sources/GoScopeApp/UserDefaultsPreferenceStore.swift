import Foundation
import GoScopeCore

/// Preferences and last-check timestamps. No key material is ever written here.
final class UserDefaultsPreferenceStore: PreferenceStore {
    private enum Key {
        static let lastCheckAt = "goscope.lastCheckAt"
        static let lastCheckOutcome = "goscope.lastCheckOutcome"
        static let lastSuccessAt = "goscope.lastSuccessAt"
        static let appearance = "goscope.appearance"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var lastCheckAt: Date? {
        get { defaults.object(forKey: Key.lastCheckAt) as? Date }
        set {
            if let newValue {
                defaults.set(newValue, forKey: Key.lastCheckAt)
            } else {
                defaults.removeObject(forKey: Key.lastCheckAt)
            }
        }
    }

    var lastCheckOutcome: ConnectionOutcome? {
        get {
            guard let raw = defaults.string(forKey: Key.lastCheckOutcome) else { return nil }
            return ConnectionOutcome(rawValue: raw)
        }
        set {
            if let newValue {
                defaults.set(newValue.rawValue, forKey: Key.lastCheckOutcome)
            } else {
                defaults.removeObject(forKey: Key.lastCheckOutcome)
            }
        }
    }

    var lastSuccessAt: Date? {
        get { defaults.object(forKey: Key.lastSuccessAt) as? Date }
        set {
            if let newValue {
                defaults.set(newValue, forKey: Key.lastSuccessAt)
            } else {
                defaults.removeObject(forKey: Key.lastSuccessAt)
            }
        }
    }

    var appearance: AppearancePreference {
        get {
            guard
                let raw = defaults.string(forKey: Key.appearance),
                let value = AppearancePreference(rawValue: raw)
            else {
                return .system
            }
            return value
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.appearance)
        }
    }
}
