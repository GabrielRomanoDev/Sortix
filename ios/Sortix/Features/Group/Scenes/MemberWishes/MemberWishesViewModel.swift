import Foundation

/// Drives the read-only list of someone else's suggestions, opened from the other participants' list
/// (BR-57). Anyone with a link of the group can see them, so a helper can buy a gift for someone
/// who cannot do it alone.
@MainActor
final class MemberWishesViewModel {
    enum Navigation {
        /// A suggestion's link, opened in Safari.
        case openLink(URL)
    }

    var onStateChange: ((MemberWishesState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state = MemberWishesState()
    /// The first load or a refresh. Tests await it.
    private(set) var loadingTask: Task<Void, Never>?

    private let member: GroupAccess.Member
    private let groupID: GroupID
    private let wishService: any WishServiceProtocol
    private let crashReporter: any CrashReporterProtocol

    init(
        member: GroupAccess.Member,
        groupID: GroupID,
        wishService: any WishServiceProtocol,
        crashReporter: any CrashReporterProtocol
    ) {
        self.member = member
        self.groupID = groupID
        self.wishService = wishService
        self.crashReporter = crashReporter
        state.memberName = member.name
    }

    deinit {
        loadingTask?.cancel()
    }

    func viewDidLoad() {
        load(isRefresh: false)
    }

    // MARK: - Actions

    func didTapRetry() {
        load(isRefresh: false)
    }

    func didPullToRefresh() {
        load(isRefresh: true)
    }

    func didTapLink(of wishID: WishID) {
        guard let link = state.wishes.first(where: { $0.id == wishID })?.link else { return }
        onNavigation?(.openLink(link))
    }

    // MARK: - Loading

    private func load(isRefresh: Bool) {
        loadingTask?.cancel()
        if isRefresh {
            state.isRefreshing = true
        } else {
            state.phase = .loading
        }
        updateState(state)
        loadingTask = Task { [weak self, wishService, member, groupID] in
            do {
                let wishes = try await wishService.memberWishes(of: member.id, in: groupID)
                self?.didLoad(wishes)
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleError(ServiceError(error), isRefresh: isRefresh)
            }
        }
    }

    private func didLoad(_ wishes: [Wish]) {
        state.phase = .loaded
        state.isRefreshing = false
        state.wishes = wishes.map(WishItem.init)
        updateState(state)
    }

    private func handleError(_ error: ServiceError, isRefresh: Bool) {
        state.isRefreshing = false
        if error != .network {
            crashReporter.recordNonFatal(error, context: [
                "operation": ServiceOperation.loadWishes.rawValue,
                "reason": error.reason.rawValue,
                "screen": "memberWishes"
            ])
        }
        // A failed refresh keeps what is on screen.
        if !isRefresh || state.phase != .loaded {
            state.phase = .failed(error)
        }
        updateState(state)
    }

    private func updateState(_ newState: MemberWishesState) {
        state = newState
        onStateChange?(newState)
    }
}
