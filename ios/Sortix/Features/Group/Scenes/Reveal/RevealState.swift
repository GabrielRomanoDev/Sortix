/// Everything the reveal screen shows (section 5.8). It holds the draw result: never log it.
struct RevealState: Equatable {
    enum Phase: Equatable {
        case loading
        case loaded
        /// Deleted or expired group (BR-52).
        case invalidLink
        /// The organizer's device opened someone else's link (edge case 24).
        case organizerBlocked
        case failed(ServiceError)
    }

    /// The short rules line below the name, such as "Até R$ 100,00 · troca em 20/12".
    enum RulesSummary: Equatable {
        case maxValue(String)
        case eventDate(String)
        case both(maxValue: String, eventDate: String)
    }

    var phase: Phase = .loading
    var receiverName = ""
    var rulesSummary: RulesSummary?
    var wishes: [WishItem] = []
    /// Pull to refresh is running; the content stays on screen.
    var isRefreshing = false
}
