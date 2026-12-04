import Foundation

/// Drives step 2 of the creation flow: the participant list (BR-08 to BR-13, BR-16).
///
/// The organizer is always the first participant. Every change is written to the draft store.
@MainActor
final class ParticipantsViewModel {
    enum Navigation {
        case openParticipant(ParticipantID)
        /// The coordinator shows the contact picker and calls `onPicked` with the contact.
        case pickContact(onPicked: @MainActor (PickedContact) -> Void)
        /// The coordinator shows the popup that teaches how to add restrictions and calls
        /// `onConfirm` when the person taps "Entendido".
        case showRestrictionsTip(onConfirm: @MainActor () -> Void)
        case review
    }

    var onStateChange: ((ParticipantsState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state = ParticipantsState()

    /// Used to join names in the restrictions summary.
    let locale: Locale

    private let draftStore: CreateGroupDraftStore
    private let settingsStore: any LocalSettingsStoreProtocol
    private var newName = ""
    private var addError: ParticipantsState.AddError?

    init(draftStore: CreateGroupDraftStore, settingsStore: any LocalSettingsStoreProtocol, locale: Locale) {
        self.draftStore = draftStore
        self.settingsStore = settingsStore
        self.locale = locale
    }

    func viewDidLoad() {
        addOrganizerIfNeeded()
        updateState(makeState())
    }

    // MARK: - Adding

    func didChangeNewName(_ name: String) {
        newName = name
        addError = nil
        updateState(makeState())
    }

    /// The add field's return key.
    func didTapAdd() {
        let name = newName.trimmed
        guard !name.isEmpty else { return }
        if let error = validateNewName(name, allowsLongName: false) {
            addError = error
        } else {
            append(name)
            newName = ""
        }
        updateState(makeState())
    }

    func didTapAddFromContacts() {
        guard canAddMore else { return }
        onNavigation?(.pickContact(onPicked: { [weak self] contact in
            self?.didPick(contact)
        }))
    }

    /// A contact's name longer than the limit is still added, flagged for the organizer to
    /// shorten (BR-13). Its phone number becomes the WhatsApp number when it can be understood
    /// (BR-60).
    private func didPick(_ contact: PickedContact) {
        let trimmedName = contact.name?.trimmed ?? ""
        if trimmedName.isEmpty {
            addError = .contactWithoutName
        } else if let error = validateNewName(trimmedName, allowsLongName: true) {
            addError = error
        } else {
            let whatsAppNumber = contact.phoneNumber.flatMap { phoneNumber in
                WhatsAppNumberNormalizer.normalize(phoneNumber, region: locale.region?.identifier)
            }
            append(trimmedName, whatsAppNumber: whatsAppNumber)
        }
        updateState(makeState())
    }

    // MARK: - Other actions

    /// Removes a participant and every restriction that mentions them (BR-16).
    func didRemove(_ id: ParticipantID) {
        draftStore.removeParticipant(id)
        addError = nil
        updateState(makeState())
    }

    func didSelect(_ id: ParticipantID) {
        onNavigation?(.openParticipant(id))
    }

    func didTapReview() {
        guard state.isReviewEnabled else { return }
        onNavigation?(.review)
    }

    /// Called when the screen shows again, e.g. after editing a participant in the detail screen.
    func viewWillAppear() {
        updateState(makeState())
    }

    /// The restrictions tip shows the first time this screen appears on the device, until the
    /// person confirms it.
    func viewDidAppear() {
        guard !settingsStore.hasSeenRestrictionsTip else { return }
        onNavigation?(.showRestrictionsTip(onConfirm: { [weak self] in
            self?.settingsStore.hasSeenRestrictionsTip = true
        }))
    }

    // MARK: - Rules

    private var canAddMore: Bool {
        draftStore.draft.participants.count < FieldLimits.maxParticipants
    }

    private func validateNewName(_ name: String, allowsLongName: Bool) -> ParticipantsState.AddError? {
        if !canAddMore {
            return .limitReached
        }
        if !allowsLongName && name.count > FieldLimits.participantName {
            return .nameTooLong(limit: FieldLimits.participantName)
        }
        let normalizedName = NameNormalizer.normalize(name)
        let isDuplicated = draftStore.draft.participants.contains { participant in
            NameNormalizer.normalize(participant.name) == normalizedName
        }
        return isDuplicated ? .duplicate : nil
    }

    private func append(_ name: String, whatsAppNumber: String? = nil) {
        let participant = ParticipantDraft(
            id: ParticipantID(rawValue: UUID().uuidString.lowercased()),
            name: name,
            isOrganizer: false,
            whatsAppNumber: whatsAppNumber
        )
        draftStore.draft.participants.append(participant)
        addError = nil
    }

    /// The organizer takes part in every group, prefilled with the last name used (BR-11).
    private func addOrganizerIfNeeded() {
        guard !draftStore.draft.participants.contains(where: \.isOrganizer) else { return }
        let organizer = ParticipantDraft(
            id: ParticipantID(rawValue: UUID().uuidString.lowercased()),
            name: settingsStore.lastOrganizerName ?? "",
            isOrganizer: true
        )
        draftStore.draft.participants.insert(organizer, at: 0)
    }

    // MARK: - State

    private func makeState() -> ParticipantsState {
        let participants = draftStore.draft.participants

        var state = ParticipantsState()
        state.organizer = participants.first(where: \.isOrganizer).map { makeRow(for: $0, among: participants) }
        state.participants = participants.filter { !$0.isOrganizer }.map { makeRow(for: $0, among: participants) }
        state.newName = newName
        state.isAddEnabled = canAddMore
        state.addError = addError ?? (canAddMore ? nil : .limitReached)
        state.count = participants.count
        state.isReviewEnabled = isReviewEnabled(participants)
        return state
    }

    private func makeRow(for participant: ParticipantDraft, among participants: [ParticipantDraft]) -> ParticipantRow {
        let error = GroupDraftValidator.validateParticipantName(participant, among: participants)
        // Restrictions are stored on who is drawn, but shown from the side of who draws.
        let receivers = participants.enumerated()
            .filter { $0.element.forbiddenGiverIDs.contains(participant.id) }
            .map { ParticipantBadge(name: $0.element.name, colorIndex: $0.offset) }
        return ParticipantRow(
            id: participant.id,
            name: participant.name,
            colorIndex: participants.firstIndex { $0.id == participant.id } ?? 0,
            forbiddenReceivers: receivers,
            error: error == .empty ? nil : error
        )
    }

    private func isReviewEnabled(_ participants: [ParticipantDraft]) -> Bool {
        let hasEnoughPeople = GroupDraftValidator.validateParticipantCount(participants.count) == nil
        let namesAreValid = participants.allSatisfy {
            GroupDraftValidator.validateParticipantName($0, among: participants) == nil
        }
        return hasEnoughPeople && namesAreValid
    }

    private func updateState(_ newState: ParticipantsState) {
        state = newState
        onStateChange?(newState)
    }
}
