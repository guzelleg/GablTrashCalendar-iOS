import Foundation

public final class UserPreferencesStore: @unchecked Sendable {

    private let defaults: UserDefaults
    private let storageKey = "gabl_user_preferences_v1"
    private let lock = NSLock()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func getSnapshot() -> UserPreferencesState {
        lock.lock()
        defer { lock.unlock() }
        return loadUnlocked()
    }

    @discardableResult
    public func upsertAddress(_ address: SavedAddressConfig, setActive: Bool = true) -> UserPreferencesState {
        mutate { current in
            current = current.withAddress(address)
            if setActive || current.activeAddressId == nil {
                current.activeAddressId = address.id
            }
        }
    }

    @discardableResult
    public func removeAddress(id: String) -> UserPreferencesState {
        mutate { current in
            current.savedAddresses.removeAll { $0.id == id }
            if current.activeAddressId == id {
                current.activeAddressId = current.savedAddresses.first?.id
            } else if current.activeAddressId == nil {
                current.activeAddressId = current.savedAddresses.first?.id
            }
        }
    }

    @discardableResult
    public func setActiveAddress(id: String) -> UserPreferencesState {
        mutate { current in
            if current.savedAddresses.contains(where: { $0.id == id }) {
                current.activeAddressId = id
            }
        }
    }

    @discardableResult
    public func setLanguage(_ language: AppLanguage) -> UserPreferencesState {
        mutate { current in
            current.language = language
        }
    }

    @discardableResult
    public func setThemeMode(_ themeMode: AppThemeMode) -> UserPreferencesState {
        mutate { current in
            current.themeMode = themeMode
        }
    }

    @discardableResult
    public func updateReminderConfig(addressId: String, config: ReminderConfig) -> UserPreferencesState {
        mutate { current in
            current = current.withReminders(addressId: addressId, config: config)
        }
    }

    private func mutate(_ block: (inout UserPreferencesState) -> Void) -> UserPreferencesState {
        lock.lock()
        defer { lock.unlock() }
        var state = loadUnlocked()
        block(&state)
        if let encoded = try? JSONEncoder().encode(state) {
            defaults.set(encoded, forKey: storageKey)
        }
        return state
    }

    private func loadUnlocked() -> UserPreferencesState {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode(UserPreferencesState.self, from: data) else {
            return UserPreferencesState()
        }
        return decoded.withRemindersPerAddress()
    }
}
