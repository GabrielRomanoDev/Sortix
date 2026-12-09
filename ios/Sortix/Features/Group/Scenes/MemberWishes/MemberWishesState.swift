/// Everything the member suggestions screen shows (section 5.10a).
struct MemberWishesState: Equatable {
    enum Phase: Equatable {
        case loading
        case loaded
        case failed(ServiceError)
    }

    var phase: Phase = .loading
    var memberName = ""
    /// `nil` when the group has no gift value.
    var giftValue: GiftValueRange?
    var wishes: [WishItem] = []
    /// Only the organizer can remove someone else's suggestion (BR-63).
    var canRemoveWishes = false
    /// A removal that failed, shown in an alert until dismissed.
    var removalError: ServiceError?
    /// Pull to refresh is running; the content stays on screen.
    var isRefreshing = false
}
