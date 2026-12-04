import UIKit

/// One person on the other participants' list: avatar, name and a chevron. The whole row is one
/// button that opens the person's suggestions.
final class GroupMemberRow: UIControl {
    private let avatarView = AvatarView(diameter: SizeToken.avatarMedium)
    private let nameLabel = UILabel()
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

    func configure(name: String, colors: ColorToken.AvatarColors, accessibilityHint: String) {
        avatarView.configure(name: name, colors: colors)
        nameLabel.text = name
        accessibilityLabel = name
        self.accessibilityHint = accessibilityHint
    }

    // MARK: - Setup

    private func setUpViews() {
        nameLabel.font = TypographyToken.body
        nameLabel.textColor = ColorToken.textPrimary
        nameLabel.adjustsFontForContentSizeCategory = true
        nameLabel.numberOfLines = 0
        chevronView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)
        chevronView.tintColor = ColorToken.textTertiary
        chevronView.setContentHuggingPriority(.required, for: .horizontal)
        chevronView.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setUpLayout() {
        let row = UIStackView(arrangedSubviews: [avatarView, nameLabel, chevronView])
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
            heightAnchor.constraint(greaterThanOrEqualToConstant: SizeToken.rowMinHeight)
        ])
    }
}
