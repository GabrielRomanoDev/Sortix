/// How the group flow starts (section 6.2).
///
/// The recovery mode joins with its stage.
enum GroupFlowMode: Equatable {
    /// The organizer's status screen.
    case organizer(GroupID)
    /// The access screen of a personal link, from the list or from a link.
    case participant(AccessToken)
}
