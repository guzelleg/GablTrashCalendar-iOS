import SwiftUI

public struct GablPalette: Sendable {
    public let isDark: Bool
    public let primary: Color
    public let onPrimary: Color
    public let primaryContainer: Color
    public let onPrimaryContainer: Color
    public let background: Color
    public let onBackground: Color
    public let surface: Color
    public let onSurface: Color
    public let surfaceVariant: Color
    public let onSurfaceVariant: Color
    public let outline: Color
    public let outlineVariant: Color
    public let error: Color

    public static let light = GablPalette(
        isDark: false,
        primary: Color(hex: 0x2E5A36),
        onPrimary: .white,
        primaryContainer: Color(hex: 0xD9EEDB),
        onPrimaryContainer: Color(hex: 0x0B2010),
        background: Color(hex: 0xF7F8F6),
        onBackground: Color(hex: 0x181D18),
        surface: .white,
        onSurface: Color(hex: 0x181D18),
        surfaceVariant: Color(hex: 0xEEF2EC),
        onSurfaceVariant: Color(hex: 0x566158),
        outline: Color(hex: 0xDCE2DA),
        outlineVariant: Color(hex: 0xE6EBE4),
        error: Color(hex: 0xBA1A1A)
    )

    public static let dark = GablPalette(
        isDark: true,
        primary: Color(hex: 0x94D39E),
        onPrimary: Color(hex: 0x003914),
        primaryContainer: Color(hex: 0x1E4D28),
        onPrimaryContainer: Color(hex: 0xB1F0BA),
        background: Color(hex: 0x101411),
        onBackground: Color(hex: 0xE1E4DF),
        surface: Color(hex: 0x181D19),
        onSurface: Color(hex: 0xE1E4DF),
        surfaceVariant: Color(hex: 0x232A24),
        onSurfaceVariant: Color(hex: 0xBEC9BE),
        outline: Color(hex: 0x38423A),
        outlineVariant: Color(hex: 0x2A322B),
        error: Color(hex: 0xFFB4AB)
    )

    public static func forScheme(_ scheme: ColorScheme) -> GablPalette {
        scheme == .dark ? .dark : .light
    }

    public func categoryAccent(hex: String?, categoryId: String) -> Color {
        if categoryId == "PLASTIC" {
            return isDark ? Color(hex: 0xFACC15) : Color(hex: 0xD9A300)
        }
        if isDark {
            switch categoryId {
            case "RM": return Color(hex: 0xF6B851)
            case "BIO": return Color(hex: 0xD48C8E)
            case "P": return Color(hex: 0xFF6B6B)
            case "CH": return Color(hex: 0x5AD47D)
            case "WSZ": return Color(hex: 0xF49AC2)
            default: return Color.fromHexString(hex) ?? primary
            }
        }
        if let parsed = Color.fromHexString(hex) {
            return parsed
        }
        switch categoryId {
        case "RM": return Color(hex: 0x4A5568)
        case "BIO": return Color(hex: 0x8C4F50)
        case "P": return Color(hex: 0xE03131)
        case "CH": return Color(hex: 0x2F9E44)
        case "WSZ": return Color(hex: 0xD6336C)
        default: return primary
        }
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    static func fromHexString(_ hexString: String?) -> Color? {
        guard var cleaned = hexString?.trimmingCharacters(in: .whitespacesAndNewlines),
              !cleaned.isEmpty else { return nil }
        if cleaned.hasPrefix("#") { cleaned.removeFirst() }
        guard cleaned.count == 6, let val = UInt32(cleaned, radix: 16) else { return nil }
        return Color(hex: val)
    }
}

public enum WasteIcons {
    public static func sfSymbol(for categoryId: String) -> String {
        switch categoryId {
        case "RM": return "trash.fill"
        case "BIO": return "leaf.fill"
        case "P": return "doc.text.fill"
        case "PLASTIC": return "bag.fill"
        case "CH": return "tree.fill"
        case "WSZ": return "arrow.3.trianglepath"
        default: return "trash.fill"
        }
    }
}

public struct CategoryIconBadge: View {
    public let categoryId: String
    public let colorHex: String?
    public var boxSize: CGFloat = 38
    public var iconSize: CGFloat = 18

    @Environment(\.colorScheme) private var colorScheme

    public init(categoryId: String, colorHex: String?, boxSize: CGFloat = 38, iconSize: CGFloat = 18) {
        self.categoryId = categoryId
        self.colorHex = colorHex
        self.boxSize = boxSize
        self.iconSize = iconSize
    }

    public var body: some View {
        let palette = GablPalette.forScheme(colorScheme)
        let accent = palette.categoryAccent(hex: colorHex, categoryId: categoryId)
        let bgOpacity = palette.isDark ? 0.20 : 0.14

        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(accent.opacity(bgOpacity))
                .frame(width: boxSize, height: boxSize)
            Image(systemName: WasteIcons.sfSymbol(for: categoryId))
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(accent)
        }
    }
}

public struct LanguageMenuButton: View {
    public let strings: AppStrings
    public let onSelectLanguage: (AppLanguage) -> Void

    @Environment(\.colorScheme) private var colorScheme

    public init(strings: AppStrings, onSelectLanguage: @escaping (AppLanguage) -> Void) {
        self.strings = strings
        self.onSelectLanguage = onSelectLanguage
    }

    public var body: some View {
        let palette = GablPalette.forScheme(colorScheme)

        Menu {
            ForEach(AppLanguage.selectableLanguages, id: \.rawValue) { lang in
                let isCurrent = lang.resolveLanguageCode() == strings.langCode
                Button {
                    onSelectLanguage(lang)
                } label: {
                    if isCurrent {
                        Label(strings.languageDisplayName(lang), systemImage: "checkmark")
                    } else {
                        Text(strings.languageDisplayName(lang))
                    }
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "globe")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(palette.onSurfaceVariant)
                Text(strings.langCode.uppercased())
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.onSurface)
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(palette.onSurfaceVariant)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(palette.outline, lineWidth: 1)
            )
        }
    }
}

/// Wrapping FlowLayout for chips and calendar legends.
public struct FlowLayout: Layout {
    public var horizontalSpacing: CGFloat
    public var verticalSpacing: CGFloat

    public init(horizontalSpacing: CGFloat = 8, verticalSpacing: CGFloat = 8) {
        self.horizontalSpacing = horizontalSpacing
        self.verticalSpacing = verticalSpacing
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > maxWidth {
                currentX = 0
                currentY += rowHeight + verticalSpacing
                rowHeight = 0
            }
            usedWidth = max(usedWidth, currentX + size.width)
            rowHeight = max(rowHeight, size.height)
            currentX += size.width + horizontalSpacing
        }

        return CGSize(width: min(maxWidth, usedWidth), height: currentY + rowHeight)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > bounds.minX && currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += rowHeight + verticalSpacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(size)
            )
            rowHeight = max(rowHeight, size.height)
            currentX += size.width + horizontalSpacing
        }
    }
}
