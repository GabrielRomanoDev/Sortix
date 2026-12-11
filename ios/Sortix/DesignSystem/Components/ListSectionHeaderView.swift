import UIKit

/// A list section header with the uppercase title on the leading side and a short hint on the
/// trailing side, such as "5 PARTICIPANTES" and "Toque para editar". The hint can start with a
/// small symbol, which VoiceOver skips because the text carries the meaning.
///
/// The title and the hint share one line while both fit. When they do not, the hint moves to the
/// line below, on the leading side, so the title has the whole width and wraps only if it still
/// does not fit alone.
@MainActor
final class ListSectionHeaderView: UICollectionReusableView {
    private let titleLabel = UILabel()
    private let detailIconView = InlineIconView()
    private let detailLabel = UILabel()
    private let detailStack = UIStackView()
    private let stack = UIStackView()
    private let insets = NSDirectionalEdgeInsets(
        top: SpacingToken.small,
        leading: SpacingToken.xxSmall,
        bottom: SpacingToken.xSmall,
        trailing: SpacingToken.xxSmall
    )

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpLabels()
        setUpDetailIcon()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; ListSectionHeaderView is built in code.")
    }

    /// - Parameter detailIcon: Shown before the detail, only when there is a detail.
    func configure(title: String, detail: String?, detailIcon: IconToken? = nil) {
        titleLabel.text = title.uppercased()
        detailLabel.text = detail
        detailIconView.image = detailIcon?.image
        detailIconView.isHidden = detailIcon == nil
        detailStack.isHidden = detail == nil
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if updateAxis(forWidth: stack.bounds.width) {
            setNeedsLayout()
        }
    }

    /// Self-sizing lists measure the header before laying it out, so the axis is chosen here too.
    override func systemLayoutSizeFitting(
        _ targetSize: CGSize,
        withHorizontalFittingPriority horizontalFittingPriority: UILayoutPriority,
        verticalFittingPriority: UILayoutPriority
    ) -> CGSize {
        updateAxis(forWidth: targetSize.width - insets.leading - insets.trailing)
        return super.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: horizontalFittingPriority,
            verticalFittingPriority: verticalFittingPriority
        )
    }

    // MARK: - Axis

    /// One line while the title and the hint fit side by side at their full size; two otherwise.
    /// - Returns: Whether the axis changed.
    @discardableResult
    private func updateAxis(forWidth available: CGFloat) -> Bool {
        guard available > 0 else { return false }
        let contentWidth = singleLineWidth(of: titleLabel) + stack.spacing + singleLineDetailWidth()
        let sharesLine = !detailStack.isHidden && contentWidth <= available
        let axis: NSLayoutConstraint.Axis = sharesLine ? .horizontal : .vertical
        guard stack.axis != axis else { return false }
        stack.axis = axis
        stack.alignment = sharesLine ? .center : .leading
        // Side by side, Auto Layout may split the width evenly between two multi-line labels and
        // wrap the title even though there is room.
        [titleLabel, detailLabel].forEach { $0.numberOfLines = sharesLine ? 1 : 0 }
        return true
    }

    /// Measured from the label and the symbol because Auto Layout would return the width of the
    /// hint after it wraps, which always fits.
    private func singleLineDetailWidth() -> CGFloat {
        let textWidth = singleLineWidth(of: detailLabel)
        guard !detailIconView.isHidden else { return textWidth }
        return detailIconView.intrinsicContentSize.width + detailStack.spacing + textWidth
    }

    private func singleLineWidth(of label: UILabel) -> CGFloat {
        let unbounded = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        return label.sizeThatFits(unbounded).width.rounded(.up)
    }

    // MARK: - Setup

    private func setUpLabels() {
        titleLabel.font = TypographyToken.sectionHeader
        titleLabel.textColor = ColorToken.textSecondary
        titleLabel.accessibilityTraits = .header
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        detailLabel.font = TypographyToken.footnote
        detailLabel.textColor = ColorToken.textSecondary
        detailLabel.adjustsFontForContentSizeCategory = true
        detailLabel.numberOfLines = 0
        detailLabel.setContentHuggingPriority(.defaultHigh, for: .horizontal)
    }

    private func setUpDetailIcon() {
        detailIconView.isHidden = true
    }

    private func setUpLayout() {
        [detailIconView, detailLabel].forEach { detailStack.addArrangedSubview($0) }
        detailStack.spacing = SpacingToken.xxSmall
        detailStack.alignment = .center
        detailStack.isHidden = true

        [titleLabel, detailStack].forEach { stack.addArrangedSubview($0) }
        stack.axis = .vertical
        stack.alignment = .leading
        stack.spacing = SpacingToken.small
        addSubviewsForAutoLayout(stack)
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets))
    }
}
