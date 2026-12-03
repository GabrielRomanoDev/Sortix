import UIKit
import Testing
@testable import Sortix

@MainActor
struct AppCoordinatorTests {
    @Test func startShowsGroupListAsRoot() {
        let router = MockNavigationRouter()
        let coordinator = AppCoordinator(router: router, dependencies: .mock())

        coordinator.start()

        #expect(router.root is GroupListViewController)
        #expect(router.pushedViewControllers.isEmpty)
    }

    // MARK: - Deep links

    private let token = "AbCdEfGhIjKlMnOpQrStUvWxYz0123456789-_AbCdE"

    private func makeStartedCoordinator(router: MockNavigationRouter) -> AppCoordinator {
        let coordinator = AppCoordinator(router: router, dependencies: .mock())
        coordinator.start()
        return coordinator
    }

    @Test func participantLinkOpensTheAccessScreen() throws {
        let router = MockNavigationRouter()
        let coordinator = makeStartedCoordinator(router: router)

        coordinator.handle(url: try #require(URL(string: "https://sortixamigosecreto.com.br/g/\(token)")))

        #expect(router.pushedViewControllers.count == 1)
        #expect(router.pushedViewControllers.first is GroupAccessViewController)
        #expect(coordinator.childCoordinators.count == 1)
    }

    @Test func malformedLinkOpensTheInvalidLinkScreen() throws {
        let router = MockNavigationRouter()
        let coordinator = makeStartedCoordinator(router: router)

        coordinator.handle(url: try #require(URL(string: "https://sortixamigosecreto.com.br/g/abc")))

        #expect(router.pushedViewControllers.count == 1)
        #expect(router.pushedViewControllers.first is InvalidLinkViewController)
        #expect(coordinator.childCoordinators.isEmpty)
    }

    @Test func recoveryLinkStartsTheRecovery() throws {
        let router = MockNavigationRouter()
        let coordinator = makeStartedCoordinator(router: router)

        coordinator.handle(url: try #require(URL(string: "https://sortixamigosecreto.com.br/r/\(token)")))

        #expect(router.pushedViewControllers.first is RecoveryViewController)
        #expect(coordinator.childCoordinators.count == 1)
    }

    @Test func foreignLinkIsIgnored() throws {
        let router = MockNavigationRouter()
        let coordinator = makeStartedCoordinator(router: router)

        coordinator.handle(url: try #require(URL(string: "https://other.com/g/\(token)")))

        #expect(router.pushedViewControllers.isEmpty)
        #expect(coordinator.childCoordinators.isEmpty)
    }

    @Test func newLinkReplacesTheOpenGroup() throws {
        let router = MockNavigationRouter()
        let coordinator = makeStartedCoordinator(router: router)
        let url = try #require(URL(string: "https://sortixamigosecreto.com.br/g/\(token)"))

        coordinator.handle(url: url)
        coordinator.handle(url: url)

        #expect(router.pushedViewControllers.count == 1)
        #expect(coordinator.childCoordinators.count == 1)
    }

    @Test func linkDismissesWhatIsPresented() throws {
        let router = MockNavigationRouter()
        let coordinator = makeStartedCoordinator(router: router)
        router.present(UIViewController(), animated: false)

        coordinator.handle(url: try #require(URL(string: "https://sortixamigosecreto.com.br/g/abc")))

        #expect(router.presentedViewControllers.isEmpty)
        #expect(router.pushedViewControllers.first is InvalidLinkViewController)
    }

    @Test func coordinatorIsReleasedWithItsScenes() {
        expectDeallocation {
            let router = MockNavigationRouter()
            let coordinator = AppCoordinator(router: router, dependencies: .mock())
            coordinator.start()
            return [coordinator, router]
        }
    }
}
