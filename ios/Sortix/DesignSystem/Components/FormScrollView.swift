import UIKit

/// Scrollable vertical stack for screens with a fixed set of fields.
///
/// Fields stay alive while the person scrolls, which avoids the cell reuse problems a list would
/// have with text being edited. Pin the bottom of this view to `view.keyboardLayoutGuide.topAnchor`
/// (or to the top of a pinned `PrimaryButton`) so the focused field is never hidden by the keyboard.
@MainActor
final class FormScrollView: UIScrollView {
    private let contentStack = UIStackView()
    private lazy var topConstraint = contentStack.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = ColorToken.background
        alwaysBounceVertical = true
        keyboardDismissMode = .interactive
        setUpContentStack()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; FormScrollView is built in code.")
    }

    /// Space between the sections. `SpacingToken.large` by default.
    var sectionSpacing: CGFloat {
        get { contentStack.spacing }
        set { contentStack.spacing = newValue }
    }

    /// Space above the first section. `SpacingToken.large` by default.
    var topSpacing: CGFloat {
        get { topConstraint.constant }
        set { topConstraint.constant = newValue }
    }

    /// Appends a section, or any other view, at the end of the form.
    func addArrangedSubview(_ view: UIView) {
        contentStack.addArrangedSubview(view)
    }

    /// Scrolls so that `view`, a descendant of the form, becomes visible.
    func scrollToVisible(_ view: UIView, animated: Bool) {
        let rect = view.convert(view.bounds, to: self)
        scrollRectToVisible(rect.insetBy(dx: 0, dy: -SpacingToken.medium), animated: animated)
    }

    private func setUpContentStack() {
        contentStack.axis = .vertical
        contentStack.spacing = SpacingToken.large
        addSubviewsForAutoLayout(contentStack)

        let margin = SpacingToken.screenMargin
        topSpacing = SpacingToken.large
        NSLayoutConstraint.activate([
            topConstraint,
            contentStack.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor, constant: margin),
            contentStack.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor, constant: -margin),
            contentStack.bottomAnchor.constraint(
                equalTo: contentLayoutGuide.bottomAnchor,
                constant: -SpacingToken.large
            ),
            contentStack.widthAnchor.constraint(equalTo: frameLayoutGuide.widthAnchor, constant: -2 * margin)
        ])
    }
}
