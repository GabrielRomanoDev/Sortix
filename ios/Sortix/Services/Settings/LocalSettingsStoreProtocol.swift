/// Small preferences kept only on this device.
@MainActor
protocol LocalSettingsStoreProtocol: AnyObject {
    /// Pre-fills the organizer field in the next group creation.
    var lastOrganizerName: String? { get set }
    /// Whether the person confirmed the popup that teaches how to add restrictions.
    var hasSeenRestrictionsTip: Bool { get set }
    /// Whether the organizer already opened the recovery link explanation of the group (BR-46).
    func hasSeenRecoveryLink(for groupID: GroupID) -> Bool
    func markRecoveryLinkSeen(for groupID: GroupID)
}
