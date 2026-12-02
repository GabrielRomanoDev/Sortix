/// Everything the organizer's status screen shows (section 5.6).
struct GroupStatusState: Equatable {
    enum Phase: Equatable {
        case loading
        case loaded
        /// Another device recovered the group (flow 4.10).
        case lostAccess
        case failed(ServiceError)
    }

    /// A filled-in rule, shown by the info button. The ViewController picks the label from the kind.
    struct RuleItem: Equatable {
        enum Kind: Equatable {
            case maxGiftValue
            case eventDate
            case location
        }

        let kind: Kind
        /// Already formatted with the screen's locale, such as "R$ 100,00" or "24/12/2026".
        let value: String
    }

    var phase: Phase = .loading
    var groupName = ""
    var ruleItems: [RuleItem] = []
    var notes: String?
    /// The organizer first, then the others in alphabetical order.
    var participants: [GroupStatusItem] = []
    /// Shown as an alert until the person closes it (flow 4.4).
    var showsStatusUpdateError = false
    /// The group is being deleted: the screen is locked (flow 4.11).
    var isDeleting = false
    /// Shown as an alert with "Tentar novamente" until the person closes it (flow 4.11).
    var deletionError: ServiceError?

    /// Links already sent. The organizer is left out: their link needs no sending.
    var sentCount: Int {
        participants.filter { $0.status == .shared || $0.status == .revealed }.count
    }

    /// Everyone who receives a link, which is everyone but the organizer.
    var recipientCount: Int {
        participants.filter { $0.status != .organizer }.count
    }
}
