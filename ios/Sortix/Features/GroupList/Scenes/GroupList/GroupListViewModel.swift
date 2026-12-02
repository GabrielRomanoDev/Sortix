import Foundation

/// Drives the group list, the first screen of the app (flows 4.1 and 4.9).
///
/// It signs in anonymously and then follows the user's memberships live, so a group shows up right
/// after a draw and disappears after a deletion or an expiration.
@MainActor
final class GroupListViewModel {
    enum Navigation {
        case createGroup
        case openWebPage(WebPage)
        /// The organizer's status screen.
        case openOrganizedGroup(GroupID)
        /// The access screen, with the token saved in the membership.
        case openJoinedGroup(AccessToken)
    }

    var onStateChange: ((GroupListState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state: GroupListState = .loading
    /// The sign-in followed by the live list. It runs until cancelled; tests await it with a mock
    /// stream that ends.
    private(set) var loadingTask: Task<Void, Never>?
    /// Deletes expired memberships in the background (section 11.3).
    private(set) var removalTask: Task<Void, Never>?

    /// Shown in the "About" menu, such as "1.0".
    let appVersion: String

    private let authService: any AuthServiceProtocol
    private let membershipService: any MembershipServiceProtocol
    private let crashReporter: any CrashReporterProtocol
    private let calendar: Calendar
    private let locale: Locale
    private let now: () -> Date
    /// The memberships on screen, used to open the selected group.
    private var membershipsByGroupID: [GroupID: Membership] = [:]

    /// - Parameters:
    ///   - now: Reads the clock, so tests can fix it. The list lives for the whole session, so expiration
    ///     is checked again on every update.
    init(
        authService: any AuthServiceProtocol,
        membershipService: any MembershipServiceProtocol,
        crashReporter: any CrashReporterProtocol,
        calendar: Calendar,
        locale: Locale,
        appVersion: String,
        now: @escaping () -> Date
    ) {
        self.authService = authService
        self.membershipService = membershipService
        self.crashReporter = crashReporter
        self.calendar = calendar
        self.locale = locale
        self.appVersion = appVersion
        self.now = now
    }

    deinit {
        loadingTask?.cancel()
        removalTask?.cancel()
    }

    func viewDidLoad() {
        loadGroups(showsLoading: true)
    }

    func didTapRetry() {
        loadGroups(showsLoading: true)
    }

    /// Starts listening again; the list on screen stays until the new answer arrives.
    func didPullToRefresh() {
        loadGroups(showsLoading: false)
    }

    func didTapCreateGroup() {
        onNavigation?(.createGroup)
    }

    func didSelectGroup(_ groupID: GroupID) {
        guard let membership = membershipsByGroupID[groupID] else { return }
        switch membership.role {
        case .organizer:
            onNavigation?(.openOrganizedGroup(groupID))
        case .participant:
            onNavigation?(.openJoinedGroup(membership.participantToken))
        }
    }

    func didTapPrivacyPolicy() {
        onNavigation?(.openWebPage(.privacy))
    }

    func didTapSupport() {
        onNavigation?(.openWebPage(.support))
    }

    // MARK: - Loading

    private func loadGroups(showsLoading: Bool) {
        loadingTask?.cancel()
        if showsLoading {
            updateState(.loading)
        }
        // `self` is captured weakly inside the loop, so the endless listener never keeps the screen alive.
        loadingTask = Task { [weak self, authService, membershipService] in
            var operation = ServiceOperation.signIn
            do {
                let userID = try await authService.ensureSignedIn()
                operation = .observeMemberships
                for try await memberships in membershipService.observeMemberships(of: userID) {
                    self?.didReceive(memberships, userID: userID)
                }
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleError(ServiceError(error), operation: operation)
            }
        }
    }

    private func didReceive(_ memberships: [Membership], userID: UserID) {
        let currentDate = now()
        let current = memberships.filter { $0.expiresAt > currentDate }
        removeExpired(memberships.filter { $0.expiresAt <= currentDate }, userID: userID)
        membershipsByGroupID = Dictionary(current.map { ($0.groupID, $0) }) { first, _ in first }

        let organized = sorted(current.filter { $0.role == .organizer }).map(makeItem(for:))
        let participating = sorted(current.filter { $0.role == .participant }).map(makeItem(for:))
        if organized.isEmpty && participating.isEmpty {
            updateState(.empty)
        } else {
            updateState(.loaded(organized: organized, participating: participating))
        }
    }

    /// Expired groups are treated as gone (BR-51) and their entries are deleted. A failure is left
    /// to the daily cleanup job.
    private func removeExpired(_ expired: [Membership], userID: UserID) {
        guard !expired.isEmpty, removalTask == nil else { return }
        removalTask = Task { [weak self, membershipService] in
            for membership in expired {
                try? await membershipService.removeMembership(groupID: membership.groupID, of: userID)
            }
            self?.removalTask = nil
        }
    }

    private func handleError(_ error: ServiceError, operation: ServiceOperation) {
        // No internet is expected; anything else is reported (flow 4.1).
        if error != .network {
            crashReporter.recordNonFatal(error, context: [
                "operation": operation.rawValue,
                "reason": error.reason.rawValue,
                "screen": "groupList"
            ])
        }
        updateState(.failed(error))
    }

    // MARK: - Items

    /// By event date, groups without a date last, then the most recent first (flow 4.9).
    private func sorted(_ memberships: [Membership]) -> [Membership] {
        memberships.sorted { first, second in
            switch (first.eventDate, second.eventDate) {
            case let (firstDate?, secondDate?) where firstDate != secondDate:
                return firstDate < secondDate
            case (.some, .none):
                return true
            case (.none, .some):
                return false
            default:
                return (first.joinedAt ?? .distantFuture) > (second.joinedAt ?? .distantFuture)
            }
        }
    }

    private func makeItem(for membership: Membership) -> GroupListItem {
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .day()
            .month(.wide)
        return GroupListItem(
            groupID: membership.groupID,
            name: membership.groupName,
            formattedDate: membership.eventDate?.date(in: calendar)?.formatted(style),
            participantCount: membership.participantCount
        )
    }

    private func updateState(_ newState: GroupListState) {
        state = newState
        onStateChange?(newState)
    }
}
