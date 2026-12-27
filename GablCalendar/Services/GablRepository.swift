import Foundation

public actor GablRepository {

    private let loadData: @Sendable () throws -> Data
    private var cached: CachedData?

    private struct CachedData {
        let dataset: GablDataset
        let calendarsByMunicipality: [String: [GablCalendar]]
        let searchableAddresses: [SearchableAddress]
    }

    public init(loadData: @escaping @Sendable () throws -> Data) {
        self.loadData = loadData
    }

    public init(bundle: Bundle = .main) {
        self.loadData = {
            guard let url = bundle.url(forResource: "gabl-calendars", withExtension: "json") else {
                throw NSError(
                    domain: "GablRepository",
                    code: 404,
                    userInfo: [NSLocalizedDescriptionKey: "Missing bundled gabl-calendars.json"]
                )
            }
            return try Data(contentsOf: url)
        }
    }

    private func ensureLoaded() throws -> CachedData {
        if let cached { return cached }
        let raw = try loadData()
        let dataset = try JSONDecoder().decode(GablDataset.self, from: raw)
        var byMuni: [String: [GablCalendar]] = [:]
        for cal in dataset.calendars {
            byMuni[cal.municipalityId, default: []].append(cal)
        }
        for key in byMuni.keys {
            byMuni[key]?.sort(by: { $0.year < $1.year })
        }
        let index = AddressSearchEngine.buildIndex(calendarsByMunicipality: byMuni)
        let built = CachedData(
            dataset: dataset,
            calendarsByMunicipality: byMuni,
            searchableAddresses: index
        )
        self.cached = built
        return built
    }

    public func getDataset() throws -> GablDataset {
        try ensureLoaded().dataset
    }

    public func searchAddresses(query: String, limit: Int = 80) throws -> [SearchableAddress] {
        let data = try ensureLoaded()
        return AddressSearchEngine.search(index: data.searchableAddresses, query: query, limit: limit)
    }

    public func getReferenceCalendarAndAddress(
        municipalityId: String,
        addressId: String,
        preferredYear: Int? = nil
    ) throws -> (GablCalendar, AddressEntry)? {
        let calendars = try ensureLoaded().calendarsByMunicipality[municipalityId] ?? []
        guard !calendars.isEmpty else { return nil }

        let ordered: [GablCalendar]
        if let preferredYear {
            ordered = calendars.sorted { a, b in
                let rankA = (a.year == preferredYear) ? Int.max : a.year
                let rankB = (b.year == preferredYear) ? Int.max : b.year
                return rankA > rankB
            }
        } else {
            ordered = calendars.sorted(by: { $0.year > $1.year })
        }

        for cal in ordered {
            if let addr = cal.addresses.first(where: { $0.id == addressId }) {
                return (cal, addr)
            }
        }

        if let fallbackCal = ordered.first, fallbackCal.addresses.count == 1, let single = fallbackCal.addresses.first {
            return (fallbackCal, single)
        }
        return nil
    }

    public func resolveSchedule(config: SavedAddressConfig) throws -> ResolvedSchedule {
        let calendars = try ensureLoaded().calendarsByMunicipality[config.municipalityId] ?? []
        return ScheduleResolver.resolveSchedule(calendarsForMunicipality: calendars, config: config)
    }
}
