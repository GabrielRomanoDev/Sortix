/// A Universal Link the app knows how to open (section 14.2).
///
/// Holds tokens: never log it (BR-55).
enum DeepLink: Equatable, Sendable {
    /// `/g/<token>`: a participant's personal link (flow 4.5).
    case participantAccess(AccessToken)
    /// `/r/<token>`: the organizer's recovery link (flow 4.10).
    case organizerRecovery(RecoveryToken)
    /// `/g/` or `/r/` with a malformed token. Shown as an invalid link without any request.
    case invalid
}
