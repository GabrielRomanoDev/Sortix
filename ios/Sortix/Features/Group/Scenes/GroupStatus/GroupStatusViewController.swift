import UIKit

final class GroupStatusViewController: UIViewController {
    private enum Section {
        case participants
    }

    private typealias Item = ParticipantID
    private typealias StatusCellRegistration = UICollectionView.CellRegistration<ParticipantStatusCell, Item>

    private let viewModel: GroupStatusViewModel
    private lazy var statusView = GroupStatusView(layout: makeLayout())
    private lazy var dataSource = makeDataSource()
    private lazy var recoveryButton = UIBarButtonItem(
        image: IconToken.recoveryLink.image,
        primaryAction: UIAction { [weak self] _ in self?.didTapRecoveryButton() }
    )
    /// The state on screen. Cells and the header read their content from it.
    private var shownState = GroupStatusState()

    init(viewModel: GroupStatusViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupStatusViewController is built in code.")
    }

    override func loadView() {
        view = statusView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpNavigationItem()
        setTexts()
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
    }

    // MARK: - Setup

    /// The title lives in the list header; the bar keeps the group options and the rules button.
    private func setUpNavigationItem() {
        navigationItem.applyPlainAppearance()
        let rulesButton = UIBarButtonItem(
            image: IconToken.about.image,
            primaryAction: UIAction { [weak self] _ in self?.presentRules() }
        )
        rulesButton.accessibilityLabel = String(localized: .groupStatusRulesAccessibilityLabel)
        recoveryButton.accessibilityLabel = String(localized: .groupStatusMenuRecoveryLink)
        let optionsButton = UIBarButtonItem(image: IconToken.options.image, menu: makeOptionsMenu())
        optionsButton.accessibilityLabel = String(localized: .groupStatusMenuAccessibilityLabel)
        navigationItem.rightBarButtonItems = [optionsButton, rulesButton, recoveryButton]
    }

    private func makeOptionsMenu() -> UIMenu {
        let delete = UIAction(
            title: String(localized: .groupStatusMenuDelete),
            image: IconToken.trash.image,
            attributes: .destructive
        ) { [weak self] _ in
            self?.confirmDelete()
        }
        let shareMessage = UIAction(
            title: String(localized: .groupStatusMenuShareMessage),
            image: IconToken.shareMessage.image
        ) { [weak self] _ in
            self?.viewModel.didTapEditShareMessage()
        }
        return UIMenu(children: [shareMessage, delete])
    }

    private func setTexts() {
        statusView.setTexts(privacyNote: String(localized: .groupStatusPrivacyNote))
    }

    private func makeLayout() -> UICollectionViewLayout {
        var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        configuration.separatorConfiguration.color = ColorToken.separator
        configuration.headerMode = .supplementary
        configuration.backgroundColor = ColorToken.background
        return UICollectionViewCompositionalLayout.list(using: configuration)
    }

    // MARK: - Rendering

    private func render(_ state: GroupStatusState) {
        switch state.phase {
        case .loading:
            contentUnavailableConfiguration = UIContentUnavailableConfiguration.loading()
        case .loaded:
            contentUnavailableConfiguration = state.isDeleting ? makeDeletingConfiguration() : nil
            applySnapshot(for: state)
        case .lostAccess:
            contentUnavailableConfiguration = makeLostAccessConfiguration()
        case .failed(let error):
            contentUnavailableConfiguration = makeErrorConfiguration(for: error)
        }
        shownState = state
        let showsContent = state.phase == .loaded && !state.isDeleting
        statusView.setContentHidden(!showsContent)
        navigationItem.rightBarButtonItems?.forEach { $0.isEnabled = showsContent }
        recoveryButton.tintColor = state.highlightsRecoveryLink ? ColorToken.warning : nil
        if state.showsStatusUpdateError {
            presentStatusUpdateError()
        }
        if let error = state.deletionError {
            presentDeletionError(error)
        }
    }

    private func applySnapshot(for state: GroupStatusState) {
        let previousItems = Dictionary(shownState.participants.map { ($0.id, $0) }) { first, _ in first }
        shownState = state

        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections([.participants])
        snapshot.appendItems(state.participants.map(\.id))
        let changedIDs = state.participants
            .filter { previousItems[$0.id] != nil && previousItems[$0.id] != $0 }
            .map(\.id)
        snapshot.reconfigureItems(changedIDs)
        dataSource.apply(snapshot, animatingDifferences: view.window != nil)
        configureVisibleHeader()
    }

    /// The header is not part of the snapshot, so a new count is written into it directly.
    private func configureVisibleHeader() {
        let header = statusView.collectionView.supplementaryView(
            forElementKind: UICollectionView.elementKindSectionHeader,
            at: IndexPath(item: 0, section: 0)
        )
        if let header = header as? GroupStatusHeaderView {
            configure(header)
        }
    }

