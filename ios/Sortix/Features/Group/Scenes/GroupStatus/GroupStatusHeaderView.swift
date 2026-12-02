import UIKit

/// The top of the status list: the gift in a circle, "Sorteio feito!" with its message, and the
/// list title with the group name and how many links were sent.
final class GroupStatusHeaderView: UICollectionReusableView {
    private let iconCircle = UIView()
    private let iconView = UIImageView(image: IconToken.gift.image)
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let groupNameLabel = UILabel()
    private let sentCountLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpIcon()
        setUpLabels()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupStatusHeaderView is built in code.")
    }

    /// - Parameters:
    ///   - groupName: Shown in uppercase as the list title.
    ///   - sentCount: Such as "2 de 4 enviados".
    func configure(title: String, message: String, groupName: String, sentCount: String) {
        titleLabel.text = title
        messageLabel.text = message
        groupNameLabel.text = groupName.uppercased()
        groupNameLabel.accessibilityLabel = groupName
        sentCountLabel.text = sentCount
    }

    // MARK: - Setup

    private func setUpIcon() {
        iconCircle.backgroundColor = ColorToken.accentSoft
        iconCircle.layer.cornerRadius = SizeToken.heroIcon / 2
        iconView.tintColor = ColorToken.accent
        iconView.contentMode = .center
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: SizeToken.heroSymbol)
        iconCircle.isAccessibilityElement = false
    }

    private func setUpLabels() {
        titleLabel.font = TypographyToken.title
        titleLabel.textColor = ColorToken.textPrimary
        titleLabel.accessibilityTraits = .header
        messageLabel.font = TypographyToken.subheadline
        messageLabel.textColor = ColorToken.textSecondary
        [titleLabel, messageLabel].forEach { $0.textAlignment = .center }

        groupNameLabel.font = TypographyToken.sectionHeader
        groupNameLabel.textColor = ColorToken.textSecondary
        groupNameLabel.accessibilityTraits = .header
        sentCountLabel.font = TypographyToken.footnote
        sentCountLabel.textColor = ColorToken.textSecondary
        sentCountLabel.textAlignment = .right
        sentCountLabel.setContentHuggingPriority(.required, for: .horizontal)

        [titleLabel, messageLabel, groupNameLabel, sentCountLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpLayout() {
        iconCircle.addSubviewsForAutoLayout(iconView)
        NSLayoutConstraint.activate(iconView.constraintsPinningEdges(to: iconCircle) + [
            iconCircle.widthAnchor.constraint(equalToConstant: SizeToken.heroIcon),
            iconCircle.heightAnchor.constraint(equalToConstant: SizeToken.heroIcon)
        ])

        let heroStack = UIStackView(arrangedSubviews: [iconCircle, titleLabel, messageLabel])
        heroStack.axis = .vertical
        heroStack.alignment = .center
        heroStack.spacing = SpacingToken.small

        let listTitleRow = UIStackView(arrangedSubviews: [groupNameLabel, sentCountLabel])
        listTitleRow.spacing = SpacingToken.small
        listTitleRow.alignment = .firstBaseline
        listTitleRow.isLayoutMarginsRelativeArrangement = true
        listTitleRow.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: 0,
            leading: SpacingToken.xxSmall,
            bottom: 0,
            trailing: SpacingToken.xxSmall
        )

        let stack = UIStackView(arrangedSubviews: [heroStack, listTitleRow])
        stack.axis = .vertical
        stack.spacing = SpacingToken.large
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: 0,
            bottom: SpacingToken.xSmall,
            trailing: 0
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets))
    }
}
