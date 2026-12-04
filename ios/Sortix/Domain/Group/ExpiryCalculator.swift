import Foundation

/// When a group and every document copied from it expire (BR-51).
///
/// The result has whole seconds, so a retried creation writes exactly the same `expiresAt` and the
/// security rules accept it as an identical rewrite (BR-26).
enum ExpiryCalculator {
    static let daysAfterEvent = 60
    static let daysWithoutEvent = 120

    /// - Returns: The event date + 60 days at 00:00 UTC or, without a date, `now` + 120 days.
    static func expiresAt(eventDate: CalendarDate?, now: Date) -> Date {
        if let eventDate, let expiry = midnightUTC(of: eventDate, plusDays: daysAfterEvent) {
            return expiry
        }
        let seconds = now.timeIntervalSince1970 + TimeInterval(daysWithoutEvent * 24 * 60 * 60)
        return Date(timeIntervalSince1970: seconds.rounded(.down))
    }

    private static func midnightUTC(of date: CalendarDate, plusDays days: Int) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let components = DateComponents(year: date.year, month: date.month, day: date.day)
        guard let midnight = calendar.date(from: components) else { return nil }
        return calendar.date(byAdding: .day, value: days, to: midnight)
    }
}
