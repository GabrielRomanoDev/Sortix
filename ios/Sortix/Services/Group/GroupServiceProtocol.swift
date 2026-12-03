/// Writes and reads the organizer's groups.
protocol GroupServiceProtocol: Sendable {
    /// Writes the group, checking the draw first (BR-23). Calling it again with the same request
    /// after a failure is safe (BR-26).
    func createGroup(_ request: CreateGroupRequest) async throws -> CreatedGroup

    /// The group and its participants, again on each change. Fails with `.notOrganizer` when this
    /// device lost the group (flow 4.10) and `.groupNotFound` when it was deleted or expired.
    /// Cancelling the consumer stops listening.
    func observeGroup(_ groupID: GroupID) -> AsyncThrowingStream<OrganizerGroup, any Error>

    /// Records that the organizer completed sending a participant's link (BR-30).
    func markLinkShared(groupID: GroupID, participantID: ParticipantID) async throws

    /// Deletes the group and everything it owns, including this device's membership (BR-50).
    /// Calling it again after a failure is safe.
    func deleteGroup(_ group: OrganizerGroup) async throws

    /// Reads the recovery link to confirm with the group name (section 13.3.9). Fails with
    /// `.invalidToken`, `.linkNotFound` or `.network`.
    func previewRecovery(token: RecoveryToken) async throws -> RecoveryPreview

    /// Makes this device the organizer and removes the previous device's entry (BR-47, section
    /// 13.3.10). Does nothing when this device already is the organizer.
    func claimGroup(token: RecoveryToken) async throws -> GroupID
}