    // MARK: - Data source

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, Item> {
        let statusCell = StatusCellRegistration { [weak self] cell, _, participantID in
            self?.configure(cell, for: participantID)
        }
        let dataSource = UICollectionViewDiffableDataSource<Section, Item>(
            collectionView: statusView.collectionView
        ) { collectionView, indexPath, participantID in
            collectionView.dequeueConfiguredReusableCell(using: statusCell, for: indexPath, item: participantID)
        }
        let header = UICollectionView.SupplementaryRegistration<GroupStatusHeaderView>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] view, _, _ in
            self?.configure(view)
        }
        dataSource.supplementaryViewProvider = { collectionView, _, indexPath in
            collectionView.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
        }
        return dataSource
    }

    // MARK: - Content

    private func configure(_ header: GroupStatusHeaderView) {
        header.configure(
            title: String(localized: .groupStatusHeroTitle),
            message: String(localized: .groupStatusHeroMessage),
            groupName: shownState.groupName,
            sentCount: String(localized: .groupStatusSectionSentCount(shownState.sentCount, shownState.recipientCount))
        )
    }

    private func configure(_ cell: ParticipantStatusCell, for participantID: ParticipantID) {
        guard let item = shownState.participants.first(where: { $0.id == participantID }) else { return }
        let name = item.status == .organizer ? String(localized: .groupStatusOrganizerName(item.name)) : item.name
        let status = statusText(for: item.status)
        cell.configure(
            name: name,
            status: status,
            colors: ColorToken.avatarColors(at: item.colorIndex),
            action: action(for: item),
            actionWidth: actionWidth,
            accessibilityLabel: String(localized: .groupStatusRowAccessibilityLabel(name, status)),
            onAction: { [weak self] in self?.didTapAction(on: item) }
        )
    }

    private func statusText(for status: GroupStatusItem.Status) -> String {
        switch status {
        case .organizer: String(localized: .groupStatusStatusOrganizer)
        case .notShared: String(localized: .groupStatusStatusNotShared)
        case .shared: String(localized: .groupStatusStatusShared)
        case .revealed: String(localized: .groupStatusStatusRevealed)
        }
    }

    /// Measured from every action the list can show, so "Meu sorteio", "Enviar" and "Reenviar" have
    /// the same width. The accessibility labels do not change the width.
    private var actionWidth: CGFloat {
        ParticipantStatusCell.actionWidth(for: [
            .myDraw(title: String(localized: .groupStatusOrganizerMyDraw)),
            .share(title: String(localized: .groupStatusButtonShare), accessibilityLabel: ""),
            .share(title: String(localized: .groupStatusButtonResend), accessibilityLabel: "")
        ])
    }

    private func action(for item: GroupStatusItem) -> ParticipantStatusCell.Action? {
        switch item.status {
        case .organizer:
            .myDraw(title: String(localized: .groupStatusOrganizerMyDraw))
        case .notShared:
            .share(
                title: String(localized: .groupStatusButtonShare),
                accessibilityLabel: String(localized: .groupStatusButtonShareAccessibilityLabel(item.name))
            )
        case .shared, .revealed:
            // A revealed link still works, so the organizer can send it again (BR-29).
            .share(
                title: String(localized: .groupStatusButtonResend),
                accessibilityLabel: String(localized: .groupStatusButtonResendAccessibilityLabel(item.name))
            )
        }
    }

    private func didTapAction(on item: GroupStatusItem) {
        if item.status == .organizer {
            viewModel.didTapMyDraw()
        } else if item.hasWhatsApp {
            presentSendOptions(for: item)
        } else {
            viewModel.didTapShare(item.id)
        }
    }

    // MARK: - Alerts

    /// "WhatsApp" or "Outros apps" for a person picked from the address book (BR-60).
    private func presentSendOptions(for item: GroupStatusItem) {
        let sheet = UIAlertController(
            title: String(localized: .groupStatusSendOptionsTitle(item.name)),
            message: nil,
            preferredStyle: .actionSheet
        )
        let whatsAppTitle = String(localized: .groupStatusSendOptionsWhatsApp)
        sheet.addAction(UIAlertAction(title: whatsAppTitle, style: .default) { [weak self] _ in
            self?.viewModel.didTapShareOnWhatsApp(item.id)
        })
        let otherAppsTitle = String(localized: .groupStatusSendOptionsOtherApps)
        sheet.addAction(UIAlertAction(title: otherAppsTitle, style: .default) { [weak self] _ in
            self?.viewModel.didTapShare(item.id)
        })
        sheet.addAction(UIAlertAction(title: String(localized: .commonActionCancel), style: .cancel))
        // A safeguard for iPad compatibility mode, like the share sheet.
        sheet.popoverPresentationController?.sourceView = view
        present(sheet, animated: true)
    }

    private func presentRules() {
        var lines = shownState.ruleItems.map { rule in
            String(localized: .groupStatusRulesLine(label(for: rule.kind), rule.value))
        }
        if let notes = shownState.notes {
            lines.append(String(localized: .groupStatusRulesLine(String(localized: .groupRulesNotesLabel), notes)))
        }
        let message = lines.isEmpty ? String(localized: .groupStatusRulesEmpty) : lines.joined(separator: "\n")
        let alert = UIAlertController(
            title: String(localized: .groupStatusRulesTitle),
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionDone), style: .default))
        present(alert, animated: true)
    }

    /// The key button next to the rules: explains the recovery link and offers to share it (BR-46).
    private func didTapRecoveryButton() {
        viewModel.didTapRecoveryLink()
        presentRecoveryInfo()
    }

    private func presentRecoveryInfo() {
        let alert = UIAlertController(
            title: String(localized: .groupStatusRecoveryCardTitle),
            message: String(localized: .groupStatusRecoveryCardMessage),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionCancel), style: .cancel))
        let saveTitle = String(localized: .groupStatusRecoveryCardAction)
        alert.addAction(UIAlertAction(title: saveTitle, style: .default) { [weak self] _ in
            self?.viewModel.didTapSaveRecoveryLink()
        })
        present(alert, animated: true)
    }

    private func label(for kind: GroupRuleItem.Kind) -> String {
        switch kind {
        case .minGiftValue: String(localized: .groupRulesMinValue)
        case .maxGiftValue: String(localized: .groupRulesMaxValue)
        case .eventDate: String(localized: .groupRulesEventDate)
        case .location: String(localized: .groupRulesLocation)
        }
    }

    /// Waits for the share sheet to go away; the state keeps asking until the alert shows.
    private func presentStatusUpdateError() {
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(
            title: nil,
            message: String(localized: .groupStatusErrorStatusUpdate),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionDone), style: .default) { [weak self] _ in
            self?.viewModel.didDismissError()
        })
        present(alert, animated: true)
    }

    private func confirmDelete() {
        let alert = UIAlertController(
            title: String(localized: .groupStatusDeleteTitle(shownState.groupName)),
            message: String(localized: .groupStatusDeleteMessage),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionCancel), style: .cancel))
        let confirmTitle = String(localized: .groupStatusDeleteConfirm)
        let confirm = UIAlertAction(title: confirmTitle, style: .destructive) { [weak self] _ in
            self?.viewModel.didConfirmDelete()
        }
        alert.addAction(confirm)
        present(alert, animated: true)
    }

    private func presentDeletionError(_ error: ServiceError) {
        guard presentedViewController == nil else { return }
        let title = ErrorMessageMapper.title(for: error) ?? .groupStatusDeleteError
        let alert = UIAlertController(
            title: String(localized: title),
            message: String(localized: ErrorMessageMapper.message(for: error)),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionCancel), style: .cancel) { [weak self] _ in
            self?.viewModel.didDismissDeletionError()
        })
        alert.addAction(UIAlertAction(title: String(localized: .commonActionRetry), style: .default) { [weak self] _ in
            self?.viewModel.didConfirmDelete()
        })
        present(alert, animated: true)
    }

    // MARK: - States

    private func makeDeletingConfiguration() -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.loading()
        configuration.text = String(localized: .groupStatusDeleteProgress)
        return configuration
    }

    private func makeLostAccessConfiguration() -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = IconToken.locked.image
        configuration.text = String(localized: .groupStatusErrorLostAccess)
        configuration.button = makeFilledButton(title: String(localized: .groupStatusLostAccessAction))
        configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in
            self?.viewModel.didTapBackToList()
        }
        return configuration
    }

    private func makeErrorConfiguration(for error: ServiceError) -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.mascot(for: error)
        configuration.text = ErrorMessageMapper.title(for: error).map { String(localized: $0) }
        configuration.secondaryText = String(localized: ErrorMessageMapper.message(for: error))
        configuration.button = makeFilledButton(title: String(localized: .commonActionRetry))
        configuration.buttonProperties.primaryAction = UIAction { [weak self] _ in
            self?.viewModel.didTapRetry()
        }
        return configuration
    }

    private func makeFilledButton(title: String) -> UIButton.Configuration {
        var button = UIButton.Configuration.filled()
        button.title = title
        button.baseBackgroundColor = ColorToken.accent
        button.baseForegroundColor = ColorToken.onAccent
        return button
    }
}
