import XCTest
@testable import GablCalendarCore

final class GablCalendarTests: XCTestCase {

    private func makeRepository() -> GablRepository {
        let candidates = [
            URL(fileURLWithPath: "GablCalendar/Resources/gabl-calendars.json"),
            URL(fileURLWithPath: "ios/GablCalendar/Resources/gabl-calendars.json")
        ]
        guard let url = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else {
            fatalError("Could not locate GablCalendar/Resources/gabl-calendars.json")
        }
        return GablRepository(loadData: { try Data(contentsOf: url) })
    }

    func testDatasetParsesAll19MunicipalitiesAnd4Languages() async throws {
        let repo = makeRepository()
        let dataset = try await repo.getDataset()

        XCTAssertEqual("2.0", dataset.schemaVersion)
        XCTAssertEqual(19, dataset.municipalities.count)
        XCTAssertEqual(38, dataset.calendars.count)

        for muni in dataset.municipalities {
            let years = dataset.calendars.filter { $0.municipalityId == muni.id }.map(\.year).sorted()
            XCTAssertEqual([2026, 2027], years, "Expected 2026 & 2027 for \(muni.id)")
        }

        let bruck = try XCTUnwrap(dataset.calendars.first(where: { $0.id == "bruck-an-der-leitha-2026" }))
        let rm = try XCTUnwrap(bruck.categories.first(where: { $0.id == "RM" }))
        XCTAssertEqual("Restmüll", rm.name.resolve("de"))
        XCTAssertEqual("Residual waste", rm.name.resolve("en"))
        XCTAssertEqual("Zmesový odpad", rm.name.resolve("sk"))
        XCTAssertEqual("Kommunális hulladék", rm.name.resolve("hu"))
    }

    func testAddressSearchUmlautsEmptyQueryAndSegments() async throws {
        let repo = makeRepository()

        let emptyResults = try await repo.searchAddresses(query: "")
        XCTAssertTrue(emptyResults.isEmpty)

        let whitespaceResults = try await repo.searchAddresses(query: "   ")
        XCTAssertTrue(whitespaceResults.isEmpty)

        let hochfeld = try await repo.searchAddresses(query: "Am Hochfeld")
        XCTAssertGreaterThanOrEqual(hochfeld.count, 2)

        let byUmlaut = try await repo.searchAddresses(query: "Höflein")
        let byDigraph = try await repo.searchAddresses(query: "Hoeflein")
        let byAscii = try await repo.searchAddresses(query: "Hoflein")
        XCTAssertTrue(byUmlaut.contains(where: { $0.municipalityId == "hoeflein" }))
        XCTAssertTrue(byDigraph.contains(where: { $0.municipalityId == "hoeflein" }))
        XCTAssertTrue(byAscii.contains(where: { $0.municipalityId == "hoeflein" }))

        let sogner = try await repo.searchAddresses(query: "Sogner Strasse")
        XCTAssertTrue(sogner.contains(where: { $0.addressId == "alexander-soegner-strasse" }))
    }

