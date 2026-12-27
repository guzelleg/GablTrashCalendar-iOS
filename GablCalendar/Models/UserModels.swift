import Foundation

public enum AppLanguage: String, Codable, CaseIterable, Sendable {
    case system = "SYSTEM"
    case de = "DE"
    case en = "EN"
    case sk = "SK"
    case hu = "HU"

    public static let selectableLanguages: [AppLanguage] = [.de, .en, .sk, .hu]

    public func resolveLanguageCode(preferredLanguages: [String] = Locale.preferredLanguages) -> String {
        switch self {
        case .de: return "de"
        case .en: return "en"
        case .sk: return "sk"
        case .hu: return "hu"
        case .system:
            let primary = (preferredLanguages.first ?? Locale.current.identifier).lowercased()
            if primary.hasPrefix("en") { return "en" }
            if primary.hasPrefix("sk") { return "sk" }
            if primary.hasPrefix("hu") { return "hu" }
            return "de"
        }
    }

    public func toLocale(preferredLanguages: [String] = Locale.preferredLanguages) -> Locale {
        switch resolveLanguageCode(preferredLanguages: preferredLanguages) {
        case "de": return Locale(identifier: "de_AT")
        case "sk": return Locale(identifier: "sk_SK")
        case "hu": return Locale(identifier: "hu_HU")
        default: return Locale(identifier: "en_US")
        }
    }
}

public enum AppThemeMode: String, Codable, CaseIterable, Sendable {
    case system = "SYSTEM"
    case light = "LIGHT"
    case dark = "DARK"
}

public struct CategorySelection: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var selectedServiceOptionId: String?
    public var selectedCandidateGroupId: String?
    /// True when the user could not say which route applies, so setup may finish without one.
    /// Optional, so that data saved by older versions can still be read.
    public var isRouteUnknown: Bool?

    public init(
        enabled: Bool = true,
        selectedServiceOptionId: String? = nil,
        selectedCandidateGroupId: String? = nil,
        isRouteUnknown: Bool? = nil
    ) {
        self.enabled = enabled
        self.selectedServiceOptionId = selectedServiceOptionId
        self.selectedCandidateGroupId = selectedCandidateGroupId
        self.isRouteUnknown = isRouteUnknown
    }
}

public struct SavedAddressConfig: Codable, Identifiable, Equatable, Sendable {
    public var id: String
    public var municipalityId: String
    public var municipalityName: String
    public var addressId: String
    public var addressLabel: String
    public var locality: String
    public var categorySelections: [String: CategorySelection]
    /// Nil until reminders are set up for this address. Read it through `reminders`.
    public var reminderConfig: ReminderConfig?

    public var reminders: ReminderConfig {
        reminderConfig ?? ReminderConfig()
    }

    public init(
        id: String,
        municipalityId: String,
        municipalityName: String,
        addressId: String,
        addressLabel: String,
        locality: String,
        categorySelections: [String: CategorySelection] = [:],
        reminderConfig: ReminderConfig? = nil
    ) {
        self.id = id
        self.municipalityId = municipalityId
        self.municipalityName = municipalityName
        self.addressId = addressId
        self.addressLabel = addressLabel
        self.locality = locality
        self.categorySelections = categorySelections
        self.reminderConfig = reminderConfig
    }

    public func displaySubtitle(regionFallback: String = "Bezirk Bruck an der Leitha") -> String {
        if locality != municipalityName && locality != addressLabel {
            return "\(locality) · \(municipalityName)"
        } else if municipalityName != addressLabel {
            return municipalityName
        } else {
            return regionFallback
        }
    }

    public var compactDisplayName: String {
        if addressLabel.caseInsensitiveCompare(municipalityName) == .orderedSame {
            return addressLabel
        }
        return "\(addressLabel), \(locality)"
    }

    public var enabledCategoryCount: Int {
        categorySelections.values.filter(\.enabled).count
    }
}

