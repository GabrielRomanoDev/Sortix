import Foundation

/// Drives the read-only list of someone else's suggestions, opened from the other participants' list
/// (BR-57). Anyone with a link of the group can see them, so a helper can buy a gift for someone
/// who cannot do it alone. Any suggestion can be reported, and the organizer can remove one that is
/// offensive (BR-62, BR-63).
@MainActor
final class MemberWishesViewModel {
    enum Navigation {
        /// A suggestion's link, opened in Safari.
        case openLink(URL)
        /// An email to support about an offensive suggestion (BR-62).
        case reportWish(WishReport)
    }

    var onStateChange: ((MemberWishesState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?
    /// A suggestion was removed, for the VoiceOver announcement.
    var onWishRemoved: (() -> Void)?

    private(set) var state = MemberWishesState()
    /// The first load or a refresh. Tests await it.
    private(set) var loadingTask: Task<Void, Never>?
    /// The organizer's removal. Tests await it.
    private(set) var removalTask: Task<Void, Never>?

    private let member: GroupAccess.Member
    private let groupID: GroupID
    private let wishService: any WishServiceProtocol
    private let crashReporter: any CrashReporterProtocol

    /// - Parameters:
    ///   - isOrganizer: The link owner organizes the group, so they can remove suggestions.
    ///   - giftValue: The group's gift value, shown next to the suggestions.
    init(
        member: GroupAccess.Member,
        groupID: GroupID,
        isOrganizer: Bool,
        giftValue: GiftValueRange?,
        wishService: any WishServiceProtocol,
        crashReporter: any CrashReporterProtocol
    ) {
        self.member = member
        self.groupID = groupID
        self.wishService = wishService
        self.crashReporter = crashReporter
        state.memberName = member.name
        state.canRemoveWishes = isOrganizer
        state.giftValue = giftValue
    }

    deinit {
        loadingTask?.cancel()
        removalTask?.cancel()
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

    func didTapReport(of wishID: WishID) {
        guard let wish = state.wishes.first(where: { $0.id == wishID }) else { return }
        let report = WishReport(groupID: groupID, memberName: member.name, wishDescription: wish.description)
        onNavigation?(.reportWish(report))
    }

    /// Called after the confirmation alert.
    func didConfirmRemoval(of wishID: WishID) {
        guard state.canRemoveWishes else { return }
        removalTask?.cancel()
        removalTask = Task { [weak self, wishService, member, groupID] in
            do {
                try await wishService.removeMemberWish(wishID, of: member.id, in: groupID)
                self?.didRemove(wishID)
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleRemovalError(ServiceError(error))
            }
        }
    }

    func didDismissRemovalError() {
        state.removalError = nil
        updateState(state)
    }

    /// The description shown in the removal confirmation.
    func description(of wishID: WishID) -> String? {
        state.wishes.first { $0.id == wishID }?.description
    }

    // MARK: - Removal

    private func didRemove(_ wishID: WishID) {
        state.wishes.removeAll { $0.id == wishID }
        updateState(state)
        onWishRemoved?()
    }

    private func handleRemovalError(_ error: ServiceError) {
        if error != .network {
            crashReporter.recordNonFatal(error, context: [
                "operation": ServiceOperation.moderateWish.rawValue,
                "reason": error.reason.rawValue,
                "screen": "memberWishes"
            ])
        }
        state.removalError = error
        updateState(state)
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
