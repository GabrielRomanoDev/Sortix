import UIKit

/// One gift suggestion as a card: the description in bold, size and color as pills, the notes and
/// the link's site, which opens the link.
final class WishCardView: UIView {
    private let descriptionLabel = UILabel()
    private let pillsStack = UIStackView()
    /// The pills plus an empty view after them, so the pills keep their own width.
    private lazy var pillsRow = UIStackView(arrangedSubviews: [pillsStack, UIView()])
    private let notesLabel = UILabel()
    private let linkButton = UIButton(configuration: .plain())
    private var onOpenLink: (@MainActor () -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpCard()
        setUpLabels()
        setUpLinkButton()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; WishCardView is built in code.")
    }

    /// - Parameters:
    ///   - pills: Filled-in size and color, already formatted, such as "Tamanho: M".
    ///   - linkAccessibilityHint: "Abre o link da sugestão".
    ///   - onOpenLink: Called by the link line. Assign it with `[weak self]`.
    func configure(
        description: String,
        pills: [String],
        notes: String?,
        linkDomain: String?,
        linkAccessibilityHint: String,
        onOpenLink: @escaping @MainActor () -> Void
    ) {
        descriptionLabel.text = description
        setPills(pills)
        notesLabel.text = notes
        notesLabel.isHidden = notes == nil
        linkButton.configuration?.title = linkDomain
        linkButton.isHidden = linkDomain == nil
        linkButton.accessibilityHint = linkAccessibilityHint
        self.onOpenLink = onOpenLink
    }

    // MARK: - Content

    private func setPills(_ pills: [String]) {
        pillsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for text in pills {
            pillsStack.addArrangedSubview(makePill(text))
        }
        pillsRow.isHidden = pills.isEmpty
    }

    private func makePill(_ text: String) -> UIView {
        let label = UILabel()
        label.text = text
        label.font = TypographyToken.footnote
        label.textColor = ColorToken.textPrimary
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        let pill = UIView()
        pill.backgroundColor = ColorToken.pill
        pill.layer.cornerRadius = RadiusToken.tag
        pill.layer.cornerCurve = .continuous
        pill.addSubviewsForAutoLayout(label)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.xxSmall,
            leading: SpacingToken.xSmall,
            bottom: SpacingToken.xxSmall,
            trailing: SpacingToken.xSmall
        )
        NSLayoutConstraint.activate(label.constraintsPinningEdges(to: pill, insets: insets))
        return pill
    }

    // MARK: - Setup

    private func setUpCard() {
        backgroundColor = ColorToken.surface
        layer.cornerRadius = RadiusToken.card
        layer.cornerCurve = .continuous
    }

    private func setUpLabels() {
        descriptionLabel.font = TypographyToken.headline
        descriptionLabel.textColor = ColorToken.textPrimary
        notesLabel.font = TypographyToken.subheadline
        notesLabel.textColor = ColorToken.textSecondary
        [descriptionLabel, notesLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpLinkButton() {
        var configuration = UIButton.Configuration.plain()
        configuration.image = IconToken.externalLink.image
        configuration.imagePlacement = .trailing
        configuration.imagePadding = SpacingToken.xxSmall
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .footnote)
        configuration.baseForegroundColor = ColorToken.accent
        configuration.contentInsets = .zero
        let font = TypographyToken.subheadline
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = font
            return attributes
        }
        linkButton.configuration = configuration
        linkButton.contentHorizontalAlignment = .leading
        linkButton.accessibilityTraits = .link
        linkButton.addAction(UIAction { [weak self] _ in
            self?.onOpenLink?()
        }, for: .primaryActionTriggered)
    }

    private func setUpLayout() {
        pillsStack.spacing = SpacingToken.xSmall
        pillsStack.alignment = .leading

        let stack = UIStackView(arrangedSubviews: [descriptionLabel, pillsRow, notesLabel, linkButton])
        stack.axis = .vertical
        stack.spacing = SpacingToken.xSmall
        stack.alignment = .fill
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.medium,
            bottom: SpacingToken.small,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets) + [
            linkButton.heightAnchor.constraint(greaterThanOrEqualToConstant: SizeToken.minimumTouchTarget)
        ])
    }
}
