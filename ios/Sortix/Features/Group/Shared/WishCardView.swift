import UIKit

/// One gift suggestion as a card: the description in bold, size and color as pills, the notes and
/// the link's site, which opens the link. Someone else's suggestion also gets an options button
/// with "Denunciar" and, for the organizer, "Remover sugestão" (BR-62, BR-63).
final class WishCardView: UIView {
    private let descriptionLabel = UILabel()
    private let optionsButton = UIButton(configuration: .plain())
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
        setUpOptionsButton()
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

    /// Shows the options button with `menu`, or hides it when `menu` is `nil`.
    /// - Parameter accessibilityLabel: "Opções da sugestão".
    func setOptionsMenu(_ menu: UIMenu?, accessibilityLabel: String) {
        optionsButton.menu = menu
        optionsButton.isHidden = menu == nil
        optionsButton.accessibilityLabel = accessibilityLabel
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
        configuration.titleTextAttributesTransformer = TypographyToken.titleTransformer { TypographyToken.subheadline }
        linkButton.configuration = configuration
        linkButton.contentHorizontalAlignment = .leading
        linkButton.accessibilityTraits = .link
        linkButton.addAction(UIAction { [weak self] _ in
            self?.onOpenLink?()
        }, for: .primaryActionTriggered)
    }

    private func setUpOptionsButton() {
        var configuration = UIButton.Configuration.plain()
        configuration.image = IconToken.options.image
        configuration.baseForegroundColor = ColorToken.textSecondary
        configuration.contentInsets = .zero
        optionsButton.configuration = configuration
        optionsButton.showsMenuAsPrimaryAction = true
        optionsButton.isHidden = true
        optionsButton.setContentHuggingPriority(.required, for: .horizontal)
        optionsButton.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setUpLayout() {
        pillsStack.spacing = SpacingToken.xSmall
        pillsStack.alignment = .leading

        let titleRow = UIStackView(arrangedSubviews: [descriptionLabel, optionsButton])
        titleRow.spacing = SpacingToken.xSmall
        titleRow.alignment = .top

        let stack = UIStackView(arrangedSubviews: [titleRow, pillsRow, notesLabel, linkButton])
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
            linkButton.heightAnchor.constraint(greaterThanOrEqualToConstant: SizeToken.minimumTouchTarget),
            optionsButton.widthAnchor.constraint(greaterThanOrEqualToConstant: SizeToken.minimumTouchTarget),
            optionsButton.heightAnchor.constraint(greaterThanOrEqualToConstant: SizeToken.minimumTouchTarget)
        ])
    }
}
