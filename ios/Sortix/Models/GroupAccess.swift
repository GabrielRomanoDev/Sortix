import Foundation

/// What a personal link opens: whose link it is and the group's public data (section 13.3.2).
/// It never carries the draw result.
struct GroupAccess: Equatable, Sendable {
    /// Someone in the group, listed so anyone with a link can see everyone's suggestions (BR-57).
    struct Member: Equatable, Sendable {
        let id: ParticipantID
        let name: String
    }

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
    /// Everyone in the group, the owner included. Empty for groups created before the list existed.
    var members: [Member] = []
}
