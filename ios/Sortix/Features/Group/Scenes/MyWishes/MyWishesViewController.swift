import UIKit

final class MyWishesViewController: UIViewController {
    /// Each suggestion gets a section of its own, so every card has its own background and space
    /// around it. The first section's header holds the intro text.
    private typealias Section = WishID
    private typealias Item = WishID

    private let viewModel: MyWishesViewModel
    private lazy var wishesView = MyWishesView(
        layout: makeLayout(),
        onAdd: { [weak self] in self?.viewModel.didTapAdd() }
    )
    private lazy var dataSource = makeDataSource()
    /// The last state shown. Cells read their content from it.
    private var renderedState = MyWishesState()

    init(viewModel: MyWishesViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; MyWishesViewController is built in code.")
    }

    override func loadView() {
        view = wishesView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.applyPlainAppearance()
        setTexts()
        wishesView.collectionView.delegate = self
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        viewModel.onAnnouncement = { [weak self] announcement in
            self?.announce(announcement)
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
    }

    private func setTexts() {
        navigationItem.title = String(localized: .myWishesTitle)
        wishesView.setTexts(
            addTitle: String(localized: .myWishesButtonAdd),
            limitMessage: String(localized: .myWishesLimitReached(FieldLimits.maxWishes))
        )
    }

    // MARK: - List

    private func makeLayout() -> UICollectionViewLayout {
        let backgroundColor = ColorToken.background
        return UICollectionViewCompositionalLayout { [weak self] sectionIndex, environment in
            let hasHeader = sectionIndex == 0
            var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
            configuration.headerMode = hasHeader ? .supplementary : .none
            configuration.backgroundColor = backgroundColor
            configuration.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
                self?.swipeActions(at: indexPath)
            }
            let section = NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
            section.contentInsets.top = hasHeader ? SpacingToken.xxSmall : 0
            section.contentInsets.bottom = SpacingToken.small
            return section
        }
    }

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, Item> {
        let cellRegistration = UICollectionView.CellRegistration<WishCardCell, Item> { [weak self] cell, _, id in
            self?.configure(cell, for: id)
        }
        let headerRegistration = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { header, _, _ in
            var content = UIListContentConfiguration.groupedHeader()
            content.text = String(localized: .myWishesIntro)
            content.textProperties.font = TypographyToken.subheadline
            content.textProperties.color = ColorToken.textSecondary
            header.contentConfiguration = content
        }
        let dataSource = UICollectionViewDiffableDataSource<Section, Item>(
            collectionView: wishesView.collectionView
        ) { collectionView, indexPath, id in
            collectionView.dequeueConfiguredReusableCell(using: cellRegistration, for: indexPath, item: id)
        }
        dataSource.supplementaryViewProvider = { collectionView, _, indexPath in
            collectionView.dequeueConfiguredReusableSupplementary(using: headerRegistration, for: indexPath)
        }
        return dataSource
    }

    private func configure(_ cell: WishCardCell, for id: WishID) {
        guard let wish = renderedState.wishes.first(where: { $0.id == id }) else { return }
        let pills = [
            wish.size.map { String(localized: .wishSize($0)) },
            wish.color.map { String(localized: .wishColor($0)) }
        ].compactMap { $0 }
        cell.cardView.configure(
            description: wish.description,
            pills: pills,
            notes: wish.notes,
            linkDomain: wish.linkDomain,
            linkAccessibilityHint: String(localized: .wishLinkAccessibilityHint),
            onOpenLink: { [weak self] in self?.viewModel.didTapLink(of: id) }
        )
        cell.accessibilityCustomActions = [
            UIAccessibilityCustomAction(name: String(localized: .myWishesActionEdit)) { [weak self] _ in
                self?.viewModel.didTapEdit(id)
                return true
            },
            UIAccessibilityCustomAction(name: String(localized: .myWishesActionRemove)) { [weak self] _ in
                self?.confirmRemove(id)
                return true
            }
        ]
    }

    // MARK: - Rendering

