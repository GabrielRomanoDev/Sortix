import FirebaseFirestore
import Foundation

/// `tokens/{token}`, the participant's link document (section 11.2). It copies what the access
/// screen shows, so opening a link is a single read.
struct TokenDTO: Codable {
    /// A copy of each participant's ID and name, so the link shows everyone's suggestions (BR-57).
    struct Member: Codable {
        let id: String
        let name: String
    }

    let groupId: String
    let participantId: String
    let participantName: String
    let isOrganizer: Bool
    let groupName: String
    let rules: GroupRulesDTO
    let participantCount: Int
    /// Written as an explicit `null` at creation; the rules require it.
    @ExplicitNull var revealedAt: Date? = nil
    @ExplicitNull var wishesUpdatedAt: Date? = nil
    let creatorUid: String
    let expiresAt: Date
    /// Missing on links created before the list existed.
    var members: [Member]? = nil
}
