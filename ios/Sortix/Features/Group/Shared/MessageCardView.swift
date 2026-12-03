import UIKit

/// A card with a single secondary text, such as "Carla ainda não adicionou sugestões.".
final class MessageCardView: UIView {
    private let messageLabel = UILabel()

    init(message: String) {
        super.init(frame: .zero)
        setUpCard()
        setUpLabel()
        setTexts(message: message)
        setUpLayout()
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

    private func setUpLayout() {
        addSubviewsForAutoLayout(messageLabel)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.medium,
            leading: SpacingToken.medium,
            bottom: SpacingToken.medium,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(messageLabel.constraintsPinningEdges(to: self, insets: insets))
    }
}
