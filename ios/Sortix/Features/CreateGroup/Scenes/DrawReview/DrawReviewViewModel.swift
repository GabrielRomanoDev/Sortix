import Foundation

/// Drives step 3 of the creation flow: the summary, the feasibility check, the draw and the
/// writes (flow 4.3).
///
/// The draw result and the tokens exist only inside the request, which is kept in memory for
/// retries and never shown, logged or stored (BR-23, BR-55).
@MainActor
final class DrawReviewViewModel {
    enum Navigation {
        /// Back to step 1, to change the name or the rules.
        case editRules
        case created(GroupID)
    }

    var onStateChange: ((DrawReviewState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state = DrawReviewState()
    /// The check that runs when the screen opens. Tests await it.
    private(set) var feasibilityTask: Task<Void, Never>?
    /// The draw and the writes. Tests await it.
    private(set) var drawTask: Task<Void, Never>?

    /// Used to format the summary and to join names in the impossibility messages.
    let locale: Locale

    private let draftStore: CreateGroupDraftStore
    private let drawService: any DrawServiceProtocol
    private let groupService: any GroupServiceProtocol
    private let settingsStore: any LocalSettingsStoreProtocol
    private let crashReporter: any CrashReporterProtocol
    private let calendar: Calendar
    private let now: Date
    /// Kept after a failure, so the retry writes the same group instead of a second one (BR-26).
    private var pendingRequest: CreateGroupRequest?

    /// - Parameters:
    ///   - now: The current moment, passed in so tests can fix the expiration date.
    init(
        draftStore: CreateGroupDraftStore,
        drawService: any DrawServiceProtocol,
        groupService: any GroupServiceProtocol,
        settingsStore: any LocalSettingsStoreProtocol,
        crashReporter: any CrashReporterProtocol,
        calendar: Calendar,
        locale: Locale,
        now: Date
    ) {
        self.draftStore = draftStore
        self.drawService = drawService
        self.groupService = groupService
        self.settingsStore = settingsStore
        self.crashReporter = crashReporter
        self.calendar = calendar
        self.locale = locale
        self.now = now
    }

    deinit {
        feasibilityTask?.cancel()
        drawTask?.cancel()
    }

    func viewDidLoad() {
        updateState(makeSummaryState())
        feasibilityTask = Task { [weak self] in
            await self?.checkFeasibility()
        }
    }

    // MARK: - Actions

    func didTapEditRules() {
        guard !state.isDrawing else { return }
        onNavigation?(.editRules)
    }

    func didTapDraw() {
        guard state.isDrawEnabled else { return }
        state.isDrawing = true
        state.error = nil
        draftStore.isCreatingGroup = true
        updateState(state)
        drawTask = Task { [weak self] in
            await self?.drawAndCreateGroup()
        }
    }

    /// "Tentar novamente" in the error alert.
    func didTapRetry() {
        state.error = nil
        updateState(state)
        didTapDraw()
    }

    /// "Cancelar" in the error alert.
    func didDismissError() {
        state.error = nil
        updateState(state)
    }

    // MARK: - Draw

    /// Draws once to learn whether a draw exists. This result is thrown away: "Sortear" draws again.
    private func checkFeasibility() async {
        let result = await drawService.draw(makeDrawInput())
        switch result {
        // A result that failed the check still means a draw exists; "Sortear" tries again.
        case .success, .failure(.unverifiedResult):
            state.feasibility = .possible
        case .failure(let failure):
            state.feasibility = .impossible(problem(for: failure))
        }
        updateState(state)
    }

    private func drawAndCreateGroup() async {
        let request: CreateGroupRequest
        if let pendingRequest {
            request = pendingRequest
        } else {
            switch await drawService.draw(makeDrawInput()) {
            case .success(let assignment):
                request = makeRequest(assignment: assignment)
            case .failure(.unverifiedResult):
                reportUnverifiedDraw()
                finishDrawing(with: .unknown)
                return
            case .failure(let failure):
                state.feasibility = .impossible(problem(for: failure))
                finishDrawing(with: nil)
                return
            }
        }
        pendingRequest = request
        do {
            let createdGroup = try await groupService.createGroup(request)
            settingsStore.lastOrganizerName = request.organizer?.name
            settingsStore.saveWhatsAppNumbers(whatsAppNumbers())
            draftStore.isCreatingGroup = false
            onNavigation?(.created(createdGroup.groupID))
        } catch {
            handleCreateError(ServiceError(error))
        }
    }

    /// The numbers picked from the address book, kept only on this device (BR-60).
    private func whatsAppNumbers() -> [ParticipantID: String] {
        let pairs = draftStore.draft.participants.compactMap { participant in
            participant.whatsAppNumber.map { (participant.id, $0) }
        }
        return Dictionary(uniqueKeysWithValues: pairs)
    }

    /// Three draws in a row failed the check (BR-61). Nothing about the group is sent, only codes.
    private func reportUnverifiedDraw() {
        crashReporter.recordNonFatal(DrawFailure.unverifiedResult, context: [
            "operation": ServiceOperation.draw.rawValue,
            "reason": "UNVERIFIED_RESULT",
            "screen": "drawReview"
        ])
    }

    private func handleCreateError(_ error: ServiceError) {
        // An unexpected refusal points to a bug in the written data, so the retry starts over with a
        // new draw and a new group ID (flow 4.3). Other failures retry the same request.
        if error == .unknown {
            pendingRequest = nil
            crashReporter.recordNonFatal(error, context: [
                "operation": ServiceOperation.createGroup.rawValue,
                "reason": error.reason.rawValue,
                "screen": "drawReview"
            ])
        }
        finishDrawing(with: error)
    }

    private func finishDrawing(with error: ServiceError?) {
        draftStore.isCreatingGroup = false
        state.isDrawing = false
        state.error = error
        updateState(state)
    }

    // MARK: - Request

    private func makeDrawInput() -> DrawInput {
        let participants = draftStore.draft.participants
        let forbiddenGivers = Dictionary(uniqueKeysWithValues: participants.map { ($0.id, $0.forbiddenGiverIDs) })
        return DrawInput(participantIDs: participants.map(\.id), forbiddenGivers: forbiddenGivers)
    }

    private func makeRequest(assignment: Assignment) -> CreateGroupRequest {
        let draft = draftStore.draft
        var generator = SystemRandomNumberGenerator()
        let participants = draft.participants.map { participant in
            CreateGroupRequest.Participant(
                id: participant.id,
                name: participant.name.trimmed,
                isOrganizer: participant.isOrganizer,
                token: AccessToken(rawValue: AccessTokenGenerator.makeToken(using: &generator)),
                forbiddenGiverIDs: participant.forbiddenGiverIDs
            )
        }
        return CreateGroupRequest(
            groupID: GroupID(rawValue: UUID().uuidString.lowercased()),
            name: draft.name.trimmed,
            rules: trimmedRules(draft.rules),
            participants: participants,
            assignment: assignment,
            recoveryToken: RecoveryToken(rawValue: AccessTokenGenerator.makeToken(using: &generator)),
            expiresAt: ExpiryCalculator.expiresAt(eventDate: draft.rules.eventDate, now: now)
        )
    }

    private func trimmedRules(_ rules: GroupRules) -> GroupRules {
        var trimmed = rules
        trimmed.location = nonBlank(rules.location)
        trimmed.notes = nonBlank(rules.notes)
        return trimmed
    }

    private func nonBlank(_ text: String?) -> String? {
        guard let text = text?.trimmed, !text.isEmpty else { return nil }
        return text
    }

    // MARK: - State

    private func makeSummaryState() -> DrawReviewState {
        let draft = draftStore.draft
        let rules = trimmedRules(draft.rules)
        var state = DrawReviewState()
        state.groupName = draft.name.trimmed
        state.ruleItems = ruleItems(for: rules)
        state.notes = rules.notes
        state.participantCount = draft.participants.count
        state.restrictionCount = draft.participants.reduce(0) { $0 + $1.forbiddenGiverIDs.count }
        state.showsThreeParticipantsWarning = draft.participants.count == FieldLimits.minParticipants
        return state
    }

    private func ruleItems(for rules: GroupRules) -> [DrawReviewState.RuleItem] {
        var items: [DrawReviewState.RuleItem] = []
        if let value = rules.minGiftValue {
            items.append(DrawReviewState.RuleItem(kind: .minGiftValue, value: value.formatted(locale: locale)))
        }
        if let value = rules.maxGiftValue {
            items.append(DrawReviewState.RuleItem(kind: .maxGiftValue, value: value.formatted(locale: locale)))
        }
        if let date = rules.eventDate?.date(in: calendar) {
            let style = Date.FormatStyle(date: .numeric, time: .omitted, locale: locale, calendar: calendar,
                                         timeZone: calendar.timeZone)
            items.append(DrawReviewState.RuleItem(kind: .eventDate, value: date.formatted(style)))
        }
        if let location = rules.location {
            items.append(DrawReviewState.RuleItem(kind: .location, value: location))
        }
        return items
    }

    /// Replaces IDs with names, in list order (section 10.5).
    private func problem(for failure: DrawFailure) -> DrawProblem {
        switch failure {
        case .receiverWithoutGivers(let id):
            .receiverWithoutGivers(name: names(of: [id]))
        case .giverWithoutReceivers(let id):
            .giverWithoutReceivers(name: names(of: [id]))
        case .receiversShareTooFewGivers(let receivers, let givers):
            .receiversShareTooFewGivers(receivers: names(of: receivers), givers: names(of: givers))
        case .onlyMutualPairs:
            .onlyMutualPairs
        // Fewer than 3 people never reach the review: the participants step blocks it. A result
        // that failed the check shows an error alert instead.
        case .searchLimitReached, .notEnoughParticipants, .unverifiedResult:
            .searchLimitReached
        }
    }

    private func names(of ids: Set<ParticipantID>) -> String {
        draftStore.draft.participants
            .filter { ids.contains($0.id) }
            .map(\.name.trimmed)
            .formatted(.list(type: .and).locale(locale))
    }

    private func updateState(_ newState: DrawReviewState) {
        state = newState
        onStateChange?(newState)
    }
}
