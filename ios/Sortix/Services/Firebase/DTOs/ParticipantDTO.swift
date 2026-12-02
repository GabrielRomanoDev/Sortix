import FirebaseFirestore
import Foundation

/// `groups/{groupId}/participants/{participantId}` (section 11.2).
struct ParticipantDTO: Codable {
    let name: String
    let normalizedName: String
    let isOrganizer: Bool
    let token: String
    /// In list order, so a retried creation writes the same array (BR-26).
    let forbiddenGiverIds: [String]
    let creatorUid: String
    /// Written as an explicit `null` at creation; the rules require it.
    @ExplicitNull var linkSharedAt: Date? = nil
    @ExplicitNull var revealedAt: Date? = nil
    let expiresAt: Date
}
