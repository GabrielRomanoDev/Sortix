import Testing
@testable import Sortix

@MainActor
struct GroupCoordinatorTests {
    private func makeCoordinator(router: MockNavigationRouter) -> GroupCoordinator {
        GroupCoordinator(
            mode: .organizer(GroupID(rawValue: "group")),
            router: router,
            dependencies: .mock(),
            animatesStart: true
        )
    }

    @Test func organizerModePushesTheStatusScreen() {
        let router = MockNavigationRouter()
        let coordinator = makeCoordinator(router: router)

        coordinator.start()

        #expect(router.pushedViewControllers.count == 1)
        #expect(router.pushedViewControllers.first is GroupStatusViewController)
    }

    @Test func participantModePushesTheAccessScreen() {
        let router = MockNavigationRouter()
        let coordinator = GroupCoordinator(
            mode: .participant(AccessToken(rawValue: "token")),
            router: router,
            dependencies: .mock(),
            animatesStart: true
        )

        coordinator.start()

        #expect(router.pushedViewControllers.first is GroupAccessViewController)
    }

    @Test func goingBackFromTheStatusScreenFinishes() throws {
        let router = MockNavigationRouter()
        let coordinator = makeCoordinator(router: router)
        var finishCount = 0
        coordinator.onFinish = { finishCount += 1 }
        coordinator.start()

        router.simulateBack(from: try #require(router.pushedViewControllers.first))

        #expect(finishCount == 1)
    }

    @Test func recoveryModePushesTheRecoveryStep() {
        let router = MockNavigationRouter()
        let coordinator = GroupCoordinator(
            mode: .recovery(RecoveryToken(rawValue: "token")),
            router: router,
            dependencies: .mock(),
            animatesStart: true
        )

        coordinator.start()

        #expect(router.pushedViewControllers.count == 1)
        #expect(router.pushedViewControllers.first is RecoveryViewController)
    }

    @Test func coordinatorIsReleasedWithItsScenes() {
        expectDeallocation {
            let router = MockNavigationRouter()
            let coordinator = makeCoordinator(router: router)
            coordinator.start()
            return [coordinator, router]
        }
    }
}
