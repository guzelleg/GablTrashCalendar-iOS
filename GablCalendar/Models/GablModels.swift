import Foundation

public struct GablDataset: Codable, Sendable {
    public let schemaVersion: String
    public let generatedAt: String?
    public let municipalities: [MunicipalityIndex]
    public let calendars: [GablCalendar]
}

public struct MunicipalityIndex: Codable, Sendable {
    public let id: String
    public let name: String
    public let calendars: [String]
}

public struct I18nText: Codable, Hashable, Sendable {
    public let de: String
    public let en: String?
    public let sk: String?
    public let hu: String?

    public init(de: String, en: String? = nil, sk: String? = nil, hu: String? = nil) {
        self.de = de
        self.en = en
        self.sk = sk
        self.hu = hu
    }

    public func resolve(_ languageCode: String) -> String {
        let code = languageCode.lowercased()
        if code.hasPrefix("de") {
            return de
        } else if code.hasPrefix("sk") {
            if let sk, !sk.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return sk }
            if let mapped = Self.skFallbackTranslations[de] { return mapped }
            if let en, !en.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return en }
            return de
        } else if code.hasPrefix("hu") {
            if let hu, !hu.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return hu }
            if let mapped = Self.huFallbackTranslations[de] { return mapped }
            if let en, !en.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return en }
            return de
        } else if code.hasPrefix("en") {
            if let en, !en.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return en }
            return de
        }
        return de
    }

    private static let skFallbackTranslations: [String: String] = [
        // Categories
        "Restmüll": "Zmesový odpad",
        "Biotonne": "Bioodpad",
        "Altpapier": "Papier",
        "Gelber Sack / Gelbe Tonne": "Plasty (Žlté vrece / nádoba)",
        "Christbaum-Entsorgung": "Odvoz vianočných stromčekov",
        "Wertstoffzentrum": "Zberný dvor",
        // Service options
        "Restmülltonne (laut Straße)": "Nádoba na zmesový odpad (podľa ulice)",
        "Restmülltonne 14-tägig": "Nádoba na zmesový odpad (každé 2 týždne)",
        "Keine Biotonne (Eigenkompostierung)": "Bez nádoby na bioodpad (vlastné kompostovanie)",
        "Papiertonne 8-wöchentlich": "Nádoba na papier, každých 8 týždňov",
        "Papiertonne 4-wöchentlich (Aufzahlung)": "Nádoba na papier, každé 4 týždne (príplatok)",
        "Papiertonne 2-wöchentlich (Aufzahlung)": "Nádoba na papier, každé 2 týždne (príplatok)",
        "Keine Papiertonne": "Bez nádoby na papier",
        "Gelber Sack": "Žlté vrece",
        "Gelbe Tonne": "Žltá nádoba",
        // Interval notes
        "im Winter 14-tägig, im Sommer wöchentlich": "v zime každé 2 týždne, v lete týždenne"
    ]

    private static let huFallbackTranslations: [String: String] = [
        // Categories
        "Restmüll": "Kommunális hulladék",
        "Biotonne": "Biohulladék",
        "Altpapier": "Papír",
        "Gelber Sack / Gelbe Tonne": "Műanyag (Sárga zsák / kuka)",
        "Christbaum-Entsorgung": "Karácsonyfa-elszállítás",
        "Wertstoffzentrum": "Hulladékudvar",
        // Service options
        "Restmülltonne (laut Straße)": "Kommunális kuka (utca szerint)",
        "Restmülltonne 14-tägig": "Kommunális kuka (2 hetente)",
        "Keine Biotonne (Eigenkompostierung)": "Nincs biokuka (házi komposztálás)",
        "Papiertonne 8-wöchentlich": "Papírkuka, 8 hetente",
        "Papiertonne 4-wöchentlich (Aufzahlung)": "Papírkuka, 4 hetente (felárral)",
        "Papiertonne 2-wöchentlich (Aufzahlung)": "Papírkuka, 2 hetente (felárral)",
        "Keine Papiertonne": "Nincs papírkuka",
        "Gelber Sack": "Sárga zsák",
        "Gelbe Tonne": "Sárga kuka",
        // Interval notes
        "im Winter 14-tägig, im Sommer wöchentlich": "télen kéthetente, nyáron hetente"
    ]
}

public struct ContactInfo: Codable, Sendable {
    public let name: String?
    public let phone: String?
    public let altPhone: String?
    public let email: String?
    public let web: String?
}

public struct SourceInfo: Codable, Sendable {
    public let publisher: String
    public let publisherContact: ContactInfo?
    public let document: String?
    public let documentDate: String?
    public let url: String?
    public let timezone: String?
}

public struct GeneralInfo: Codable, Sendable {
    public let readyByTime: String
    public let notes: [I18nText]

    public init(readyByTime: String = "06:00", notes: [I18nText] = []) {
        self.readyByTime = readyByTime
        self.notes = notes
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.readyByTime = try container.decodeIfPresent(String.self, forKey: .readyByTime) ?? "06:00"
        self.notes = try container.decodeIfPresent([I18nText].self, forKey: .notes) ?? []
    }
}

public struct GablCalendar: Codable, Identifiable, Sendable {
    public let id: String
    public let municipality: String
    public let municipalityId: String
    public let year: Int
    public let localities: [String]
    public let source: SourceInfo
    public let general: GeneralInfo
    public let categories: [Category]
    public let addresses: [AddressEntry]
    public let dayLabels: [DayLabel]
    public let events: [CalendarEvent]

