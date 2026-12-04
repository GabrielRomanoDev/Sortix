import UIKit

/// A horizontal row that stacks its views vertically at accessibility text sizes, so a label and
/// its field never squeeze each other (section 6.10). Stacked text fields use the full width with
/// natural alignment; side by side they keep the alignment they had.
@MainActor
final class AdaptiveStackView: UIStackView {
    /// The alignment each text field had when the row was built.
    private var rowAlignments: [(textField: UITextField, alignment: NSTextAlignment)] = []

    /// Build the arranged views first: text field alignments are read here.
    init(arrangedSubviews views: [UIView], spacing: CGFloat) {
        super.init(frame: .zero)
        views.forEach { addArrangedSubview($0) }
        rowAlignments = views.compactMap { $0 as? UITextField }.map { ($0, $0.textAlignment) }
        self.spacing = spacing
        updateAxis()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: AdaptiveStackView, _) in
            view.updateAxis()
        }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) is not supported; AdaptiveStackView is built in code.")
    }

    private func updateAxis() {
        let isStacked = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        axis = isStacked ? .vertical : .horizontal
        alignment = isStacked ? .fill : .center
        rowAlignments.forEach { textField, alignment in
            textField.textAlignment = isStacked ? .natural : alignment
        }
    }
}
