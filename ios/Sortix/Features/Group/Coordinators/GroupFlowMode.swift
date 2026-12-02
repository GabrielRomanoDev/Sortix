/// How the group flow starts (section 6.2).
///
/// Only the organizer mode exists for now. The participant mode (access screen, with the token) and
/// the recovery mode join with their stages.
enum GroupFlowMode: Equatable {
    /// The organizer's status screen.
    case organizer(GroupID)
}
