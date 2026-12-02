import Foundation

/// `assignments/{token}`, the draw result for one giver (section 11.2). Never log it (BR-55).
struct AssignmentDTO: Codable {
    let groupId: String
    let isOrganizer: Bool
    let receiverId: String
    let receiverName: String
    let creatorUid: String
    let expiresAt: Date
}
