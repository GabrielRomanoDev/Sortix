import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    /// Kept alive for the whole scene; it owns every child coordinator.
    private var appCoordinator: AppCoordinator?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let navigationController = UINavigationController()
        let router = NavigationRouter(navigationController: navigationController)
        let coordinator = AppCoordinator(router: router, dependencies: .live())

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = router.rootViewController
        coordinator.start()
        window.makeKeyAndVisible()

        self.window = window
        appCoordinator = coordinator

        // Cold launch from a Universal Link (flow 4.5, step 2).
        let launchURL = connectionOptions.userActivities
            .first { $0.activityType == NSUserActivityTypeBrowsingWeb }?
            .webpageURL
        if let launchURL {
            coordinator.handle(url: launchURL)
        }
    }

    /// A Universal Link tapped with the app already running.
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        guard
            userActivity.activityType == NSUserActivityTypeBrowsingWeb,
            let url = userActivity.webpageURL
        else { return }
        appCoordinator?.handle(url: url)
    }
}
