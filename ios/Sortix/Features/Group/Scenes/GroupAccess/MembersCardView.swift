import UIKit

/// The card that opens the other participants' suggestions: an amber icon tile, "Sugestões dos
/// outros participantes", a short hint and a chevron. The whole card is one button.
final class MembersCardView: UIControl {
    private let iconTile = UIView()
    private let iconView = UIImageView(image: IconToken.participating.image)
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let chevronView = UIImageView(image: IconToken.disclosure.image)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpCard()
        setUpLabels()
        setUpLayout()
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; MembersCardView is built in code.")
    }

    override var isHighlighted: Bool {
        didSet {
            backgroundColor = isHighlighted ? ColorToken.pill : ColorToken.surface
        }
    }

    func configure(title: String, message: String) {
        titleLabel.text = title
        messageLabel.text = message
        accessibilityLabel = title
        accessibilityValue = message
    }

    // MARK: - Setup

    private func setUpCard() {
        backgroundColor = ColorToken.surface
        layer.cornerRadius = RadiusToken.hero
        layer.cornerCurve = .continuous
        iconTile.backgroundColor = ColorToken.warningSoft
        iconTile.layer.cornerRadius = RadiusToken.banner
        iconTile.layer.cornerCurve = .continuous
        iconView.tintColor = ColorToken.warning
        iconView.contentMode = .center
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title3)
        chevronView.tintColor = ColorToken.textTertiary
        chevronView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)
        chevronView.setContentHuggingPriority(.required, for: .horizontal)
        chevronView.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setUpLabels() {
        titleLabel.font = TypographyToken.headline
        titleLabel.textColor = ColorToken.textPrimary
        messageLabel.font = TypographyToken.footnote
        messageLabel.textColor = ColorToken.textSecondary
        [titleLabel, messageLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpLayout() {
        iconTile.addSubviewsForAutoLayout(iconView)
        let labelsStack = UIStackView(arrangedSubviews: [titleLabel, messageLabel])
        labelsStack.axis = .vertical
        labelsStack.spacing = SpacingToken.xxSmall / 2

        let row = UIStackView(arrangedSubviews: [iconTile, labelsStack, chevronView])
        row.spacing = SpacingToken.small
        row.alignment = .center
        // Taps go to the card, not to the views inside it.
        row.isUserInteractionEnabled = false
        addSubviewsForAutoLayout(row)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.medium,
            bottom: SpacingToken.small,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(iconView.constraintsPinningEdges(to: iconTile))
        NSLayoutConstraint.activate(row.constraintsPinningEdges(to: self, insets: insets) + [
            iconTile.widthAnchor.constraint(equalToConstant: SizeToken.minimumTouchTarget),
            iconTile.heightAnchor.constraint(equalToConstant: SizeToken.minimumTouchTarget)
        ])
    }
}
