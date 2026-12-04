import UIKit

/// A single secondary text, such as "Carla ainda não adicionou sugestões.". Plain, it sits in a
/// card. With an illustration, it is a centered waiting state led by the mascot on a tinted
/// circle, without the card, as in the mockups.
final class MessageCardView: UIView {
    private let messageLabel = UILabel()
    private let mascotView = UIImageView()

    /// - Parameters:
    ///   - illustration: Shown above the message on `backdrop`. `nil` keeps the plain card.
    ///   - backdrop: Color of the circle behind the mascot.
    init(message: String, illustration: IllustrationToken? = nil, backdrop: UIColor = ColorToken.accentSoft) {
        super.init(frame: .zero)
        setUpLabel()
        setTexts(message: message)
        if let illustration {
            setUpMascotLayout(illustration: illustration, backdrop: backdrop)
        } else {
            setUpCard()
            setUpCardLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; MessageCardView is built in code.")
    }

    private func setTexts(message: String) {
        messageLabel.text = message
    }

    private func setUpCard() {
        backgroundColor = ColorToken.surface
        layer.cornerRadius = RadiusToken.card
        layer.cornerCurve = .continuous
    }

    private func setUpLabel() {
        messageLabel.font = TypographyToken.subheadline
        messageLabel.textColor = ColorToken.textSecondary
        messageLabel.adjustsFontForContentSizeCategory = true
        messageLabel.numberOfLines = 0
    }

    private func setUpCardLayout() {
        addSubviewsForAutoLayout(messageLabel)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.medium,
            leading: SpacingToken.medium,
            bottom: SpacingToken.medium,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(messageLabel.constraintsPinningEdges(to: self, insets: insets))
    }

    private func setUpMascotLayout(illustration: IllustrationToken, backdrop: UIColor) {
        mascotView.image = illustration.imageOnBackdrop(backdrop)
        mascotView.contentMode = .scaleAspectFit
        messageLabel.font = TypographyToken.callout
        messageLabel.textAlignment = .center

        let stack = UIStackView(arrangedSubviews: [mascotView, messageLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = SpacingToken.large
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.large,
            leading: SpacingToken.medium,
            bottom: SpacingToken.large,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets) + [
            mascotView.widthAnchor.constraint(equalToConstant: SizeToken.mascotBackdrop),
            mascotView.heightAnchor.constraint(equalToConstant: SizeToken.mascotBackdrop)
        ])
    }
}
