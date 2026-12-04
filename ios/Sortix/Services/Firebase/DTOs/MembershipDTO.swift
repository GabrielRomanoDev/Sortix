import FirebaseFirestore
import Foundation

/// `users/{uid}/memberships/{groupId}`, one entry of the group list (section 11.2).
struct MembershipDTO: Codable {
    enum Role: String, Codable {
        case organizer
        case participant
    }

    let groupId: String
    let role: Role
    let groupName: String
    /// `YYYY-MM-DD`, or an explicit `null` without a date.
    @ExplicitNull var eventDate: String? = nil
    let participantCount: Int
    let participantToken: String
    /// Only on the organizer's entry; left out otherwise.
    let recoveryToken: String?
    @ServerTimestamp var joinedAt: Date? = nil
    let expiresAt: Date
}
