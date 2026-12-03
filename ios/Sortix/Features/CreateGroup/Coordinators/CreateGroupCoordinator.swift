import ContactsUI
import UIKit

/// The group creation flow, presented modally with its own navigation: rules → participants →
/// detail → review. Owns the draft and confirms the discard when the person leaves with data.
///
/// Leaving without a group dismisses the modal here. A created group is reported while the modal is
/// still on screen: the parent dismisses it and opens the group (flow 4.3, step 9).
@MainActor
final class CreateGroupCoordinator: NSObject, Coordinator {
    enum Result: Equatable {
        case cancelled
        case created(GroupID)
    }

    var childCoordinators: [any Coordinator] = []
    /// Called once: after the modal is gone when cancelled, with the modal still shown when created.
    var onFinish: ((Result) -> Void)?

    private let router: any NavigationRouting
    private let presentingRouter: any NavigationRouting
    private let dependencies: AppDependencies
    private let draftStore = CreateGroupDraftStore()
    /// Waits for the contact picker's answer.
    private var onContactPicked: (@MainActor (PickedContact) -> Void)?

    /// - Parameters:
    ///   - router: The flow's own navigation, shown inside the modal.
    ///   - presentingRouter: The navigation the modal is presented from.
    init(router: any NavigationRouting, presentingRouter: any NavigationRouting, dependencies: AppDependencies) {
        self.router = router
        self.presentingRouter = presentingRouter
        self.dependencies = dependencies
    }

    /// Whether the person filled in anything. A link that arrives meanwhile waits for the flow to end.
    var hasData: Bool { draftStore.hasData }

    func start() {
        router.setRoot(makeGroupRulesScene(), animated: false)
        router.rootViewController.presentationController?.delegate = self
        presentingRouter.present(router.rootViewController, animated: true)
    }

    // MARK: - Scenes

