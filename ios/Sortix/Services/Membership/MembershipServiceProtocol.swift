/// Reads and cleans this device's group list (`users/{uid}/memberships`).
protocol MembershipServiceProtocol: Sendable {
    /// Every membership of the user, again on each change. Cancelling the consumer stops listening.
    func observeMemberships(of userID: UserID) -> AsyncThrowingStream<[Membership], any Error>
    func removeMembership(groupID: GroupID, of userID: UserID) async throws
}
