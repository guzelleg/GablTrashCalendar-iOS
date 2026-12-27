import Foundation

public struct AddressSchedulePair: Sendable {
    public let address: SavedAddressConfig
    public let schedule: ResolvedSchedule

    public init(address: SavedAddressConfig, schedule: ResolvedSchedule) {
        self.address = address
        self.schedule = schedule
    }
}

public struct ScheduledPerPickupTrigger: Sendable {
    public let triggerDate: Date
    public let triggerComponents: DateComponents
    public let pickupDate: LocalDate
    public let itemsByAddress: [(SavedAddressConfig, [PickupOccurrence])]
}

public struct WeeklySummaryLine: Sendable {
    public let date: LocalDate
    public let address: SavedAddressConfig
    public let occurrences: [PickupOccurrence]
}

public struct ScheduledWeeklyTrigger: Sendable {
    public let triggerDate: Date
    public let triggerComponents: DateComponents
    public let windowStart: LocalDate
    public let windowEndInclusive: LocalDate
    public let entries: [WeeklySummaryLine]
}

public enum ReminderCalculator {

    private struct TriggerSlot: Hashable {
        let day: LocalDate
        let hour: Int
        let minute: Int

        var date: Date {
            day.toDateInVienna(hour: hour, minute: minute)
        }

        var components: DateComponents {
            var comps = DateComponents()
            comps.timeZone = LocalDate.viennaTimeZone
            comps.year = day.year
            comps.month = day.month
            comps.day = day.day
            comps.hour = hour
            comps.minute = minute
            comps.second = 0
            return comps
        }
    }

    private struct PickupKey: Hashable {
        let slot: TriggerSlot
        let pickupDate: LocalDate
    }

    /// Finds the next [limit] per-pickup triggers strictly after [now] in Europe/Vienna, using each
    /// address's own settings. Addresses reminded at the same time about the same day are grouped.
    public static func computeUpcomingPerPickupTriggers(
        now: Date,
        schedules: [AddressSchedulePair],
        limit: Int = 45
    ) -> [ScheduledPerPickupTrigger] {
        guard limit > 0 else { return [] }

        var grouped: [PickupKey: [(SavedAddressConfig, [PickupOccurrence])]] = [:]
        for pair in schedules where pair.address.reminders.isPerPickupActive {
            let config = pair.address.reminders.normalized()
            let offsetDays = max(0, min(7, config.daysBefore))
            let hour = max(0, min(23, config.perPickupHour))
            let minute = max(0, min(59, config.perPickupMinute))

            for (pickupDate, items) in pair.schedule.occurrencesByDate where !items.isEmpty {
                let slot = TriggerSlot(day: pickupDate.plusDays(-offsetDays), hour: hour, minute: minute)
                guard slot.date > now else { continue }
                grouped[PickupKey(slot: slot, pickupDate: pickupDate), default: []].append((pair.address, items))
            }
        }

        let triggers = grouped.map { key, itemsByAddress in
            ScheduledPerPickupTrigger(
                triggerDate: key.slot.date,
                triggerComponents: key.slot.components,
                pickupDate: key.pickupDate,
                itemsByAddress: itemsByAddress
            )
        }
        let sorted = triggers.sorted { lhs, rhs in
            if lhs.triggerDate != rhs.triggerDate { return lhs.triggerDate < rhs.triggerDate }
            return lhs.pickupDate < rhs.pickupDate
        }
        return Array(sorted.prefix(limit))
    }

    public static func computeNextPerPickupTrigger(
        now: Date,
        schedules: [AddressSchedulePair]
    ) -> ScheduledPerPickupTrigger? {
        computeUpcomingPerPickupTriggers(now: now, schedules: schedules, limit: 1).first
    }

