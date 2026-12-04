/// What a recovery link opens, read before asking for confirmation (section 13.3.9).
struct RecoveryPreview: Equatable, Sendable {
    let groupID: GroupID
    let groupName: String
    let eventDate: CalendarDate?
    /// This device already administers the group, so there is nothing to recover (edge case 40).
    let isAlreadyOrganizer: Bool
}
