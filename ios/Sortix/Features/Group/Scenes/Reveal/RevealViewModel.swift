import Foundation

/// Drives the reveal (flow 4.7): records the first reveal and shows who the person drew with that
/// person's suggestions.
///
/// The result lives only in this screen's state: it is never logged or stored (P3, BR-55).
@MainActor
final class RevealViewModel {
    enum Navigation {
        /// A suggestion's link, opened in Safari.
        case openLink(URL)
        /// An email to support about an offensive suggestion (BR-62).
        case reportWish(WishReport)
        /// The system's App Store rating prompt, asked once per device (BR-64).
        case requestAppReview
    }

    var onStateChange: ((RevealState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state = RevealState()
    /// The reveal or a refresh. Tests await it.
    private(set) var loadingTask: Task<Void, Never>?

    private let token: AccessToken
    /// Known once the reveal loads, for content reports.
    private var groupID: GroupID?
    private let accessService: any AccessServiceProtocol
    private let crashReporter: any CrashReporterProtocol
    private let settingsStore: any LocalSettingsStoreProtocol
    private let locale: Locale

    init(
        token: AccessToken,
        accessService: any AccessServiceProtocol,
        crashReporter: any CrashReporterProtocol,
        settingsStore: any LocalSettingsStoreProtocol,
        locale: Locale
    ) {
        self.token = token
        self.accessService = accessService
        self.crashReporter = crashReporter
        self.settingsStore = settingsStore
        self.locale = locale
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

    /// Reads the suggestions again. The first reveal does not change (flow 4.7, step 5).
    func didPullToRefresh() {
        load(isRefresh: true)
    }

    func didTapLink(of wishID: WishID) {
        guard let link = state.wishes.first(where: { $0.id == wishID })?.link else { return }
        onNavigation?(.openLink(link))
    }

    func didTapReport(of wishID: WishID) {
        guard let groupID, let wish = state.wishes.first(where: { $0.id == wishID }) else { return }
        let report = WishReport(groupID: groupID, memberName: state.receiverName, wishDescription: wish.description)
        onNavigation?(.reportWish(report))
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
        loadingTask = Task { [weak self, accessService, token] in
            do {
                let result = try await accessService.reveal(token: token)
                self?.didLoad(result)
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleError(ServiceError(error), isRefresh: isRefresh)
            }
        }
    }

    private func didLoad(_ result: RevealResult) {
        state.phase = .loaded
        state.isRefreshing = false
        groupID = result.groupID
        state.receiverName = result.receiverName
        state.giftValue = GiftValueRange(rules: result.rules, locale: locale)
        state.wishes = result.wishes.map(WishItem.init)
        updateState(state)
        requestAppReviewIfNeeded()
    }

    /// Asks only once per device, right after the person sees who they drew (BR-64). The flag is
    /// saved before asking because the system may decide not to show the prompt, and the app cannot
    /// tell whether it did.
    private func requestAppReviewIfNeeded() {
        guard !settingsStore.hasRequestedAppReview else { return }
        settingsStore.hasRequestedAppReview = true
        onNavigation?(.requestAppReview)
    }

    private func handleError(_ error: ServiceError, isRefresh: Bool) {
        state.isRefreshing = false
        switch error {
        case .invalidToken, .linkNotFound:
            state.phase = .invalidLink
        case .organizerLinkBlocked:
            state.phase = .organizerBlocked
        default:
            if error != .network {
                crashReporter.recordNonFatal(error, context: [
                    "operation": ServiceOperation.reveal.rawValue,
                    "reason": error.reason.rawValue,
                    "screen": "reveal"
                ])
            }
            // A failed refresh keeps what is on screen.
            if !isRefresh || state.phase != .loaded {
                state.phase = .failed(error)
            }
        }
        updateState(state)
    }

    private func updateState(_ newState: RevealState) {
        state = newState
        onStateChange?(newState)
    }
}
