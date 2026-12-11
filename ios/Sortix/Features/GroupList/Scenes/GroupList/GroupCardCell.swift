import UIKit

/// One group as a card of its own: a tinted icon tile, the group name, the date and number of
/// participants, and a chevron.
final class GroupCardCell: UICollectionViewListCell {
    enum Style {
        /// Gift on blue, for groups this device organizes.
        case organized
        /// People on amber, for groups this device takes part in.
        case participating
    }

    private let iconTile = UIView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let chevronView = UIImageView(image: IconToken.disclosure.image)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpIcon()
        setUpLabels()
        setUpLayout()
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupCardCell is built in code.")
    }

    /// - Parameter subtitle: Date and number of participants, such as "24 de dezembro · 8 participantes".
    func configure(style: Style, title: String, subtitle: String) {
        apply(style)
        titleLabel.text = title
        subtitleLabel.text = subtitle
        accessibilityLabel = title
        accessibilityValue = subtitle
    }

    private func apply(_ style: Style) {
        switch style {
        case .organized:
            iconTile.backgroundColor = ColorToken.accentSoft
            iconView.image = IconToken.gift.image
            iconView.tintColor = ColorToken.accent
        case .participating:
            iconTile.backgroundColor = ColorToken.warningSoft
            iconView.image = IconToken.participating.image
            iconView.tintColor = ColorToken.warningStrong
        }
    }

    // MARK: - Setup

    private func setUpIcon() {
        iconTile.layer.cornerRadius = RadiusToken.field
        iconTile.layer.cornerCurve = .continuous
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title3)
        iconView.contentMode = .center
        chevronView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)
        chevronView.tintColor = ColorToken.textTertiary
        chevronView.setContentHuggingPriority(.required, for: .horizontal)
        chevronView.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setUpLabels() {
        titleLabel.font = TypographyToken.headline
        titleLabel.textColor = ColorToken.textPrimary
        subtitleLabel.font = TypographyToken.footnote
        subtitleLabel.textColor = ColorToken.textSecondary
        [titleLabel, subtitleLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpLayout() {
        iconTile.addSubviewsForAutoLayout(iconView)
        NSLayoutConstraint.activate(iconView.constraintsPinningEdges(to: iconTile) + [
            iconTile.widthAnchor.constraint(equalToConstant: SizeToken.iconTile),
            iconTile.heightAnchor.constraint(equalToConstant: SizeToken.iconTile)
        ])

        let labelsStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        labelsStack.axis = .vertical
        labelsStack.spacing = SpacingToken.xxSmall

        let row = UIStackView(arrangedSubviews: [iconTile, labelsStack, chevronView])
        row.spacing = SpacingToken.small
        row.alignment = .center
        contentView.addSubviewsForAutoLayout(row)

        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.medium,
            leading: SpacingToken.medium,
            bottom: SpacingToken.medium,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(row.constraintsPinningEdges(to: contentView, insets: insets))
    }

    // MARK: - Background

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        var background = UIBackgroundConfiguration.listGroupedCell().updated(for: state)
        background.cornerRadius = RadiusToken.card
        backgroundConfiguration = background
    }
}
