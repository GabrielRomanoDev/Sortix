import UIKit

/// The large amber card that leads to the reveal: the mascot, "Revelar quem você tirou" and a short
/// message below it. The whole card is one button.
final class RevealCardView: UIControl {
    private let mascotView = UIImageView(image: IllustrationToken.idle.image)
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()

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
        fatalError("init(coder:) is not supported; RevealCardView is built in code.")
    }

    override var isHighlighted: Bool {
        didSet {
            backgroundColor = isHighlighted ? ColorToken.inactive : ColorToken.warningSoft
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
        backgroundColor = ColorToken.warningSoft
        layer.cornerRadius = RadiusToken.hero
        layer.cornerCurve = .continuous
        mascotView.contentMode = .scaleAspectFit
    }

    private func setUpLabels() {
        titleLabel.font = TypographyToken.cardTitle
        messageLabel.font = TypographyToken.subheadline
        [titleLabel, messageLabel].forEach { label in
            label.textColor = ColorToken.warningStrong
            label.textAlignment = .center
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpLayout() {
        let stack = UIStackView(arrangedSubviews: [mascotView, titleLabel, messageLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = SpacingToken.small
        // Taps go to the card, not to the labels inside it.
        stack.isUserInteractionEnabled = false
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.large,
            leading: SpacingToken.medium,
            bottom: SpacingToken.large,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets) + [
            mascotView.widthAnchor.constraint(equalToConstant: SizeToken.mascotCard),
            mascotView.heightAnchor.constraint(equalToConstant: SizeToken.mascotCard)
        ])
    }
}
