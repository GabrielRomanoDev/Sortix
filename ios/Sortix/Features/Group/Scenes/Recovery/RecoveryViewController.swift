import UIKit

/// A blank step behind the recovery alerts: loading, the confirmation, and the invalid link or
/// connection error when something fails.
final class RecoveryViewController: UIViewController {
    private let viewModel: RecoveryViewModel
    /// The phase whose alert is on screen or already answered, so each alert shows once.
    private var alertPhase: RecoveryState.Phase?

    init(viewModel: RecoveryViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; RecoveryViewController is built in code.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ColorToken.background
        navigationItem.applyPlainAppearance()
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
    }

    /// An alert cannot show before the screen is in the window, so one that arrived during the
    /// push shows here.
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentAlertIfNeeded(for: viewModel.state.phase)
    }

    // MARK: - Rendering

    private func render(_ state: RecoveryState) {
        switch state.phase {
        case .loading, .claiming, .confirming, .alreadyOrganizer:
            contentUnavailableConfiguration = UIContentUnavailableConfiguration.loading()
        case .invalidLink:
            var configuration = UIContentUnavailableConfiguration.empty()
            configuration.image = IconToken.invalidLink.image
            configuration.text = String(localized: .commonInvalidLinkTitle)
            configuration.secondaryText = String(localized: .commonInvalidLinkMessage)
            contentUnavailableConfiguration = configuration
        case .failed(let error):
            contentUnavailableConfiguration = makeErrorConfiguration(for: error)
        }
        presentAlertIfNeeded(for: state.phase)
    }

    private func presentAlertIfNeeded(for phase: RecoveryState.Phase) {
        guard view.window != nil, presentedViewController == nil, alertPhase != phase else { return }
        switch phase {
        case .confirming(let groupName):
            alertPhase = phase
            presentConfirmation(groupName: groupName)
        case .alreadyOrganizer:
            alertPhase = phase
            presentAlreadyOrganizer()
        default:
            break
        }
    }

    // MARK: - Alerts

    private func presentConfirmation(groupName: String) {
        let alert = UIAlertController(
            title: String(localized: .recoveryConfirmTitle),
            message: String(localized: .recoveryConfirmMessage(groupName)),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionCancel), style: .cancel) { [weak self] _ in
            self?.viewModel.didCancel()
        })
        let recoverTitle = String(localized: .recoveryConfirmAction)
        alert.addAction(UIAlertAction(title: recoverTitle, style: .default) { [weak self] _ in
            self?.viewModel.didConfirm()
        })
        present(alert, animated: true)
    }

    private func presentAlreadyOrganizer() {
        let alert = UIAlertController(
            title: nil,
            message: String(localized: .recoveryAlreadyHere),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionDone), style: .default) { [weak self] _ in
            self?.viewModel.didAcknowledgeAlreadyOrganizer()
        })
        present(alert, animated: true)
    }

    // MARK: - States

    private func makeErrorConfiguration(for error: ServiceError) -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = error == .network ? IconToken.networkError.image : IconToken.genericError.image
        configuration.text = ErrorMessageMapper.title(for: error).map { String(localized: $0) }
        configuration.secondaryText = String(localized: ErrorMessageMapper.message(for: error))
        var button = UIButton.Configuration.filled()
        button.title = String(localized: .commonActionRetry)
        button.baseBackgroundColor = ColorToken.accent
        button.baseForegroundColor = ColorToken.onAccent
        configuration.button = button
        configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in
            self?.viewModel.didTapRetry()
        }
        return configuration
    }
}
