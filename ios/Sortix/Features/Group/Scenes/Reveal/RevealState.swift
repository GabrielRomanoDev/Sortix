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

    var phase: Phase = .loading
    var receiverName = ""
    /// Shown next to the suggestions title. `nil` when the group has no gift value.
    var giftValue: GiftValueRange?
    var wishes: [WishItem] = []
    /// Pull to refresh is running; the content stays on screen.
    var isRefreshing = false
}
