/// How the group flow starts (section 6.2).
enum GroupFlowMode: Equatable {
    /// The organizer's status screen.
    case organizer(GroupID)
    /// The access screen of a personal link, from the list or from a link.
    case participant(AccessToken)
    /// The organizer's recovery link: confirms, recovers and then opens the status (flow 4.10).
    case recovery(RecoveryToken)
}
