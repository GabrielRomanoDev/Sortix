import UIKit

final class RevealViewController: UIViewController {
    private let viewModel: RevealViewModel
    private let revealView = RevealView()

    init(viewModel: RevealViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; RevealViewController is built in code.")
    }

    override func loadView() {
        view = revealView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpNavigationItem()
        revealView.refreshControl.addAction(UIAction { [weak self] _ in
            self?.viewModel.didPullToRefresh()
        }, for: .valueChanged)
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
    }

    private func setUpNavigationItem() {
        navigationItem.largeTitleDisplayMode = .never
        refreshBarAppearance(overHeader: false)
    }

    /// Over the green header the bar is clear with light buttons. In the other states the screen is
    /// gray, so the bar goes back to its default look and the buttons stay visible.
    private func refreshBarAppearance(overHeader: Bool) {
        guard overHeader else {
            navigationItem.standardAppearance = nil
            navigationItem.scrollEdgeAppearance = nil
            navigationItem.compactAppearance = nil
            return
        }
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        let buttonColor = ColorToken.onAccent
        appearance.buttonAppearance.normal.titleTextAttributes = [.foregroundColor: buttonColor]
        appearance.backButtonAppearance.normal.titleTextAttributes = [.foregroundColor: buttonColor]
        if let chevron = IconToken.back.image?.withTintColor(buttonColor, renderingMode: .alwaysOriginal) {
            appearance.setBackIndicatorImage(chevron, transitionMaskImage: chevron)
        }
        navigationItem.standardAppearance = appearance
        navigationItem.scrollEdgeAppearance = appearance
        navigationItem.compactAppearance = appearance
    }

    // MARK: - Rendering

    private func render(_ state: RevealState) {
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
        revealView.setContentHidden(state.phase != .loaded)
        refreshBarAppearance(overHeader: state.phase == .loaded)
        if !state.isRefreshing {
            revealView.refreshControl.endRefreshing()
        }
    }

    private func configureContent(with state: RevealState) {
        revealView.headerView.configure(
            youDrew: String(localized: .revealYouDrew),
            name: state.receiverName,
            summary: state.rulesSummary.map(summaryText(for:)),
            accessibilitySummary: String(localized: .revealAccessibilitySummary(state.receiverName))
        )
        revealView.sectionHeader.configure(
            title: String(localized: .revealSectionWishes(state.receiverName)),
            detail: state.wishes.isEmpty
                ? nil
                : String(localized: .revealSectionCount(state.wishes.count, FieldLimits.maxWishes))
        )
        if state.wishes.isEmpty {
            revealView.setCards([makeEmptyCard(name: state.receiverName)])
        } else {
            revealView.setCards(state.wishes.map(makeCard(for:)))
        }
        UIAccessibility.post(notification: .layoutChanged, argument: revealView.headerView)
    }

    private func summaryText(for summary: RevealState.RulesSummary) -> String {
        switch summary {
        case .maxValue(let value):
            String(localized: .revealRulesSummaryMaxValue(value))
        case .eventDate(let date):
            String(localized: .revealRulesSummaryEventDate(date))
        case .both(let value, let date):
            String(localized: .revealRulesSummaryBoth(value, date))
        }
    }

    private func makeCard(for wish: WishItem) -> UIView {
        let card = WishCardView()
        let pills = [
            wish.size.map { String(localized: .wishSize($0)) },
            wish.color.map { String(localized: .wishColor($0)) }
        ].compactMap { $0 }
        card.configure(
            description: wish.description,
            pills: pills,
            notes: wish.notes,
            linkDomain: wish.linkDomain,
            linkAccessibilityHint: String(localized: .wishLinkAccessibilityHint),
            onOpenLink: { [weak self] in self?.viewModel.didTapLink(of: wish.id) }
        )
        return card
    }

    private func makeEmptyCard(name: String) -> UIView {
        let label = UILabel()
        label.text = String(localized: .revealWishesEmpty(name))
        label.font = TypographyToken.subheadline
        label.textColor = ColorToken.textSecondary
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        let card = UIView()
        card.backgroundColor = ColorToken.surface
        card.layer.cornerRadius = RadiusToken.card
        card.layer.cornerCurve = .continuous
        card.addSubviewsForAutoLayout(label)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.medium,
            leading: SpacingToken.medium,
            bottom: SpacingToken.medium,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(label.constraintsPinningEdges(to: card, insets: insets))
        return card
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