    func testScheduleResolutionIntervalsRolloverAndCandidates() async throws {
        let repo = makeRepository()
        let ref = try await repo.getReferenceCalendarAndAddress(
            municipalityId: "bruck-an-der-leitha",
            addressId: "alte-wiener-strasse",
            preferredYear: 2026
        )
        let (cal, addr) = try XCTUnwrap(ref)

        let defaultSelections = ScheduleResolver.buildDefaultSelections(calendar: cal, address: addr)
        let configStandard = SavedAddressConfig(
            id: "1",
            municipalityId: cal.municipalityId,
            municipalityName: cal.municipality,
            addressId: addr.id,
            addressLabel: addr.label,
            locality: addr.locality,
            categorySelections: defaultSelections
        )

        var p2Selections = defaultSelections
        p2Selections["P"] = CategorySelection(enabled: true, selectedServiceOptionId: "P2")
        var configP2 = configStandard
        configP2.categorySelections = p2Selections

        let schedStandard = try await repo.resolveSchedule(config: configStandard)
        let schedP2 = try await repo.resolveSchedule(config: configP2)

        let p8Count = schedStandard.occurrences.filter { $0.categoryId == "P" && $0.date.year == 2026 }.count
        let p2Count = schedP2.occurrences.filter { $0.categoryId == "P" && $0.date.year == 2026 }.count
        XCTAssertGreaterThan(p2Count, p8Count * 2)

        // Cross-year rollover Dec 2026 -> Jan 2027
        let lastRm2026 = try XCTUnwrap(
            schedStandard.occurrences.last(where: { $0.categoryId == "RM" && $0.date.year == 2026 })?.date
        )
        let nextTwo = schedStandard.nextScheduledDates(categoryId: "RM", afterDate: lastRm2026, limit: 2)
        XCTAssertEqual(2, nextTwo.count)
        XCTAssertEqual(2027, nextTwo[0].year)
        XCTAssertEqual(2027, nextTwo[1].year)
        XCTAssertGreaterThan(nextTwo[1], nextTwo[0])

        // Hainburg ambiguous street candidates
        let dataset = try await repo.getDataset()
        let hainburg = try XCTUnwrap(dataset.calendars.first(where: { $0.id == "hainburg-an-der-donau-2026" }))
        let ambigAddr = try XCTUnwrap(hainburg.addresses.first(where: { !$0.candidates.isEmpty }))
        let catKey = try XCTUnwrap(ambigAddr.candidates.keys.first)
        let cands = try XCTUnwrap(ambigAddr.candidates[catKey])
        XCTAssertGreaterThanOrEqual(cands.count, 2)

        let baseHa = ScheduleResolver.buildDefaultSelections(calendar: hainburg, address: ambigAddr)
        var selA = baseHa
        selA[catKey] = CategorySelection(
            enabled: true,
            selectedServiceOptionId: baseHa[catKey]?.selectedServiceOptionId,
            selectedCandidateGroupId: cands[0]
        )
        var selB = baseHa
        selB[catKey] = CategorySelection(
            enabled: true,
            selectedServiceOptionId: baseHa[catKey]?.selectedServiceOptionId,
            selectedCandidateGroupId: cands[1]
        )

        let cfgA = SavedAddressConfig(
            id: "haA",
            municipalityId: hainburg.municipalityId,
            municipalityName: hainburg.municipality,
            addressId: ambigAddr.id,
            addressLabel: ambigAddr.label,
            locality: ambigAddr.locality,
            categorySelections: selA
        )
        var cfgB = cfgA
        cfgB.categorySelections = selB

        let datesA = try await repo.resolveSchedule(config: cfgA).occurrences.filter { $0.categoryId == catKey }.map(\.date)
        let datesB = try await repo.resolveSchedule(config: cfgB).occurrences.filter { $0.categoryId == catKey }.map(\.date)
        XCTAssertNotEqual(datesA, datesB)
    }

    func testReminderCalculatorPerPickupAndWeeklySummary() async throws {
        let repo = makeRepository()
        let refBerg = try await repo.getReferenceCalendarAndAddress(
            municipalityId: "berg",
            addressId: "berg",
            preferredYear: 2026
        )
        let (calBerg, addrBerg) = try XCTUnwrap(refBerg)
        var savedBerg = SavedAddressConfig(
            id: "berg-1",
            municipalityId: calBerg.municipalityId,
            municipalityName: calBerg.municipality,
            addressId: addrBerg.id,
            addressLabel: addrBerg.label,
            locality: addrBerg.locality,
            categorySelections: ScheduleResolver.buildDefaultSelections(calendar: calBerg, address: addrBerg)
        )
        let schedBerg = try await repo.resolveSchedule(config: savedBerg)
        let now = LocalDate(year: 2026, month: 1, day: 10).toDateInVienna(hour: 12, minute: 0)
        let config = ReminderConfig(
            enabled: true,
            perPickupEnabled: true,
            daysBefore: 1,
            perPickupHour: 18,
            perPickupMinute: 30,
            weeklySummaryEnabled: true,
            weeklyDayOfWeekIso: 7,
            weeklyHour: 18,
            weeklyMinute: 0
        )
        savedBerg.reminderConfig = config
        let pairs = [AddressSchedulePair(address: savedBerg, schedule: schedBerg)]

        let nextTrigger = try XCTUnwrap(
            ReminderCalculator.computeNextPerPickupTrigger(now: now, schedules: pairs)
        )
        XCTAssertEqual(LocalDate(year: 2026, month: 1, day: 13), nextTrigger.pickupDate)
        XCTAssertEqual(2026, nextTrigger.triggerComponents.year)
        XCTAssertEqual(1, nextTrigger.triggerComponents.month)
        XCTAssertEqual(12, nextTrigger.triggerComponents.day)
        XCTAssertEqual(18, nextTrigger.triggerComponents.hour)
        XCTAssertEqual(30, nextTrigger.triggerComponents.minute)

        let weekly = ReminderCalculator.computeUpcomingWeeklyTriggers(now: now, schedules: pairs, weeksToScan: 4, limit: 2)
        XCTAssertEqual(2, weekly.count)
        XCTAssertEqual(LocalDate(year: 2026, month: 1, day: 12), weekly[0].windowStart)
    }

