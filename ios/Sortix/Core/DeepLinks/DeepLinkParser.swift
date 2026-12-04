import Foundation

/// Turns a Universal Link into a `DeepLink` (section 14.6). Pure logic, so it is fully tested.
struct DeepLinkParser: Sendable {
    /// The website domain, such as `sortixamigosecreto.com.br`.
    let host: String

    /// Returns nil for URLs that do not belong to the app, so they are ignored.
    ///
    /// Only HTTPS links on `host` (case-insensitive) count. A trailing slash, the query and the
    /// fragment are ignored.
    func parse(_ url: URL) -> DeepLink? {
        guard url.scheme?.lowercased() == "https", url.host()?.lowercased() == host.lowercased() else {
            return nil
        }
        let segments = url.pathComponents.filter { $0 != "/" }
        guard let route = segments.first, route == "g" || route == "r" else { return nil }
        guard segments.count == 2, AccessTokenGenerator.isWellFormed(segments[1]) else { return .invalid }

        let token = segments[1]
        return route == "g"
            ? .participantAccess(AccessToken(rawValue: token))
            : .organizerRecovery(RecoveryToken(rawValue: token))
    }
}
