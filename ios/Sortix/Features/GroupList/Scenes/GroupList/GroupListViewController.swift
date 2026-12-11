import UIKit

final class GroupListViewController: UIViewController {
    /// Each group gets a section of its own, so every card has its own background and space around
    /// it. The first card of each role carries the section title.
    private typealias Section = GroupID
    private typealias Item = GroupID
    private typealias CardCellRegistration = UICollectionView.CellRegistration<GroupCardCell, Item>

    private let viewModel: GroupListViewModel
    private lazy var listView = GroupListView(
        layout: makeLayout(),
        onCreate: { [weak self] in self?.viewModel.didTapCreateGroup() }
    )
    private lazy var dataSource = makeDataSource()
    /// The groups on screen. Cells and headers read their content from them.
    private var organized: [GroupListItem] = []
    private var participating: [GroupListItem] = []

    init(viewModel: GroupListViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupListViewController is built in code.")
    }

    override func loadView() {
        view = listView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpNavigationItem()
        setTexts()
        setUpCollectionView()
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
    }

    // MARK: - Setup

    /// The title lives in the header; the bar keeps only the "About" menu.
    private func setUpNavigationItem() {
        navigationItem.applyPlainAppearance()
        navigationItem.backButtonTitle = String(localized: .groupListBackButton)
        navigationItem.leftBarButtonItem = makeAboutButton()
    }

    private func setTexts() {
        listView.headerView.setTexts(
            title: String(localized: .groupListTitle),
            subtitle: String(localized: .groupListSubtitle)
        )
        listView.addButton.accessibilityLabel = String(localized: .groupListCreateButtonAccessibilityLabel)
        listView.createButton.setTitle(String(localized: .groupListCreateButtonTitle))
    }

    private func setUpCollectionView() {
        listView.collectionView.delegate = self
        listView.refreshControl.addAction(UIAction { [weak self] _ in
            self?.viewModel.didPullToRefresh()
        }, for: .valueChanged)
    }

