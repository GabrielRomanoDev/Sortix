/// Everything the member suggestions screen shows (section 5.10a).
struct MemberWishesState: Equatable {
    enum Phase: Equatable {
        case loading
        case loaded
        case failed(ServiceError)
    }

    var phase: Phase = .loading
    var memberName = ""
    var wishes: [WishItem] = []
    /// Pull to refresh is running; the content stays on screen.
    var isRefreshing = false
}
