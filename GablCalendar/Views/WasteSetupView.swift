import SwiftUI

struct WasteSetupView: View {
    let calendar: GablCalendar
    let address: AddressEntry
    let initialSelections: [String: CategorySelection]?
    let isEditingExisting: Bool
    let strings: AppStrings
    let onBack: () -> Void
    let onSave: ([String: CategorySelection]) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var selections: [String: CategorySelection]

    init(
        calendar: GablCalendar,
        address: AddressEntry,
        initialSelections: [String: CategorySelection]?,
        isEditingExisting: Bool,
        strings: AppStrings,
        onBack: @escaping () -> Void,
        onSave: @escaping ([String: CategorySelection]) -> Void
    ) {
        self.calendar = calendar
        self.address = address
        self.initialSelections = initialSelections
        self.isEditingExisting = isEditingExisting
        self.strings = strings
        self.onBack = onBack
        self.onSave = onSave
        _selections = State(
            initialValue: initialSelections ?? ScheduleResolver.buildDefaultSelections(calendar: calendar, address: address)
        )
    }

    private var hasAtLeastOneEnabled: Bool {
        selections.values.contains(where: \.enabled)
    }

    private var needsRouteAnswer: Bool {
        calendar.categories.contains { category in
            guard let selection = selections[category.id], selection.enabled else { return false }
            return ScheduleResolver.needsRouteAnswer(category: category, address: address, selection: selection)
        }
    }

    private var canSave: Bool {
        hasAtLeastOneEnabled && !needsRouteAnswer
    }

    var body: some View {
        let palette = GablPalette.forScheme(colorScheme)

        ZStack {
            palette.background.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                Spacer().frame(height: 12)

                HStack(spacing: 8) {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.onBackground)
                            .frame(width: 34, height: 34)
                    }
                    Text(strings.wasteTitle)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(palette.onBackground)
                }

                Spacer().frame(height: 4)

                Text(strings.wasteSubtitle(address.label))
                    .font(.system(size: 14))
                    .foregroundStyle(palette.onSurfaceVariant)
                    .padding(.leading, 4)