    // MARK: - Routes

    func testHainburgStreetsWithoutRouteNeedAChoiceInsteadOfAGuess() async throws {
        let repo = makeRepository()
        let dataset = try await repo.getDataset()
        let hainburg = try XCTUnwrap(dataset.calendars.first(where: { $0.id == "hainburg-an-der-donau-2026" }))
        let rm = try XCTUnwrap(hainburg.categories.first(where: { $0.id == "RM" }))
        let unassigned = hainburg.addresses.filter { ($0.groups["RM"] ?? nil) == nil }
        XCTAssertEqual(8, unassigned.count)

        for address in unassigned {
            var selections = ScheduleResolver.buildDefaultSelections(calendar: hainburg, address: address)
            XCTAssertNil(selections["RM"]?.selectedCandidateGroupId)
            XCTAssertTrue(ScheduleResolver.needsRouteAnswer(category: rm, address: address, selection: selections["RM"]))

            var config = SavedAddressConfig(
                id: address.id,
                municipalityId: hainburg.municipalityId,
                municipalityName: hainburg.municipality,
                addressId: address.id,
                addressLabel: address.label,
                locality: address.locality,
                categorySelections: selections
            )
            let unresolved = try await repo.resolveSchedule(config: config)
            XCTAssertFalse(unresolved.occurrences.contains(where: { $0.categoryId == "RM" }))
            XCTAssertEqual(["RM"], unresolved.categoriesMissingRoute.map(\.id))

            // "I don't know yet" allows saving, but the notice stays
            selections["RM"]?.isRouteUnknown = true
            XCTAssertFalse(ScheduleResolver.needsRouteAnswer(category: rm, address: address, selection: selections["RM"]))
            XCTAssertTrue(ScheduleResolver.isRouteMissing(category: rm, address: address, selection: selections["RM"]))

            let route = try XCTUnwrap(ScheduleResolver.routeCandidates(category: rm, address: address).last)
            selections["RM"]?.selectedCandidateGroupId = route
            config.categorySelections = selections
            let resolved = try await repo.resolveSchedule(config: config)
            XCTAssertTrue(resolved.categoriesMissingRoute.isEmpty)
            XCTAssertEqual([route], Set(resolved.occurrences.filter { $0.categoryId == "RM" }.map(\.groupId)))
        }
        XCTAssertEqual(1, rm.groups.first(where: { $0.id == "RM_A" })?.collectionIsoDay)
        XCTAssertEqual(3, rm.groups.first(where: { $0.id == "RM_B" })?.collectionIsoDay)
    }

    // MARK: - Reminders per address

    private let monday = LocalDate(year: 2027, month: 1, day: 11)
    private let dayBefore = ReminderConfig(enabled: true, perPickupEnabled: true)

    private func pair(_ id: String, _ dates: [LocalDate], _ reminders: ReminderConfig) -> AddressSchedulePair {
        let occurrences = dates.map { date in
            PickupOccurrence(
                date: date,
                categoryId: "RM",
                categoryName: I18nText(de: "Restmüll"),
                colorHex: "#000000",
                categoryType: "pickup",
                groupId: "RM",
                groupLabel: "RM",
                readyByTime: "06:00",
                openingHoursText: nil
            )
        }
        let schedule = ResolvedSchedule(
            occurrences: occurrences,
            occurrencesByDate: Dictionary(grouping: occurrences, by: \.date),
            activeCategories: [],
            minYearMonth: YearMonth(year: 2027, month: 1),
            maxYearMonth: YearMonth(year: 2027, month: 12)
        )
        return AddressSchedulePair(address: savedAddress(id, reminders), schedule: schedule)
    }

    private func savedAddress(_ id: String, _ reminders: ReminderConfig? = nil) -> SavedAddressConfig {
        SavedAddressConfig(
            id: id,
            municipalityId: "m",
            municipalityName: "M",
            addressId: "a\(id)",
            addressLabel: "Street \(id)",
            locality: "M",
            reminderConfig: reminders
        )
    }

