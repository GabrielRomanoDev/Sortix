/// Small preferences kept only on this device.
@MainActor
protocol LocalSettingsStoreProtocol: AnyObject {
    /// Pre-fills the organizer field in the next group creation.
    var lastOrganizerName: String? { get set }
    /// Whether the person confirmed the popup that teaches how to add restrictions.
    var hasSeenRestrictionsTip: Bool { get set }
    /// The organizer's own text for sending links, with the share message tokens. `nil` uses the
    /// default text.
    var shareMessageTemplate: String? { get set }
    /// Whether the app already asked for an App Store rating after a reveal (BR-64).
    var hasRequestedAppReview: Bool { get set }
    /// Whether the organizer already opened the recovery link explanation of the group (BR-46).
    func hasSeenRecoveryLink(for groupID: GroupID) -> Bool
    func markRecoveryLinkSeen(for groupID: GroupID)
    /// The WhatsApp number of a participant picked from the address book, such as "5511987654321".
    /// It stays on this device only (BR-60).
    func whatsAppNumber(for participantID: ParticipantID) -> String?
    func saveWhatsAppNumbers(_ numbers: [ParticipantID: String])
    func removeWhatsAppNumbers(for participantIDs: [ParticipantID])
}
