import SwiftUI
import UIKit

struct SettingsView: View {
    let savedAddresses: [SavedAddressConfig]
    let activeAddress: SavedAddressConfig
    let themeMode: AppThemeMode
    let strings: AppStrings
    let onSelectAddress: (String) -> Void
    let onAddAddress: () -> Void
    let onEditAddressWaste: (String) -> Void
    let onDeleteAddress: (String) -> Void
    let onSetLanguage: (AppLanguage) -> Void
    let onSetThemeMode: (AppThemeMode) -> Void
    let onSetupReminders: (ReminderConfig) async -> ReminderSetupOutcome
    let onRemoveReminders: () -> Void

    enum ReminderSetupOutcome {
        case saved
        case disabled
        case selectAtLeastOneMode
        case permissionDenied
    }

    @Environment(\.colorScheme) private var colorScheme
    @State private var draftReminder: ReminderConfig
    @State private var addressPendingDelete: SavedAddressConfig?
    @State private var bannerMessage: String?
    @State private var showOpenSettingsAction = false

    init(
        savedAddresses: [SavedAddressConfig],
        activeAddress: SavedAddressConfig,
        themeMode: AppThemeMode,
        strings: AppStrings,
        onSelectAddress: @escaping (String) -> Void,
        onAddAddress: @escaping () -> Void,
        onEditAddressWaste: @escaping (String) -> Void,
        onDeleteAddress: @escaping (String) -> Void,
        onSetLanguage: @escaping (AppLanguage) -> Void,
        onSetThemeMode: @escaping (AppThemeMode) -> Void,
        onSetupReminders: @escaping (ReminderConfig) async -> ReminderSetupOutcome,
        onRemoveReminders: @escaping () -> Void
    ) {
        self.savedAddresses = savedAddresses
        self.activeAddress = activeAddress
        self.themeMode = themeMode
        self.strings = strings
        self.onSelectAddress = onSelectAddress
        self.onAddAddress = onAddAddress
        self.onEditAddressWaste = onEditAddressWaste
        self.onDeleteAddress = onDeleteAddress
        self.onSetLanguage = onSetLanguage
        self.onSetThemeMode = onSetThemeMode
        self.onSetupReminders = onSetupReminders
        self.onRemoveReminders = onRemoveReminders

        _draftReminder = State(initialValue: Self.makeDraft(from: activeAddress.reminders))
    }

    /// Reminders are set per address: the section edits the selected one.
    private static func makeDraft(from saved: ReminderConfig) -> ReminderConfig {
        saved.enabled ? saved.normalized() : saved.disabled().normalized()
    }

