import SwiftUI

struct DateDetailSheet: View {
    let date: LocalDate
    let schedule: ResolvedSchedule
    let strings: AppStrings
    let onDismiss: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = GablPalette.forScheme(colorScheme)
        let occurrences = schedule.pickupsOnDate(date)

        ZStack {
            palette.surface.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(strings.formatFullDateHeader(date))
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(palette.onSurface)
                            .padding(.top, 8)

                        if occurrences.isEmpty {
                            Text(strings.noPickupsOnDate)
                                .font(.system(size: 14))
                                .foregroundStyle(palette.onSurfaceVariant)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(occurrences) { occurrence in
                                let primaryName = occurrence.categoryName.resolve(strings.langCode)
                                let displayName: String = {
                                    if strings.langCode != "de" &&
                                        occurrence.categoryName.de.caseInsensitiveCompare(primaryName) != .orderedSame {
                                        return "\(primaryName) (\(occurrence.categoryName.de))"
                                    }
                                    return primaryName
                                }()

                                let subtitle: String = {
                                    if occurrence.categoryType == "dropOffOpen" {
                                        return occurrence.openingHoursText?.resolve(strings.langCode) ?? strings.dropOffOpen
                                    }
                                    return strings.scheduledForThisDay(occurrence.readyByTime)
                                }()

                                let nextTwo = schedule.nextScheduledDates(
                                    categoryId: occurrence.categoryId,
                                    afterDate: date,
                                    limit: 2
                                )

                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 12) {
                                        CategoryIconBadge(
                                            categoryId: occurrence.categoryId,
                                            colorHex: occurrence.colorHex,
                                            boxSize: 36,
                                            iconSize: 17
                                        )
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(displayName)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(palette.onSurface)
                                            Text(subtitle)
                                                .font(.system(size: 13.5))
                                                .foregroundStyle(palette.onSurfaceVariant)
                                        }
                                    }

                                    Divider().overlay(palette.outline)

                                    Text(strings.next2ScheduledDates)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(palette.onSurface)

                                    if nextTwo.isEmpty {
                                        Text(strings.noMoreDatesInCalendar)
                                            .font(.system(size: 13.5))
                                            .foregroundStyle(palette.onSurfaceVariant)
                                    } else {
                                        VStack(alignment: .leading, spacing: 4) {
                                            ForEach(nextTwo, id: \.self) { futureDate in
                                                Text("\(strings.formatNextScheduledDate(futureDate)) · \(primaryName)")
                                                    .font(.system(size: 13.5))
                                                    .foregroundStyle(palette.onSurfaceVariant)
                                            }
                                        }
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(palette.surfaceVariant)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(palette.outline, lineWidth: 1)
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }

                Button(action: onDismiss) {
                    Text(strings.btnClose)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(palette.onSurface)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
        }
    }
}
