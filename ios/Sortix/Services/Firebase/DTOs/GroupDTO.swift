import FirebaseFirestore
import Foundation

/// `groups/{groupId}` (section 11.2).
struct GroupDTO: Codable {
    static let currentSchemaVersion = 1

    var schemaVersion = GroupDTO.currentSchemaVersion
    let name: String
    let creatorUid: String
    let organizerUid: String
    let recoveryToken: String
    let rules: GroupRulesDTO
    let participantCount: Int
    /// Written as the server time; the rules require it.
    @ServerTimestamp var createdAt: Date? = nil
    let expiresAt: Date
}
