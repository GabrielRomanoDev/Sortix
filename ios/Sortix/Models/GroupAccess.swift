import Foundation

/// What a personal link opens: whose link it is and the group's public data (section 13.3.2).
/// It never carries the draw result.
struct GroupAccess: Equatable, Sendable {
    let groupID: GroupID
    let participantID: ParticipantID
    let groupName: String
    let rules: GroupRules
    /// The link owner, shown so someone else does not reveal by mistake (BR-32).
    let participantName: String
    let isOrganizer: Bool
    let participantCount: Int
    /// The first reveal, or `nil` while the owner has not revealed (BR-34).
    let revealedAt: Date?
}
