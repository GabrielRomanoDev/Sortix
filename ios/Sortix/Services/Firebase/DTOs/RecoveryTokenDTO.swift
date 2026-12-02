import FirebaseFirestore
import Foundation

/// `recoveryTokens/{token}` (section 11.2).
struct RecoveryTokenDTO: Codable {
    let groupId: String
    let groupName: String
    /// `YYYY-MM-DD`, or an explicit `null` without a date.
    @ExplicitNull var eventDate: String? = nil
    let participantCount: Int
    let organizerUid: String
    let organizerToken: String
    let creatorUid: String
    let expiresAt: Date
}
