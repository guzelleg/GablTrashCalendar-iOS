import Foundation

public struct PickupOccurrence: Identifiable, Equatable, Sendable {
    public let date: LocalDate
    public let categoryId: String
    public let categoryName: I18nText
    public let colorHex: String
    public let categoryType: String // "pickup" or "dropOffOpen"
    public let groupId: String
    public let groupLabel: String
    public let readyByTime: String
    public let openingHoursText: I18nText?

    public var id: String {
        "\(date.description):\(categoryId)"
    }
}

public struct ResolvedCategoryLegend: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: I18nText
    public let colorHex: String
    public let type: String
}

public struct ResolvedSchedule: Sendable {
    public let occurrences: [PickupOccurrence]
    public let occurrencesByDate: [LocalDate: [PickupOccurrence]]
    public let activeCategories: [ResolvedCategoryLegend]
    public let minYearMonth: YearMonth
    public let maxYearMonth: YearMonth
    /// Enabled categories left out of the schedule because the user has not picked a route yet.
    public let categoriesMissingRoute: [ResolvedCategoryLegend]

    public init(
        occurrences: [PickupOccurrence],
        occurrencesByDate: [LocalDate: [PickupOccurrence]],
        activeCategories: [ResolvedCategoryLegend],
        minYearMonth: YearMonth,
        maxYearMonth: YearMonth,
        categoriesMissingRoute: [ResolvedCategoryLegend] = []
    ) {
        self.occurrences = occurrences
        self.occurrencesByDate = occurrencesByDate
        self.activeCategories = activeCategories
        self.minYearMonth = minYearMonth
        self.maxYearMonth = maxYearMonth
        self.categoriesMissingRoute = categoriesMissingRoute
    }

    public static func empty() -> ResolvedSchedule {
        let ym = LocalDate.todayInVienna().yearMonth
        return ResolvedSchedule(
            occurrences: [],
            occurrencesByDate: [:],
            activeCategories: [],
            minYearMonth: ym,
            maxYearMonth: ym
        )
    }

    public func pickupsForMonth(_ yearMonth: YearMonth) -> [LocalDate: [PickupOccurrence]] {
        occurrencesByDate.filter { $0.key.yearMonth == yearMonth }
    }

    public func pickupsOnDate(_ date: LocalDate) -> [PickupOccurrence] {
        occurrencesByDate[date] ?? []
    }

    public func nextPickupFrom(_ fromDate: LocalDate) -> (LocalDate, [PickupOccurrence])? {
        guard let nextDate = occurrencesByDate.keys.filter({ $0 >= fromDate }).min() else {
            return nil
        }
        return (nextDate, occurrencesByDate[nextDate] ?? [])
    }

    public func nextScheduledDates(
        categoryId: String,
        afterDate: LocalDate,
        limit: Int = 2
    ) -> [LocalDate] {
        var dates: [LocalDate] = []
        var seen = Set<LocalDate>()
        for occ in occurrences where occ.categoryId == categoryId && occ.date > afterDate {
            if seen.insert(occ.date).inserted {
                dates.append(occ.date)
                if dates.count == limit { break }
            }
        }
        return dates
    }
}

public enum ScheduleResolver {

    private static let categoryDisplayOrder = ["RM", "BIO", "P", "PLASTIC", "CH", "WSZ"]

    private static func categorySortRank(_ categoryId: String) -> Int {
        categoryDisplayOrder.firstIndex(of: categoryId) ?? Int.max
    }

    public static func defaultCategoryColor(_ categoryId: String) -> String {
        switch categoryId {
        case "RM": return "#4A5568"
        case "BIO": return "#965658"
        case "P": return "#EE3235"
        case "PLASTIC": return "#EAB308"
        case "CH": return "#39B65D"
        case "WSZ": return "#EC4899"
        default: return "#2E5A36"
        }
    }

