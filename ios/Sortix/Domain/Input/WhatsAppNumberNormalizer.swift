import Foundation

/// Turns a phone number from the address book into the digits `wa.me` expects: country code,
/// area code and number, without "+" or punctuation (BR-60).
enum WhatsAppNumberNormalizer {
    /// International numbers have at most 15 digits (E.164); the shortest real ones have 8.
    private static let validLengths = 8...15
    private static let brazilCallingCode = "55"

    /// - Parameters:
    ///   - phoneNumber: As typed in the address book, such as "(11) 98765-4321" or "+55 11 98765-4321".
    ///   - region: The device region, such as "BR". A number without a country code is understood
    ///     only in Brazil, the region the app is made for.
    /// - Returns: Digits such as "5511987654321", or `nil` when the number cannot be understood.
    static func normalize(_ phoneNumber: String, region: String?) -> String? {
        let trimmed = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        var digits = String(trimmed.filter { $0.isASCII && $0.isNumber })
        if trimmed.hasPrefix("+") {
            return validated(digits)
        }
        if digits.hasPrefix("00") {
            return validated(String(digits.dropFirst(2)))
        }
        guard region == "BR" else { return nil }
        digits = String(digits.drop { $0 == "0" })
        switch digits.count {
        case 10, 11:
            return brazilCallingCode + digits
        case 12, 13 where digits.hasPrefix(brazilCallingCode):
            return digits
        case 12, 13:
            // Dialed with a carrier code, such as "0 21 11 98765-4321".
            return brazilCallingCode + digits.dropFirst(2)
        default:
            return nil
        }
    }

    private static func validated(_ digits: String) -> String? {
        validLengths.contains(digits.count) ? digits : nil
    }
}
