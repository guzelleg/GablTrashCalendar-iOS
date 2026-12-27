import SwiftUI
import UserNotifications

@main
struct GablCalendarApp: App {
    @StateObject private var viewModel = GablViewModel()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // Has to be set before the app finishes launching
        UNUserNotificationCenter.current().delegate = ForegroundNotificationPresenter.shared
    }

    var body: some Scene {
        WindowGroup {
            GablRootView(viewModel: viewModel)
                .preferredColorScheme(viewModel.preferredColorScheme)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        viewModel.refreshNotificationsOnForeground()
                    }
                }
        }
    }
}

struct GablRootView: View {
    @ObservedObject var viewModel: GablViewModel
    @State private var splashDelayDone = false

    private var showSplash: Bool {
        !splashDelayDone || !viewModel.isLoaded
    }

    var body: some View {
        ZStack {
            if showSplash {
                // Never let the splash swallow taps, not even while it fades out
                SplashView(strings: viewModel.strings)
                    .allowsHitTesting(false)
                    .transition(.opacity)
                    .zIndex(1)
            } else if viewModel.preferences.savedAddresses.isEmpty {
                OnboardingFlowView(viewModel: viewModel)
                    .transition(.opacity)
            } else {
                MainTabFlowView(viewModel: viewModel)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.28), value: showSplash)
        .task {
            if !splashDelayDone {
                try? await Task.sleep(nanoseconds: 1_100_000_000)
                splashDelayDone = true
            }
        }
    }
}

private struct OnboardingFlowView: View {
    @ObservedObject var viewModel: GablViewModel
    @State private var showWasteSetup = false

    var body: some View {
        NavigationStack {
            AddressLookupView(
                isAddingAdditional: false,
                strings: viewModel.strings,
                searchResults: viewModel.searchResults,
                onQueryChanged: viewModel.updateSearchQuery,
                onBack: nil,
                onSelectLanguage: viewModel.setLanguage,
                onAddressConfirmed: { chosen in
                    viewModel.prepareNewAddressSetup(chosen) {
                        showWasteSetup = true
                    }
                }
            )
            .navigationDestination(isPresented: $showWasteSetup) {
                if let target = viewModel.wasteSetupTarget {
                    WasteSetupView(
                        calendar: target.calendar,
                        address: target.address,
                        initialSelections: target.initialSelections,
                        isEditingExisting: false,
                        strings: viewModel.strings,
                        onBack: { showWasteSetup = false },
                        onSave: { selections in
                            viewModel.saveWasteSetup(selections: selections) {
                                showWasteSetup = false
                            }
                        }
                    )
                }
            }
        }
    }
}

private struct MainTabFlowView: View {
    @ObservedObject var viewModel: GablViewModel
    @Environment(\.colorScheme) private var colorScheme

    private enum Tab {
        case calendar
        case settings
    }

    private enum ModalRoute: Identifiable {
        case addAddress
        case editWaste

        var id: String {
            switch self {
            case .addAddress: return "addAddress"
            case .editWaste: return "editWaste"
            }
        }
    }

    @State private var selectedTab: Tab = .calendar
    @State private var modalRoute: ModalRoute?
    @State private var pushWasteInAddFlow = false

    var body: some View {
        let palette = GablPalette.forScheme(colorScheme)
        let strings = viewModel.strings

        if let activeAddr = viewModel.preferences.activeAddress {
            TabView(selection: $selectedTab) {
                CalendarView(
                    savedAddresses: viewModel.preferences.savedAddresses,
                    activeAddress: activeAddr,
                    schedule: viewModel.activeSchedule,
                    strings: strings,
                    onSelectAddress: viewModel.selectActiveAddress,
                    onAddAddressClick: {
                        viewModel.updateSearchQuery("")
                        pushWasteInAddFlow = false
                        modalRoute = .addAddress
                    },
                    onChooseRoute: {
                        viewModel.prepareEditAddressSetup(savedAddressId: activeAddr.id) {
                            modalRoute = .editWaste
                        }
                    },
                    onSelectLanguage: viewModel.setLanguage
                )
                .tabItem {
                    Label(strings.navCalendar, systemImage: "calendar")
                }
                .tag(Tab.calendar)

                SettingsView(
                    savedAddresses: viewModel.preferences.savedAddresses,
                    activeAddress: activeAddr,
                    themeMode: viewModel.preferences.themeMode,
                    strings: strings,
                    onSelectAddress: viewModel.selectActiveAddress,
                    onAddAddress: {
                        viewModel.updateSearchQuery("")
                        pushWasteInAddFlow = false
                        modalRoute = .addAddress
                    },
                    onEditAddressWaste: { addrId in
                        viewModel.prepareEditAddressSetup(savedAddressId: addrId) {
                            modalRoute = .editWaste
                        }
                    },
                    onDeleteAddress: viewModel.deleteAddress,
                    onSetLanguage: viewModel.setLanguage,
                    onSetThemeMode: viewModel.setThemeMode,
                    onSetupReminders: { draft in
                        await viewModel.setupReminders(draft, addressId: activeAddr.id)
                    },
                    onRemoveReminders: { viewModel.removeReminders(addressId: activeAddr.id) }
                )
                .tabItem {
                    Label(strings.navSettings, systemImage: "gearshape")
                }
                .tag(Tab.settings)
            }
            .tint(palette.primary)
            .fullScreenCover(item: $modalRoute) { route in
                switch route {
                case .addAddress:
                    NavigationStack {
                        AddressLookupView(
                            isAddingAdditional: true,
                            strings: strings,
                            searchResults: viewModel.searchResults,
                            onQueryChanged: viewModel.updateSearchQuery,
                            onBack: { modalRoute = nil },
                            onSelectLanguage: nil,
                            onAddressConfirmed: { chosen in
                                viewModel.prepareNewAddressSetup(chosen) {
                                    pushWasteInAddFlow = true
                                }
                            }
                        )
                        .navigationDestination(isPresented: $pushWasteInAddFlow) {
                            if let target = viewModel.wasteSetupTarget {
                                WasteSetupView(
                                    calendar: target.calendar,
                                    address: target.address,
                                    initialSelections: target.initialSelections,
                                    isEditingExisting: false,
                                    strings: strings,
                                    onBack: { pushWasteInAddFlow = false },
                                    onSave: { selections in
                                        viewModel.saveWasteSetup(selections: selections) {
                                            modalRoute = nil
                                            selectedTab = .calendar
                                        }
                                    }
                                )
                            }
                        }
                    }
                    .preferredColorScheme(viewModel.preferredColorScheme)

                case .editWaste:
                    if let target = viewModel.wasteSetupTarget {
                        WasteSetupView(
                            calendar: target.calendar,
                            address: target.address,
                            initialSelections: target.initialSelections,
                            isEditingExisting: true,
                            strings: strings,
                            onBack: { modalRoute = nil },
                            onSave: { selections in
                                viewModel.saveWasteSetup(selections: selections) {
                                    modalRoute = nil
                                }
                            }
                        )
                        .preferredColorScheme(viewModel.preferredColorScheme)
                    }
                }
            }
        }
    }
}