    public static func buildDefaultSelections(
        calendar: GablCalendar,
        address: AddressEntry
    ) -> [String: CategorySelection] {
        var map: [String: CategorySelection] = [:]

        for category in calendar.categories {
            if category.selection == "exactlyOne" {
                let defaultOption = category.serviceOptions.first(where: \.isDefault)
                    ?? category.serviceOptions.first(where: { $0.group != nil })

                let assignedGroup = address.groups[category.id] ?? nil
                let candidateFallback: String?
                if assignedGroup == nil {
                    // Nil when the route is ambiguous: the user has to choose it
                    candidateFallback = unambiguousRoute(category: category, address: address)
                } else {
                    candidateFallback = nil
                }

                map[category.id] = CategorySelection(
                    enabled: defaultOption?.group != nil,
                    selectedServiceOptionId: defaultOption?.id,
                    selectedCandidateGroupId: candidateFallback
                )
            } else {
                let enabledByDefault = category.type == "pickup"
                map[category.id] = CategorySelection(enabled: enabledByDefault)
            }
        }

        return map
    }

    public static func resolveSchedule(
        calendarsForMunicipality: [GablCalendar],
        config: SavedAddressConfig
    ) -> ResolvedSchedule {
        guard !calendarsForMunicipality.isEmpty else {
            return .empty()
        }

        let sortedCalendars = calendarsForMunicipality.sorted(by: { $0.year < $1.year })
        var allOccurrences: [PickupOccurrence] = []
        var activeLegendMap: [String: ResolvedCategoryLegend] = [:]
        var missingRouteMap: [String: ResolvedCategoryLegend] = [:]

        for calendar in sortedCalendars {
            let address: AddressEntry? = calendar.addresses.first(where: { $0.id == config.addressId })
                ?? calendar.addresses.first(where: { $0.label.caseInsensitiveCompare(config.addressLabel) == .orderedSame })
                ?? (calendar.addresses.count == 1 ? calendar.addresses.first : nil)

            var activeGroupLookup: [String: (Category, String)] = [:]
            let orderedCategories = calendar.categories.sorted {
                categorySortRank($0.id) < categorySortRank($1.id)
            }

            for category in orderedCategories {
                let selection = config.categorySelections[category.id]
                let isEnabled = selection?.enabled ?? (category.type == "pickup")
                if !isEnabled { continue }

                let legend = ResolvedCategoryLegend(
                    id: category.id,
                    name: category.name,
                    colorHex: category.color ?? defaultCategoryColor(category.id),
                    type: category.type
                )
                if isRouteMissing(category: category, address: address, selection: selection) {
                    missingRouteMap[category.id] = legend
                }

                let resolvedGroupIds = resolveCategoryGroups(
                    category: category,
                    address: address,
                    selection: selection
                )

                if !resolvedGroupIds.isEmpty {
                    if activeLegendMap[category.id] == nil {
                        activeLegendMap[category.id] = legend
                    }
                    for gid in resolvedGroupIds {
                        let groupLabel = category.groups.first(where: { $0.id == gid })?.label ?? gid
                        activeGroupLookup[gid] = (category, groupLabel)
                    }
                }
            }

            if activeGroupLookup.isEmpty { continue }

            for event in calendar.events {
                guard let parsedDate = LocalDate.parse(event.date) else { continue }
                var seenCategoriesOnDay = Set<String>()

                for groupId in event.groups {
                    guard let (category, groupLabel) = activeGroupLookup[groupId] else { continue }
                    if seenCategoriesOnDay.insert(category.id).inserted {
                        allOccurrences.append(
                            PickupOccurrence(
                                date: parsedDate,
                                categoryId: category.id,
                                categoryName: category.name,
                                colorHex: category.color ?? defaultCategoryColor(category.id),
                                categoryType: category.type,
                                groupId: groupId,
                                groupLabel: groupLabel,
                                readyByTime: calendar.general.readyByTime,
                                openingHoursText: category.openingHoursText
                            )
                        )
                    }
                }
            }
        }

        allOccurrences.sort { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date < rhs.date }
            return categorySortRank(lhs.categoryId) < categorySortRank(rhs.categoryId)
        }

