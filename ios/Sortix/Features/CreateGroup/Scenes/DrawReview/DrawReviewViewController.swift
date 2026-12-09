import UIKit

final class DrawReviewViewController: UIViewController {
    private let viewModel: DrawReviewViewModel
    private lazy var reviewView = DrawReviewView(
        onEdit: { [weak self] in self?.viewModel.didTapEditRules() },
        onDraw: { [weak self] in self?.viewModel.didTapDraw() }
    )
    /// The last state shown, used to react only to what just changed.
    private var renderedState: DrawReviewState?

    init(viewModel: DrawReviewViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; DrawReviewViewController is built in code.")
    }

    override func loadView() {
        view = reviewView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpNavigationItem()
        setUpTexts()
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
    }

    // MARK: - Setup

    /// The bar shows the step; the title lives in the header.
    private func setUpNavigationItem() {
        navigationItem.applyPlainAppearance()
        navigationItem.title = String(localized: .createGroupStep(3, CreateGroupStep.total))
    }

    private func setUpTexts() {
        reviewView.headerView.setTexts(title: String(localized: .drawReviewTitle))
        reviewView.summaryCard.setTexts(
            editTitle: String(localized: .drawReviewEdit),
            editAccessibilityLabel: String(localized: .drawReviewEditAccessibilityLabel)
        )
        reviewView.lockedBanner.configure(icon: .locked, message: String(localized: .drawReviewWarningLocked))
        reviewView.threeParticipantsBanner.configure(
            icon: .privacy,
            message: String(localized: .drawReviewWarningThreeParticipants)
        )
    }

    // MARK: - Rendering

    private func render(_ state: DrawReviewState) {
        reviewView.summaryCard.configure(
            title: state.groupName,
            rules: state.ruleItems.map { (label: label(for: $0.kind), value: $0.value) },
            notes: state.notes
        )
        reviewView.configureCounts(
            participantsTitle: String(localized: .drawReviewSummaryParticipants),
            participants: state.participantCount.formatted(.number.locale(viewModel.locale)),
            restrictionsTitle: String(localized: .drawReviewSummaryRestrictions),
            restrictions: state.restrictionCount.formatted(.number.locale(viewModel.locale))
        )
        reviewView.threeParticipantsBanner.isHidden = !state.showsThreeParticipantsWarning
        renderFeasibility(state.feasibility)
        renderDrawing(state)
        if let error = state.error, renderedState?.error == nil {
            presentErrorAlert(for: error)
        }
        renderedState = state
    }

    private func renderFeasibility(_ feasibility: DrawReviewState.Feasibility) {
        let banner = reviewView.feasibilityBanner
        switch feasibility {
        case .checking:
            banner.isHidden = true
        case .possible:
            banner.apply(.positive)
            banner.configure(illustration: .thumbsUp, message: String(localized: .drawReviewFeasible))
            banner.isHidden = false
        case .impossible(let problem):
            banner.apply(.warning)
            banner.configure(icon: .impossible, message: message(for: problem))
            banner.isHidden = false
            // The reason is read as soon as it appears (section 5.5).
            if renderedState?.feasibility != feasibility {
                UIAccessibility.post(notification: .layoutChanged, argument: banner)
            }
        }
    }

    /// While drawing, the button spins and nothing else can be touched, including Back.
    private func renderDrawing(_ state: DrawReviewState) {
        let button = reviewView.drawButton
        let title: LocalizedStringResource = state.feasibility == .checking
            ? .drawReviewButtonChecking
            : .drawReviewButtonDraw
        button.setTitle(String(localized: title))
        button.showsActivityIndicator = state.isDrawing
        button.isEnabled = state.isDrawEnabled || state.isDrawing
        reviewView.formView.isUserInteractionEnabled = !state.isDrawing
        navigationItem.hidesBackButton = state.isDrawing
    }

    private func presentErrorAlert(for error: ServiceError) {
        // Without internet, the message explains that a draw already saved will show in the list.
        let message: LocalizedStringResource = error == .network
            ? .drawReviewErrorNetwork
            : ErrorMessageMapper.message(for: error)
        let alert = UIAlertController(
            title: String(localized: .drawReviewErrorTitle),
            message: String(localized: message),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: .commonActionCancel), style: .cancel) { [weak self] _ in
            self?.viewModel.didDismissError()
        })
        let retry = UIAlertAction(title: String(localized: .commonActionRetry), style: .default) { [weak self] _ in
            self?.viewModel.didTapRetry()
        }
        alert.addAction(retry)
        alert.preferredAction = retry
        present(alert, animated: true)
    }

    // MARK: - Texts

    private func label(for kind: DrawReviewState.RuleItem.Kind) -> String {
        switch kind {
        case .minGiftValue: String(localized: .groupRulesMinValue)
        case .maxGiftValue: String(localized: .groupRulesMaxValue)
        case .eventDate: String(localized: .groupRulesEventDate)
        case .location: String(localized: .groupRulesLocation)
        }
    }

    private func message(for problem: DrawProblem) -> String {
        switch problem {
        case .receiverWithoutGivers(let name):
            String(localized: .drawFailureReceiverWithoutGivers(name))
        case .giverWithoutReceivers(let name):
            String(localized: .drawFailureGiverWithoutReceivers(name))
        case .receiversShareTooFewGivers(let receivers, let givers):
            String(localized: .drawFailureReceiversShareTooFewGivers(receivers, givers))
        case .onlyMutualPairs:
            String(localized: .drawFailureOnlyMutualPairs)
        case .searchLimitReached:
            String(localized: .drawFailureSearchLimitReached)
        }
    }
}
