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
    private let calendar: Calendar
    private let locale: Locale

    init(
        token: AccessToken,
        accessService: any AccessServiceProtocol,
        crashReporter: any CrashReporterProtocol,
        calendar: Calendar,
        locale: Locale
    ) {
        self.token = token
        self.accessService = accessService
        self.crashReporter = crashReporter
        self.calendar = calendar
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
        state.rulesSummary = rulesSummary(for: result.rules)
        state.wishes = result.wishes.map(WishItem.init)
        updateState(state)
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

    // MARK: - Content

    private func rulesSummary(for rules: GroupRules) -> RevealState.RulesSummary? {
        let maxValue = rules.maxGiftValue.map { value in
            value.amount.formatted(.currency(code: value.currencyCode).locale(locale))
        }
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .day(.twoDigits)
            .month(.twoDigits)
        let eventDate = rules.eventDate?.date(in: calendar)?.formatted(style)
        switch (maxValue, eventDate) {
        case let (maxValue?, eventDate?):
            return .both(maxValue: maxValue, eventDate: eventDate)
        case let (maxValue?, nil):
            return .maxValue(maxValue)
        case let (nil, eventDate?):
            return .eventDate(eventDate)
        case (nil, nil):
            return nil
        }
    }

    private func updateState(_ newState: RevealState) {
        state = newState
        onStateChange?(newState)
    }
}
