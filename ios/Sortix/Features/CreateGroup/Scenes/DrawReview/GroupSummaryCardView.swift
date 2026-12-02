import UIKit

/// The card at the top of the review: the group name with "Editar", the filled-in rules in two
/// columns and the notes below them.
final class GroupSummaryCardView: UIView {
    private let titleLabel = UILabel()
    private let editButton = UIButton(configuration: .plain())
    private let rulesStack = UIStackView()
    private let notesLabel = UILabel()

    /// - Parameter onEdit: Called by "Editar". Assign it with `[weak self]`.
    init(onEdit: @escaping @MainActor () -> Void) {
        super.init(frame: .zero)
        setUpCard()
        setUpLabels()
        setUpEditButton(onEdit: onEdit)
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupSummaryCardView is built in code.")
    }

    func setTexts(editTitle: String, editAccessibilityLabel: String) {
        editButton.configuration?.title = editTitle
        editButton.accessibilityLabel = editAccessibilityLabel
    }

    /// - Parameters:
    ///   - rules: Label and formatted value of each filled-in rule, in display order.
    ///   - notes: The group notes, or `nil` to hide them.
    func configure(title: String, rules: [(label: String, value: String)], notes: String?) {
        titleLabel.text = title
        setRules(rules)
        notesLabel.text = notes
        notesLabel.isHidden = notes == nil
    }

    // MARK: - Content

    /// Two rules per row, with an empty cell after an odd last rule so the columns stay aligned.
    private func setRules(_ rules: [(label: String, value: String)]) {
        rulesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for start in stride(from: 0, to: rules.count, by: 2) {
            let pair = rules[start..<min(start + 2, rules.count)]
            let row = UIStackView(arrangedSubviews: pair.map(makeRuleView) + (pair.count == 1 ? [UIView()] : []))
            row.distribution = .fillEqually
            row.alignment = .top
            row.spacing = SpacingToken.small
            rulesStack.addArrangedSubview(row)
        }
        rulesStack.isHidden = rules.isEmpty
    }

    private func makeRuleView(_ rule: (label: String, value: String)) -> UIView {
        let label = UILabel()
        label.text = rule.label
        label.font = TypographyToken.footnote
        label.textColor = ColorToken.textSecondary

        let value = UILabel()
        value.text = rule.value
        value.font = TypographyToken.headline
        value.textColor = ColorToken.textPrimary

        [label, value].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
        let stack = UIStackView(arrangedSubviews: [label, value])
        stack.axis = .vertical
        stack.spacing = SpacingToken.xxSmall
        return stack
    }

    // MARK: - Setup

    private func setUpCard() {
        backgroundColor = ColorToken.surface
        layer.cornerRadius = RadiusToken.card
        layer.cornerCurve = .continuous
    }

    private func setUpLabels() {
        titleLabel.font = TypographyToken.cardTitle
        titleLabel.textColor = ColorToken.textPrimary
        titleLabel.accessibilityTraits = .header
        notesLabel.font = TypographyToken.subheadline
        notesLabel.textColor = ColorToken.textPrimary
        notesLabel.isHidden = true
        [titleLabel, notesLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpEditButton(onEdit: @escaping @MainActor () -> Void) {
        var configuration = UIButton.Configuration.plain()
        configuration.baseForegroundColor = ColorToken.accent
        configuration.contentInsets = NSDirectionalEdgeInsets(
            top: SpacingToken.xSmall,
            leading: SpacingToken.xSmall,
            bottom: SpacingToken.xSmall,
            trailing: 0
        )
        let font = TypographyToken.subheadline
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = font
            return attributes
        }
        editButton.configuration = configuration
        editButton.addAction(UIAction { _ in onEdit() }, for: .primaryActionTriggered)
        editButton.setContentHuggingPriority(.required, for: .horizontal)
        editButton.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setUpLayout() {
        let titleRow = UIStackView(arrangedSubviews: [titleLabel, editButton])
        titleRow.spacing = SpacingToken.small
        titleRow.alignment = .center

        rulesStack.axis = .vertical
        rulesStack.spacing = SpacingToken.small
        rulesStack.isHidden = true

        let stack = UIStackView(arrangedSubviews: [titleRow, rulesStack, notesLabel])
        stack.axis = .vertical
        stack.spacing = SpacingToken.small
        addSubviewsForAutoLayout(stack)

        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.medium,
            bottom: SpacingToken.medium,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets) + [
            editButton.heightAnchor.constraint(greaterThanOrEqualToConstant: SizeToken.minimumTouchTarget)
        ])
    }
}
