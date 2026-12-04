/// One participant row, ready to display. Tokens stay in the ViewModel.
struct GroupStatusItem: Equatable {
    enum Status: Equatable {
        /// The organizer's own row, with "Meu sorteio" instead of a send button (BR-31).
        case organizer
        case notShared
        case shared
        /// Shown instead of "shared" once the person revealed. The row no longer offers a send.
        case revealed
    }

    let id: ParticipantID
    let name: String
    let status: Status
    /// Position in the list, used to pick the avatar colors.
    let colorIndex: Int
    /// Whether the link can go straight to the person's WhatsApp (BR-60).
    var hasWhatsApp = false
}