    private func render(_ state: MyWishesState) {
        let previousState = renderedState
        renderedState = state
        switch state.phase {
        case .loading:
            contentUnavailableConfiguration = UIContentUnavailableConfiguration.loading()
        case .loaded:
            contentUnavailableConfiguration = state.wishes.isEmpty ? makeEmptyConfiguration() : nil
        case .invalidLink:
            contentUnavailableConfiguration = makeMessageConfiguration(
                icon: .invalidLink,
                title: String(localized: .commonInvalidLinkTitle),
                message: String(localized: .commonInvalidLinkMessage)
            )
        case .organizerBlocked:
            contentUnavailableConfiguration = makeMessageConfiguration(
                icon: .privacy,
                title: String(localized: .groupAccessOrganizerBlockedTitle),
                message: String(localized: .groupAccessOrganizerBlockedMessage)
            )
        case .failed(let error):
            contentUnavailableConfiguration = makeErrorConfiguration(for: error)
        }
        wishesView.setContentHidden(state.phase != .loaded || state.wishes.isEmpty)
        if state.phase == .loaded && !state.wishes.isEmpty {
            wishesView.setLimitReached(state.isLimitReached)
        }
        applySnapshot(for: state, previousState: previousState)
        if let error = state.removalError, previousState.removalError == nil {
            presentRemovalError(error)
        }
    }

    private func applySnapshot(for state: MyWishesState, previousState: MyWishesState) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        for wish in state.wishes {
            snapshot.appendSections([wish.id])
            snapshot.appendItems([wish.id], toSection: wish.id)
        }
        // An edited card is measured again, so a longer description makes it grow.
        let previousWishes = Dictionary(uniqueKeysWithValues: previousState.wishes.map { ($0.id, $0) })
        let changedIDs = state.wishes.filter { previousWishes[$0.id] != nil && previousWishes[$0.id] != $0 }.map(\.id)
        snapshot.reloadItems(changedIDs)
        dataSource.apply(snapshot, animatingDifferences: view.window != nil)
    }

    // MARK: - Swipe and removal

    private func swipeActions(at indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard let id = dataSource.itemIdentifier(for: indexPath) else { return nil }
        let remove = UIContextualAction(
            style: .destructive,
            title: String(localized: .myWishesActionRemove)
        ) { [weak self] _, _, completion in
            self?.confirmRemove(id)
            completion(true)
        }
        let edit = UIContextualAction(
            style: .normal,
            title: String(localized: .myWishesActionEdit)
        ) { [weak self] _, _, completion in
            self?.viewModel.didTapEdit(id)
            completion(true)
        }
        edit.backgroundColor = ColorToken.accent
        return UISwipeActionsConfiguration(actions: [remove, edit])
    }

    private func confirmRemove(_ id: WishID) {
        let alert = UIAlertController(
            title: String(localized: .myWishesRemoveTitle),
            message: String(localized: .myWishesRemoveMessage(viewModel.description(of: id) ?? "")),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionCancel), style: .cancel))
        let removeTitle = String(localized: .myWishesActionRemove)
        alert.addAction(UIAlertAction(title: removeTitle, style: .destructive) { [weak self] _ in
            self?.viewModel.didConfirmRemove(id)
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

    private func announce(_ announcement: MyWishesViewModel.Announcement) {
        let text = switch announcement {
        case .saved: String(localized: .myWishesAnnouncementSaved)
        case .removed: String(localized: .myWishesAnnouncementRemoved)
        }
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    // MARK: - States

    private func makeEmptyConfiguration() -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = IconToken.gift.image
        configuration.text = String(localized: .myWishesEmpty)
        configuration.secondaryText = String(localized: .myWishesIntro)
        var button = UIButton.Configuration.filled()
        button.title = String(localized: .myWishesButtonAdd)
        button.image = IconToken.add.image
        button.imagePadding = SpacingToken.xSmall
        button.baseBackgroundColor = ColorToken.accent
        button.baseForegroundColor = ColorToken.onAccent
        configuration.button = button
        configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in
            self?.viewModel.didTapAdd()
        }
        return configuration
    }

    private func makeMessageConfiguration(
        icon: IconToken,
        title: String,
        message: String
    ) -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = icon.image
        configuration.text = title
        configuration.secondaryText = message
        return configuration
    }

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

// MARK: - Selection

extension MyWishesViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let id = dataSource.itemIdentifier(for: indexPath) else { return }
        viewModel.didTapEdit(id)
    }
}
