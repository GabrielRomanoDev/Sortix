import SafariServices
import StoreKit
import UIKit

/// The flow of one group, pushed on top of the group list so Back always leads to the list
/// (section 6.2). It finishes when its first screen leaves the stack.
@MainActor
final class GroupCoordinator: Coordinator {
    var childCoordinators: [any Coordinator] = []
    /// Called once, when the flow's first screen leaves the stack.
    var onFinish: (() -> Void)?

    private let mode: GroupFlowMode
    private let router: any NavigationRouting
    private let dependencies: AppDependencies
    private let animatesStart: Bool
    /// The suggestions screen, told when the form saves or finds the list changed.
    private weak var myWishesViewModel: MyWishesViewModel?

    /// - Parameter animatesStart: `false` right after a draw: the status screen is pushed behind
    ///   the creation modal while it goes away, so the person never sees the list in between.
    init(mode: GroupFlowMode, router: any NavigationRouting, dependencies: AppDependencies, animatesStart: Bool) {
        self.mode = mode
        self.router = router
        self.dependencies = dependencies
        self.animatesStart = animatesStart
    }

    func start() {
        switch mode {
        case .organizer(let groupID):
            router.push(makeGroupStatusScene(for: groupID), animated: animatesStart) { [weak self] in
                self?.onFinish?()
            }
        case .participant(let token):
            router.push(makeGroupAccessScene(for: token), animated: animatesStart) { [weak self] in
                self?.onFinish?()
            }
        case .recovery(let token):
            router.push(makeRecoveryScene(for: token), animated: animatesStart) { [weak self] in
                self?.onFinish?()
            }
        }
    }

    // MARK: - Scenes