        let byDate = Dictionary(grouping: allOccurrences, by: \.date)
        let minYear = sortedCalendars.map(\.year).min() ?? 2026
        let maxYear = sortedCalendars.map(\.year).max() ?? 2027
        let orderedLegends = activeLegendMap.values.sorted {
            categorySortRank($0.id) < categorySortRank($1.id)
        }

        let missingRoutes = missingRouteMap.values.sorted {
            categorySortRank($0.id) < categorySortRank($1.id)
        }

        return ResolvedSchedule(
            occurrences: allOccurrences,
            occurrencesByDate: byDate,
            activeCategories: orderedLegends,
            minYearMonth: YearMonth(year: minYear, month: 1),
            maxYearMonth: YearMonth(year: maxYear, month: 12),
            categoriesMissingRoute: missingRoutes
        )
    }

    /// Routes the user can pick from when the dataset does not assign one to the address.
    public static func routeCandidates(category: Category, address: AddressEntry?) -> [String] {
        if let candidates = address?.candidates[category.id], !candidates.isEmpty {
            return candidates
        }
        return category.groups.filter { $0.assignment != "container" }.map(\.id)
    }

    /// True when this category follows the address's route, but that route is still unknown.
    public static func isRouteMissing(
        category: Category,
        address: AddressEntry?,
        selection: CategorySelection?
    ) -> Bool {
        guard category.selection == "exactlyOne",
              chosenServiceOption(category: category, selection: selection)?.group == "@address" else {
            return false
        }
        return resolveCategoryGroups(category: category, address: address, selection: selection).isEmpty
    }

    /// True while the user still has to pick a route, or say that they do not know it.
    public static func needsRouteAnswer(
        category: Category,
        address: AddressEntry?,
        selection: CategorySelection?
    ) -> Bool {
        selection?.isRouteUnknown != true
            && isRouteMissing(category: category, address: address, selection: selection)
    }

    private static func unambiguousRoute(category: Category, address: AddressEntry?) -> String? {
        let routes = routeCandidates(category: category, address: address)
        if routes.count == 1 {
            return routes[0]
        }
        let hasCandidates = !(address?.candidates[category.id] ?? []).isEmpty
        return hasCandidates ? nil : category.groups.first(where: { $0.isDefault == true })?.id
    }

    private static func chosenServiceOption(
        category: Category,
        selection: CategorySelection?
    ) -> ServiceOption? {
        if let optId = selection?.selectedServiceOptionId,
           let match = category.serviceOptions.first(where: { $0.id == optId }) {
            return match
        }
        return category.serviceOptions.first(where: \.isDefault)
            ?? category.serviceOptions.first(where: { $0.group != nil })
    }

    internal static func resolveCategoryGroups(
        category: Category,
        address: AddressEntry?,
        selection: CategorySelection?
    ) -> [String] {
        if category.selection == "all" {
            return category.groups.map(\.id)
        }

        guard let optionGroup = chosenServiceOption(category: category, selection: selection)?.group else {
            return []
        }

        if optionGroup != "@address" {
            return category.groups.contains(where: { $0.id == optionGroup }) ? [optionGroup] : []
        }

        if let assigned = address?.groups[category.id] ?? nil,
           !assigned.trimmingCharacters(in: .whitespaces).isEmpty {
            return [assigned]
        }

        if let chosenCand = selection?.selectedCandidateGroupId,
           category.groups.contains(where: { $0.id == chosenCand }) {
            return [chosenCand]
        }

        // Never guess between several routes: a wrong route means a missed pickup
        if let route = unambiguousRoute(category: category, address: address) {
            return [route]
        }

        return []
    }
}
