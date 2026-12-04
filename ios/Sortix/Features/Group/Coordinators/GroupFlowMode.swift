/// How the group flow starts (section 6.2).
enum GroupFlowMode: Equatable {
    /// The organizer's status screen, right after the draw.
    case organizer(GroupID)
    /// The access screen of a personal link, from the list or from a link. The organizer's own
    /// link opens it too, with a button that leads to the status screen.
    case participant(AccessToken)
    /// The organizer's recovery link: confirms, recovers and then opens the status (flow 4.10).
    case recovery(RecoveryToken)
}
