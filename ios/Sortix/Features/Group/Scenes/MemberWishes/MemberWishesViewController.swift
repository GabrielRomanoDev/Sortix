import UIKit

final class MemberWishesViewController: UIViewController {
    private let viewModel: MemberWishesViewModel
    private let wishesView = MemberWishesView()
    /// Keeps a failed removal from showing its alert twice.
    private var renderedState: MemberWishesState?

    init(viewModel: MemberWishesViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; MemberWishesViewController is built in code.")
    }

    override func loadView() {
        view = wishesView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // The name is the screen's large title, in the content, as on the other screens of the mockups.
        navigationItem.applyPlainAppearance()
        wishesView.titleLabel.text = viewModel.state.memberName
        wishesView.refreshControl.addAction(UIAction { [weak self] _ in
            self?.viewModel.didPullToRefresh()
        }, for: .valueChanged)
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        viewModel.onWishRemoved = {
            UIAccessibility.post(notification: .announcement, argument: String(localized: .myWishesAnnouncementRemoved))
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
    }

    // MARK: - Rendering

    private func render(_ state: MemberWishesState) {
        switch state.phase {
        case .loading:
            contentUnavailableConfiguration = UIContentUnavailableConfiguration.loading()
        case .loaded:
            contentUnavailableConfiguration = nil
            configureContent(with: state)
        case .failed(let error):
            contentUnavailableConfiguration = makeErrorConfiguration(for: error)
        }
        wishesView.setContentHidden(state.phase != .loaded)
        if !state.isRefreshing {
            wishesView.refreshControl.endRefreshing()
        }
        if let error = state.removalError, renderedState?.removalError == nil {
            presentRemovalError(error)
        }
        renderedState = state
    }

    private func configureContent(with state: MemberWishesState) {
        wishesView.sectionHeader.configure(
            title: String(localized: .memberWishesSectionTitle),
            detail: state.giftValue.map { String(localized: .giftValueSummary($0.text)) }
        )
        if state.wishes.isEmpty {
            wishesView.setCards([
                MessageCardView(
                    message: String(localized: .revealWishesEmpty(state.memberName)),
                    illustration: .sleeping
                )
            ])
        } else {
            wishesView.setCards(state.wishes.map { makeCard(for: $0, canRemove: state.canRemoveWishes) })
        }
        UIAccessibility.post(notification: .layoutChanged, argument: wishesView.titleLabel)
    }

    private func makeCard(for wish: WishItem, canRemove: Bool) -> UIView {
        let card = WishCardView()
        card.configure(with: wish, onOpenLink: { [weak self] in self?.viewModel.didTapLink(of: wish.id) })
        card.setOptions(
            onReport: { [weak self] in self?.viewModel.didTapReport(of: wish.id) },
            onRemove: canRemove ? { [weak self] in self?.confirmRemoval(of: wish.id) } : nil
        )
        return card
    }

    // MARK: - Removal

    private func confirmRemoval(of id: WishID) {
        let alert = UIAlertController(
            title: String(localized: .myWishesRemoveTitle),
            message: String(localized: .memberWishesRemoveMessage(
                viewModel.description(of: id) ?? "",
                viewModel.state.memberName
            )),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionCancel), style: .cancel))
        let removeTitle = String(localized: .myWishesActionRemove)
        alert.addAction(UIAlertAction(title: removeTitle, style: .destructive) { [weak self] _ in
            self?.viewModel.didConfirmRemoval(of: id)
        })
        present(alert, animated: true)
    }

    private func presentRemovalError(_ error: ServiceError) {
        let alert = UIAlertController(
            title: ErrorMessageMapper.title(for: error).map { String(localized: $0) },
            message: String(localized: ErrorMessageMapper.message(for: error)),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionDone), style: .default) { [weak self] _ in
            self?.viewModel.didDismissRemovalError()
        })
        present(alert, animated: true)
    }

    private func makeErrorConfiguration(for error: ServiceError) -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.mascot(for: error)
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