    private enum CodingKeys: String, CodingKey {
        case id, municipality, municipalityId, year, localities, source, general, categories, addresses, dayLabels, events
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.municipality = try c.decode(String.self, forKey: .municipality)
        self.municipalityId = try c.decode(String.self, forKey: .municipalityId)
        self.year = try c.decode(Int.self, forKey: .year)
        self.localities = try c.decodeIfPresent([String].self, forKey: .localities) ?? []
        self.source = try c.decode(SourceInfo.self, forKey: .source)
        self.general = try c.decodeIfPresent(GeneralInfo.self, forKey: .general) ?? GeneralInfo()
        self.categories = try c.decodeIfPresent([Category].self, forKey: .categories) ?? []
        self.addresses = try c.decodeIfPresent([AddressEntry].self, forKey: .addresses) ?? []
        self.dayLabels = try c.decodeIfPresent([DayLabel].self, forKey: .dayLabels) ?? []
        self.events = try c.decodeIfPresent([CalendarEvent].self, forKey: .events) ?? []
    }
}

public struct Category: Codable, Identifiable, Sendable {
    public let id: String
    public let name: I18nText
    public let color: String?
    public let type: String // "pickup" or "dropOffOpen"
    public let contractor: ContactInfo?
    public let location: I18nText?
    public let notes: [I18nText]
    public let selection: String // "exactlyOne" or "all"
    public let groups: [Group]
    public let serviceOptions: [ServiceOption]
    public let openingHoursText: I18nText?

    private enum CodingKeys: String, CodingKey {
        case id, name, color, type, contractor, location, notes, selection, groups, serviceOptions, openingHoursText
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.name = try c.decode(I18nText.self, forKey: .name)
        self.color = try c.decodeIfPresent(String.self, forKey: .color)
        self.type = try c.decode(String.self, forKey: .type)
        self.contractor = try c.decodeIfPresent(ContactInfo.self, forKey: .contractor)
        self.location = try c.decodeIfPresent(I18nText.self, forKey: .location)
        self.notes = try c.decodeIfPresent([I18nText].self, forKey: .notes) ?? []
        self.selection = try c.decode(String.self, forKey: .selection)
        self.groups = try c.decodeIfPresent([Group].self, forKey: .groups) ?? []
        self.serviceOptions = try c.decodeIfPresent([ServiceOption].self, forKey: .serviceOptions) ?? []
        self.openingHoursText = try c.decodeIfPresent(I18nText.self, forKey: .openingHoursText)
    }
}

public struct Group: Codable, Identifiable, Sendable {
    public let id: String
    public let label: String
    public let assignment: String
    public let isDefault: Bool?
    public let nominalWeekday: String?
    public let intervalWeeks: Int?
    public let intervalNote: I18nText?
    public let condition: I18nText?
    public let description: I18nText?

    /// Usual collection day (1 = Monday ... 7 = Sunday) from codes such as "MO".
    public var collectionIsoDay: Int? {
        guard let code = nominalWeekday?.uppercased(),
              let index = ["MO", "TU", "WE", "TH", "FR", "SA", "SU"].firstIndex(of: code) else {
            return nil
        }
        return index + 1
    }
}

public struct ServiceOption: Codable, Identifiable, Sendable {
    public let id: String
    public let label: I18nText
    public let group: String? // "@address", explicit groupId, or nil
    public let isDefault: Bool

    private enum CodingKeys: String, CodingKey {
        case id, label, group
        case isDefault = "default"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.label = try c.decode(I18nText.self, forKey: .label)
        self.group = try c.decodeIfPresent(String.self, forKey: .group)
        self.isDefault = try c.decodeIfPresent(Bool.self, forKey: .isDefault) ?? false
    }
}

public struct AddressEntry: Codable, Identifiable, Sendable {
    public let id: String
    public let label: String
    public let locality: String
    public let street: String?
    public let segment: String?
    public let aliases: [String]
    public let groups: [String: String?]
    public let candidates: [String: [String]]

    private enum CodingKeys: String, CodingKey {
        case id, label, locality, street, segment, aliases, groups, candidates
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.label = try c.decode(String.self, forKey: .label)
        self.locality = try c.decode(String.self, forKey: .locality)
        self.street = try c.decodeIfPresent(String.self, forKey: .street)
        self.segment = try c.decodeIfPresent(String.self, forKey: .segment)
        self.aliases = try c.decodeIfPresent([String].self, forKey: .aliases) ?? []
        self.groups = try c.decodeIfPresent([String: String?].self, forKey: .groups) ?? [:]
        self.candidates = try c.decodeIfPresent([String: [String]].self, forKey: .candidates) ?? [:]
    }
}

public struct CalendarEvent: Codable, Sendable {
    public let date: String // YYYY-MM-DD
    public let groups: [String]
    public let markers: [EventMarker]

    private enum CodingKeys: String, CodingKey {
        case date, groups, markers
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.date = try c.decode(String.self, forKey: .date)
        self.groups = try c.decodeIfPresent([String].self, forKey: .groups) ?? []
        self.markers = try c.decodeIfPresent([EventMarker].self, forKey: .markers) ?? []
    }
}

public struct EventMarker: Codable, Sendable {
    public let type: String
    public let group: String
}

public struct DayLabel: Codable, Sendable {
    public let date: String
    public let label: String
    public let isHoliday: Bool
}