    func testEachAddressIsRemindedWithItsOwnSettings() throws {
        var twoDays = dayBefore
        twoDays.daysBefore = 2
        twoDays.perPickupHour = 9
        twoDays.perPickupMinute = 0
        let all = [
            pair("1", [monday], dayBefore),
            pair("2", [monday], twoDays),
            pair("3", [monday], dayBefore.disabled())
        ]
        let triggers = ReminderCalculator.computeUpcomingPerPickupTriggers(
            now: monday.plusDays(-5).toDateInVienna(),
            schedules: all
        )
        XCTAssertEqual(["2", "1"], triggers.flatMap { $0.itemsByAddress.map { $0.0.id } })
        XCTAssertEqual(monday.plusDays(-2).toDateInVienna(hour: 9, minute: 0), triggers.first?.triggerDate)
        XCTAssertEqual(monday.plusDays(-1).toDateInVienna(hour: 18, minute: 30), triggers.last?.triggerDate)

        let last = try XCTUnwrap(triggers.last)
        XCTAssertEqual(
            "Street 1: Restmüll",
            ReminderCalculator.formatPerPickupBody(
                itemsByAddress: last.itemsByAddress,
                languageCode: "de",
                totalAddressCount: 3
            )
        )

        // Same settings: one shared reminder
        let shared = ReminderCalculator.computeUpcomingPerPickupTriggers(
            now: monday.plusDays(-5).toDateInVienna(),
            schedules: [pair("1", [monday], dayBefore), pair("2", [monday], dayBefore)]
        )
        XCTAssertEqual(1, shared.count)
        XCTAssertEqual(["1", "2"], shared.first?.itemsByAddress.map { $0.0.id })
    }

    func testSameDayRemindersFireBeforeBinsHaveToBeOut() {
        var saved = dayBefore
        saved.daysBefore = 0 // saved by an older version with 18:30
        let trigger = ReminderCalculator.computeNextPerPickupTrigger(
            now: monday.plusDays(-2).toDateInVienna(),
            schedules: [pair("1", [monday], saved)]
        )
        XCTAssertEqual(monday.toDateInVienna(hour: 5, minute: 30), trigger?.triggerDate)

        let sameDay = dayBefore.withDaysBefore(0)
        XCTAssertEqual(5, sameDay.perPickupHour)
        XCTAssertEqual(18, sameDay.withDaysBefore(1).perPickupHour)
    }

    func testWeeklySummaryCoversTheWeekAfterIt() {
        let weekly = ReminderConfig(enabled: true, weeklySummaryEnabled: true, weeklyDayOfWeekIso: 1)
        let triggers = ReminderCalculator.computeUpcomingWeeklyTriggers(
            now: monday.toDateInVienna(),
            schedules: [pair("1", [monday, monday.plusDays(1), monday.plusDays(7)], weekly)]
        )
        // This morning's pickup is over; next Monday's is before the next summary
        XCTAssertEqual([monday.plusDays(1), monday.plusDays(7)], triggers.first?.entries.map(\.date))
        XCTAssertEqual(1, triggers.count)
    }

    func testOldSharedRemindersMoveToEveryAddressAndSurviveEdits() throws {
        // Exactly what the previous version stored: no per-address reminders, no isRouteUnknown
        let oldJson = """
        {"savedAddresses":[
          {"id":"1","municipalityId":"m","municipalityName":"M","addressId":"a","addressLabel":"A","locality":"M",
           "categorySelections":{"RM":{"enabled":true}}},
          {"id":"2","municipalityId":"m","municipalityName":"M","addressId":"b","addressLabel":"B","locality":"M",
           "categorySelections":{}}],
         "activeAddressId":"1","language":"DE","themeMode":"SYSTEM",
         "reminderConfig":{"enabled":true,"perPickupEnabled":true,"daysBefore":2,"perPickupHour":19,"perPickupMinute":0,
           "weeklySummaryEnabled":false,"weeklyDayOfWeekIso":7,"weeklyHour":18,"weeklyMinute":0}}
        """
        let decoded = try JSONDecoder().decode(UserPreferencesState.self, from: Data(oldJson.utf8))
        let migrated = decoded.withRemindersPerAddress()
        XCTAssertEqual([19, 19], migrated.savedAddresses.map(\.reminders.perPickupHour))
        XCTAssertEqual([true, true], migrated.savedAddresses.map(\.reminders.enabled))

        let changed = migrated.withReminders(addressId: "1", config: migrated.savedAddresses[0].reminders.disabled())
        let reloaded = try JSONDecoder()
            .decode(UserPreferencesState.self, from: JSONEncoder().encode(changed))
            .withRemindersPerAddress()
        XCTAssertEqual(changed, reloaded)
        XCTAssertEqual([false, true], reloaded.savedAddresses.map(\.reminders.enabled))

        // Editing waste types keeps the reminders; a new address starts without any
        let edited = reloaded.withAddress(savedAddress("2")).withAddress(savedAddress("3"))
        XCTAssertEqual([false, true, false], edited.savedAddresses.map(\.reminders.enabled))
    }
}
