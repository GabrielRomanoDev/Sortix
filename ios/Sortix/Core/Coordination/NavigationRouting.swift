import UIKit

/// Navigation operations coordinators use, so tests can swap in `MockNavigationRouter`.
@MainActor
protocol NavigationRouting: AnyObject {
    /// The controller to install as the window root or to present modally.
    var rootViewController: UIViewController { get }
    /// Whether a screen is presented modally on top of the navigation.
    var isPresenting: Bool { get }

    func setRoot(_ viewController: UIViewController, animated: Bool)
    /// `onPop` runs when the screen leaves the stack through the Back button or the swipe gesture.
    func push(_ viewController: UIViewController, animated: Bool, onPop: (() -> Void)?)
    /// Removes the top screen. Its `onPop` runs, as with the Back button.
    func pop(animated: Bool)
    /// Swaps the top screen for another one, without running the old screen's `onPop`. Used when a
    /// flow's first step gives way to its real first screen, such as the recovery opening the status.
    func replaceTop(with viewController: UIViewController, animated: Bool, onPop: (() -> Void)?)
    func popToRoot(animated: Bool)
    func present(_ viewController: UIViewController, animated: Bool)
    func dismiss(animated: Bool, completion: (() -> Void)?)
}
