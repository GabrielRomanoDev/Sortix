import UIKit

final class WishFormViewController: UIViewController {
    private let viewModel: WishFormViewModel
    private let formView = WishFormView()
    private lazy var saveItem = UIBarButtonItem(
        title: String(localized: .commonActionSave),
        image: nil,
        primaryAction: UIAction { [weak self] _ in self?.viewModel.didTapSave() },
        menu: nil
    )
    private lazy var savingItem = makeSavingItem()
    /// The last state shown, used to announce only errors that just appeared.
    private var renderedState: WishFormState?

    init(viewModel: WishFormViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; WishFormViewController is built in code.")
    }

    override func loadView() {
        view = formView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpNavigationItem()
        setUpFieldActions()
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Swiping the sheet down with changes asks first (section 5.10).
        navigationController?.presentationController?.delegate = self
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if viewModel.mode == .add {
            formView.descriptionRow.textField.becomeFirstResponder()
        }
    }

    // MARK: - Setup

    private func setUpNavigationItem() {
        navigationItem.applyPlainAppearance()
        navigationItem.title = viewModel.mode == .add
            ? String(localized: .wishFormTitleAdd)
            : String(localized: .wishFormTitleEdit)
        saveItem.style = .done
        navigationItem.rightBarButtonItem = saveItem
        let cancelAction = UIAction { [weak self] _ in
            self?.cancel()
        }
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: cancelAction)
    }

    private func setUpFieldActions() {
        formView.descriptionRow.onTextChange = { [weak self] text in
            self?.viewModel.didChangeDescription(text)
        }
        formView.sizeRow.onTextChange = { [weak self] text in
            self?.viewModel.didChangeSize(text)
        }
        formView.colorRow.onTextChange = { [weak self] text in
            self?.viewModel.didChangeColor(text)
        }
        formView.linkRow.onTextChange = { [weak self] text in
            self?.viewModel.didChangeLink(text)
        }
        formView.notesRow.onTextChange = { [weak self] text in
            self?.viewModel.didChangeNotes(text)
        }
        formView.descriptionRow.onReturn = { [weak self] in
            self?.formView.sizeRow.textField.becomeFirstResponder()
        }
        formView.sizeRow.onReturn = { [weak self] in
            self?.formView.colorRow.textField.becomeFirstResponder()
        }
        formView.colorRow.onReturn = { [weak self] in
            self?.formView.linkRow.textField.becomeFirstResponder()
        }
        formView.linkRow.onReturn = { [weak self] in
            self?.formView.notesRow.textView.becomeFirstResponder()
        }
    }

    private func makeSavingItem() -> UIBarButtonItem {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.startAnimating()
        return UIBarButtonItem(customView: indicator)
    }

    // MARK: - Rendering

    private func render(_ state: WishFormState) {
        formView.setGiftValue(state.giftValue?.text)
        formView.descriptionRow.configure(
            text: state.draft.description,
            errorMessage: descriptionMessage(for: state.descriptionError)
        )
        formView.sizeRow.configure(text: state.draft.size, errorMessage: textMessage(for: state.sizeError))
        formView.colorRow.configure(text: state.draft.color, errorMessage: textMessage(for: state.colorError))
        formView.linkRow.configure(text: state.draft.link, errorMessage: linkMessage(for: state.linkError))
        formView.notesRow.configure(text: state.draft.notes, errorMessage: textMessage(for: state.notesError))

        saveItem.isEnabled = state.isSaveEnabled
        navigationItem.rightBarButtonItem = state.isSaving ? savingItem : saveItem
        navigationItem.leftBarButtonItem?.isEnabled = !state.isSaving
        formView.formView.isUserInteractionEnabled = !state.isSaving
        isModalInPresentation = state.hasChanges || state.isSaving

        announceNewError(in: state)
        if let error = state.saveError, renderedState?.saveError == nil {
            presentSaveError(error)
        }
        renderedState = state
    }

    // MARK: - Error messages

    private func descriptionMessage(for error: ValidationError?) -> String? {
        if error == .empty {
            return String(localized: .wishFormDescriptionErrorEmpty)
        }
        return textMessage(for: error)
    }

    private func linkMessage(for error: ValidationError?) -> String? {
        if error == .invalidLink {
            return String(localized: .wishFormLinkErrorInvalid)
        }
        return textMessage(for: error)
    }

    /// The errors every text field can have: too long or offensive (BR-61).
    private func textMessage(for error: ValidationError?) -> String? {
        switch error {
        case .tooLong(let limit): String(localized: .validationTooLong(limit))
        case .offensiveContent: String(localized: .wishFormErrorOffensive)
        default: nil
        }
    }

    private func presentSaveError(_ error: ServiceError) {
        let alert = UIAlertController(
            title: ErrorMessageMapper.title(for: error).map { String(localized: $0) },
            message: String(localized: ErrorMessageMapper.message(for: error)),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionDone), style: .default) { [weak self] _ in
            self?.viewModel.didDismissSaveError()
        })
        present(alert, animated: true)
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

    // MARK: - Accessibility

    /// VoiceOver reads an error as soon as it appears (section 5.10).
    private func announceNewError(in state: WishFormState) {
        let rows: [(error: ValidationError?, previous: ValidationError?, view: UIView)] = [
            (state.descriptionError, renderedState?.descriptionError, formView.descriptionRow),
            (state.sizeError, renderedState?.sizeError, formView.sizeRow),
            (state.colorError, renderedState?.colorError, formView.colorRow),
            (state.linkError, renderedState?.linkError, formView.linkRow),
            (state.notesError, renderedState?.notesError, formView.notesRow)
        ]
        guard let row = rows.first(where: { $0.error != nil && $0.previous == nil }) else { return }
        UIAccessibility.post(notification: .layoutChanged, argument: row.view)
    }
}

// MARK: - Swipe down

extension WishFormViewController: UIAdaptivePresentationControllerDelegate {
    /// Called when a swipe is refused because of `isModalInPresentation`.
    func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
        guard !viewModel.state.isSaving else { return }
        confirmDiscard()
    }
}
