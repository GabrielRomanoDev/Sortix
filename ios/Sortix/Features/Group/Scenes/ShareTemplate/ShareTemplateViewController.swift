import UIKit

final class ShareTemplateViewController: UIViewController {
    private let viewModel: ShareTemplateViewModel
    private lazy var templateView = ShareTemplateView(
        footer: String(localized: .shareTemplateFooter(
            viewModel.tokens.name,
            viewModel.tokens.groupName,
            viewModel.tokens.link
        )),
        onRestore: { [weak self] in self?.viewModel.didTapRestoreDefault() }
    )
    private lazy var saveItem = UIBarButtonItem(
        title: String(localized: .commonActionSave),
        image: nil,
        primaryAction: UIAction { [weak self] _ in self?.viewModel.didTapSave() },
        menu: nil
    )

    init(viewModel: ShareTemplateViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; ShareTemplateViewController is built in code.")
    }

    override func loadView() {
        view = templateView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpNavigationItem()
        setTexts()
        templateView.textRow.onTextChange = { [weak self] text in
            self?.viewModel.didChangeText(text)
        }
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        render(viewModel.state)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Swiping the sheet down with changes asks first.
        navigationController?.presentationController?.delegate = self
    }

    // MARK: - Setup

    private func setUpNavigationItem() {
        navigationItem.applyPlainAppearance()
        navigationItem.title = String(localized: .shareTemplateTitle)
        saveItem.style = .done
        navigationItem.rightBarButtonItem = saveItem
        let cancelAction = UIAction { [weak self] _ in
            self?.cancel()
        }
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: cancelAction)
    }

    private func setTexts() {
        templateView.linkNotice.configure(
            icon: .genericError,
            message: String(localized: .shareTemplateLinkMissing(viewModel.tokens.link))
        )
    }

    // MARK: - Rendering

    private func render(_ state: ShareTemplateState) {
        let errorMessage: String? = if case .tooLong(let limit) = state.error {
            String(localized: .validationTooLong(limit))
        } else {
            nil
        }
        templateView.textRow.configure(text: state.text, errorMessage: errorMessage)
        templateView.linkNotice.isHidden = state.includesLink
        templateView.restoreButton.isEnabled = !state.isDefault
        saveItem.isEnabled = state.isSaveEnabled
        isModalInPresentation = state.hasChanges
    }

    // MARK: - Leaving

    private func cancel() {
        if viewModel.state.hasChanges {
            confirmDiscard()
        } else {
            viewModel.didTapCancel()
        }
    }

    private func confirmDiscard() {
        let alert = UIAlertController(
            title: String(localized: .commonDiscardChangesTitle),
            message: nil,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionCancel), style: .cancel))
        let discardTitle = String(localized: .commonDiscardChangesConfirm)
        alert.addAction(UIAlertAction(title: discardTitle, style: .destructive) { [weak self] _ in
            self?.viewModel.didTapCancel()
        })
        present(alert, animated: true)
    }
}

extension ShareTemplateViewController: UIAdaptivePresentationControllerDelegate {
    /// Called when a swipe is refused because of `isModalInPresentation`.
    func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
        confirmDiscard()
    }
}
