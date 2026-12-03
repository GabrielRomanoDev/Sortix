import Foundation

/// Drives the organizer's status screen: follows the participants live and sends their links
/// (flow 4.4).
///
/// It knows each participant's token, to build the links, but never who drew whom (P3).
@MainActor
final class GroupStatusViewModel {
    enum Navigation {
        /// Presents the share sheet with the text. `onCompleted` runs only when sharing completes.
        case shareLink(message: String, onCompleted: @MainActor () -> Void)
        /// Opens a WhatsApp chat with the person and the message typed. `onOpened` runs only when
        /// WhatsApp (or the `wa.me` page) opens (BR-60).
        case openWhatsApp(URL, onOpened: @MainActor () -> Void)
        /// The organizer's own access screen, with their token.
        case openMyDraw(AccessToken)
        /// Back to the group list.
        case close
        /// The editor of the text sent with each link.
        case editShareMessage
    }

    var onStateChange: ((GroupStatusState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state = GroupStatusState()
    /// The live group. It runs until cancelled; tests await it with a mock stream that ends.
    private(set) var observationTask: Task<Void, Never>?
    /// Records each completed send, by participant. Tests await them.
    private(set) var markTasks: [ParticipantID: Task<Void, Never>] = [:]
    /// The deletion. Tests await it.
    private(set) var deletionTask: Task<Void, Never>?

    private let groupID: GroupID
    private let groupService: any GroupServiceProtocol
    private let linkBuilder: LinkBuilder
    private let crashReporter: any CrashReporterProtocol
    private let settingsStore: any LocalSettingsStoreProtocol
    private let calendar: Calendar
    private let locale: Locale
    /// The group on screen, used to build the links.
    private var group: OrganizerGroup?
    /// Sends completed on this device that the listener has not shown yet, so the row changes
    /// right away (flow 4.4, step 4).
    private var pendingSharedIDs: Set<ParticipantID> = []

    init(
        groupID: GroupID,
        groupService: any GroupServiceProtocol,
        linkBuilder: LinkBuilder,
        crashReporter: any CrashReporterProtocol,
        settingsStore: any LocalSettingsStoreProtocol,
        calendar: Calendar,
        locale: Locale
    ) {
        self.groupID = groupID
        self.groupService = groupService
        self.linkBuilder = linkBuilder
        self.crashReporter = crashReporter
        self.settingsStore = settingsStore
        self.calendar = calendar
        self.locale = locale
    }

    deinit {
        observationTask?.cancel()
        markTasks.values.forEach { $0.cancel() }
        deletionTask?.cancel()
    }

    func viewDidLoad() {
        state.highlightsRecoveryLink = !settingsStore.hasSeenRecoveryLink(for: groupID)
        startObserving()
    }

    // MARK: - Actions

    func didTapRetry() {
        startObserving()
    }

    func didTapBackToList() {
        onNavigation?(.close)
    }

    func didTapMyDraw() {
        guard let organizer = group?.participants.first(where: \.isOrganizer) else { return }
        onNavigation?(.openMyDraw(organizer.token))
    }

    /// "Enviar" or "Reenviar", or "Outros apps" when the person also has WhatsApp.
    func didTapShare(_ participantID: ParticipantID) {
        guard let message = shareMessage(for: participantID) else { return }
        onNavigation?(.shareLink(message: message, onCompleted: { [weak self] in
            self?.didCompleteShare(of: participantID)
        }))
    }

    /// "WhatsApp" in the send options. Opening the chat counts as sent, like a completed share
    /// sheet (BR-30, BR-60).
    func didTapShareOnWhatsApp(_ participantID: ParticipantID) {
        guard
            let number = settingsStore.whatsAppNumber(for: participantID),
            let message = shareMessage(for: participantID),
            let url = WhatsAppLinkBuilder.chatLink(number: number, message: message)
        else {
            didTapShare(participantID)
            return
        }
        onNavigation?(.openWhatsApp(url, onOpened: { [weak self] in
            self?.didCompleteShare(of: participantID)
        }))
    }

    /// "Mensagem de envio" in the group options menu.
    func didTapEditShareMessage() {
        onNavigation?(.editShareMessage)
    }

    /// The key button: from now on it keeps the regular color (BR-46).
    func didTapRecoveryLink() {
        settingsStore.markRecoveryLinkSeen(for: groupID)
        state.highlightsRecoveryLink = false
        updateState(state)
    }

    /// "Guardar link" in the recovery link explanation, opened by the key button (BR-46).
    func didTapSaveRecoveryLink() {
        guard let group else { return }
        let message = ShareMessageBuilder.recoveryMessage(
            groupName: group.name,
            link: linkBuilder.recoveryLink(for: group.recoveryToken),
            locale: locale
        )
        onNavigation?(.shareLink(message: message, onCompleted: {}))
    }

    /// "OK" in the alert about a send that could not be recorded.
    func didDismissError() {
        state.showsStatusUpdateError = false
        updateState(state)
    }

    /// "Excluir" in the confirmation alert, and "Tentar novamente" after a failure.
    func didConfirmDelete() {
        guard let group, !state.isDeleting else { return }
        // The listeners would report each deleted document and then the group going away; the
        // screen closes instead.
        observationTask?.cancel()
        state.isDeleting = true
        state.deletionError = nil
        updateState(state)
        deletionTask = Task { [weak self, groupService, settingsStore] in
            do {
                try await groupService.deleteGroup(group)
                settingsStore.removeWhatsAppNumbers(for: group.participants.map(\.id))
                self?.onNavigation?(.close)
            } catch {
                self?.didFailToDelete(ServiceError(error))
            }
        }
    }

    /// "Cancelar" in the deletion error alert. The group is followed again from the server.
    func didDismissDeletionError() {
        state.deletionError = nil
        updateState(state)
        startObserving()
    }

    // MARK: - Deleting

    private func didFailToDelete(_ error: ServiceError) {
        state.isDeleting = false
        switch error {
        case .groupNotFound:
            onNavigation?(.close)
            return
        case .notOrganizer:
            state.phase = .lostAccess
        case .network:
            state.deletionError = error
        default:
            crashReporter.recordNonFatal(error, context: [
                "operation": ServiceOperation.deleteGroup.rawValue,
                "reason": error.reason.rawValue,
                "screen": "groupStatus"
            ])
            state.deletionError = error
        }
        updateState(state)
    }

    // MARK: - Observing

    private func startObserving() {
        observationTask?.cancel()
        state.phase = .loading
        updateState(state)
        // `self` is captured weakly inside the loop, so the endless listener never keeps the screen alive.
        observationTask = Task { [weak self, groupService, groupID] in
            do {
                for try await group in groupService.observeGroup(groupID) {
                    self?.didReceive(group)
                }
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleError(ServiceError(error))
            }
        }
    }

    private func didReceive(_ group: OrganizerGroup) {
        self.group = group
        pendingSharedIDs.subtract(group.participants.filter { $0.linkSharedAt != nil }.map(\.id))
        state.phase = .loaded
        state.groupName = group.name
        state.ruleItems = GroupRuleItem.items(for: group.rules, locale: locale, calendar: calendar)
        state.notes = group.rules.notes
        state.participants = makeItems(for: group)
        updateState(state)
    }

    private func handleError(_ error: ServiceError) {
        if error == .notOrganizer {
            state.phase = .lostAccess
        } else {
            // No internet and a deleted or expired group are expected; anything else is reported.
            if error != .network && error != .groupNotFound {
                crashReporter.recordNonFatal(error, context: [
                    "operation": ServiceOperation.observeGroup.rawValue,
                    "reason": error.reason.rawValue,
                    "screen": "groupStatus"
                ])
            }
            state.phase = .failed(error)
        }
        updateState(state)
    }

    // MARK: - Sending

    private func shareMessage(for participantID: ParticipantID) -> String? {
        guard
            let group,
            let participant = group.participants.first(where: { $0.id == participantID }),
            !participant.isOrganizer
        else { return nil }
        return ShareMessageBuilder.participantMessage(
            name: participant.name,
            groupName: group.name,
            link: linkBuilder.participantLink(for: participant.token),
            template: settingsStore.shareMessageTemplate,
            locale: locale
        )
    }

    /// Shows the row as sent right away and records it. The server is tried twice; if both fail,
    /// the row goes back to its previous status and the person is told (flow 4.4).
    private func didCompleteShare(of participantID: ParticipantID) {
        pendingSharedIDs.insert(participantID)
        refreshParticipants()
        markTasks[participantID] = Task { [weak self, groupService, groupID] in
            for _ in 1...2 {
                do {
                    try await groupService.markLinkShared(groupID: groupID, participantID: participantID)
                    return
                } catch {
                    guard !Task.isCancelled else { return }
                }
            }
            self?.didFailToRecordShare(of: participantID)
        }
    }

    private func didFailToRecordShare(of participantID: ParticipantID) {
        pendingSharedIDs.remove(participantID)
        state.showsStatusUpdateError = true
        refreshParticipants()
    }

    private func refreshParticipants() {
        guard let group else { return }
        state.participants = makeItems(for: group)
        updateState(state)
    }

    // MARK: - Items

    /// The organizer first, then the others by name (section 5.6).
    private func makeItems(for group: OrganizerGroup) -> [GroupStatusItem] {
        let organizer = group.participants.filter(\.isOrganizer)
        let others = group.participants
            .filter { !$0.isOrganizer }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return (organizer + others).enumerated().map { index, participant in
            GroupStatusItem(
                id: participant.id,
                name: participant.name,
                status: status(of: participant),
                colorIndex: index,
                hasWhatsApp: !participant.isOrganizer && settingsStore.whatsAppNumber(for: participant.id) != nil
            )
        }
    }

    private func status(of participant: OrganizerGroup.Participant) -> GroupStatusItem.Status {
        if participant.isOrganizer {
            return .organizer
        }
        if participant.revealedAt != nil {
            return .revealed
        }
        if participant.linkSharedAt != nil || pendingSharedIDs.contains(participant.id) {
            return .shared
        }
        return .notShared
    }

    private func updateState(_ newState: GroupStatusState) {
        state = newState
        onStateChange?(newState)
    }
}
