import UIKit

final class GroupAccessViewController: UIViewController {
    private let viewModel: GroupAccessViewModel
    /// Set after the first appearance, so coming back from another screen reloads the link.
    private var hasAppeared = false
    private lazy var accessView = GroupAccessView(onMyWishes: { [weak self] in
        self?.viewModel.didTapMyWishes()
    })

    init(viewModel: GroupAccessViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupAccessViewController is built in code.")
    }

    override func loadView() {
        view = accessView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.applyPlainAppearance()
        setTexts()
        accessView.revealCard.addAction(UIAction { [weak self] _ in
            self?.viewModel.didTapReveal()
        }, for: .touchUpInside)
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if hasAppeared {
            viewModel.didReturnToScreen()
        }
        hasAppeared = true
    }

    private func setTexts() {
        accessView.myWishesButton.setTitle(String(localized: .groupAccessMyWishes))
    }

    // MARK: - Rendering

    private func render(_ state: GroupAccessState) {
        switch state.phase {
        case .loading:
            contentUnavailableConfiguration = UIContentUnavailableConfiguration.loading()
        case .loaded:
            contentUnavailableConfiguration = nil
            configureContent(with: state)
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
        accessView.setContentHidden(state.phase != .loaded)
    }

    private func configureContent(with state: GroupAccessState) {
        accessView.headerView.setTexts(
            title: state.groupName,
            subtitle: String(localized: .groupAccessSubtitle(participants: state.participantCount))
        )
        accessView.ownerBanner.configure(
            icon: .privacy,
            message: String(localized: .groupAccessOwnerNotice(state.ownerName))
        )
        configureRevealCard(with: state.firstReveal)
        accessView.setRules(makeRulesSection(with: state))
        accessView.setMembers(makeMembersSection(with: state.members))
        UIAccessibility.post(notification: .layoutChanged, argument: accessView.headerView)
    }

    private func configureRevealCard(with firstReveal: GroupAccessState.FirstReveal?) {
        if let firstReveal {
            accessView.revealCard.configure(
                title: String(localized: .groupAccessRevealTitleAgain),
                message: String(localized: .groupAccessRevealedAt(firstReveal.date, firstReveal.time))
            )
        } else {
            accessView.revealCard.configure(
                title: String(localized: .groupAccessRevealTitle),
                message: String(localized: .groupAccessRevealMessage)
            )
        }
    }

    // MARK: - Rules

    private func makeRulesSection(with state: GroupAccessState) -> FormSectionView {
        let section = FormSectionView(header: String(localized: .groupAccessSectionRules))
        for rule in state.ruleItems {
            section.addRow(makeRuleRow(label: label(for: rule.kind), value: rule.value))
        }
        if let notes = state.notes {
            section.addRow(makeParagraphRow(notes))
        }
        if section.rowCount == 0 {
            section.addRow(makeParagraphRow(String(localized: .groupAccessRulesEmpty)))
        }
        return section
    }

    private func makeRuleRow(label: String, value: String) -> UIView {
        var configuration = UIListContentConfiguration.valueCell()
        configuration.text = label
        configuration.secondaryText = value
        configuration.textProperties.font = TypographyToken.callout
        configuration.textProperties.color = ColorToken.textPrimary
        configuration.secondaryTextProperties.font = TypographyToken.headline
        configuration.secondaryTextProperties.color = ColorToken.textPrimary
        configuration.directionalLayoutMargins = rowMargins
        return UIListContentView(configuration: configuration)
    }

    private func makeParagraphRow(_ text: String) -> UIView {
        var configuration = UIListContentConfiguration.cell()
        configuration.text = text
        configuration.textProperties.font = TypographyToken.subheadline
        configuration.textProperties.color = ColorToken.textPrimary
        configuration.directionalLayoutMargins = rowMargins
        return UIListContentView(configuration: configuration)
    }

    // MARK: - Members

    /// One row per member, opening their suggestions (BR-57). Hidden on groups without the list.
    private func makeMembersSection(with members: [GroupAccess.Member]) -> FormSectionView? {
        guard !members.isEmpty else { return nil }
        let section = FormSectionView(
            header: String(localized: .groupAccessSectionMemberWishes),
            footer: String(localized: .groupAccessMemberWishesFooter)
        )
        members.forEach { section.addRow(makeMemberRow($0)) }
        return section
    }

    private func makeMemberRow(_ member: GroupAccess.Member) -> UIView {
        var configuration = UIButton.Configuration.plain()
        configuration.title = member.name
        configuration.image = IconToken.disclosure.image
        configuration.imagePlacement = .trailing
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .footnote)
        configuration.baseForegroundColor = ColorToken.textPrimary
        let chevronColor = ColorToken.textTertiary
        configuration.imageColorTransformer = UIConfigurationColorTransformer { _ in chevronColor }
        configuration.contentInsets = rowMargins
        configuration.titleTextAttributesTransformer = TypographyToken.titleTransformer { TypographyToken.body }
        let button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
            self?.viewModel.didTapMember(member.id)
        })
        button.contentHorizontalAlignment = .fill
        button.accessibilityHint = String(localized: .groupAccessMemberAccessibilityHint)
        return button
    }

    private var rowMargins: NSDirectionalEdgeInsets {
        NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.medium,
            bottom: SpacingToken.small,
            trailing: SpacingToken.medium
        )
    }

    private func label(for kind: GroupRuleItem.Kind) -> String {
        switch kind {
        case .maxGiftValue: String(localized: .groupRulesMaxValue)
        case .eventDate: String(localized: .groupRulesEventDate)
        case .location: String(localized: .groupRulesLocation)
        }
    }

    // MARK: - States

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
