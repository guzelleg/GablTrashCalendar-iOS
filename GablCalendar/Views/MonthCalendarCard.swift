import SwiftUI

struct MonthCalendarCard: View {
    let yearMonth: YearMonth
    let minYearMonth: YearMonth
    let maxYearMonth: YearMonth
    let today: LocalDate
    let selectedDate: LocalDate?
    let pickupsByDate: [LocalDate: [PickupOccurrence]]
    let strings: AppStrings
    let onPreviousMonth: () -> Void
    let onNextMonth: () -> Void
    let onJumpToToday: () -> Void
    let onDateTap: (LocalDate) -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var canGoPrev: Bool { yearMonth > minYearMonth }
    private var canGoNext: Bool { yearMonth < maxYearMonth }

    private var showTodayButton: Bool {
        let todayYm = today.yearMonth
        return yearMonth != todayYm && todayYm >= minYearMonth && todayYm <= maxYearMonth
    }

    var body: some View {
        let palette = GablPalette.forScheme(colorScheme)
        let weekdayHeaders = strings.weekdayHeadersMondayFirst
        let firstOfMonth = yearMonth.atDay(1)
        let leadingEmpty = firstOfMonth.isoDayOfWeek - 1 // Monday = 0 ... Sunday = 6
        let daysInMonth = yearMonth.lengthOfMonth
        let totalCells = leadingEmpty + daysInMonth
        let rows = (totalCells + 6) / 7

        VStack(spacing: 0) {
            // Option 2 Header: Left-aligned Month Year, Right-grouped [Today] < >
            HStack(spacing: 6) {
                Text(strings.formatMonthYear(yearMonth))
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(palette.onSurface)
                    .lineLimit(1)
                    .padding(.leading, 6)

                Spacer()

                if showTodayButton {
                    Button(action: onJumpToToday) {
                        Text(strings.btnToday)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.onPrimaryContainer)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(palette.primaryContainer)
                            )
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onPreviousMonth) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(canGoPrev ? palette.onSurface : palette.onSurfaceVariant.opacity(0.35))
                        .frame(width: 34, height: 34)
                }
                .disabled(!canGoPrev)

                Button(action: onNextMonth) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(canGoNext ? palette.onSurface : palette.onSurfaceVariant.opacity(0.35))
                        .frame(width: 34, height: 34)
                }
                .disabled(!canGoNext)
            }

            Spacer().frame(height: 10)

            // Weekday row
            HStack(spacing: 0) {
                ForEach(Array(weekdayHeaders.enumerated()), id: \.offset) { _, label in
                    Text(label)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.onSurfaceVariant)
                        .frame(maxWidth: .infinity)
                }
            }

            Spacer().frame(height: 8)

            // Day grid
            VStack(spacing: 4) {
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { col in
                            let cellIndex = row * 7 + col
                            let dayNum = cellIndex - leadingEmpty + 1
                            if (1...daysInMonth).contains(dayNum) {
                                let date = yearMonth.atDay(dayNum)
                                let occurrences = pickupsByDate[date] ?? []
                                DayCellView(
                                    date: date,
                                    isToday: date == today,
                                    isSelected: date == selectedDate,
                                    occurrences: occurrences,
                                    palette: palette,
                                    onTap: { onDateTap(date) }
                                )
                                .frame(maxWidth: .infinity)
                            } else {
                                Color.clear
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 36, coordinateSpace: .local)
                .onEnded { value in
                    if abs(value.translation.width) > abs(value.translation.height) {
                        if value.translation.width > 50 && canGoPrev {
                            onPreviousMonth()
                        } else if value.translation.width < -50 && canGoNext {
                            onNextMonth()
                        }
                    }
                }
        )
    }
}

private struct DayCellView: View {
    let date: LocalDate
    let isToday: Bool
    let isSelected: Bool
    let occurrences: [PickupOccurrence]
    let palette: GablPalette
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 3) {
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(palette.primaryContainer.opacity(0.65))
                            .frame(width: 30, height: 30)
                        Circle()
                            .stroke(palette.primary, lineWidth: 1.8)
                            .frame(width: 30, height: 30)
                    } else if isToday {
                        Circle()
                            .fill(palette.primary)
                            .frame(width: 30, height: 30)
                    }

                    Text("\(date.day)")
                        .font(.system(
                            size: 14,
                            weight: (isToday || isSelected || !occurrences.isEmpty) ? .semibold : .regular
                        ))
                        .foregroundStyle(dayTextColor)
                }
                .frame(width: 30, height: 30)

                if !occurrences.isEmpty {
                    HStack(spacing: 2) {
                        ForEach(Array(occurrences.prefix(3))) { item in
                            Image(systemName: WasteIcons.sfSymbol(for: item.categoryId))
                                .font(.system(size: 8.5, weight: .semibold))
                                .foregroundStyle(palette.categoryAccent(hex: item.colorHex, categoryId: item.categoryId))
                        }
                        if occurrences.count > 3 {
                            Text("+")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                    .frame(height: 12)
                } else {
                    Spacer().frame(height: 12)
                }
            }
            .frame(height: 48)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var dayTextColor: Color {
        if isToday && !isSelected {
            return palette.onPrimary
        } else if isSelected {
            return palette.onPrimaryContainer
        } else if !occurrences.isEmpty {
            return palette.onSurface
        } else {
            return palette.onSurfaceVariant
        }
    }
}
