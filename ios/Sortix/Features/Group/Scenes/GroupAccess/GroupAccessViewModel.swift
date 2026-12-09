import Foundation

/// Drives the access screen of a personal link (flow 4.5): whose link it is, the rules and the way
/// to the reveal. Opening the link never counts as a reveal (BR-33).
@MainActor
final class GroupAccessViewModel {
    enum Navigation {
        /// The reveal screen.
        case reveal(AccessToken)
        /// The owner's own suggestions, with the group's gift value as a guide.
        case myWishes(AccessToken, giftValue: GiftValueRange?)
        /// The other participants, each opening their suggestions (BR-57). The organizer can also
        /// remove suggestions there (BR-63).
        case groupMembers([GroupAccess.Member], groupID: GroupID, isOrganizer: Bool, giftValue: GiftValueRange?)
        /// The status screen, where the organizer sends the links again (section 5.6).
        case groupStatus(GroupID)
    }

    var onStateChange: ((GroupAccessState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state = GroupAccessState()
    /// Opening the link. Tests await it.
    private(set) var loadingTask: Task<Void, Never>?

    private let token: AccessToken
    /// Known once the link is open.
    private var groupID: GroupID?
    /// Known once the link is open. The suggestion screens show it, since the access screen does not.
    private var giftValue: GiftValueRange?
    private let accessService: any AccessServiceProtocol
    private let wishService: any WishServiceProtocol
    private let crashReporter: any CrashReporterProtocol
    private let calendar: Calendar
    private let locale: Locale

    init(
        token: AccessToken,
        accessService: any AccessServiceProtocol,
        wishService: any WishServiceProtocol,
        crashReporter: any CrashReporterProtocol,
        calendar: Calendar,
        locale: Locale
    ) {
        self.token = token
        self.accessService = accessService
        self.wishService = wishService
        self.crashReporter = crashReporter
        self.calendar = calendar
        self.locale = locale
    }

    deinit {
        loadingTask?.cancel()
    }

    func viewDidLoad() {
        load(showsLoading: true)
    }

    // MARK: - Actions

    func didTapRetry() {
        load(showsLoading: true)
    }

    /// Back from the reveal: reads the link again so "Revelado pela primeira vez" shows (flow 4.7,
    /// step 6). The content stays on screen meanwhile.
    func didReturnToScreen() {
        guard state.phase == .loaded else { return }
        load(showsLoading: false)
    }

    func didTapReveal() {
        guard state.phase == .loaded else { return }
        onNavigation?(.reveal(token))
    }

    func didTapMyWishes() {
        guard state.phase == .loaded else { return }
        onNavigation?(.myWishes(token, giftValue: giftValue))
    }

    func didTapMembers() {
        guard state.phase == .loaded, let groupID, !state.members.isEmpty else { return }
        let navigation = Navigation.groupMembers(
            state.members,
            groupID: groupID,
            isOrganizer: state.isOrganizer,
            giftValue: giftValue
        )
        onNavigation?(navigation)
    }

    /// The send button in the bar, only on the organizer's own link.
    func didTapGroupStatus() {
        guard state.phase == .loaded, state.isOrganizer, let groupID else { return }
        onNavigation?(.groupStatus(groupID))
    }

    // MARK: - Loading

    private func load(showsLoading: Bool) {
        loadingTask?.cancel()
        if showsLoading {
            state.phase = .loading
            updateState(state)
        }
        loadingTask = Task { [weak self, accessService, wishService, token] in
            do {
                let access = try await accessService.groupAccess(token: token)
                // The count only fills the progress bar, so its failure never blocks the screen.
                let count = try? await wishService.myWishes(token: token).count
                guard !Task.isCancelled else { return }
                self?.didLoad(access, myWishCount: count)
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleError(ServiceError(error))
            }
        }
    }

    private func didLoad(_ access: GroupAccess, myWishCount: Int?) {
        groupID = access.groupID
        giftValue = GiftValueRange(rules: access.rules, locale: locale)
        state.phase = .loaded
        state.groupName = access.groupName
        state.ownerName = access.participantName
        state.isOrganizer = access.isOrganizer
        state.location = access.rules.location
        state.eventDate = access.rules.eventDate.flatMap(formattedEventDate(_:))
        state.notes = access.rules.notes
        state.firstReveal = access.revealedAt.map(firstReveal(at:))
        state.members = access.members
            .filter { $0.id != access.participantID }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        state.myWishCount = myWishCount
        updateState(state)
    }

    /// Abbreviated, as in the group card of the mockups: "20 de dez. de 2026".
    private func formattedEventDate(_ eventDate: CalendarDate) -> String? {
        guard let date = eventDate.date(in: calendar) else { return nil }
        let style = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, calendar: calendar,
                                     timeZone: calendar.timeZone)
        return date.formatted(style)
    }

    private func handleError(_ error: ServiceError) {
        switch error {
        case .invalidToken, .linkNotFound:
            state.phase = .invalidLink
        case .organizerLinkBlocked:
            state.phase = .organizerBlocked
        case .network:
            state.phase = .failed(error)
        default:
            crashReporter.recordNonFatal(error, context: [
                "operation": ServiceOperation.openLink.rawValue,
                "reason": error.reason.rawValue,
                "screen": "groupAccess"
            ])
            state.phase = .failed(error)
        }
        updateState(state)
    }

    private func firstReveal(at date: Date) -> GroupAccessState.FirstReveal {
        let dateStyle = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .day()
            .month(.wide)
        let timeStyle = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .hour()
            .minute()
        return GroupAccessState.FirstReveal(date: date.formatted(dateStyle), time: date.formatted(timeStyle))
    }

    private func updateState(_ newState: GroupAccessState) {
        state = newState
        onStateChange?(newState)
    }
}
