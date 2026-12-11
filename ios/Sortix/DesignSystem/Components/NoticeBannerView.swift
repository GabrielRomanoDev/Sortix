import UIKit

/// A tinted box with an icon or the mascot and a short message, such as "the draw is possible" or
/// a warning before the draw. VoiceOver reads it as regular text.
@MainActor
final class NoticeBannerView: UIView {
    enum Style {
        /// Blue, for good news.
        case positive
        /// Amber, for cautions and problems.
        case warning
    }

    private let iconView = UIImageView()
    private let illustrationView = UIImageView()
    private let messageLabel = UILabel()
    private let stack = UIStackView()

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
        showsIllustration(false)
        setMessage(message)
    }

    /// Leads the message with the mascot instead of a symbol, centered next to the text.
    func configure(illustration: IllustrationToken, message: String) {
        illustrationView.image = illustration.image
        showsIllustration(true)
        setMessage(message)
    }

    func apply(_ style: Style) {
        switch style {
        case .positive:
            backgroundColor = ColorToken.accentSoft
            iconView.tintColor = ColorToken.accent
            messageLabel.textColor = ColorToken.accentStrong
        case .warning:
            backgroundColor = ColorToken.warningSoft
            iconView.tintColor = ColorToken.warningStrong
            messageLabel.textColor = ColorToken.warningStrong
        }
    }

    private func setMessage(_ message: String) {
        messageLabel.text = message
        accessibilityLabel = message
    }

    private func showsIllustration(_ showsIllustration: Bool) {
        iconView.isHidden = showsIllustration
        illustrationView.isHidden = !showsIllustration
        stack.alignment = showsIllustration ? .center : .firstBaseline
    }

    // MARK: - Setup

    private func setUpViews() {
        layer.cornerRadius = RadiusToken.banner
        layer.cornerCurve = .continuous
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .subheadline, scale: .large)
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.setContentCompressionResistancePriority(.required, for: .horizontal)
        illustrationView.contentMode = .scaleAspectFit
        illustrationView.isHidden = true
        messageLabel.font = TypographyToken.subheadline
        messageLabel.adjustsFontForContentSizeCategory = true
        messageLabel.numberOfLines = 0
    }

    private func setUpLayout() {
        [iconView, illustrationView, messageLabel].forEach { stack.addArrangedSubview($0) }
        stack.spacing = SpacingToken.small
        stack.alignment = .firstBaseline
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.medium,
            bottom: SpacingToken.small,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets) + [
            illustrationView.widthAnchor.constraint(equalToConstant: SizeToken.mascotBanner),
            illustrationView.heightAnchor.constraint(equalToConstant: SizeToken.mascotBanner)
        ])
    }
}
