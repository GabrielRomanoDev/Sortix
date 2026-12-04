import UIKit

final class MemberWishesViewController: UIViewController {
    private let viewModel: MemberWishesViewModel
    private let wishesView = MemberWishesView()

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
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.title = viewModel.state.memberName
        wishesView.refreshControl.addAction(UIAction { [weak self] _ in
            self?.viewModel.didPullToRefresh()
        }, for: .valueChanged)
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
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
    }

    private func configureContent(with state: MemberWishesState) {
        wishesView.sectionHeader.configure(
            title: String(localized: .revealSectionWishes(state.memberName)),
            detail: state.wishes.isEmpty
                ? nil
                : String(localized: .revealSectionCount(state.wishes.count, FieldLimits.maxWishes))
        )
        if state.wishes.isEmpty {
            wishesView.setCards([
                MessageCardView(
                    message: String(localized: .revealWishesEmpty(state.memberName)),
                    illustration: .sleeping
                )
            ])
        } else {
            wishesView.setCards(state.wishes.map(makeCard(for:)))
        }
        UIAccessibility.post(notification: .layoutChanged, argument: wishesView.sectionHeader)
    }

    private func makeCard(for wish: WishItem) -> UIView {
        let card = WishCardView()
        card.configure(with: wish, onOpenLink: { [weak self] in self?.viewModel.didTapLink(of: wish.id) })
        return card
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
