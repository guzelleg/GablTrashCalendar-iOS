// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "GablCalendarCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "GablCalendarCore", targets: ["GablCalendarCore"])
    ],
    targets: [
        .target(
            name: "GablCalendarCore",
            path: "GablCalendar",
            exclude: [
                "Assets.xcassets",
                "Info.plist",
                "PrivacyInfo.xcprivacy",
                "Resources",
                "Services/ReminderScheduler.swift",
                "Views"
            ],
            sources: [
                "Models",
                "Domain",
                "Services/AppStrings.swift",
                "Services/GablRepository.swift",
                "Services/UserPreferencesStore.swift"
            ]
        ),
        .testTarget(
            name: "GablCalendarTests",
            dependencies: ["GablCalendarCore"],
            path: "GablCalendarTests"
        )
    ]
)