    /// Computes the next weekly trigger Date strictly after [now] in Europe/Vienna.
    public static func computeNextWeeklySlot(
        now: Date,
        isoDayOfWeek: Int,
        hour: Int,
        minute: Int
    ) -> (LocalDate, Date) {
        let targetIso = max(1, min(7, isoDayOfWeek))
        let h = max(0, min(23, hour))
        let m = max(0, min(59, minute))

        var cursor = LocalDate.todayInVienna(now: now)
        for _ in 0..<8 {
            if cursor.isoDayOfWeek == targetIso {
                let candidate = cursor.toDateInVienna(hour: h, minute: m)
                if candidate > now {
                    return (cursor, candidate)
                }
            }
            cursor = cursor.plusDays(1)
        }
        let fallback = cursor
        return (fallback, fallback.toDateInVienna(hour: h, minute: m))
    }

    public static func buildWeeklySummaryEntries(
        windowStart: LocalDate,
        schedules: [AddressSchedulePair]
    ) -> [WeeklySummaryLine] {
        var lines: [WeeklySummaryLine] = []
        for offset in 0...6 {
            let day = windowStart.plusDays(offset)
            for pair in schedules {
                let items = pair.schedule.pickupsOnDate(day)
                if !items.isEmpty {
                    lines.append(WeeklySummaryLine(date: day, address: pair.address, occurrences: items))
                }
            }
        }
        return lines
    }

    /// Computes up to [limit] upcoming weekly summaries strictly after [now] that have at least one
    /// pickup. Addresses that share the same summary time are combined. Each summary starts on the
    /// day after it is sent, so the next one takes over without a gap.
    public static func computeUpcomingWeeklyTriggers(
        now: Date,
        schedules: [AddressSchedulePair],
        weeksToScan: Int = 20,
        limit: Int = 14
    ) -> [ScheduledWeeklyTrigger] {
        guard limit > 0 else { return [] }

        var grouped: [TriggerSlot: [AddressSchedulePair]] = [:]
        for pair in schedules where pair.address.reminders.isWeeklySummaryActive {
            let config = pair.address.reminders
            let hour = max(0, min(23, config.weeklyHour))
            let minute = max(0, min(59, config.weeklyMinute))
            let (firstSlotDay, _) = computeNextWeeklySlot(
                now: now,
                isoDayOfWeek: config.weeklyDayOfWeekIso,
                hour: hour,
                minute: minute
            )
            for weekIdx in 0..<weeksToScan {
                let slot = TriggerSlot(day: firstSlotDay.plusDays(weekIdx * 7), hour: hour, minute: minute)
                grouped[slot, default: []].append(pair)
            }
        }

        var triggers: [ScheduledWeeklyTrigger] = []
        for slot in grouped.keys.sorted(by: { $0.date < $1.date }) {
            let windowStart = slot.day.plusDays(1)
            let entries = buildWeeklySummaryEntries(windowStart: windowStart, schedules: grouped[slot] ?? [])
            guard !entries.isEmpty else { continue }

            triggers.append(
                ScheduledWeeklyTrigger(
                    triggerDate: slot.date,
                    triggerComponents: slot.components,
                    windowStart: windowStart,
                    windowEndInclusive: windowStart.plusDays(6),
                    entries: entries
                )
            )
            if triggers.count == limit {
                break
            }
        }

        return triggers
    }

    public static func formatPerPickupBody(
        itemsByAddress: [(SavedAddressConfig, [PickupOccurrence])],
        languageCode: String,
        totalAddressCount: Int
    ) -> String {
        // With several saved addresses, always say which one is meant
        let showAddress = totalAddressCount > 1
        return itemsByAddress.map { address, items in
            let categories = items.map { $0.categoryName.resolve(languageCode) }.joined(separator: ", ")
            return showAddress ? "\(address.addressLabel): \(categories)" : categories
        }.joined(separator: "\n")
    }

    public static func formatWeeklyBody(
        entries: [WeeklySummaryLine],
        strings: AppStrings,
        totalAddressCount: Int
    ) -> String {
        let showAddress = totalAddressCount > 1
        return entries.map { line in
            let dateStr = strings.formatFullShortDate(line.date)
            let cats = line.occurrences.map { $0.categoryName.resolve(strings.langCode) }.joined(separator: ", ")
            if showAddress {
                return "\(dateStr) (\(line.address.addressLabel)): \(cats)"
            } else {
                return "\(dateStr): \(cats)"
            }
        }.joined(separator: "\n")
    }
}