    /// - Parameter isAboveAccess: `true` when the organizer's access screen is right below, opened
    ///   from the group list (section 6.2). "Meu sorteio" then goes back to it, and closing after a
    ///   deletion goes back to the list.
    private func makeGroupStatusScene(for groupID: GroupID, isAboveAccess: Bool = false) -> UIViewController {
        let viewModel = GroupStatusViewModel(
            groupID: groupID,
            groupService: dependencies.groupService,
            linkBuilder: dependencies.linkBuilder,
            crashReporter: dependencies.crashReporter,
            settingsStore: dependencies.settingsStore,
            calendar: .autoupdatingCurrent,
            locale: dependencies.locale
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation, isAboveAccess: isAboveAccess)
        }
        return GroupStatusViewController(viewModel: viewModel)
    }

    /// - Parameter isAboveStatus: `true` when opened through "Meu sorteio" on the status screen, so
    ///   the organizer's send button goes back to it instead of opening a second one.
    private func makeGroupAccessScene(for token: AccessToken, isAboveStatus: Bool = false) -> UIViewController {
        let viewModel = GroupAccessViewModel(
            token: token,
            accessService: dependencies.accessService,
            wishService: dependencies.wishService,
            crashReporter: dependencies.crashReporter,
            calendar: .autoupdatingCurrent,
            locale: dependencies.locale
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation, isAboveStatus: isAboveStatus)
        }
        return GroupAccessViewController(viewModel: viewModel)
    }

    private func makeRevealScene(for token: AccessToken) -> UIViewController {
        let viewModel = RevealViewModel(
            token: token,
            accessService: dependencies.accessService,
            crashReporter: dependencies.crashReporter,
            settingsStore: dependencies.settingsStore,
            locale: dependencies.locale
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return RevealViewController(viewModel: viewModel)
    }

    private func makeRecoveryScene(for token: RecoveryToken) -> UIViewController {
        let viewModel = RecoveryViewModel(
            token: token,
            groupService: dependencies.groupService,
            crashReporter: dependencies.crashReporter
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return RecoveryViewController(viewModel: viewModel)
    }

    private func makeMyWishesScene(for token: AccessToken, giftValue: GiftValueRange?) -> UIViewController {
        let viewModel = MyWishesViewModel(
            token: token,
            giftValue: giftValue,
            wishService: dependencies.wishService,
            crashReporter: dependencies.crashReporter
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation, token: token, giftValue: giftValue)
        }
        myWishesViewModel = viewModel
        return MyWishesViewController(viewModel: viewModel)
    }

    private func makeGroupMembersScene(
        for members: [GroupAccess.Member],
        in groupID: GroupID,
        isOrganizer: Bool
    ) -> UIViewController {
        let viewModel = GroupMembersViewModel(
            members: members,
            groupID: groupID,
            isOrganizer: isOrganizer,
            wishService: dependencies.wishService
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return GroupMembersViewController(viewModel: viewModel)
    }

    private func makeMemberWishesScene(
        for member: GroupAccess.Member,
        in groupID: GroupID,
        isOrganizer: Bool
    ) -> UIViewController {
        let viewModel = MemberWishesViewModel(
            member: member,
            groupID: groupID,
            isOrganizer: isOrganizer,
            wishService: dependencies.wishService,
            crashReporter: dependencies.crashReporter
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return MemberWishesViewController(viewModel: viewModel)
    }

    /// The form gets its own navigation inside a large sheet (section 5.9).
    private func makeWishFormScene(
        mode: WishFormViewModel.Mode,
        token: AccessToken,
        giftValue: GiftValueRange?
    ) -> UIViewController {
        let viewModel = WishFormViewModel(
            mode: mode,
            token: token,
            giftValue: giftValue,
            wishService: dependencies.wishService,
            crashReporter: dependencies.crashReporter
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        let formViewController = WishFormViewController(viewModel: viewModel)
        let navigationController = UINavigationController(rootViewController: formViewController)
        navigationController.sheetPresentationController?.detents = [.large()]
        return navigationController
    }

    /// The editor of the share message, in a large sheet like the wish form (section 5.6a).
    private func makeShareTemplateScene() -> UIViewController {
        let viewModel = ShareTemplateViewModel(settingsStore: dependencies.settingsStore, locale: dependencies.locale)
        viewModel.onNavigation = { [weak self] _ in
            self?.router.dismiss(animated: true, completion: nil)
        }
        let templateViewController = ShareTemplateViewController(viewModel: viewModel)
        let navigationController = UINavigationController(rootViewController: templateViewController)
        navigationController.sheetPresentationController?.detents = [.large()]
        return navigationController
    }

    // MARK: - Navigation

    private func handle(_ navigation: GroupStatusViewModel.Navigation, isAboveAccess: Bool) {
        switch navigation {
        case .shareLink(let message, let onCompleted):
            presentShareSheet(with: message, onCompleted: onCompleted)
        case .openWhatsApp(let url, let onOpened):
            openWhatsApp(url, onOpened: onOpened)
        case .openMyDraw(let token):
            if isAboveAccess {
                router.pop(animated: true)
            } else {
                router.push(makeGroupAccessScene(for: token, isAboveStatus: true), animated: true, onPop: nil)
            }
        case .editShareMessage:
            router.present(makeShareTemplateScene(), animated: true)
        case .close:
            // The access screen below would only show a deleted group, so both leave.
            if isAboveAccess {
                router.popToRoot(animated: true)
            } else {
                router.pop(animated: true)
            }
        }
    }

    private func handle(_ navigation: RecoveryViewModel.Navigation) {
        switch navigation {
        case .openStatus(let groupID):
            // The status takes the recovery step's place, so Back leads to the list.
            router.replaceTop(with: makeGroupStatusScene(for: groupID), animated: true) { [weak self] in
                self?.onFinish?()
            }
        case .cancel:
            router.pop(animated: true)
        }
    }

    private func handle(_ navigation: GroupAccessViewModel.Navigation, isAboveStatus: Bool) {
        switch navigation {
        case .reveal(let token):
            router.push(makeRevealScene(for: token), animated: true, onPop: nil)
        case .myWishes(let token, let giftValue):
            let scene = makeMyWishesScene(for: token, giftValue: giftValue)
            router.push(scene, animated: true, onPop: nil)
        case .groupMembers(let members, let groupID, let isOrganizer):
            let scene = makeGroupMembersScene(for: members, in: groupID, isOrganizer: isOrganizer)
            router.push(scene, animated: true, onPop: nil)
        case .groupStatus(let groupID):
            if isAboveStatus {
                router.pop(animated: true)
            } else {
                router.push(makeGroupStatusScene(for: groupID, isAboveAccess: true), animated: true, onPop: nil)
            }
        }
    }

    private func handle(_ navigation: GroupMembersViewModel.Navigation) {
        switch navigation {
        case .memberWishes(let member, let groupID, let isOrganizer):
            let scene = makeMemberWishesScene(for: member, in: groupID, isOrganizer: isOrganizer)
            router.push(scene, animated: true, onPop: nil)
        }
    }

    private func handle(_ navigation: MemberWishesViewModel.Navigation) {
        switch navigation {
        case .openLink(let url):
            presentSafari(for: url)
        case .reportWish(let report):
            openReportEmail(for: report)
        }
    }

    private func handle(_ navigation: RevealViewModel.Navigation) {
        switch navigation {
        case .openLink(let url):
            presentSafari(for: url)
        case .reportWish(let report):
            openReportEmail(for: report)
        case .requestAppReview:
            requestAppReview()
        }
    }

    private func handle(
        _ navigation: MyWishesViewModel.Navigation,
        token: AccessToken,
        giftValue: GiftValueRange?
    ) {
        switch navigation {
        case .addWish:
            let scene = makeWishFormScene(mode: .add, token: token, giftValue: giftValue)
            router.present(scene, animated: true)
        case .editWish(let wish):
            let scene = makeWishFormScene(mode: .edit(wish), token: token, giftValue: giftValue)
            router.present(scene, animated: true)
        case .openLink(let url):
            presentSafari(for: url)
        case .openTerms:
            presentSafari(for: WebPage.terms.url)
        }
    }

    private func handle(_ navigation: WishFormViewModel.Navigation) {
        router.dismiss(animated: true, completion: nil)
        switch navigation {
        case .saved(let wish):
            myWishesViewModel?.didSaveWish(wish)
        case .close:
            break
        case .listChanged:
            myWishesViewModel?.didChangeElsewhere()
        }
    }

    private func presentSafari(for url: URL) {
        let safari = SFSafariViewController(url: url)
        safari.preferredControlTintColor = ColorToken.accent
        router.present(safari, animated: true)
    }

    /// Only the system prompt, with no question of our own before it (App Store guideline 5.6.1).
    /// The system decides whether it shows, at most three times a year.
    private func requestAppReview() {
        guard let windowScene = router.rootViewController.view.window?.windowScene else { return }
        AppStore.requestReview(in: windowScene)
    }

    /// Opens the mail app with the report filled in (BR-62). Without a mail app, the support page
    /// shows the address instead.
    private func openReportEmail(for report: WishReport) {
        guard let url = SupportEmail.reportURL(for: report) else {
            presentSafari(for: WebPage.support.url)
            return
        }
        UIApplication.shared.open(url) { [weak self] opened in
            guard !opened else { return }
            self?.presentSafari(for: WebPage.support.url)
        }
    }

    /// `wa.me` opens WhatsApp when it is installed, otherwise its page in Safari (BR-60).
    private func openWhatsApp(_ url: URL, onOpened: @escaping @MainActor () -> Void) {
        UIApplication.shared.open(url) { opened in
            guard opened else { return }
            onOpened()
        }
    }

    /// A single text item that already contains the link (flow 4.4). iOS does not confirm delivery,
    /// so a completed share is what counts as sent (BR-30).
    private func presentShareSheet(with message: String, onCompleted: @escaping @MainActor () -> Void) {
        let shareSheet = UIActivityViewController(activityItems: [message], applicationActivities: nil)
        shareSheet.completionWithItemsHandler = { _, completed, _, _ in
            guard completed else { return }
            MainActor.assumeIsolated {
                onCompleted()
            }
        }
        // Only used if the sheet ever shows as a popover, as on iPad.
        shareSheet.popoverPresentationController?.sourceView = router.rootViewController.view
        router.present(shareSheet, animated: true)
    }
}
