import Foundation

/// Creates the secrets of the personal links (BR-27) and of the recovery link (BR-45): 32 random
/// bytes in base64url without padding, which gives 43 characters.
///
/// The app passes `SystemRandomNumberGenerator`, which on Apple platforms is cryptographically
/// secure. Tests pass a seeded generator.
enum AccessTokenGenerator {
    static let byteCount = 32
    /// 32 bytes in base64url without padding.
    static let tokenLength = 43

    /// Whether `token` has the shape of a generated token: 43 base64url characters. Checked before
    /// any request, so a mistyped link never reaches the server (flow 4.5).
    static func isWellFormed(_ token: String) -> Bool {
        token.count == tokenLength && token.unicodeScalars.allSatisfy { scalar in
            ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar) || ("0"..."9").contains(scalar)
                || scalar == "-" || scalar == "_"
        }
    }

    static func makeToken(using generator: inout some RandomNumberGenerator) -> String {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(byteCount)
        while bytes.count < byteCount {
            let value = generator.next()
            for shift in stride(from: 0, to: 64, by: 8) where bytes.count < byteCount {
                bytes.append(UInt8(truncatingIfNeeded: value >> UInt64(shift)))
            }
        }
        return base64URLEncoded(bytes)
    }

    private static func base64URLEncoded(_ bytes: [UInt8]) -> String {
        Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
