import Foundation

/// A group as its organizer sees it on the status screen (section 13.3.7).
///
/// It carries every participant's token, so the organizer can send the links, and the recovery
/// token: never log it (BR-55).
/// It never carries the draw result (P3).
struct OrganizerGroup: Equatable, Sendable {
    struct Participant: Equatable, Sendable {
        let id: ParticipantID
        let name: String
        let isOrganizer: Bool
        let token: AccessToken
        /// The last completed send, or `nil` while the link was never sent (BR-30).
        let linkSharedAt: Date?
        /// The first reveal, or `nil` while the person has not revealed (BR-34).
        let revealedAt: Date?
    }

    let id: GroupID
    let name: String
    let rules: GroupRules
    let participants: [Participant]
    /// Needed to delete the recovery link along with the group (section 13.3.8).
    let recoveryToken: RecoveryToken
}

extension OrganizerGroup {
    /// The same group with a new participant list, as each update of the listener arrives.
    func replacingParticipants(with participants: [Participant]) -> OrganizerGroup {
        OrganizerGroup(id: id, name: name, rules: rules, participants: participants, recoveryToken: recoveryToken)
    }
}