    var body: some View {
        let palette = GablPalette.forScheme(colorScheme)

        ZStack(alignment: .bottom) {
            palette.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(strings.navSettings)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(palette.onBackground)
                        .padding(.top, 12)

                    Spacer().frame(height: 18)

                    // 1. Addresses Section
                    sectionHeader(strings.settingsAddressesHeader, palette: palette)
                    Spacer().frame(height: 8)

                    VStack(spacing: 0) {
                        ForEach(Array(savedAddresses.enumerated()), id: \.element.id) { index, addr in
                            let isActive = addr.id == activeAddress.id
                            HStack(spacing: 8) {
                                Button {
                                    onSelectAddress(addr.id)
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 8) {
                                            Text(addr.addressLabel)
                                                .font(.system(size: 15, weight: isActive ? .semibold : .regular))
                                                .foregroundStyle(isActive ? palette.primary : palette.onSurface)
                                                .multilineTextAlignment(.leading)

                                            if isActive {
                                                Text(strings.settingsAddressActiveBadge)
                                                    .font(.system(size: 11, weight: .medium))
                                                    .foregroundStyle(palette.onPrimaryContainer)
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(
                                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                            .fill(palette.primaryContainer)
                                                    )
                                            }
                                        }
                                        Text(addr.displaySubtitle(regionFallback: strings.regionBruck))
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(palette.onSurfaceVariant)
                                        reminderStatusLine(addr.reminders, palette: palette)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    onEditAddressWaste(addr.id)
                                } label: {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(palette.onSurfaceVariant)
                                        .frame(width: 34, height: 34)
                                }

                                Button {
                                    addressPendingDelete = addr
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(palette.onSurfaceVariant)
                                        .frame(width: 34, height: 34)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)

                            if index < savedAddresses.count - 1 {
                                Divider()
                                    .overlay(palette.outlineVariant)
                                    .padding(.horizontal, 16)
                            }
                        }

                        Divider().overlay(palette.outlineVariant)

                        Button(action: onAddAddress) {
                            HStack(spacing: 8) {
                                Image(systemName: "plus")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(palette.primary)
                                Text(strings.settingsAddAdditionalAddress)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(palette.primary)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .cardStyle(palette: palette)

                    Spacer().frame(height: 20)

                    // 2. Waste Types Section
                    sectionHeader(strings.settingsWasteHeader, palette: palette)
                    Spacer().frame(height: 8)

                    Button {
                        onEditAddressWaste(activeAddress.id)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(strings.settingsManageWaste)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(palette.onSurface)
                                Text("\(activeAddress.addressLabel) · \(strings.settingsManageWasteSubtitle(activeAddress.enabledCategoryCount))")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .cardStyle(palette: palette)
                    }
                    .buttonStyle(.plain)

                    Spacer().frame(height: 20)

                    // 3. Reminders Section (No redundant master switch!)
                    sectionHeader(strings.settingsRemindersHeader, palette: palette)
                    Spacer().frame(height: 8)

                    VStack(alignment: .leading, spacing: 12) {
                        reminderAddressHeader(palette: palette)

                        // Mode A: Before scheduled pickup
                        HStack {
                            Text(strings.settingsPerPickupTitle)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(palette.onSurface)
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { draftReminder.perPickupEnabled },
                                set: { checked in
                                    draftReminder.perPickupEnabled = checked
                                    draftReminder.enabled = checked || draftReminder.weeklySummaryEnabled
                                }
                            ))
                            .labelsHidden()
                            .tint(palette.primary)
                        }

                        if draftReminder.perPickupEnabled {
                            daysBeforeRow(palette: palette)
                            timePickerRow(
                                label: strings.settingsAtTime,
                                hour: $draftReminder.perPickupHour,
                                minute: $draftReminder.perPickupMinute,
                                latestMinuteOfDay: draftReminder.daysBefore == 0
                                    ? ReminderConfig.latestSameDayMinuteOfDay
                                    : Self.lastMinuteOfDay,
                                palette: palette
                            )
                            if draftReminder.daysBefore == 0 {
                                Text(strings.reminderSameDayTooLate)
                                    .font(.system(size: 12))
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                        }

                        Divider().overlay(palette.outlineVariant)

                        // Mode B: Weekly summary
                        HStack {
                            Text(strings.settingsWeeklyTitle)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(palette.onSurface)
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { draftReminder.weeklySummaryEnabled },
                                set: { checked in
                                    draftReminder.weeklySummaryEnabled = checked
                                    draftReminder.enabled = draftReminder.perPickupEnabled || checked
                                }
                            ))
                            .labelsHidden()
                            .tint(palette.primary)
                        }

                        if draftReminder.weeklySummaryEnabled {
                            weekdayRow(palette: palette)
                            timePickerRow(
                                label: strings.settingsAtTime,
                                hour: $draftReminder.weeklyHour,
                                minute: $draftReminder.weeklyMinute,
                                latestMinuteOfDay: Self.lastMinuteOfDay,
                                palette: palette
                            )
                        }

                        Spacer().frame(height: 4)

                        Button {
                            Task {
                                let outcome = await onSetupReminders(draftReminder)
                                switch outcome {
                                case .saved:
                                    showToast(strings.reminderSavedConfirmation(activeAddress.compactDisplayName), openSettings: false)
                                case .disabled:
                                    showToast(strings.reminderDisabledConfirmation(activeAddress.compactDisplayName), openSettings: false)
                                case .selectAtLeastOneMode:
                                    showToast(strings.reminderSelectAtLeastOneMode, openSettings: false)
                                case .permissionDenied:
                                    showToast(strings.notificationPermissionDenied, openSettings: true)
                                }
                            }
                        } label: {
                            Text(strings.btnSetupReminder)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.onPrimary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(palette.primary)
                                )
                        }
                        .buttonStyle(.plain)

                        Button {
                            draftReminder = draftReminder.disabled()
                            onRemoveReminders()
                            showToast(strings.remindersRemovedConfirmation(activeAddress.compactDisplayName), openSettings: false)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "trash")
                                    .font(.system(size: 14, weight: .semibold))
                                Text(strings.btnRemoveReminders)
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(palette.error)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(palette.error.opacity(0.55), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    .cardStyle(palette: palette)

                    Spacer().frame(height: 20)

                    // 4. Appearance Section (System / Light / Dark)
                    sectionHeader(strings.settingsAppearanceHeader, palette: palette)
                    Spacer().frame(height: 8)

                    HStack(spacing: 10) {
                        selectableChip(
                            label: strings.themeSystem,
                            selected: themeMode == .system,
                            palette: palette
                        ) { onSetThemeMode(.system) }

                        selectableChip(
                            label: strings.themeLight,
                            selected: themeMode == .light,
                            palette: palette
                        ) { onSetThemeMode(.light) }

                        selectableChip(
                            label: strings.themeDark,
                            selected: themeMode == .dark,
                            palette: palette
                        ) { onSetThemeMode(.dark) }
                    }
                    .padding(10)
                    .cardStyle(palette: palette)

                    Spacer().frame(height: 20)

                    // 5. Language Section (2x2 Grid: DE, EN, SK, HU)
                    sectionHeader(strings.settingsLanguageHeader, palette: palette)
                    Spacer().frame(height: 8)

                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            selectableChip(
                                label: strings.languageDisplayName(.de),
                                selected: strings.langCode == "de",
                                palette: palette
                            ) { onSetLanguage(.de) }

                            selectableChip(
                                label: strings.languageDisplayName(.en),
                                selected: strings.langCode == "en",
                                palette: palette
                            ) { onSetLanguage(.en) }
                        }
                        HStack(spacing: 10) {
                            selectableChip(
                                label: strings.languageDisplayName(.sk),
                                selected: strings.langCode == "sk",
                                palette: palette
                            ) { onSetLanguage(.sk) }

                            selectableChip(
                                label: strings.languageDisplayName(.hu),
                                selected: strings.langCode == "hu",
                                palette: palette
                            ) { onSetLanguage(.hu) }
                        }
                    }
                    .padding(10)
                    .cardStyle(palette: palette)

                    // 6. Link to the GABL homepage
                    moreInfoSection(palette: palette)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 36)
            }

            if let bannerMessage {
                HStack(spacing: 10) {
                    Text(bannerMessage)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(palette.isDark ? Color.black : Color.white)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    if showOpenSettingsAction {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Text(strings.btnOpenSettings)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(palette.isDark ? Color(hex: 0x1E4D28) : Color(hex: 0xB1F0BA))
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(palette.onSurface)
                        .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                )
                .padding(.horizontal, 18)
                .padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onChange(of: activeAddress.id) { _, _ in
            draftReminder = Self.makeDraft(from: activeAddress.reminders)
        }
        .onChange(of: activeAddress.reminders) { _, updated in
            draftReminder = Self.makeDraft(from: updated)
        }
        .alert(
            strings.settingsDeleteAddressConfirmTitle,
            isPresented: Binding(
                get: { addressPendingDelete != nil },
                set: { if !$0 { addressPendingDelete = nil } }
            ),
            presenting: addressPendingDelete
        ) { target in
            Button(strings.btnRemove, role: .destructive) {
                let id = target.id
                addressPendingDelete = nil
                onDeleteAddress(id)
            }
            Button(strings.btnCancel, role: .cancel) {
                addressPendingDelete = nil
            }
        } message: { target in
            Text(strings.settingsDeleteAddressConfirmBody(target.addressLabel))
        }
    }

    private func showToast(_ text: String, openSettings: Bool) {
        withAnimation(.easeInOut(duration: 0.2)) {
            bannerMessage = text
            showOpenSettingsAction = openSettings
        }
        Task {
            try? await Task.sleep(nanoseconds: 3_600_000_000)
            await MainActor.run {
                if bannerMessage == text {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        bannerMessage = nil
                    }
                }
            }
        }
    }

    private func sectionHeader(_ title: String, palette: GablPalette) -> some View {
        Text(title)
            .font(.system(size: 13.5, weight: .semibold))
            .foregroundStyle(palette.onSurfaceVariant)
            .padding(.leading, 4)
    }

    private static let lastMinuteOfDay = 23 * 60 + 59

    private static func pickerDate(minuteOfDay: Int) -> Date {
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 1
        comps.day = 1
        comps.hour = minuteOfDay / 60
        comps.minute = minuteOfDay % 60
        return Calendar.current.date(from: comps) ?? Date()
    }

    /// Shows at a glance whether, and when, an address has reminders.
    @ViewBuilder
    private func reminderStatusLine(_ reminders: ReminderConfig, palette: GablPalette) -> some View {
        let lines = reminderSummaryLines(reminders)
        if lines.isEmpty {
            Text(strings.settingsNoReminders)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(palette.onSurfaceVariant)
        } else {
            HStack(alignment: .top, spacing: 4) {
                Image(systemName: "bell.fill")
                    .font(.system(size: 11, weight: .medium))
                    .accessibilityLabel(strings.settingsRemindersHeader)
                Text(lines.joined(separator: "\n"))
                    .font(.system(size: 12, weight: .medium))
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(palette.primary)
        }
    }

    private func reminderSummaryLines(_ reminders: ReminderConfig) -> [String] {
        var lines: [String] = []
        if reminders.isPerPickupActive {
            let config = reminders.normalized()
            let time = String(format: "%02d:%02d", config.perPickupHour, config.perPickupMinute)
            lines.append("\(daysBeforeLabel(config.daysBefore)), \(time)")
        }
        if reminders.isWeeklySummaryActive {
            let time = String(format: "%02d:%02d", reminders.weeklyHour, reminders.weeklyMinute)
            let day = strings.shortWeekdayName(isoDay: reminders.weeklyDayOfWeekIso)
            lines.append(strings.settingsReminderSummaryWeekly(day, time))
        }
        return lines
    }

    private func daysBeforeLabel(_ days: Int) -> String {
        switch days {
        case 0: return strings.settingsRemindSameDay
        case 2: return strings.settingsRemind2Days
        default: return strings.settingsRemind1Day
        }
    }

    private func reminderAddressHeader(palette: GablPalette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(strings.settingsRemindersFor(activeAddress.compactDisplayName))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(palette.primary)
            if savedAddresses.count > 1 {
                Text(strings.settingsRemindersPerAddressHint)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.onSurfaceVariant)
            }
        }
    }

    private func moreInfoSection(palette: GablPalette) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader(strings.settingsMoreInfoHeader, palette: palette)

            Text(strings.unofficialNotice)
                .font(.system(size: 14))
                .foregroundStyle(palette.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
                .padding(.bottom, 4)

            Button {
                if let url = URL(string: "https://www.gabl.gv.at") {
                    UIApplication.shared.open(url)
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(strings.settingsGablWebsite)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(palette.onSurface)
                        Text(verbatim: "www.gabl.gv.at")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(palette.onSurfaceVariant)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.onSurfaceVariant)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
                .cardStyle(palette: palette)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 20)
    }

    private func daysBeforeRow(palette: GablPalette) -> some View {
        let options: [(Int, String)] = [
            (0, strings.settingsRemindSameDay),
            (1, strings.settingsRemind1Day),
            (2, strings.settingsRemind2Days)
        ]
        let currentLabel = options.first(where: { $0.0 == draftReminder.daysBefore })?.1 ?? strings.settingsRemind1Day

        return HStack {
            Text(strings.settingsRemindMe)
                .font(.system(size: 14))
                .foregroundStyle(palette.onSurfaceVariant)
            Spacer()
            Menu {
                ForEach(options, id: \.0) { days, label in
                    Button(label) {
                        draftReminder = draftReminder.withDaysBefore(days)
                    }
                }
            } label: {
                dropdownPillLabel(text: currentLabel, palette: palette)
            }
        }
    }

    private func weekdayRow(palette: GablPalette) -> some View {
        let currentLabel = strings.fullWeekdayName(isoDay: draftReminder.weeklyDayOfWeekIso)

        return HStack {
            Text(strings.settingsWeeklyDay)
                .font(.system(size: 14))
                .foregroundStyle(palette.onSurfaceVariant)
            Spacer()
            Menu {
                ForEach(1...7, id: \.self) { iso in
                    Button(strings.fullWeekdayName(isoDay: iso)) {
                        draftReminder.weeklyDayOfWeekIso = iso
                    }
                }
            } label: {
                dropdownPillLabel(text: currentLabel, palette: palette)
            }
        }
    }

    private func timePickerRow(
        label: String,
        hour: Binding<Int>,
        minute: Binding<Int>,
        latestMinuteOfDay: Int,
        palette: GablPalette
    ) -> some View {
        let dateBinding = Binding<Date>(
            get: { Self.pickerDate(minuteOfDay: hour.wrappedValue * 60 + minute.wrappedValue) },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                hour.wrappedValue = comps.hour ?? 18
                minute.wrappedValue = comps.minute ?? 0
            }
        )

        return HStack {
            Text(label)
                .font(.system(size: 14))
                .foregroundStyle(palette.onSurfaceVariant)
            Spacer()
            DatePicker(
                "",
                selection: dateBinding,
                in: Self.pickerDate(minuteOfDay: 0)...Self.pickerDate(minuteOfDay: latestMinuteOfDay),
                displayedComponents: .hourAndMinute
            )
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "de_AT"))
        }
    }

    private func dropdownPillLabel(text: String, palette: GablPalette) -> some View {
        HStack(spacing: 4) {
            Text(text)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(palette.onSurface)
            Image(systemName: "chevron.down")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(palette.onSurfaceVariant)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.surfaceVariant)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
    }

    private func selectableChip(
        label: String,
        selected: Bool,
        palette: GablPalette,
        onTap: @escaping () -> Void
    ) -> some View {
        Button(action: onTap) {
            Text(label)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(selected ? palette.onPrimaryContainer : palette.onSurfaceVariant)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(selected ? palette.primaryContainer : palette.surfaceVariant)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(selected ? palette.primary : palette.outline, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

private extension View {
    func cardStyle(palette: GablPalette) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(palette.outline, lineWidth: 1)
            )
    }
}
