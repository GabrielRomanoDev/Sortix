import Foundation

/// Everything needed to write a new group (section 13.3.1), built by the review screen right after
/// the draw.
///
/// It is kept in memory while the screen is open, so a retry after a network failure writes the
/// same IDs, tokens and draw and never creates a second group (BR-26). It holds the draw result
/// and every token: never log it (BR-55).
struct CreateGroupRequest: Equatable, Sendable {
    struct Participant: Equatable, Sendable {
        let id: ParticipantID
        /// Without leading and trailing spaces.
        let name: String
        let isOrganizer: Bool
        let token: AccessToken
        /// Who cannot draw this participant (BR-14).
        let forbiddenGiverIDs: Set<ParticipantID>
    }

    let groupID: GroupID
    /// Without leading and trailing spaces.
    let name: String
    /// Texts without leading and trailing spaces; empty texts become `nil`.
    let rules: GroupRules
    /// In list order, with the organizer first.
    let participants: [Participant]
    let assignment: Assignment
    let recoveryToken: RecoveryToken
    let expiresAt: Date

    /// The organizer's own participant. The review only builds requests with one.
    var organizer: Participant? {
        participants.first(where: \.isOrganizer)
    }

    /// The draw input this request was drawn from, used to check the draw before writing it.
    var drawInput: DrawInput {
        let forbiddenGivers = Dictionary(uniqueKeysWithValues: participants.map { ($0.id, $0.forbiddenGiverIDs) })
        return DrawInput(participantIDs: participants.map(\.id), forbiddenGivers: forbiddenGivers)
    }
}
