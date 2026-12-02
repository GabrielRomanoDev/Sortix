import Foundation

/// One entry of the group list: a group this device organizes or takes part in (section 11.2).
///
/// It carries this device's token in the group: never log it (BR-55).
struct Membership: Equatable, Sendable {
    enum Role: Equatable, Sendable {
        case organizer
        case participant
    }

    let groupID: GroupID
    let role: Role
    let groupName: String
    let eventDate: CalendarDate?
    let participantCount: Int
    let participantToken: AccessToken
    /// Only on the organizer's entry.
    let recoveryToken: RecoveryToken?
    /// When the entry was created. Estimated locally until the server confirms it.
    let joinedAt: Date?
    let expiresAt: Date
}
