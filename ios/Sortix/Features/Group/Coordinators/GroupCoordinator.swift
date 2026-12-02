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
        }
    }

    // MARK: - Scenes

    private func makeGroupStatusScene(for groupID: GroupID) -> UIViewController {
        let viewModel = GroupStatusViewModel(
            groupID: groupID,
            groupService: dependencies.groupService,
            linkBuilder: dependencies.linkBuilder,
            crashReporter: dependencies.crashReporter,
            calendar: .autoupdatingCurrent,
            locale: dependencies.locale
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return GroupStatusViewController(viewModel: viewModel)
    }

    // MARK: - Navigation

    private func handle(_ navigation: GroupStatusViewModel.Navigation) {
        switch navigation {
        case .shareLink(let message, let onCompleted):
            presentShareSheet(with: message, onCompleted: onCompleted)
        case .openMyDraw:
            // TODO(group-access): push the access screen with the organizer's token (stage 22).
            break
        case .close:
            router.pop(animated: true)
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
