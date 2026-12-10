/// Everything the access screen shows (section 5.7).
struct GroupAccessState: Equatable {
    enum Phase: Equatable {
        case loading
        case loaded
        /// Mistyped link, or a deleted or expired group (BR-52).
        case invalidLink
        /// The organizer's device opened someone else's link (edge case 24).
        case organizerBlocked
        case failed(ServiceError)
    }

    /// When the owner first revealed, formatted with the screen's locale.
    struct FirstReveal: Equatable {
        /// Such as "12 de dezembro".
        let date: String
        /// Such as "20:14".
        let time: String
    }

    var phase: Phase = .loading
    var groupName = ""
    var ownerName = ""
    /// The link belongs to the group's organizer, who gets the button to the status screen.
    var isOrganizer = false
    /// `nil` when the organizer left it empty.
    var location: String?
    /// Formatted with the screen's locale, such as "20 de dez. de 2026". `nil` when not set.
    var eventDate: String?
    /// `nil` when the group has neither a minimum nor a maximum. Also passed on to the other
    /// participants' suggestions.
    var giftValue: GiftValueRange?
    var notes: String?
    /// `nil` while the owner has not revealed.
    var firstReveal: FirstReveal?
    /// Everyone else in the group, by name, each opening their suggestions (BR-57).
    var members: [GroupAccess.Member] = []
    /// How many suggestions the owner added, out of `FieldLimits.maxWishes`. `nil` while unknown,
    /// or when that read failed: the card then shows the empty-list text, which is never wrong
    /// about what to do next.
    var myWishCount: Int?
}
