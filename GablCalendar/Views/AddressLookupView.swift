import SwiftUI

struct AddressLookupView: View {
    let isAddingAdditional: Bool
    let strings: AppStrings
    let searchResults: [SearchableAddress]
    let onQueryChanged: (String) -> Void
    let onBack: (() -> Void)?
    let onSelectLanguage: ((AppLanguage) -> Void)?
    let onAddressConfirmed: (SearchableAddress) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var query: String = ""
    @State private var selectedKey: String?
    @FocusState private var searchFocused: Bool

    private var hasQuery: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var selectedAddress: SearchableAddress? {
        guard hasQuery, let selectedKey else { return nil }
        return searchResults.first(where: { $0.uniqueKey == selectedKey })
    }

    var body: some View {
        let palette = GablPalette.forScheme(colorScheme)

        ZStack {
            palette.background.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                Spacer().frame(height: 12)

                if isAddingAdditional, let onBack {
                    HStack(spacing: 10) {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(palette.onBackground)
                                .frame(width: 34, height: 34)
                        }
                        Text(strings.addressAddTitle)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(palette.onBackground)
                    }
                    Spacer().frame(height: 8)
                } else {
                    if let onSelectLanguage {
                        HStack {
                            Spacer()
                            LanguageMenuButton(
                                strings: strings,
                                onSelectLanguage: onSelectLanguage
                            )
                        }
                        Spacer().frame(height: 8)
                    }
                    Text(strings.addressTitle)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(palette.onBackground)
                    Spacer().frame(height: 6)
                }

                Text(strings.addressSubtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(palette.onSurfaceVariant)

                Spacer().frame(height: 6)

                Text(strings.unofficialShort)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(palette.onSurfaceVariant)

                Spacer().frame(height: 18)

                // Search input
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(palette.onSurfaceVariant)
                        .allowsHitTesting(false)

                    TextField(
                        "",
                        text: $query,
                        prompt: Text(strings.addressSearchPlaceholder)
                            .foregroundStyle(palette.onSurfaceVariant.opacity(0.75))
                    )
                    .font(.system(size: 15))
                    .foregroundStyle(palette.onSurface)
                    .focused($searchFocused)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.words)
                    .onChange(of: query) { _, newValue in
                        if newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            selectedKey = nil
                        }
                        onQueryChanged(newValue)
                    }

                    if !query.isEmpty {
                        Button {
                            query = ""
                            selectedKey = nil
                            onQueryChanged("")
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 50)
                .background(
                    // The text field is only one line high, so the rest of the box focuses it too.
                    // This sits behind the field, so taps on the field itself are not delayed.
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(palette.surface)
                        .onTapGesture { searchFocused = true }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(searchFocused ? palette.primary : palette.outline, lineWidth: searchFocused ? 1.5 : 1)
                        .allowsHitTesting(false)
                )

                Spacer().frame(height: 12)

                if hasQuery {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(palette.surface)
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(palette.outline, lineWidth: 1)

                        if searchResults.isEmpty {
                            Text(strings.addressNoResults)
                                .font(.system(size: 14))
                                .foregroundStyle(palette.onSurfaceVariant)
                                .multilineTextAlignment(.center)
                                .padding(24)
                        } else {
                            ScrollView {
                                LazyVStack(spacing: 0) {
                                    ForEach(Array(searchResults.enumerated()), id: \.element.uniqueKey) { index, item in
                                        let isSelected = item.uniqueKey == selectedKey
                                        Button {
                                            selectedKey = item.uniqueKey
                                            searchFocused = false
                                        } label: {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 3) {
                                                    Text(item.label)
                                                        .font(.system(size: 15, weight: isSelected ? .semibold : .regular))
                                                        .foregroundStyle(isSelected ? palette.primary : palette.onSurface)
                                                        .multilineTextAlignment(.leading)
                                                    Text(item.subtitle(regionFallback: strings.regionBruck))
                                                        .font(.system(size: 12, weight: .medium))
                                                        .foregroundStyle(palette.onSurfaceVariant)
                                                }
                                                Spacer()
                                                if isSelected {
                                                    Image(systemName: "checkmark")
                                                        .font(.system(size: 12, weight: .bold))
                                                        .foregroundStyle(palette.onPrimaryContainer)
                                                        .frame(width: 24, height: 24)
                                                        .background(
                                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                                .fill(palette.primaryContainer)
                                                        )
                                                }
                                            }
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 13)
                                            .background(isSelected ? palette.primaryContainer.opacity(0.45) : Color.clear)
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)

                                        if index < searchResults.count - 1 {
                                            Divider()
                                                .overlay(palette.outlineVariant)
                                                .padding(.horizontal, 16)
                                        }
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Spacer()
                }

                Spacer().frame(height: 16)

                Button {
                    if let selectedAddress {
                        onAddressConfirmed(selectedAddress)
                    }
                } label: {
                    Text(strings.btnContinue)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(selectedAddress != nil ? palette.onPrimary : palette.onSurfaceVariant)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(selectedAddress != nil ? palette.primary : palette.surfaceVariant)
                        )
                }
                .disabled(selectedAddress == nil)

                Spacer().frame(height: 16)
            }
            .padding(.horizontal, 20)
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}
