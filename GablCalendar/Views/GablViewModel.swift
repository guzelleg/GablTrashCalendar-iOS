import Foundation
import SwiftUI

struct WasteSetupTarget: Identifiable {
    let id = UUID()
    let existingSavedId: String?
    let calendar: GablCalendar
    let address: AddressEntry
    let initialSelections: [String: CategorySelection]?
}

@MainActor
final class GablViewModel: ObservableObject {

    @Published private(set) var isLoaded: Bool = false
    @Published private(set) var preferences: UserPreferencesState
    @Published private(set) var activeSchedule: ResolvedSchedule = .empty()
    @Published private(set) var searchResults: [SearchableAddress] = []
    @Published var wasteSetupTarget: WasteSetupTarget?

    private let repository: GablRepository
    private let preferencesStore: UserPreferencesStore

    init(
        repository: GablRepository = GablRepository(),
        preferencesStore: UserPreferencesStore = UserPreferencesStore()
    ) {
        self.repository = repository
        self.preferencesStore = preferencesStore
        self.preferences = preferencesStore.getSnapshot()

        Task {
            await bootstrap()
        }
    }

    var strings: AppStrings {
        AppStrings(language: preferences.language)
    }

    var preferredColorScheme: ColorScheme? {
        switch preferences.themeMode {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    private func bootstrap() async {
        _ = try? await repository.getDataset()
        await refreshActiveSchedule(for: preferences)
        isLoaded = true
        await ReminderScheduler.syncReminders(state: preferences, repository: repository)
    }

    func refreshNotificationsOnForeground() {
        let snapshot = preferences
        guard isLoaded, snapshot.savedAddresses.contains(where: { $0.reminders.enabled }) else { return }
        Task {
            await ReminderScheduler.syncReminders(state: snapshot, repository: repository)
        }
    }

    func updateSearchQuery(_ query: String) {
        Task {
            let results = (try? await repository.searchAddresses(query: query)) ?? []
            self.searchResults = results
        }
    }

    func prepareNewAddressSetup(_ searchable: SearchableAddress, onPrepared: @escaping () -> Void) {
        Task {
            let currentYear = LocalDate.todayInVienna().year
            guard let (cal, addr) = try? await repository.getReferenceCalendarAndAddress(
                municipalityId: searchable.municipalityId,
                addressId: searchable.addressId,
                preferredYear: currentYear
            ) else { return }

            self.wasteSetupTarget = WasteSetupTarget(
                existingSavedId: nil,
                calendar: cal,
                address: addr,
                initialSelections: nil
            )
            onPrepared()
        }
    }

    func prepareEditAddressSetup(savedAddressId: String, onPrepared: @escaping () -> Void) {
        Task {
            guard let saved = preferences.savedAddresses.first(where: { $0.id == savedAddressId }) else { return }
            let currentYear = LocalDate.todayInVienna().year
            guard let (cal, addr) = try? await repository.getReferenceCalendarAndAddress(
                municipalityId: saved.municipalityId,
                addressId: saved.addressId,
                preferredYear: currentYear
            ) else { return }

            self.wasteSetupTarget = WasteSetupTarget(
                existingSavedId: saved.id,
                calendar: cal,
                address: addr,
                initialSelections: saved.categorySelections
            )
            onPrepared()
        }
    }

    func saveWasteSetup(
        selections: [String: CategorySelection],
        onCompleted: @escaping () -> Void
    ) {
        guard let target = wasteSetupTarget else { return }
        Task {
            let config = SavedAddressConfig(
                // Stable per setup, so a double tap on Save cannot add the address twice
                id: target.existingSavedId ?? target.id.uuidString,
                municipalityId: target.calendar.municipalityId,
                municipalityName: target.calendar.municipality,
                addressId: target.address.id,
                addressLabel: target.address.label,
                locality: target.address.locality,
                categorySelections: selections
            )
            let updated = preferencesStore.upsertAddress(config, setActive: true)
            await refreshActiveSchedule(for: updated)
            self.preferences = updated
            // Close the screen before the slower reminder sync. Keep wasteSetupTarget: the screen
            // still draws from it while it slides away, and would turn black without it.
            onCompleted()
            await ReminderScheduler.syncReminders(state: updated, repository: repository)
        }
    }

    func selectActiveAddress(_ id: String) {
        Task {
            let updated = preferencesStore.setActiveAddress(id: id)
            await refreshActiveSchedule(for: updated)
            self.preferences = updated
        }
    }

    func deleteAddress(_ id: String) {
        Task {
            let updated = preferencesStore.removeAddress(id: id)
            await refreshActiveSchedule(for: updated)
            self.preferences = updated
            await ReminderScheduler.syncReminders(state: updated, repository: repository)
        }
    }

    func setLanguage(_ language: AppLanguage) {
        let updated = preferencesStore.setLanguage(language)
        self.preferences = updated
        Task {
            await ReminderScheduler.syncReminders(state: updated, repository: repository)
        }
    }

    func setThemeMode(_ mode: AppThemeMode) {
        let updated = preferencesStore.setThemeMode(mode)
        self.preferences = updated
    }

    func setupReminders(_ draft: ReminderConfig, addressId: String) async -> SettingsView.ReminderSetupOutcome {
        let anyMode = draft.perPickupEnabled || draft.weeklySummaryEnabled
        if !anyMode {
            let current = preferences.savedAddresses.first(where: { $0.id == addressId })
            if current?.reminders.enabled == true {
                removeReminders(addressId: addressId)
                return .disabled
            } else {
                return .selectAtLeastOneMode
            }
        }

        let currentStatus = await ReminderScheduler.authorizationStatus()
        let allowed: Bool
        switch currentStatus {
        case .notDetermined:
            allowed = await ReminderScheduler.requestPermission()
        case .authorized, .provisional, .ephemeral:
            allowed = true
        case .denied:
            allowed = false
        @unknown default:
            allowed = false
        }

        guard allowed else {
            return .permissionDenied
        }

        var activeConfig = draft.normalized()
        activeConfig.enabled = true
        let updated = preferencesStore.updateReminderConfig(addressId: addressId, config: activeConfig)
        self.preferences = updated
        await ReminderScheduler.syncReminders(state: updated, repository: repository)
        return .saved
    }

    func removeReminders(addressId: String) {
        guard let address = preferences.savedAddresses.first(where: { $0.id == addressId }) else { return }
        let updated = preferencesStore.updateReminderConfig(
            addressId: addressId,
            config: address.reminders.disabled()
        )
        self.preferences = updated
        if !updated.savedAddresses.contains(where: { $0.reminders.enabled }) {
            ReminderScheduler.clearAllReminders()
        }
        // Also stops a sync that is still running from planning the old reminders again
        Task {
            await ReminderScheduler.syncReminders(state: updated, repository: repository)
        }
    }

    private func refreshActiveSchedule(for state: UserPreferencesState) async {
        if let active = state.activeAddress,
           let resolved = try? await repository.resolveSchedule(config: active) {
            self.activeSchedule = resolved
        } else {
            self.activeSchedule = .empty()
        }
    }
}