                Spacer().frame(height: 14)

                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(calendar.categories) { category in
                            let current = selections[category.id] ?? CategorySelection(enabled: category.type == "pickup")
                            WasteCategoryCard(
                                category: category,
                                address: address,
                                selection: current,
                                strings: strings,
                                palette: palette,
                                onSelectionChanged: { updated in
                                    selections[category.id] = updated
                                }
                            )
                        }
                    }
                    .padding(.bottom, 12)
                }

                Spacer().frame(height: 12)

                Button {
                    onSave(selections)
                } label: {
                    Text(isEditingExisting ? strings.btnSaveChanges : strings.btnFinishSetup)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(canSave ? palette.onPrimary : palette.onSurfaceVariant)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(canSave ? palette.primary : palette.surfaceVariant)
                        )
                }
                .disabled(!canSave)

                Spacer().frame(height: 16)
            }
            .padding(.horizontal, 20)
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct WasteCategoryCard: View {
    let category: Category
    let address: AddressEntry
    let selection: CategorySelection
    let strings: AppStrings
    let palette: GablPalette
    let onSelectionChanged: (CategorySelection) -> Void

    private var activeOptions: [ServiceOption] {
        category.serviceOptions.filter { $0.group != nil }
    }

    private var noneOption: ServiceOption? {
        category.serviceOptions.first(where: { $0.group == nil })
    }

    private var currentOption: ServiceOption? {
        if let selId = selection.selectedServiceOptionId,
           let match = activeOptions.first(where: { $0.id == selId }) {
            return match
        }
        return activeOptions.first(where: \.isDefault) ?? activeOptions.first
    }

    private var needsCandidateChoice: Bool {
        let assigned = address.groups[category.id] ?? nil
        return selection.enabled
            && category.selection == "exactlyOne"
            && currentOption?.group == "@address"
            && assigned == nil
    }

    private var candidateIds: [String] {
        ScheduleResolver.routeCandidates(category: category, address: address)
    }

    var body: some View {
        let title = category.name.resolve(strings.langCode)
        let subtitle = buildSubtitle(resolvedTitle: title)

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                CategoryIconBadge(categoryId: category.id, colorHex: category.color)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(palette.onSurface)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(palette.onSurfaceVariant)
                    }
                }

                Spacer()

                Toggle("", isOn: Binding(
                    get: { selection.enabled },
                    set: { enabled in
                        let nextOptId = enabled ? currentOption?.id : (noneOption?.id ?? selection.selectedServiceOptionId)
                        var updated = selection
                        updated.enabled = enabled
                        updated.selectedServiceOptionId = nextOptId
                        onSelectionChanged(updated)
                    }
                ))
                .labelsHidden()
                .tint(palette.primary)
            }

            if selection.enabled && activeOptions.count > 1 {
                FlowLayout(horizontalSpacing: 8, verticalSpacing: 8) {
                    ForEach(activeOptions) { option in
                        let isChosen = option.id == currentOption?.id
                        OptionChipView(
                            label: formatCompactOptionLabel(option: option),
                            selected: isChosen,
                            palette: palette
                        ) {
                            var updated = selection
                            updated.enabled = true
                            updated.selectedServiceOptionId = option.id
                            onSelectionChanged(updated)
                        }
                    }
                }
            }

            if needsCandidateChoice && candidateIds.count > 1 {
                routeChoice
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
    }

    private var routeChoice: some View {
        let isUnanswered = ScheduleResolver.needsRouteAnswer(
            category: category,
            address: address,
            selection: selection
        )

        return VStack(alignment: .leading, spacing: 6) {
            Text(strings.wasteAmbiguousRoute)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(isUnanswered ? palette.error : palette.onSurfaceVariant)

            FlowLayout(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(candidateIds, id: \.self) { candId in
                    OptionChipView(
                        label: routeLabel(candId),
                        selected: candId == selection.selectedCandidateGroupId,
                        palette: palette
                    ) {
                        var updated = selection
                        updated.selectedCandidateGroupId = candId
                        updated.isRouteUnknown = nil
                        onSelectionChanged(updated)
                    }
                }
                OptionChipView(
                    label: strings.wasteRouteUnknown,
                    selected: selection.isRouteUnknown == true,
                    palette: palette
                ) {
                    var updated = selection
                    updated.selectedCandidateGroupId = nil
                    updated.isRouteUnknown = true
                    onSelectionChanged(updated)
                }
            }
        }
    }

    /// For example "RM A · Monday"
    private func routeLabel(_ groupId: String) -> String {
        let group = category.groups.first(where: { $0.id == groupId })
        let label = group?.label ?? groupId
        guard let isoDay = group?.collectionIsoDay else { return label }
        return "\(label) · \(strings.fullWeekdayName(isoDay: isoDay))"
    }

    private func buildSubtitle(resolvedTitle: String) -> String? {
        var parts: [String] = []
        if strings.langCode != "de" && category.name.de.caseInsensitiveCompare(resolvedTitle) != .orderedSame {
            parts.append("(\(category.name.de))")
        }

        let targetGroup: Group? = {
            guard let grp = currentOption?.group else { return category.groups.first }
            if grp == "@address" {
                if let gid = address.groups[category.id] ?? nil {
                    return category.groups.first(where: { $0.id == gid })
                }
                return category.groups.first
            }
            return category.groups.first(where: { $0.id == grp })
        }()

        if let note = targetGroup?.intervalNote?.resolve(strings.langCode) ?? category.openingHoursText?.resolve(strings.langCode),
           !note.isEmpty {
            parts.append(note)
        }

        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func formatCompactOptionLabel(option: ServiceOption) -> String {
        let targetGroup: Group? = {
            if option.group == "@address" {
                let gid = address.groups[category.id] ?? nil
                return category.groups.first(where: { $0.id == gid })
            }
            return category.groups.first(where: { $0.id == option.group })
        }()

        let weeks = inferIntervalWeeks(option: option, targetGroup: targetGroup)

        if category.id == "PLASTIC" {
            let base = option.label.resolve(strings.langCode)
            guard let weeks else { return base }
            let suffix: String
            switch strings.langCode {
            case "de": suffix = "\(weeks) Wo."
            case "sk": suffix = "\(weeks) týž."
            case "hu": suffix = "\(weeks) hét"
            default: suffix = "\(weeks)w"
            }
            return "\(base) (\(suffix))"
        }

        if let weeks {
            switch strings.langCode {
            case "de": return "\(weeks) Wochen"
            case "sk":
                if weeks == 1 { return "1 týždeň" }
                if (2...4).contains(weeks) { return "\(weeks) týždne" }
                return "\(weeks) týždňov"
            case "hu": return "\(weeks) hetente"
            default: return "\(weeks) weeks"
            }
        }

        return option.label.resolve(strings.langCode)
    }

    private func inferIntervalWeeks(option: ServiceOption, targetGroup: Group?) -> Int? {
        if let w = targetGroup?.intervalWeeks { return w }
        let gid = targetGroup?.id ?? ""
        let deLabel = option.label.de
        if gid.hasPrefix("P8") || deLabel.contains("8-wöchentlich") { return 8 }
        if gid.hasPrefix("P4") || deLabel.contains("4-wöchentlich") { return 4 }
        if gid.hasPrefix("P2") || deLabel.contains("2-wöchentlich") || deLabel.contains("14-tägig") { return 2 }
        return nil
    }
}

private struct OptionChipView: View {
    let label: String
    let selected: Bool
    let palette: GablPalette
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(label)
                .font(.system(size: 12, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? palette.onPrimaryContainer : palette.onSurfaceVariant)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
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
