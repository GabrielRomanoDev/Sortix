import UIKit

/// A tinted box with an icon and a short message, such as "the draw is possible" or a warning
/// before the draw. VoiceOver reads it as regular text.
@MainActor
final class NoticeBannerView: UIView {
    enum Style {
        /// Green, for good news.
        case positive
        /// Amber, for cautions and problems.
        case warning
    }

    private let iconView = UIImageView()
    private let messageLabel = UILabel()

    init(style: Style) {
        super.init(frame: .zero)
        setUpViews()
        setUpLayout()
        apply(style)
        isAccessibilityElement = true
        accessibilityTraits = .staticText
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; NoticeBannerView is built in code.")
    }

    func configure(icon: IconToken, message: String) {
        iconView.image = icon.image
        messageLabel.text = message
        accessibilityLabel = message
    }

    func apply(_ style: Style) {
        switch style {
        case .positive:
            backgroundColor = ColorToken.accentSoft
            iconView.tintColor = ColorToken.accent
            messageLabel.textColor = ColorToken.accent
        case .warning:
            backgroundColor = ColorToken.warningSoft
            iconView.tintColor = ColorToken.warning
            messageLabel.textColor = ColorToken.warning
        }
    }

    // MARK: - Setup

    private func setUpViews() {
        layer.cornerRadius = RadiusToken.banner
        layer.cornerCurve = .continuous
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .subheadline, scale: .large)
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.setContentCompressionResistancePriority(.required, for: .horizontal)
        messageLabel.font = TypographyToken.subheadline
        messageLabel.adjustsFontForContentSizeCategory = true
        messageLabel.numberOfLines = 0
    }

    private func setUpLayout() {
        let stack = UIStackView(arrangedSubviews: [iconView, messageLabel])
        stack.spacing = SpacingToken.small
        stack.alignment = .firstBaseline
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.medium,
            bottom: SpacingToken.small,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets))
    }
}
