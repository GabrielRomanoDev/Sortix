import SafariServices
import UIKit

/// Root coordinator. Lives as long as the scene, owns the main navigation and starts the creation
/// and group flows as children.
@MainActor
final class AppCoordinator: Coordinator {
    var childCoordinators: [any Coordinator] = []

    private let router: any NavigationRouting
    private let dependencies: AppDependencies

    init(router: any NavigationRouting, dependencies: AppDependencies) {
        self.router = router
        self.dependencies = dependencies
    }

    func start() {
        router.setRoot(makeGroupListScene(), animated: false)
    }

    // MARK: - Scenes

    private func makeGroupListScene() -> UIViewController {
        let viewModel = GroupListViewModel(
            authService: dependencies.authService,
            membershipService: dependencies.membershipService,
            crashReporter: dependencies.crashReporter,
            calendar: .autoupdatingCurrent,
            locale: dependencies.locale,
            appVersion: appVersion(),
            now: { .now }
        )
        viewModel.onNavigation = { [weak self] navigation in
            self?.handle(navigation)
        }
        return GroupListViewController(viewModel: viewModel)
    }

    private func appVersion() -> String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    // MARK: - Navigation

    private func handle(_ navigation: GroupListViewModel.Navigation) {
        switch navigation {
        case .createGroup:
            startCreateGroupFlow()
        case .openWebPage(let page):
            presentSafari(for: page)
        case .openOrganizedGroup(let groupID):
            startGroupFlow(mode: .organizer(groupID), animated: true)
        case .openJoinedGroup:
            // TODO(group-access): start the GroupCoordinator in participant mode with the token (stage 22).
            break
        }
    }

    private func startCreateGroupFlow() {
        let coordinator = CreateGroupCoordinator(
            router: NavigationRouter(navigationController: UINavigationController()),
            presentingRouter: router,
            dependencies: dependencies
        )
        coordinator.onFinish = { [weak self, weak coordinator] result in
            guard let self, let coordinator else { return }
            removeChild(coordinator)
            if case .created(let groupID) = result {
                // The status screen goes in behind the modal, so its Back button leads to the list,
                // never back to the review (section 6.2).
                startGroupFlow(mode: .organizer(groupID), animated: false)
                router.dismiss(animated: true, completion: nil)
            }
        }
        addChild(coordinator)
        coordinator.start()
    }

    private func startGroupFlow(mode: GroupFlowMode, animated: Bool) {
        let coordinator = GroupCoordinator(
            mode: mode,
            router: router,
            dependencies: dependencies,
            animatesStart: animated
        )
        coordinator.onFinish = { [weak self, weak coordinator] in
            guard let self, let coordinator else { return }
            removeChild(coordinator)
        }
        addChild(coordinator)
        coordinator.start()
    }

    private func presentSafari(for page: WebPage) {
        let safari = SFSafariViewController(url: page.url)
        safari.preferredControlTintColor = ColorToken.accent
        router.present(safari, animated: true)
    }
}
