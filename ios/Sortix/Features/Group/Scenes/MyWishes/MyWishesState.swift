/// Everything the suggestions screen shows (section 5.9). Suggestions are personal: never log them.
struct MyWishesState: Equatable {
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
    var wishes: [WishItem] = []
    /// `nil` when the group has no gift value.
    var giftValue: GiftValueRange?
    /// A removal that failed, shown as an alert until it is dismissed.
    var removalError: ServiceError?

    /// With 5 suggestions the add button gives way to the limit message (BR-38).
    var isLimitReached: Bool {
        wishes.count >= FieldLimits.maxWishes
    }
}