public struct ReminderConfig: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var perPickupEnabled: Bool
    public var daysBefore: Int // 0 = same day, 1 = 1 day before, 2 = 2 days before
    public var perPickupHour: Int
    public var perPickupMinute: Int
    public var weeklySummaryEnabled: Bool
    public var weeklyDayOfWeekIso: Int // 1 = Monday ... 7 = Sunday
    public var weeklyHour: Int
    public var weeklyMinute: Int

    public init(
        enabled: Bool = false,
        perPickupEnabled: Bool = false,
        daysBefore: Int = 1,
        perPickupHour: Int = 18,
        perPickupMinute: Int = 30,
        weeklySummaryEnabled: Bool = false,
        weeklyDayOfWeekIso: Int = 7,
        weeklyHour: Int = 18,
        weeklyMinute: Int = 0
    ) {
        self.enabled = enabled
        self.perPickupEnabled = perPickupEnabled
        self.daysBefore = daysBefore
        self.perPickupHour = perPickupHour
        self.perPickupMinute = perPickupMinute
        self.weeklySummaryEnabled = weeklySummaryEnabled
        self.weeklyDayOfWeekIso = weeklyDayOfWeekIso
        self.weeklyHour = weeklyHour
        self.weeklyMinute = weeklyMinute
    }

    public var isPerPickupActive: Bool {
        enabled && perPickupEnabled
    }

    public var isWeeklySummaryActive: Bool {
        enabled && weeklySummaryEnabled
    }

    /// Turns everything off but keeps the chosen days and times.
    public func disabled() -> ReminderConfig {
        var copy = self
        copy.enabled = false
        copy.perPickupEnabled = false
        copy.weeklySummaryEnabled = false
        return copy
    }

    /// Bins have to be out by 06:00, so a same-day reminder is only useful before that.
    public static let latestSameDayMinuteOfDay = 5 * 60 + 59

    /// Moves a same-day reminder that would come too late to 05:30.
    public func normalized() -> ReminderConfig {
        let minuteOfDay = perPickupHour * 60 + perPickupMinute
        if daysBefore > 0 || minuteOfDay <= Self.latestSameDayMinuteOfDay {
            return self
        }
        var copy = self
        copy.perPickupHour = 5
        copy.perPickupMinute = 30
        return copy
    }

    /// Changes the lead time, and swaps the default time when moving to or from "same day".
    public func withDaysBefore(_ days: Int) -> ReminderConfig {
        let isLeavingSameDayDefault =
            daysBefore == 0 && days > 0 && perPickupHour == 5 && perPickupMinute == 30
        var copy = self
        copy.daysBefore = days
        if isLeavingSameDayDefault {
            copy.perPickupHour = 18
            copy.perPickupMinute = 30
        }
        return copy.normalized()
    }
}

public struct UserPreferencesState: Codable, Equatable, Sendable {
    public var savedAddresses: [SavedAddressConfig]
    public var activeAddressId: String?
    public var language: AppLanguage
    public var themeMode: AppThemeMode
    /// Only read from older versions, where one setting applied to every address.
    public var reminderConfig: ReminderConfig

    public init(
        savedAddresses: [SavedAddressConfig] = [],
        activeAddressId: String? = nil,
        language: AppLanguage = .system,
        themeMode: AppThemeMode = .system,
        reminderConfig: ReminderConfig = ReminderConfig()
    ) {
        self.savedAddresses = savedAddresses
        self.activeAddressId = activeAddressId
        self.language = language
        self.themeMode = themeMode
        self.reminderConfig = reminderConfig
    }

    public var activeAddress: SavedAddressConfig? {
        if let activeId = activeAddressId,
           let match = savedAddresses.first(where: { $0.id == activeId }) {
            return match
        }
        return savedAddresses.first
    }

    /// Copies the old shared reminder setting to every address that has none of its own.
    public func withRemindersPerAddress() -> UserPreferencesState {
        guard reminderConfig != ReminderConfig() else { return self }
        var copy = self
        for index in copy.savedAddresses.indices where copy.savedAddresses[index].reminderConfig == nil {
            copy.savedAddresses[index].reminderConfig = reminderConfig
        }
        copy.reminderConfig = ReminderConfig()
        return copy
    }

    /// Adds or replaces an address. Changing its waste types must not drop its reminders.
    public func withAddress(_ address: SavedAddressConfig) -> UserPreferencesState {
        var copy = self
        if let index = copy.savedAddresses.firstIndex(where: { $0.id == address.id }) {
            var updated = address
            updated.reminderConfig = address.reminderConfig ?? copy.savedAddresses[index].reminderConfig
            copy.savedAddresses[index] = updated
        } else {
            copy.savedAddresses.append(address)
        }
        return copy
    }

    public func withReminders(addressId: String, config: ReminderConfig) -> UserPreferencesState {
        var copy = self
        if let index = copy.savedAddresses.firstIndex(where: { $0.id == addressId }) {
            copy.savedAddresses[index].reminderConfig = config
        }
        return copy
    }
}
