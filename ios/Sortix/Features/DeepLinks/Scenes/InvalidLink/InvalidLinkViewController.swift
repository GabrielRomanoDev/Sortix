import UIKit

/// Shown when a Universal Link has a malformed token, without any request (flow 4.5). The screen is
/// static, so it has no ViewModel: the Back button returns to the list.
final class InvalidLinkViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ColorToken.background
        navigationItem.applyPlainAppearance()
        contentUnavailableConfiguration = UIContentUnavailableConfiguration.invalidLink()
    }
}
