import Foundation

/// Builds the personal links the organizer sends (BR-27, section 14.2).
///
/// Links contain tokens: never log them (BR-55).
struct LinkBuilder: Sendable {
    /// The website domain, such as `sortixamigosecreto.com.br`.
    let domain: String

    /// `https://<domain>/g/<token>`, opened by the app or by the website (flows 4.5 and 4.6).
    func participantLink(for token: AccessToken) -> URL {
        guard let url = URL(string: "https://\(domain)/g/\(token.rawValue)") else {
            preconditionFailure("Tokens are base64url, so the link is always a valid URL.")
        }
        return url
    }

    /// `https://<domain>/r/<token>`, the organizer's recovery link (BR-45, flow 4.10).
    func recoveryLink(for token: RecoveryToken) -> URL {
        guard let url = URL(string: "https://\(domain)/r/\(token.rawValue)") else {
            preconditionFailure("Tokens are base64url, so the link is always a valid URL.")
        }
        return url
    }
}
