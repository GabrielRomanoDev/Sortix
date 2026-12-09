/// Everything the review screen shows (section 5.5).
struct DrawReviewState: Equatable {
    /// A filled-in rule of the summary card. The ViewController picks the label from the kind.
    struct RuleItem: Equatable {
        enum Kind: Equatable {
            case minGiftValue
            case maxGiftValue
            case eventDate
            case location
        }

        let kind: Kind
        /// Already formatted with the screen's locale, such as "R$ 100,00" or "20/12/2026".
        let value: String
    }

    enum Feasibility: Equatable {
        case checking
        case possible
        case impossible(DrawProblem)
    }

    var groupName = ""
    var ruleItems: [RuleItem] = []
    var notes: String?
    var participantCount = 0
    /// Each "X cannot draw Y" counts once.
    var restrictionCount = 0
    /// With exactly 3 people, knowing your own result reveals the whole draw (BR-24).
    var showsThreeParticipantsWarning = false
    var feasibility: Feasibility = .checking
    /// The draw and the writes are running: the screen is locked.
    var isDrawing = false
    /// Shown as an alert until the person closes it.
    var error: ServiceError?

    var isDrawEnabled: Bool {
        feasibility == .possible && !isDrawing
    }
}
