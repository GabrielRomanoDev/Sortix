import Foundation

/// Drives the person's own suggestions (flow 4.8): loads them, opens the form to add or edit and
/// removes after confirmation. The form saves on its own and reports back through `didSaveWish`.
@MainActor
final class MyWishesViewModel {
    enum Navigation {
        case addWish
        case editWish(Wish)
        /// A suggestion's link, opened in Safari.
        case openLink(URL)
        /// The terms of use, which people accept by adding suggestions (guideline 1.2).
        case openTerms
    }

    /// What VoiceOver announces after a change (section 5.9).
    enum Announcement: Equatable {
        case saved
        case removed
    }

    var onStateChange: ((MyWishesState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?
    var onAnnouncement: ((Announcement) -> Void)?

    private(set) var state = MyWishesState()
    /// The list loading. Tests await it.
    private(set) var loadingTask: Task<Void, Never>?
    /// The removal in progress. Tests await it.
    private(set) var removalTask: Task<Void, Never>?

    private let token: AccessToken
    private let wishService: any WishServiceProtocol
    private let crashReporter: any CrashReporterProtocol
    /// The models behind `state.wishes`, kept for editing.
    private var wishes: [Wish] = []

    /// - Parameter giftValue: The group's gift value, shown so the person suggests gifts within it.
    init(
        token: AccessToken,
        giftValue: GiftValueRange?,
        wishService: any WishServiceProtocol,
        crashReporter: any CrashReporterProtocol
    ) {
        self.token = token
        self.wishService = wishService
        self.crashReporter = crashReporter
        state.giftValue = giftValue
    }

    deinit {
        loadingTask?.cancel()
        removalTask?.cancel()
    }

    func viewDidLoad() {
        load(showsLoading: true)
    }

    // MARK: - Actions

    func didTapRetry() {
        load(showsLoading: true)
    }

    func didTapAdd() {
        guard state.phase == .loaded, !state.isLimitReached else { return }
        onNavigation?(.addWish)
    }

    /// Tapping a card or choosing "Editar".
    func didTapEdit(_ wishID: WishID) {
        guard let wish = wishes.first(where: { $0.id == wishID }) else { return }
        onNavigation?(.editWish(wish))
    }

    func didTapLink(of wishID: WishID) {
        guard let link = wishes.first(where: { $0.id == wishID })?.link else { return }
        onNavigation?(.openLink(link))
    }

    func didTapTerms() {
        onNavigation?(.openTerms)
    }

    /// The description shown in the remove confirmation.
    func description(of wishID: WishID) -> String? {
        wishes.first { $0.id == wishID }?.description
    }

    func didConfirmRemove(_ wishID: WishID) {
        removalTask?.cancel()
        removalTask = Task { [weak self, wishService, token] in
            do {
                try await wishService.removeWish(wishID, token: token)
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

    // MARK: - Form results

    /// The form saved a suggestion: it shows at once, without reading the list again.
    func didSaveWish(_ wish: Wish) {
        if let index = wishes.firstIndex(where: { $0.id == wish.id }) {
            wishes[index] = wish
        } else {
            wishes.append(wish)
        }
        wishes.sort { $0.createdAt < $1.createdAt }
        state.wishes = wishes.map(WishItem.init)
        updateState(state)
        onAnnouncement?(.saved)
    }

    /// The list changed elsewhere, such as another tab adding or removing a suggestion
    /// (`WISH_LIMIT_REACHED`, `WISH_NOT_FOUND`): read it again.
    func didChangeElsewhere() {
        load(showsLoading: false)
    }

    // MARK: - Loading

    private func load(showsLoading: Bool) {
        loadingTask?.cancel()
        if showsLoading {
            state.phase = .loading
            updateState(state)
        }
        loadingTask = Task { [weak self, wishService, token] in
            do {
                let wishes = try await wishService.myWishes(token: token)
                self?.didLoad(wishes)
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleLoadError(ServiceError(error))
            }
        }
    }

    private func didLoad(_ wishes: [Wish]) {
        self.wishes = wishes
        state.phase = .loaded
        state.wishes = wishes.map(WishItem.init)
        updateState(state)
    }

    private func didRemove(_ wishID: WishID) {
        wishes.removeAll { $0.id == wishID }
        state.wishes = wishes.map(WishItem.init)
        updateState(state)
        onAnnouncement?(.removed)
    }

    // MARK: - Errors

    private func handleLoadError(_ error: ServiceError) {
        if let phase = linkPhase(for: error) {
            state.phase = phase
        } else {
            report(error, operation: .loadWishes)
            // A silent reload that fails keeps what is on screen.
            if state.phase != .loaded {
                state.phase = .failed(error)
            }
        }
        updateState(state)
    }

    private func handleRemovalError(_ error: ServiceError) {
        if let phase = linkPhase(for: error) {
            state.phase = phase
        } else {
            report(error, operation: .changeWish)
            state.removalError = error
        }
        updateState(state)
    }

    /// Link errors replace the whole screen.
    private func linkPhase(for error: ServiceError) -> MyWishesState.Phase? {
        switch error {
        case .invalidToken, .linkNotFound: .invalidLink
        case .organizerLinkBlocked: .organizerBlocked
        default: nil
        }
    }

    private func report(_ error: ServiceError, operation: ServiceOperation) {
        guard error != .network else { return }
        crashReporter.recordNonFatal(error, context: [
            "operation": operation.rawValue,
            "reason": error.reason.rawValue,
            "screen": "myWishes"
        ])
    }

    private func updateState(_ newState: MyWishesState) {
        state = newState
        onStateChange?(newState)
    }
}
