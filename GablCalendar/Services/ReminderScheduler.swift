import Foundation
import UserNotifications

/// Shows reminders even while the app is open. Without a delegate, iOS drops them silently.
public final class ForegroundNotificationPresenter: NSObject, UNUserNotificationCenterDelegate {

    public static let shared = ForegroundNotificationPresenter()

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}

/// Lets a newer sync take over from an older one that is still running.
private actor SyncOrder {
    private var latest = 0

    func next() -> Int {
        latest += 1
        return latest
    }

    func isLatest(_ token: Int) -> Bool {
        token == latest
    }
}

public enum ReminderScheduler {

    private static let syncOrder = SyncOrder()

    public static func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    public static func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            )
        } catch {
            return false
        }
    }

    public static func clearAllReminders() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    /// Plans all upcoming reminders. The new plan is complete before the old one is touched, so an
    /// interrupted sync never leaves the user without reminders.
    public static func syncReminders(
        state: UserPreferencesState,
        repository: GablRepository,
        now: Date = Date()
    ) async {
        let token = await syncOrder.next()
        let center = UNUserNotificationCenter.current()

        let addresses = state.savedAddresses.filter { $0.reminders.enabled }
        guard !addresses.isEmpty else {
            center.removeAllPendingNotificationRequests()
            return
        }

        let status = await authorizationStatus()
        guard status == .authorized || status == .provisional || status == .ephemeral else {
            return
        }

        var pairs: [AddressSchedulePair] = []
        for addr in addresses {
            if let resolved = try? await repository.resolveSchedule(config: addr) {
                pairs.append(AddressSchedulePair(address: addr, schedule: resolved))
            }
        }
        guard !pairs.isEmpty else { return }

        let strings = AppStrings(language: state.language)
        var requests: [UNNotificationRequest] = []

        let addressCount = state.savedAddresses.count

        // iOS keeps at most 64 planned notifications per app
        for item in ReminderCalculator.computeUpcomingPerPickupTriggers(now: now, schedules: pairs, limit: 45) {
            let addressIds = item.itemsByAddress.map { $0.0.id }
            requests.append(
                makeRequest(
                    identifier: identifier("pickup", date: item.pickupDate, addressIds: addressIds),
                    title: strings.notifPickupTitle(strings.formatFullShortDate(item.pickupDate)),
                    body: ReminderCalculator.formatPerPickupBody(
                        itemsByAddress: item.itemsByAddress,
                        languageCode: strings.langCode,
                        totalAddressCount: addressCount
                    ),
                    components: item.triggerComponents
                )
            )
        }

        for item in ReminderCalculator.computeUpcomingWeeklyTriggers(now: now, schedules: pairs, limit: 14) {
            requests.append(
                makeRequest(
                    identifier: identifier("weekly", date: item.windowStart, addressIds: item.entries.map { $0.address.id }),
                    title: strings.notifWeeklyTitle,
                    body: ReminderCalculator.formatWeeklyBody(
                        entries: item.entries,
                        strings: strings,
                        totalAddressCount: addressCount
                    ),
                    components: item.triggerComponents
                )
            )
        }

        guard await syncOrder.isLatest(token) else { return }
        let wanted = Set(requests.map(\.identifier))
        let outdated = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { !wanted.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: outdated)

        // Adding a request replaces a planned one with the same identifier
        for request in requests {
            guard await syncOrder.isLatest(token) else { return }
            do {
                try await center.add(request)
            } catch {
                print("Reminder \(request.identifier) could not be planned: \(error)")
            }
        }

        #if DEBUG
        let planned = await center.pendingNotificationRequests()
        let next = planned
            .compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }
            .min()
        print("Reminders planned: \(planned.count), next: \(next?.formatted() ?? "none")")
        #endif
    }

    /// Different days or addresses get their own notification instead of replacing each other.
    private static func identifier(_ kind: String, date: LocalDate, addressIds: [String]) -> String {
        let ids = Set(addressIds).sorted().joined(separator: "_")
        return "gabl_\(kind)_\(date.description)_\(ids)"
    }

    private static func makeRequest(
        identifier: String,
        title: String,
        body: String,
        components: DateComponents
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        return UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        )
    }
}