    private func makeGroupRulesScene() -> UIViewController {
        let viewModel = GroupRulesViewModel(
            draftStore: draftStore,
            calendar: .autoupdatingCurrent,
            locale: dependencies.locale,
            now: .now
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return GroupRulesViewController(viewModel: viewModel)
    }

    private func makeParticipantsScene() -> UIViewController {
        let viewModel = ParticipantsViewModel(
            draftStore: draftStore,
            settingsStore: dependencies.settingsStore,
            locale: dependencies.locale
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return ParticipantsViewController(viewModel: viewModel)
    }

    private func makeParticipantDetailScene(for participantID: ParticipantID) -> UIViewController {
        let viewModel = ParticipantDetailViewModel(
            participantID: participantID,
            draftStore: draftStore,
            settingsStore: dependencies.settingsStore
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return ParticipantDetailViewController(viewModel: viewModel)
    }

    private func makeDrawReviewScene() -> UIViewController {
        let viewModel = DrawReviewViewModel(
            draftStore: draftStore,
            drawService: dependencies.drawService,
            groupService: dependencies.groupService,
            settingsStore: dependencies.settingsStore,
            crashReporter: dependencies.crashReporter,
            calendar: .autoupdatingCurrent,
            locale: dependencies.locale,
            now: .now
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return DrawReviewViewController(viewModel: viewModel)
    }

    // MARK: - Navigation

    private func handle(_ navigation: GroupRulesViewModel.Navigation) {
        switch navigation {
        case .next:
            showParticipants()
        case .cancel:
            cancel()
        }
    }

    private func handle(_ navigation: ParticipantsViewModel.Navigation) {
        switch navigation {
        case .openParticipant(let participantID):
            router.push(makeParticipantDetailScene(for: participantID), animated: true, onPop: nil)
        case .pickContact(let onPicked):
            presentContactPicker(onPicked: onPicked)
        case .showRestrictionsTip(let onConfirm):
            presentRestrictionsTip(onConfirm: onConfirm)
        case .review:
            router.push(makeDrawReviewScene(), animated: true, onPop: nil)
        }
    }

    private func handle(_ navigation: ParticipantDetailViewModel.Navigation) {
        switch navigation {
        case .done, .removed:
            router.pop(animated: true)
        }
    }

    private func handle(_ navigation: DrawReviewViewModel.Navigation) {
        switch navigation {
        case .editRules:
            router.popToRoot(animated: true)
        case .created(let groupID):
            onFinish?(.created(groupID))
        }
    }

    private func showParticipants() {
        router.push(makeParticipantsScene(), animated: true, onPop: nil)
    }

    private func presentContactPicker(onPicked: @escaping @MainActor (PickedContact) -> Void) {
        onContactPicked = onPicked
        let picker = CNContactPickerViewController()
        picker.delegate = self
        router.present(picker, animated: true)
    }

    private func presentRestrictionsTip(onConfirm: @escaping @MainActor () -> Void) {
        let tip = RestrictionsTipViewController(onConfirm: { [weak self] in
            onConfirm()
            self?.router.dismiss(animated: true, completion: nil)
        })
        router.present(tip, animated: true)
    }

    // MARK: - Leaving the flow

    /// Dismisses the modal without asking, for a link that arrives while the flow is empty
    /// (flow 4.5, step 4). `onFinish` reports `.cancelled` once the modal is gone.
    func close() {
        dismissAndFinish()
    }

    private func cancel() {
        if draftStore.hasData {
            confirmDiscard()
        } else {
            dismissAndFinish()
        }
    }

    private func confirmDiscard() {
        let alert = UIAlertController(
            title: String(localized: .createGroupDiscardTitle),
            message: String(localized: .createGroupDiscardMessage),
            preferredStyle: .alert
        )
        let keepEditing = UIAlertAction(title: String(localized: .createGroupDiscardKeepEditing), style: .cancel)
        let discardTitle = String(localized: .createGroupDiscardConfirm)
        let discard = UIAlertAction(title: discardTitle, style: .destructive) { [weak self] _ in
            self?.dismissAndFinish()
        }
        alert.addAction(keepEditing)
        alert.addAction(discard)
        router.present(alert, animated: true)
    }

    private func dismissAndFinish() {
        presentingRouter.dismiss(animated: true) { [weak self] in
            self?.onFinish?(.cancelled)
        }
    }
}

// MARK: - Swipe down

extension CreateGroupCoordinator: UIAdaptivePresentationControllerDelegate {
    /// With data, the swipe is refused and `presentationControllerDidAttemptToDismiss` asks first.
    func presentationControllerShouldDismiss(_ presentationController: UIPresentationController) -> Bool {
        !draftStore.hasData
    }

    func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
        // Closing halfway through the writes could leave a group the person never sees (flow 4.3).
        guard !draftStore.isCreatingGroup else { return }
        confirmDiscard()
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        onFinish?(.cancelled)
    }
}

// MARK: - Contact picker

extension CreateGroupCoordinator: @preconcurrency CNContactPickerDelegate {
    /// Only the contact's name and one phone number are read; nothing else is kept (BR-12).
    func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
        let name = CNContactFormatter.string(from: contact, style: .fullName)
        onContactPicked?(PickedContact(name: name, phoneNumber: preferredPhoneNumber(of: contact)))
        onContactPicked = nil
    }

    func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
        onContactPicked = nil
    }

    /// The mobile number when there is one, since WhatsApp usually runs on it.
    private func preferredPhoneNumber(of contact: CNContact) -> String? {
        guard contact.isKeyAvailable(CNContactPhoneNumbersKey) else { return nil }
        let mobileLabels: Set<String> = [CNLabelPhoneNumberMobile, CNLabelPhoneNumberiPhone]
        let numbers = contact.phoneNumbers
        let mobile = numbers.first { mobileLabels.contains($0.label ?? "") }
        return (mobile ?? numbers.first)?.value.stringValue
    }
}
