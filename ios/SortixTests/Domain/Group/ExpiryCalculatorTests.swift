import Foundation
import Testing
@testable import Sortix

struct ExpiryCalculatorTests {
    private let now = Date(timeIntervalSince1970: 1_795_000_000.75)

    @Test func eventDatePlus60DaysAtMidnightUTC() throws {
        let expiry = ExpiryCalculator.expiresAt(eventDate: CalendarDate(year: 2026, month: 12, day: 24), now: now)

        // The example of section 11.2: event on 2026-12-24, expiration on 2027-02-22 at 00:00 UTC.
        let expected = try #require(ISO8601DateFormatter().date(from: "2027-02-22T00:00:00Z"))
        #expect(expiry == expected)
    }

    @Test func withoutDateExpires120DaysAfterNowInWholeSeconds() {
        let expiry = ExpiryCalculator.expiresAt(eventDate: nil, now: now)

        let expected = Date(timeIntervalSince1970: 1_795_000_000 + 120 * 24 * 60 * 60)
        #expect(expiry == expected)
    }
}
