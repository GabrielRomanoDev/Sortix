import UIKit

/// The large amber card that leads to the reveal: a capsule with whose link it is, the mascot,
/// "Pressione para revelar quem você tirou" and, after the first reveal, when it happened. The
/// whole card is one button.
final class RevealCardView: UIControl {
    private let ownerPill = UIView()
    private let ownerAvatar = AvatarView(diameter: SizeToken.avatarMini)
    private let ownerLabel = UILabel()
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

    override func layoutSubviews() {
        super.layoutSubviews()
        ownerPill.layer.cornerRadius = ownerPill.bounds.height / 2
    }

    /// - Parameters:
    ///   - ownerName: Shown in the capsule, with its initial.
    ///   - ownerLabel: Such as "Link de Gabriel".
    ///   - message: When the owner first revealed, or `nil` before that.
    func configure(ownerName: String, ownerLabel: String, title: String, message: String?) {
        ownerAvatar.configure(name: ownerName, colors: ColorToken.AvatarColors(
            background: ColorToken.accentSoft,
            foreground: ColorToken.accent
        ))
        self.ownerLabel.text = ownerLabel
        titleLabel.text = title
        messageLabel.text = message
        messageLabel.isHidden = message == nil
        // The owner is read in the note below the card, so the card keeps to the action.
        accessibilityLabel = title
        accessibilityValue = message
    }

    // MARK: - Setup

    private func setUpCard() {
        backgroundColor = ColorToken.warningSoft
        layer.cornerRadius = RadiusToken.hero
        layer.cornerCurve = .continuous
        ownerPill.backgroundColor = ColorToken.surface
        mascotView.contentMode = .scaleAspectFit
    }

    private func setUpLabels() {
        ownerLabel.font = TypographyToken.footnoteEmphasized
        titleLabel.font = TypographyToken.cardTitle
        messageLabel.font = TypographyToken.footnote
        [ownerLabel, titleLabel, messageLabel].forEach { label in
            label.textColor = ColorToken.warningStrong
            label.textAlignment = .center
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
        
        ownerLabel.textColor = ColorToken.textPrimary
    }

    private func setUpLayout() {
        let pillStack = UIStackView(arrangedSubviews: [ownerAvatar, ownerLabel])
        pillStack.spacing = SpacingToken.xSmall
        pillStack.alignment = .center
        ownerPill.addSubviewsForAutoLayout(pillStack)
        let pillInsets = NSDirectionalEdgeInsets(
            top: SpacingToken.xxSmall,
            leading: SpacingToken.xxSmall,
            bottom: SpacingToken.xxSmall,
            trailing: SpacingToken.small
        )
        NSLayoutConstraint.activate(pillStack.constraintsPinningEdges(to: ownerPill, insets: pillInsets))

        let stack = UIStackView(arrangedSubviews: [ownerPill, mascotView, titleLabel, messageLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = SpacingToken.small
        // Taps go to the card, not to the views inside it.
        stack.isUserInteractionEnabled = false
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.medium,
            leading: SpacingToken.screenMargin,
            bottom: SpacingToken.screenMargin,
            trailing: SpacingToken.screenMargin
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets) + [
            mascotView.widthAnchor.constraint(equalToConstant: SizeToken.mascotCard),
            mascotView.heightAnchor.constraint(equalToConstant: SizeToken.mascotCard)
        ])
    }
}
