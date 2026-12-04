import UIKit

/// One person on the other participants' list: avatar, name, how many suggestions they added and,
/// when there is something to see, a chevron. The whole row is one button that opens the person's
/// suggestions.
final class GroupMemberRow: UIControl {
    private let avatarView = AvatarView(diameter: SizeToken.avatarMedium)
    private let nameLabel = UILabel()
    private let statusLabel = UILabel()
    private let chevronView = UIImageView(image: IconToken.disclosure.image)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpViews()
        setUpLayout()
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupMemberRow is built in code.")
    }

    override var isHighlighted: Bool {
        didSet {
            backgroundColor = isHighlighted ? ColorToken.pill : .clear
        }
    }

    /// - Parameters:
    ///   - status: Such as "3 sugestões". Hidden when `nil`.
    ///   - showsChevron: Only when the person has suggestions to see.
    ///   - accessibilityLabel: The whole row, such as "Ana, 3 sugestões".
    func configure(
        name: String,
        status: String?,
        showsChevron: Bool,
        colors: ColorToken.AvatarColors,
        accessibilityLabel: String,
        accessibilityHint: String
    ) {
        avatarView.configure(name: name, colors: colors)
        nameLabel.text = name
        statusLabel.text = status
        statusLabel.isHidden = status == nil
        chevronView.alpha = showsChevron ? 1 : 0
        self.accessibilityLabel = accessibilityLabel
        self.accessibilityHint = accessibilityHint
    }

    // MARK: - Setup

    private func setUpViews() {
        nameLabel.font = TypographyToken.body
        nameLabel.textColor = ColorToken.textPrimary
        statusLabel.font = TypographyToken.footnote
        statusLabel.textColor = ColorToken.textSecondary
        [nameLabel, statusLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
        chevronView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)
        chevronView.tintColor = ColorToken.textTertiary
        chevronView.setContentHuggingPriority(.required, for: .horizontal)
        chevronView.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setUpLayout() {
        let labelsStack = UIStackView(arrangedSubviews: [nameLabel, statusLabel])
        labelsStack.axis = .vertical
        labelsStack.spacing = SpacingToken.xxSmall / 2

        let row = UIStackView(arrangedSubviews: [avatarView, labelsStack, chevronView])
        row.spacing = SpacingToken.small
        row.alignment = .center
        // Taps go to the row, not to the views inside it.
        row.isUserInteractionEnabled = false
        addSubviewsForAutoLayout(row)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.medium,
            bottom: SpacingToken.small,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(row.constraintsPinningEdges(to: self, insets: insets) + [
            heightAnchor.constraint(greaterThanOrEqualToConstant: SizeToken.memberRowMinHeight)
        ])
    }
}
