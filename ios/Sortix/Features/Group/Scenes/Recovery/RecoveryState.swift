/// What the recovery step shows while it reads the link and moves the group (flow 4.10).
struct RecoveryState: Equatable {
    enum Phase: Equatable {
        case loading
        /// The "Recuperar grupo?" alert, with the group name.
        case confirming(groupName: String)
        /// The link was opened on the device that already administers the group (edge case 40).
        case alreadyOrganizer
        /// The claim batch is being written.
        case claiming
        /// Mistyped, deleted or expired link.
        case invalidLink
        case failed(ServiceError)
    }

    var phase: Phase = .loading
}
