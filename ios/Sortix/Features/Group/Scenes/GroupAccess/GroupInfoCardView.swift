import UIKit

/// The card at the top of the access screen: the group name, the location and the date, the gift
/// value, and the organizer's notes below a hairline, always last. Only the details the organizer
/// filled in are shown.
///
/// Location and date share one line, location on the leading side and date on the trailing side,
/// while both fit. When they do not, at larger text sizes or with a long location, each one takes
/// a line of its own, both on the leading side.
final class GroupInfoCardView: UIView {
    private let titleLabel = UILabel()
    private let locationItem = IconLabelView(icon: .location)
    private let dateItem = IconLabelView(icon: .calendar)
    /// On its own line below location and date: "Entre: R$ 100,00 e R$ 200,00" does not fit beside them.
    private let giftValueItem = IconLabelView(icon: .giftValue)
    private let detailsStack = UIStackView()
    private let divider = UIView()
    private let notesLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpCard()
        setUpLabels()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupInfoCardView is built in code.")
    }

    /// The label and announcement target for VoiceOver when the screen content appears.
    var titleView: UIView { titleLabel }

    /// - Parameters:
    ///   - location: Hidden when `nil`.
    ///   - date: Already formatted, such as "20 de dez. de 2026". Hidden when `nil`.
    ///   - giftValue: Such as "Até: R$ 200,00". Hidden when `nil`.
    ///   - notes: Hidden, with the hairline above it, when `nil`.
    func configure(title: String, location: String?, date: String?, giftValue: String?, notes: String?) {
        titleLabel.text = title
        locationItem.configure(label: String(localized: .groupRulesLocation), value: location)
        dateItem.configure(label: String(localized: .groupRulesEventDate), value: date)
        detailsStack.isHidden = location == nil && date == nil
        giftValueItem.configure(label: String(localized: .groupRulesGiftValue), value: giftValue)
        notesLabel.text = notes
        notesLabel.isHidden = notes == nil
        divider.isHidden = notes == nil
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateDetailsAxis()
    }

    // MARK: - Details layout

    /// Puts location and date side by side only when both are shown and fit in one line.
    private func updateDetailsAxis() {
        let available = detailsStack.bounds.width
        guard available > 0 else { return }
        let fitsInOneLine = !locationItem.isHidden && !dateItem.isHidden
            && locationItem.singleLineWidth + detailsStack.spacing + dateItem.singleLineWidth <= available
        let axis: NSLayoutConstraint.Axis = fitsInOneLine ? .horizontal : .vertical
        guard detailsStack.axis != axis else { return }
        detailsStack.axis = axis
        detailsStack.alignment = fitsInOneLine ? .center : .leading
        detailsStack.distribution = fitsInOneLine ? .equalSpacing : .fill
        setNeedsLayout()
    }

    // MARK: - Setup

    private func setUpCard() {
        backgroundColor = ColorToken.surface
        layer.cornerRadius = RadiusToken.hero
        layer.cornerCurve = .continuous
        divider.backgroundColor = ColorToken.separator
    }

    private func setUpLabels() {
        titleLabel.font = TypographyToken.title
        titleLabel.textColor = ColorToken.textPrimary
        titleLabel.accessibilityTraits = .header
        notesLabel.font = TypographyToken.footnote
        notesLabel.textColor = ColorToken.textSecondary
        [titleLabel, notesLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpLayout() {
        [locationItem, dateItem].forEach { detailsStack.addArrangedSubview($0) }
        detailsStack.axis = .vertical
        detailsStack.alignment = .leading
        detailsStack.spacing = SpacingToken.small

        let stack = UIStackView(arrangedSubviews: [titleLabel, detailsStack, giftValueItem, divider, notesLabel])
        stack.axis = .vertical
        stack.spacing = SpacingToken.small
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.screenMargin,
            leading: SpacingToken.screenMargin,
            bottom: SpacingToken.screenMargin,
            trailing: SpacingToken.screenMargin
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets) + [
            divider.heightAnchor.constraint(equalToConstant: SizeToken.separatorThickness)
        ])
    }
}

extension GroupInfoCardView {
    /// A small symbol followed by a value, such as the pin and "Casa da vó". VoiceOver reads the
    /// field name and the value, because the symbol alone carries the meaning on screen.
    final class IconLabelView: UIView {
        private let iconView: UIImageView
        private let valueLabel = UILabel()
        private let stack = UIStackView()

        init(icon: IconToken) {
            iconView = UIImageView(image: icon.image)
            super.init(frame: .zero)
            setUpViews()
            setUpLayout()
            isAccessibilityElement = true
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) is not supported; IconLabelView is built in code.")
        }

        /// Width with the value on a single line, used to decide whether two items fit side by side.
        /// Measured from the text, not from the current frame, so a wrapped value still counts whole.
        var singleLineWidth: CGFloat {
            let unbounded = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
            let textWidth = valueLabel.sizeThatFits(unbounded).width
            return ceil(iconView.intrinsicContentSize.width + stack.spacing + textWidth)
        }

        /// Hides the view when `value` is `nil`.
        func configure(label: String, value: String?) {
            valueLabel.text = value
            accessibilityLabel = label
            accessibilityValue = value
            isHidden = value == nil
        }

        private func setUpViews() {
            iconView.tintColor = ColorToken.textSecondary
            iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote)
            iconView.setContentHuggingPriority(.required, for: .horizontal)
            iconView.setContentCompressionResistancePriority(.required, for: .horizontal)
            valueLabel.font = TypographyToken.footnote
            valueLabel.textColor = ColorToken.textSecondary
            valueLabel.adjustsFontForContentSizeCategory = true
            valueLabel.numberOfLines = 0
        }

        private func setUpLayout() {
            [iconView, valueLabel].forEach { stack.addArrangedSubview($0) }
            stack.spacing = SpacingToken.xSmall
            stack.alignment = .firstBaseline
            addSubviewsForAutoLayout(stack)
            NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self))
        }
    }
}
