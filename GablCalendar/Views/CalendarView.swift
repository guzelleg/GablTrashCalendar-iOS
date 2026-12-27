import Combine
import SwiftUI

struct CalendarView: View {
    let savedAddresses: [SavedAddressConfig]
    let activeAddress: SavedAddressConfig
    let schedule: ResolvedSchedule
    let strings: AppStrings
    let onSelectAddress: (String) -> Void
    let onAddAddressClick: () -> Void
    let onChooseRoute: () -> Void
    let onSelectLanguage: (AppLanguage) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @State private var today = LocalDate.todayInVienna()
    @State private var displayedYearMonth: YearMonth
    @State private var selectedSheetDate: SheetDateItem?

    private struct SheetDateItem: Identifiable {
        let date: LocalDate
        var id: String { date.description }
    }

    init(
        savedAddresses: [SavedAddressConfig],
        activeAddress: SavedAddressConfig,
        schedule: ResolvedSchedule,
        strings: AppStrings,
        onSelectAddress: @escaping (String) -> Void,
        onAddAddressClick: @escaping () -> Void,
        onChooseRoute: @escaping () -> Void,
        onSelectLanguage: @escaping (AppLanguage) -> Void
    ) {
        self.savedAddresses = savedAddresses
        self.activeAddress = activeAddress
        self.schedule = schedule
        self.strings = strings
        self.onSelectAddress = onSelectAddress
        self.onAddAddressClick = onAddAddressClick
        self.onChooseRoute = onChooseRoute
        self.onSelectLanguage = onSelectLanguage

        let todayYm = LocalDate.todayInVienna().yearMonth
        let clamped: YearMonth
        if todayYm < schedule.minYearMonth {
            clamped = schedule.minYearMonth
        } else if todayYm > schedule.maxYearMonth {
            clamped = schedule.maxYearMonth
        } else {
            clamped = todayYm
        }
        _displayedYearMonth = State(initialValue: clamped)
    }

    var body: some View {
        let palette = GablPalette.forScheme(colorScheme)
        let monthPickups = schedule.pickupsForMonth(displayedYearMonth)
        let nextPickup = schedule.nextPickupFrom(today)

        ZStack {
            palette.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Top Bar: App Title + 4-Language Selector
                    HStack {
                        Text(strings.appName)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(palette.primary)
                            .lineLimit(2)
                        Spacer()
                        LanguageMenuButton(
                            strings: strings,
                            onSelectLanguage: onSelectLanguage
                        )
                    }

                    Spacer().frame(height: 12)

                    // Address Switcher Menu + Add (+) Button
                    HStack(spacing: 8) {
                        Menu {
                            ForEach(savedAddresses) { addr in
                                let isCurrent = addr.id == activeAddress.id
                                Button {
                                    onSelectAddress(addr.id)
                                } label: {
                                    if isCurrent {
                                        Label(
                                            "\(addr.addressLabel) (\(addr.displaySubtitle(regionFallback: strings.regionBruck)))",
                                            systemImage: "checkmark"
                                        )
                                    } else {
                                        Text("\(addr.addressLabel) (\(addr.displaySubtitle(regionFallback: strings.regionBruck)))")
                                    }
                                }
                            }
                        } label: {
                            HStack {
                                Text(activeAddress.compactDisplayName)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(palette.onSurface)
                                    .lineLimit(1)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 42)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(palette.surface)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(palette.outline, lineWidth: 1)
                            )
                        }

                        Button(action: onAddAddressClick) {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(palette.onSurface)
                                .frame(width: 42, height: 42)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(palette.surface)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(palette.outline, lineWidth: 1)
                                )
                        }
                        .accessibilityLabel(strings.btnAddAddress)
                    }

                    Spacer().frame(height: 14)

                    if !schedule.categoriesMissingRoute.isEmpty {
                        missingRouteNotice(palette: palette)
                        Spacer().frame(height: 14)
                    }

