import Foundation

/// Drives the organizer recovery (flow 4.10): reads the link, asks for confirmation and makes this
/// device the organizer. The status screen takes its place at the end.
@MainActor
final class RecoveryViewModel {
    enum Navigation {
        /// The group is administered here: the status screen replaces this step.
        case openStatus(GroupID)
        /// "Cancelar" in the confirmation: back to the list.
        case cancel
    }

    var onStateChange: ((RecoveryState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state = RecoveryState()
    /// The preview or the claim. Tests await it.
    private(set) var task: Task<Void, Never>?

    private let token: RecoveryToken
    private let groupService: any GroupServiceProtocol
    private let crashReporter: any CrashReporterProtocol
    /// Set after the preview, so a retry after a failed claim does not ask again.
    private var preview: RecoveryPreview?

    init(token: RecoveryToken, groupService: any GroupServiceProtocol, crashReporter: any CrashReporterProtocol) {
        self.token = token
        self.groupService = groupService
        self.crashReporter = crashReporter
    }

    deinit {
        task?.cancel()
    }

    func viewDidLoad() {
        loadPreview()
    }

    // MARK: - Actions

    func didConfirm() {
        guard case .confirming = state.phase else { return }
        claim()
    }

    func didCancel() {
        onNavigation?(.cancel)
    }

    /// "OK" in the message that the group is already administered here.
    func didAcknowledgeAlreadyOrganizer() {
        guard let preview else { return }
        onNavigation?(.openStatus(preview.groupID))
    }

    func didTapRetry() {
        if preview == nil {
            loadPreview()
        } else {
            claim()
        }
    }

    // MARK: - Steps

    private func loadPreview() {
        updatePhase(.loading)
        task = Task { [weak self, groupService, token] in
            do {
                let preview = try await groupService.previewRecovery(token: token)
                self?.didLoad(preview)
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleError(ServiceError(error), operation: .recoveryPreview)
            }
        }
    }

    private func didLoad(_ preview: RecoveryPreview) {
        self.preview = preview
        updatePhase(preview.isAlreadyOrganizer ? .alreadyOrganizer : .confirming(groupName: preview.groupName))
    }

    private func claim() {
        updatePhase(.claiming)
        task = Task { [weak self, groupService, token] in
            do {
                let groupID = try await groupService.claimGroup(token: token)
                self?.onNavigation?(.openStatus(groupID))
            } catch {
                guard !Task.isCancelled else { return }
                self?.handleError(ServiceError(error), operation: .claimGroup)
            }
        }
    }

    private func handleError(_ error: ServiceError, operation: ServiceOperation) {
        switch error {
        case .invalidToken, .linkNotFound:
            updatePhase(.invalidLink)
        default:
            if error != .network {
                crashReporter.recordNonFatal(error, context: [
                    "operation": operation.rawValue,
                    "reason": error.reason.rawValue,
                    "screen": "recovery"
                ])
            }
            updatePhase(.failed(error))
        }
    }

    private func updatePhase(_ phase: RecoveryState.Phase) {
        state.phase = phase
        onStateChange?(state)
    }
}