    private func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { [weak self] sectionIndex, environment in
            let hasHeader = self?.headerTitle(forSection: sectionIndex) != nil
            var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
            configuration.separatorConfiguration.color = ColorToken.separator
            configuration.headerMode = hasHeader ? .supplementary : .none
            let section = NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
            section.contentInsets.top = hasHeader ? SpacingToken.xxSmall : 0
            section.contentInsets.bottom = SpacingToken.small - 2
            return section
        }
    }

    private func makeAboutButton() -> UIBarButtonItem {
        let button = UIBarButtonItem(image: IconToken.about.image, menu: makeAboutMenu())
        button.accessibilityLabel = String(localized: .aboutButtonAccessibilityLabel)
        return button
    }

    private func makeAboutMenu() -> UIMenu {
        let privacy = UIAction(title: String(localized: .aboutMenuPrivacy)) { [weak self] _ in
            self?.viewModel.didTapPrivacyPolicy()
        }
        let support = UIAction(title: String(localized: .aboutMenuSupport)) { [weak self] _ in
            self?.viewModel.didTapSupport()
        }
        let terms = UIAction(title: String(localized: .aboutMenuTerms)) { [weak self] _ in
            self?.viewModel.didTapTerms()
        }
        let version = UIAction(
            title: String(localized: .aboutMenuVersion(viewModel.appVersion)),
            attributes: .disabled
        ) { _ in }
        let icons = UIAction(title: String(localized: .aboutMenuIcons), attributes: .disabled) { _ in }
        return UIMenu(children: [privacy, terms, support, version, icons])
    }

    // MARK: - Rendering

    private func render(_ state: GroupListState) {
        switch state {
        case .loading:
            listView.stateView.configuration = UIContentUnavailableConfiguration.loading()
        case .empty:
            listView.stateView.configuration = makeEmptyConfiguration()
        case .loaded(let organized, let participating):
            applySnapshot(organized: organized, participating: participating)
        case .failed(let error):
            listView.stateView.configuration = makeErrorConfiguration(for: error)
        }
        listView.setListHidden(!isLoaded(state))
        if state != .loading {
            listView.refreshControl.endRefreshing()
        }
    }

    private func isLoaded(_ state: GroupListState) -> Bool {
        if case .loaded = state {
            return true
        }
        return false
    }

    private func applySnapshot(organized: [GroupListItem], participating: [GroupListItem]) {
        var previousItems: [GroupID: GroupListItem] = [:]
        for item in self.organized + self.participating {
            previousItems[item.groupID] = item
        }
        let previousHeaderIDs = headerGroupIDs()
        self.organized = organized
        self.participating = participating

        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        for item in organized + participating {
            snapshot.appendSections([item.groupID])
            snapshot.appendItems([item.groupID], toSection: item.groupID)
        }
        // Groups keep their identity, so the ones whose content changed are reloaded. When another
        // group becomes the first of a role, every section is reloaded so the titles move with it.
        if previousHeaderIDs != headerGroupIDs() {
            snapshot.reloadSections(snapshot.sectionIdentifiers)
        } else {
            let changedIDs = (organized + participating)
                .filter { previousItems[$0.groupID] != nil && previousItems[$0.groupID] != $0 }
                .map(\.groupID)
            snapshot.reloadItems(changedIDs)
        }
        dataSource.apply(snapshot, animatingDifferences: view.window != nil)
    }

    /// The groups that carry a section title: the first organized and the first joined group.
    private func headerGroupIDs() -> [GroupID?] {
        [organized.first?.groupID, participating.first?.groupID]
    }

    // MARK: - Data source

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, Item> {
        let cardCell = CardCellRegistration { [weak self] cell, _, groupID in
            self?.configure(cell, forGroup: groupID)
        }
        let dataSource = UICollectionViewDiffableDataSource<Section, Item>(
            collectionView: listView.collectionView
        ) { collectionView, indexPath, groupID in
            collectionView.dequeueConfiguredReusableCell(using: cardCell, for: indexPath, item: groupID)
        }
        let header = UICollectionView.SupplementaryRegistration<ListSectionHeaderView>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] view, _, indexPath in
            view.configure(title: self?.headerTitle(forSection: indexPath.section) ?? "", detail: nil)
        }
        dataSource.supplementaryViewProvider = { collectionView, _, indexPath in
            collectionView.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
        }
        return dataSource
    }

    // MARK: - Content

    private func headerTitle(forSection section: Int) -> String? {
        if !organized.isEmpty && section == 0 {
            return String(localized: .groupListSectionOrganized)
        }
        if !participating.isEmpty && section == organized.count {
            return String(localized: .groupListSectionParticipating)
        }
        return nil
    }

    private func configure(_ cell: GroupCardCell, forGroup groupID: GroupID) {
        if let item = organized.first(where: { $0.groupID == groupID }) {
            cell.configure(style: .organized, title: item.name, subtitle: subtitle(for: item))
        } else if let item = participating.first(where: { $0.groupID == groupID }) {
            cell.configure(style: .participating, title: item.name, subtitle: subtitle(for: item))
        }
    }

    /// "24 de dezembro · 8 participantes", or "Sem data definida · 8 participantes".
    private func subtitle(for item: GroupListItem) -> String {
        let date = item.formattedDate ?? String(localized: .groupListCellNoDate)
        return String(localized: .groupListCellSubtitle(date, participants: item.participantCount))
    }

    /// The "Criar novo grupo" button below already offers the way out, so the state has no button.
    private func makeEmptyConfiguration() -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.mascot(.confused)
        configuration.text = String(localized: .groupListEmptyTitle)
        configuration.secondaryText = String(localized: .groupListEmptyMessage)
        return configuration
    }

    private func makeErrorConfiguration(for error: ServiceError) -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.mascot(for: error)
        setErrorTexts(for: error, in: &configuration)
        configuration.button = makeFilledButton(title: String(localized: .commonActionRetry))
        configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in
            self?.viewModel.didTapRetry()
        }
        return configuration
    }

    private func setErrorTexts(for error: ServiceError, in configuration: inout UIContentUnavailableConfiguration) {
        if error == .network {
            configuration.text = String(localized: .commonErrorNetworkTitle)
            configuration.secondaryText = String(localized: .commonErrorNetworkMessage)
        } else {
            configuration.text = String(localized: .groupListErrorMessage)
            configuration.secondaryText = String(localized: ErrorMessageMapper.message(for: error))
        }
    }

    private func makeFilledButton(title: String) -> UIButton.Configuration {
        var button = UIButton.Configuration.filled()
        button.title = title
        button.baseBackgroundColor = ColorToken.accent
        button.baseForegroundColor = ColorToken.onAccent
        return button
    }
}

// MARK: - Selection

extension GroupListViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let groupID = dataSource.itemIdentifier(for: indexPath) else { return }
        viewModel.didSelectGroup(groupID)
    }
}
