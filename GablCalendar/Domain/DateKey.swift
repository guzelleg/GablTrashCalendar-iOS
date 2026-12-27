import Foundation

public struct LocalDate: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public static let viennaTimeZone = TimeZone(identifier: "Europe/Vienna")!

    public static var viennaCalendar: Calendar {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = viennaTimeZone
        cal.firstWeekday = 2 // Monday
        return cal
    }

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public static func parse(_ isoString: String) -> LocalDate? {
        let parts = isoString.split(separator: "-")
        guard parts.count == 3,
              let y = Int(parts[0]),
              let m = Int(parts[1]),
              let d = Int(parts[2]),
              (1...12).contains(m),
              (1...31).contains(d) else {
            return nil
        }
        return LocalDate(year: y, month: m, day: d)
    }

    public static func todayInVienna(now: Date = Date()) -> LocalDate {
        let comps = viennaCalendar.dateComponents([.year, .month, .day], from: now)
        return LocalDate(
            year: comps.year ?? 2026,
            month: comps.month ?? 1,
            day: comps.day ?? 1
        )
    }

    public var yearMonth: YearMonth {
        YearMonth(year: year, month: month)
    }

    public var description: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public func toDateInVienna(hour: Int = 12, minute: Int = 0) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        comps.timeZone = Self.viennaTimeZone
        return Self.viennaCalendar.date(from: comps) ?? Date()
    }

    public func plusDays(_ days: Int) -> LocalDate {
        let base = toDateInVienna(hour: 12, minute: 0)
        guard let shifted = Self.viennaCalendar.date(byAdding: .day, value: days, to: base) else {
            return self
        }
        let comps = Self.viennaCalendar.dateComponents([.year, .month, .day], from: shifted)
        return LocalDate(
            year: comps.year ?? year,
            month: comps.month ?? month,
            day: comps.day ?? day
        )
    }

    /// ISO weekday: 1 = Monday ... 7 = Sunday
    public var isoDayOfWeek: Int {
        let date = toDateInVienna(hour: 12, minute: 0)
        let weekday = Self.viennaCalendar.component(.weekday, from: date) // 1 = Sun, 2 = Mon ... 7 = Sat
        return weekday == 1 ? 7 : (weekday - 1)
    }

    public static func < (lhs: LocalDate, rhs: LocalDate) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }
}

public struct YearMonth: Hashable, Comparable, Codable, Sendable {
    public let year: Int
    public let month: Int

    public init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    public func atDay(_ day: Int) -> LocalDate {
        LocalDate(year: year, month: month, day: day)
    }

    public var lengthOfMonth: Int {
        let first = LocalDate(year: year, month: month, day: 1).toDateInVienna()
        return LocalDate.viennaCalendar.range(of: .day, in: .month, for: first)?.count ?? 30
    }

    public func plusMonths(_ delta: Int) -> YearMonth {
        let total = (year * 12 + (month - 1)) + delta
        let newYear = total / 12
        let newMonth = (total % 12) + 1
        return YearMonth(year: newYear, month: newMonth)
    }

    public static func < (lhs: YearMonth, rhs: YearMonth) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        return lhs.month < rhs.month
    }
}
