import UIKit

final class GroupAccessViewController: UIViewController {
    private let viewModel: GroupAccessViewModel
    /// Set after the first appearance, so coming back from another screen reloads the link.
    private var hasAppeared = false
    private lazy var accessView = GroupAccessView(onMyWishes: { [weak self] in
        self?.viewModel.didTapMyWishes()
    })
    /// Shown only on the organizer's own link: opens the status screen to send the links again.
    private lazy var statusButton: UIBarButtonItem = {
        let button = UIBarButtonItem(
            image: IconToken.sendLinks.image,
            primaryAction: UIAction { [weak self] _ in self?.viewModel.didTapGroupStatus() }
        )
        button.accessibilityLabel = String(localized: .groupAccessStatusAccessibilityLabel)
        return button
    }()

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
        accessView.membersCard.addAction(UIAction { [weak self] _ in
            self?.viewModel.didTapMembers()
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
        accessView.membersCard.configure(
            title: String(localized: .groupAccessSectionMemberWishes),
            message: String(localized: .groupAccessMemberWishesFooter)
        )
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
            contentUnavailableConfiguration = UIContentUnavailableConfiguration.invalidLink()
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
        let showsStatusButton = state.phase == .loaded && state.isOrganizer
        navigationItem.rightBarButtonItem = showsStatusButton ? statusButton : nil
    }

    private func configureContent(with state: GroupAccessState) {
        accessView.infoCard.configure(
            title: state.groupName,
            location: state.location,
            date: state.eventDate,
            giftValue: state.giftValue?.text,
            notes: state.notes
        )
        accessView.ownerNoteLabel.text = String(localized: .groupAccessOwnerNotice(state.ownerName))
        configureRevealCard(with: state)
        configureMyWishesCard(with: state.myWishCount)
        // Links created before the member list existed have no one to show (BR-57).
        accessView.membersCard.isHidden = state.members.isEmpty
        UIAccessibility.post(notification: .layoutChanged, argument: accessView.infoCard.titleView)
    }

    private func configureRevealCard(with state: GroupAccessState) {
        // The title stays the same after the first reveal; only the line below it changes (BR-34).
        accessView.revealCard.configure(
            ownerName: state.ownerName,
            ownerLabel: String(localized: .groupAccessRevealOwner(state.ownerName)),
            title: String(localized: .groupAccessRevealTitle),
            message: state.firstReveal.map { String(localized: .groupAccessRevealedAt($0.date, $0.time)) }
        )
    }

    /// The line and the button change with the count, as in the mockups: nothing yet, some, or all 5.
    private func configureMyWishesCard(with count: Int?) {
        let count = count ?? 0
        let limit = FieldLimits.maxWishes
        let message: LocalizedStringResource
        let action: LocalizedStringResource
        switch count {
        case 0:
            message = .groupAccessMyWishesMessageEmpty(limit: limit)
            action = .groupAccessMyWishesActionAdd
        case limit...:
            message = .groupAccessMyWishesMessageFull
            action = .groupAccessMyWishesActionView
        default:
            message = .groupAccessMyWishesMessagePartial(count, limit)
            action = .groupAccessMyWishesActionAddMore
        }
        accessView.myWishesCard.configure(
            title: String(localized: .groupAccessMyWishesTitle),
            message: String(localized: message),
            count: count,
            progressLabel: String(localized: .groupAccessMyWishesProgressAccessibilityLabel(count, limit)),
            action: String(localized: action)
        )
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
