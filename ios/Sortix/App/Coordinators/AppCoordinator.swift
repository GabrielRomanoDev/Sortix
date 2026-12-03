import SafariServices
import UIKit

/// Root coordinator. Lives as long as the scene, owns the main navigation, starts the creation
/// and group flows as children and opens Universal Links (section 14.6).
@MainActor
final class AppCoordinator: Coordinator {
    var childCoordinators: [any Coordinator] = []

    private let router: any NavigationRouting
    private let dependencies: AppDependencies
    /// A link waiting for the creation flow to end. Holds a token: never log it (BR-55).
    private var pendingLink: DeepLink?

    init(router: any NavigationRouting, dependencies: AppDependencies) {
        self.router = router
        self.dependencies = dependencies
    }

    func start() {
        router.setRoot(makeGroupListScene(), animated: false)
    }

    /// Opens a Universal Link, on cold launch or with the app already open. URLs that are not the
    /// app's are ignored.
    func handle(url: URL) {
        guard let link = dependencies.deepLinkParser.parse(url) else { return }
        pendingLink = link
        routeIfReady()
    }

    // MARK: - Deep links

    /// Opens the pending link, unless the creation flow is on screen: an empty flow is closed and
    /// calls back here from its `onFinish`; a flow with data keeps the link until it ends.
    ///
    /// There is no wait for anonymous sign-in: every service signs in before its first request.
    private func routeIfReady() {
        guard let link = pendingLink else { return }
        if let createGroupFlow = childCoordinators.lazy.compactMap({ $0 as? CreateGroupCoordinator }).first {
            if !createGroupFlow.hasData {
                createGroupFlow.close()
            }
            return
        }
        pendingLink = nil
        open(link)
    }

    /// Leaves whatever group is open, goes back to the list and opens the link from there.
    private func open(_ link: DeepLink) {
        if router.isPresenting {
            router.dismiss(animated: false, completion: nil)
        }
        let groupFlows = childCoordinators.filter { $0 is GroupCoordinator }
        groupFlows.forEach { removeChild($0) }
        router.popToRoot(animated: false)

        switch link {
        case .participantAccess(let token):
            startGroupFlow(mode: .participant(token), animated: true)
        case .organizerRecovery:
            // TODO(recovery): start GroupCoordinator(.recovery(token)) with the recovery stage.
            break
        case .invalid:
            router.push(InvalidLinkViewController(), animated: true, onPop: nil)
        }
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
        case .openJoinedGroup(let token):
            startGroupFlow(mode: .participant(token), animated: true)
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
            switch result {
            case .cancelled:
                routeIfReady()
            case .created(let groupID):
                // The status screen goes in behind the modal, so its Back button leads to the list,
                // never back to the review (section 6.2).
                startGroupFlow(mode: .organizer(groupID), animated: false)
                router.dismiss(animated: true) { [weak self] in
                    self?.routeIfReady()
                }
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
