import Foundation

/// Drives the suggestion form (screen 8b) in add or edit mode: validates each field (BR-38, BR-39)
/// and saves through the `WishService`.
@MainActor
final class WishFormViewModel {
    enum Mode: Equatable {
        case add
        case edit(Wish)
    }

    enum Navigation {
        case saved(Wish)
        case close
        /// The list changed elsewhere (`WISH_LIMIT_REACHED`, `WISH_NOT_FOUND` or a deleted group):
        /// the form closes and the list is read again.
        case listChanged
    }

    var onStateChange: ((WishFormState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    let mode: Mode
    private(set) var state = WishFormState()
    /// The save in progress. Tests await it.
    private(set) var saveTask: Task<Void, Never>?

    private let token: AccessToken
    private let giftValue: GiftValueRange?
    private let wishService: any WishServiceProtocol
    private let crashReporter: any CrashReporterProtocol
    private let initialDraft: WishDraft
    private var draft: WishDraft
    /// The empty description error waits until the person has typed something.
    private var hasEditedDescription = false

    init(
        mode: Mode,
        token: AccessToken,
        giftValue: GiftValueRange?,
        wishService: any WishServiceProtocol,
        crashReporter: any CrashReporterProtocol
    ) {
        self.mode = mode
        self.token = token
        self.giftValue = giftValue
        self.wishService = wishService
        self.crashReporter = crashReporter
        switch mode {
        case .add:
            initialDraft = WishDraft()
        case .edit(let wish):
            initialDraft = WishDraft(
                description: wish.description,
                size: wish.size ?? "",
                color: wish.color ?? "",
                notes: wish.notes ?? "",
                link: wish.link?.absoluteString ?? ""
            )
        }
        draft = initialDraft
    }

    deinit {
        saveTask?.cancel()
    }

    func viewDidLoad() {
        updateState(makeState())
    }

    // MARK: - Editing

    func didChangeDescription(_ text: String) {
        hasEditedDescription = true
        draft.description = text
        updateState(makeState())
    }

    func didChangeSize(_ text: String) {
        draft.size = text
        updateState(makeState())
    }

    func didChangeColor(_ text: String) {
        draft.color = text
        updateState(makeState())
    }

    func didChangeNotes(_ text: String) {
        draft.notes = text
        updateState(makeState())
    }

    func didChangeLink(_ text: String) {
        draft.link = text
        updateState(makeState())
    }

    // MARK: - Actions

    func didTapSave() {
        guard state.isSaveEnabled, !state.isSaving else { return }
        state.isSaving = true
        updateState(state)
        saveTask = Task { [weak self, mode, draft, token, wishService] in
            do {
                let wish: Wish
                switch mode {
                case .add:
                    wish = try await wishService.addWish(draft, token: token)
                case .edit(let original):
                    wish = try await wishService.updateWish(original, with: draft, token: token)
                }
                self?.onNavigation?(.saved(wish))
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleSaveError(ServiceError(error))
            }
        }
    }

    /// "Cancelar" or a swipe down. With changes, the ViewController confirms first.
    func didTapCancel() {
        guard !state.isSaving else { return }
        onNavigation?(.close)
    }

    func didDismissSaveError() {
        let error = state.saveError
        state.saveError = nil
        updateState(state)
        switch error {
        case .wishLimitReached, .wishNotFound, .linkNotFound, .invalidToken, .organizerLinkBlocked:
            onNavigation?(.listChanged)
        default:
            break
        }
    }

    // MARK: - State

    private func handleSaveError(_ error: ServiceError) {
        switch error {
        case .network, .wishLimitReached, .wishNotFound, .linkNotFound, .invalidToken, .organizerLinkBlocked:
            break
        default:
            crashReporter.recordNonFatal(error, context: [
                "operation": ServiceOperation.changeWish.rawValue,
                "reason": error.reason.rawValue,
                "screen": "wishForm"
            ])
        }
        state.isSaving = false
        state.saveError = error
        updateState(state)
    }

    private func makeState() -> WishFormState {
        var state = WishFormState(draft: draft, giftValue: giftValue)
        let descriptionError = WishValidator.validateDescription(draft.description)
        state.descriptionError = hasEditedDescription ? descriptionError : nil
        state.sizeError = WishValidator.validateSize(draft.size)
        state.colorError = WishValidator.validateColor(draft.color)
        state.notesError = WishValidator.validateNotes(draft.notes)
        state.linkError = WishValidator.validateLink(draft.link)
        state.hasChanges = draft != initialDraft
        state.isSaveEnabled = WishValidator.isValid(draft) && (mode == .add || state.hasChanges)
        state.isSaving = self.state.isSaving
        return state
    }

    private func updateState(_ newState: WishFormState) {
        state = newState
        onStateChange?(newState)
    }
}
