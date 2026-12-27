import Foundation

public struct SearchableAddress: Identifiable, Equatable, Sendable {
    public let municipalityId: String
    public let municipalityName: String
    public let addressId: String
    public let label: String
    public let locality: String
    public let street: String?
    public let segment: String?
    public let aliases: [String]

    internal let normalizedPrimary: String
    internal let normalizedFolded: String
    internal let normalizedMunicipality: String
    internal let normalizedFullText: String

    public var id: String { uniqueKey }

    public var uniqueKey: String {
        "\(municipalityId):\(addressId)"
    }

    public func subtitle(regionFallback: String = "Bezirk Bruck an der Leitha") -> String {
        if locality != municipalityName && locality != label {
            return "\(locality) · \(municipalityName)"
        } else if municipalityName != label {
            return municipalityName
        } else {
            return regionFallback
        }
    }
}

public enum AddressSearchEngine {

    public static func buildIndex(calendarsByMunicipality: [String: [GablCalendar]]) -> [SearchableAddress] {
        var results: [SearchableAddress] = []

        for (_, calendars) in calendarsByMunicipality {
            guard let latestCalendar = calendars.max(by: { $0.year < $1.year }) else { continue }
            var seenIds = Set<String>()

            for calendar in calendars.sorted(by: { $0.year > $1.year }) {
                for entry in calendar.addresses {
                    if seenIds.insert(entry.id).inserted {
                        results.append(
                            toSearchable(
                                municipalityId: latestCalendar.municipalityId,
                                municipalityName: latestCalendar.municipality,
                                entry: entry
                            )
                        )
                    }
                }
            }
        }

        return results.sorted { lhs, rhs in
            let mCmp = lhs.municipalityName.localizedCaseInsensitiveCompare(rhs.municipalityName)
            if mCmp != .orderedSame { return mCmp == .orderedAscending }
            return lhs.label.localizedCaseInsensitiveCompare(rhs.label) == .orderedAscending
        }
    }

    public static func search(
        index: [SearchableAddress],
        query: String,
        limit: Int = 80
    ) -> [SearchableAddress] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return []
        }

        let normExpanded = normalizeExpanded(trimmed)
        let normAscii = normalizeAsciiFolded(trimmed)
        let tokensExpanded = normExpanded.split(separator: " ").map(String.init).filter { !$0.isEmpty }
        let tokensAscii = normAscii.split(separator: " ").map(String.init).filter { !$0.isEmpty }

        if tokensExpanded.isEmpty { return [] }

        var scored: [(Int, SearchableAddress)] = []

        for item in index {
            let matchesExpanded = tokensExpanded.allSatisfy { item.normalizedFullText.contains($0) }
            let matchesAscii = tokensAscii.allSatisfy { item.normalizedFolded.contains($0) }

            if !matchesExpanded && !matchesAscii { continue }

            let score: Int
            if item.normalizedPrimary == normExpanded || item.normalizedFolded.hasPrefix("\(normAscii) ") {
                score = 0
            } else if item.normalizedPrimary.hasPrefix(normExpanded) {
                score = 1
            } else if item.normalizedMunicipality.hasPrefix(normExpanded) {
                score = 2
            } else if item.normalizedPrimary.contains(normExpanded) {
                score = 3
            } else {
                score = 4
            }
            scored.append((score, item))
        }

        scored.sort { a, b in
            if a.0 != b.0 { return a.0 < b.0 }
            let lCmp = a.1.label.localizedCaseInsensitiveCompare(b.1.label)
            if lCmp != .orderedSame { return lCmp == .orderedAscending }
            return a.1.municipalityName.localizedCaseInsensitiveCompare(b.1.municipalityName) == .orderedAscending
        }

        return Array(scored.prefix(limit).map(\.1))
    }

    private static func toSearchable(
        municipalityId: String,
        municipalityName: String,
        entry: AddressEntry
    ) -> SearchableAddress {
        var parts: [String] = [entry.label]
        if let street = entry.street { parts.append(street) }
        if let segment = entry.segment { parts.append(segment) }
        parts.append(entry.locality)
        parts.append(municipalityName)
        parts.append(contentsOf: entry.aliases)
        let combined = parts.joined(separator: " ")

        return SearchableAddress(
            municipalityId: municipalityId,
            municipalityName: municipalityName,
            addressId: entry.id,
            label: entry.label,
            locality: entry.locality,
            street: entry.street,
            segment: entry.segment,
            aliases: entry.aliases,
            normalizedPrimary: normalizeExpanded(entry.label),
            normalizedFolded: normalizeAsciiFolded(combined),
            normalizedMunicipality: normalizeExpanded(municipalityName),
            normalizedFullText: normalizeExpanded(combined)
        )
    }

    internal static func normalizeExpanded(_ input: String) -> String {
        let lower = input.lowercased()
            .replacingOccurrences(of: "ä", with: "ae")
            .replacingOccurrences(of: "ö", with: "oe")
            .replacingOccurrences(of: "ü", with: "ue")
            .replacingOccurrences(of: "ß", with: "ss")
        return stripDiacriticsAndPunctuation(lower)
    }

    internal static func normalizeAsciiFolded(_ input: String) -> String {
        let lower = input.lowercased()
            .replacingOccurrences(of: "ß", with: "ss")
        return stripDiacriticsAndPunctuation(lower)
    }

    private static func stripDiacriticsAndPunctuation(_ input: String) -> String {
        let folded = input.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        let scalars = folded.unicodeScalars.map { scalar -> Character in
            if CharacterSet.alphanumerics.contains(scalar) && scalar.isASCII {
                return Character(scalar)
            }
            return " "
        }
        return String(scalars)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}
