import UIKit

/// The person's own suggestions on the access screen: a pencil tile, "Suas sugestões de presente",
/// a line that changes with how many they added, five segments filled up to that number and the
/// button that opens the list.
final class MyWishesCardView: UIView {
    let actionButton: PrimaryButton

    private let iconTile = UIView()
    private let iconView = UIImageView(image: IconToken.edit.image)
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let segmentsStack = UIStackView()

    /// - Parameter onAction: Called by the button. Assign it with `[weak self]`.
    init(onAction: @escaping @MainActor () -> Void) {
        actionButton = PrimaryButton(title: "", action: onAction)
        super.init(frame: .zero)
        setUpCard()
        setUpLabels()
        setUpSegments()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; MyWishesCardView is built in code.")
    }

    /// - Parameters:
    ///   - count: Suggestions added so far, filling that many segments.
    ///   - progressLabel: Read by VoiceOver for the segments, such as "2 de 5 sugestões".
    func configure(title: String, message: String, count: Int, progressLabel: String, action: String) {
        titleLabel.text = title
        messageLabel.text = message
        actionButton.setTitle(action)
        segmentsStack.accessibilityLabel = progressLabel
        for (index, segment) in segmentsStack.arrangedSubviews.enumerated() {
            segment.backgroundColor = index < count ? ColorToken.accent : ColorToken.separator
        }
    }

    // MARK: - Setup

    private func setUpCard() {
        backgroundColor = ColorToken.surface
        layer.cornerRadius = RadiusToken.hero
        layer.cornerCurve = .continuous
        iconTile.backgroundColor = ColorToken.accentSoft
        iconTile.layer.cornerRadius = RadiusToken.field
        iconTile.layer.cornerCurve = .continuous
        iconView.tintColor = ColorToken.accent
        iconView.contentMode = .center
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .medium)
    }

    private func setUpLabels() {
        titleLabel.font = TypographyToken.headline
        titleLabel.textColor = ColorToken.textPrimary
        titleLabel.accessibilityTraits = .header
        messageLabel.font = TypographyToken.footnote
        messageLabel.textColor = ColorToken.textSecondary
        [titleLabel, messageLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpSegments() {
        segmentsStack.distribution = .fillEqually
        segmentsStack.spacing = SpacingToken.xSmall
        segmentsStack.isAccessibilityElement = true
        for _ in 0..<FieldLimits.maxWishes {
            let segment = UIView()
            segment.layer.cornerRadius = SizeToken.wishProgressHeight / 2
            segmentsStack.addArrangedSubview(segment)
        }
    }

    private func setUpLayout() {
        iconTile.addSubviewsForAutoLayout(iconView)
        NSLayoutConstraint.activate(iconView.constraintsPinningEdges(to: iconTile) + [
            iconTile.widthAnchor.constraint(equalToConstant: SizeToken.wishIconTile),
            iconTile.heightAnchor.constraint(equalToConstant: SizeToken.wishIconTile),
            segmentsStack.heightAnchor.constraint(equalToConstant: SizeToken.wishProgressHeight)
        ])

        let labelsStack = UIStackView(arrangedSubviews: [titleLabel, messageLabel])
        labelsStack.axis = .vertical
        labelsStack.spacing = SpacingToken.xxSmall

        let headerRow = UIStackView(arrangedSubviews: [iconTile, labelsStack])
        headerRow.spacing = SpacingToken.small
        headerRow.alignment = .top

        let stack = UIStackView(arrangedSubviews: [headerRow, segmentsStack, actionButton])
        stack.axis = .vertical
        stack.spacing = SpacingToken.medium
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.medium,
            leading: SpacingToken.screenMargin,
            bottom: SpacingToken.screenMargin,
            trailing: SpacingToken.screenMargin
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets))
    }
}
