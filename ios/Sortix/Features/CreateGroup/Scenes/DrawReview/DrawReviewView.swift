import UIKit

/// Step 3 of the creation flow: the header with the full progress bar, the summary card, the
/// counts, the notices and the "Sortear" button at the bottom.
final class DrawReviewView: UIView {
    let headerView = ScreenHeaderView(step: (current: 3, total: CreateGroupStep.total))
    let formView = FormScrollView()
    let summaryCard: GroupSummaryCardView
    /// "Possible" or the reason it is impossible. Hidden while checking.
    let feasibilityBanner = NoticeBannerView(style: .positive)
    let lockedBanner = NoticeBannerView(style: .warning)
    let threeParticipantsBanner = NoticeBannerView(style: .warning)
    let drawButton: PrimaryButton

    private let countsSection = FormSectionView()
    private let participantsRow = UIListContentView(configuration: .valueCell())
    private let restrictionsRow = UIListContentView(configuration: .valueCell())

    /// - Parameters:
    ///   - onEdit: Called by "Editar" on the summary card. Assign it with `[weak self]`.
    ///   - onDraw: Called by the bottom button. Assign it with `[weak self]`.
    init(onEdit: @escaping @MainActor () -> Void, onDraw: @escaping @MainActor () -> Void) {
        summaryCard = GroupSummaryCardView(onEdit: onEdit)
        drawButton = PrimaryButton(title: "", image: IconToken.draw.image, action: onDraw)
        super.init(frame: .zero)
        setUpSections()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; DrawReviewView is built in code.")
    }

    /// The two rows of the counts card, such as "Participantes 5" and "Restrições 1".
    func configureCounts(
        participantsTitle: String,
        participants: String,
        restrictionsTitle: String,
        restrictions: String
    ) {
        participantsRow.configuration = makeCountConfiguration(title: participantsTitle, value: participants)
        restrictionsRow.configuration = makeCountConfiguration(title: restrictionsTitle, value: restrictions)
    }

    private func makeCountConfiguration(title: String, value: String) -> UIListContentConfiguration {
        var configuration = UIListContentConfiguration.valueCell()
        configuration.text = title
        configuration.secondaryText = value
        configuration.textProperties.font = TypographyToken.body
        configuration.textProperties.color = ColorToken.textPrimary
        configuration.secondaryTextProperties.font = TypographyToken.body
        configuration.secondaryTextProperties.color = ColorToken.textSecondary
        configuration.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.medium,
            bottom: SpacingToken.small,
            trailing: SpacingToken.medium
        )
        return configuration
    }

    // MARK: - Setup

    private func setUpSections() {
        countsSection.addRow(participantsRow)
        countsSection.addRow(restrictionsRow)
        feasibilityBanner.isHidden = true

        formView.sectionSpacing = SpacingToken.medium
        [summaryCard, countsSection, feasibilityBanner, lockedBanner, threeParticipantsBanner].forEach { view in
            formView.addArrangedSubview(view)
        }
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        let stack = UIStackView(arrangedSubviews: [headerView, formView, FooterActionView(button: drawButton)])
        stack.axis = .vertical
        addSubviewsForAutoLayout(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor)
        ])
    }
}