                    // Month Calendar Card
                    MonthCalendarCard(
                        yearMonth: displayedYearMonth,
                        minYearMonth: schedule.minYearMonth,
                        maxYearMonth: schedule.maxYearMonth,
                        today: today,
                        selectedDate: selectedSheetDate?.date,
                        pickupsByDate: monthPickups,
                        strings: strings,
                        onPreviousMonth: {
                            let prev = displayedYearMonth.plusMonths(-1)
                            if prev >= schedule.minYearMonth {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    displayedYearMonth = prev
                                }
                            }
                        },
                        onNextMonth: {
                            let next = displayedYearMonth.plusMonths(1)
                            if next <= schedule.maxYearMonth {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    displayedYearMonth = next
                                }
                            }
                        },
                        onJumpToToday: {
                            let ym = today.yearMonth
                            if ym >= schedule.minYearMonth && ym <= schedule.maxYearMonth {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    displayedYearMonth = ym
                                }
                            }
                        },
                        onDateTap: { clickedDate in
                            selectedSheetDate = SheetDateItem(date: clickedDate)
                        }
                    )

                    // Active Categories Legend
                    if !schedule.activeCategories.isEmpty {
                        Spacer().frame(height: 14)
                        FlowLayout(horizontalSpacing: 14, verticalSpacing: 6) {
                            ForEach(schedule.activeCategories) { cat in
                                HStack(spacing: 5) {
                                    Image(systemName: WasteIcons.sfSymbol(for: cat.id))
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(palette.categoryAccent(hex: cat.colorHex, categoryId: cat.id))
                                    Text(cat.name.resolve(strings.langCode))
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(palette.onSurfaceVariant)
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }

                    Spacer().frame(height: 16)

                    // Next Pickup Summary Card
                    NextPickupCardView(
                        today: today,
                        nextPickup: nextPickup,
                        strings: strings,
                        palette: palette
                    ) {
                        if let (date, _) = nextPickup {
                            displayedYearMonth = date.yearMonth
                            selectedSheetDate = SheetDateItem(date: date)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 22)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // The app can stay in memory overnight
            if phase == .active { today = LocalDate.todayInVienna() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            today = LocalDate.todayInVienna()
        }
        .onChange(of: schedule.minYearMonth) { _, minYm in
            if displayedYearMonth < minYm { displayedYearMonth = minYm }
        }
        .onChange(of: schedule.maxYearMonth) { _, maxYm in
            if displayedYearMonth > maxYm { displayedYearMonth = maxYm }
        }
        .sheet(item: $selectedSheetDate) { item in
            DateDetailSheet(
                date: item.date,
                schedule: schedule,
                strings: strings,
                onDismiss: { selectedSheetDate = nil }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private func missingRouteNotice(palette: GablPalette) -> some View {
        let names = schedule.categoriesMissingRoute
            .map { $0.name.resolve(strings.langCode) }
            .joined(separator: ", ")

        return Button(action: onChooseRoute) {
            Text(strings.routeMissingNotice(names))
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(palette.onSurface)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(palette.error.opacity(0.14))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(palette.error.opacity(0.55), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

private struct NextPickupCardView: View {
    let today: LocalDate
    let nextPickup: (LocalDate, [PickupOccurrence])?
    let strings: AppStrings
    let palette: GablPalette
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            SwiftUI.Group {
                if let (date, items) = nextPickup, let firstItem = items.first {
                    let wasteNames = items.map { $0.categoryName.resolve(strings.langCode) }.joined(separator: ", ")
                    let shortDate = strings.formatShortDate(date)
                    let summaryLine: String = {
                        if date == today {
                            return strings.nextPickupToday(shortDate, wasteNames)
                        } else if date == today.plusDays(1) {
                            return strings.nextPickupTomorrow(shortDate, wasteNames)
                        } else {
                            return strings.nextPickupDate(strings.formatFullShortDate(date), wasteNames)
                        }
                    }()

                    HStack(spacing: 12) {
                        CategoryIconBadge(
                            categoryId: firstItem.categoryId,
                            colorHex: firstItem.colorHex,
                            boxSize: 40,
                            iconSize: 18
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(strings.nextPickupLabel)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.onSurface)
                            Text(summaryLine)
                                .font(.system(size: 14))
                                .foregroundStyle(palette.onSurfaceVariant)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                } else {
                    Text(strings.noUpcomingPickups)
                        .font(.system(size: 14))
                        .foregroundStyle(palette.onSurfaceVariant)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(palette.outline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(nextPickup == nil)
    }
}
