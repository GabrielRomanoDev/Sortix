/// A group that now exists on the server, built from the request that created it (section 13.3.1).
struct CreatedGroup: Equatable, Sendable {
    let groupID: GroupID
    let tokensByParticipant: [ParticipantID: AccessToken]
    let recoveryToken: RecoveryToken
}
