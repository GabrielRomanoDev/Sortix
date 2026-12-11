import UIKit

/// A small symbol followed by a value, such as the pin and "Casa da vó". VoiceOver reads the
/// field name and the value, because the symbol alone carries the meaning on screen.
@MainActor
final class IconLabelView: UIView {
    private let iconView: InlineIconView
    private let valueLabel = UILabel()
    private let stack = UIStackView()

    init(icon: IconToken) {
        iconView = InlineIconView(icon: icon)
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
