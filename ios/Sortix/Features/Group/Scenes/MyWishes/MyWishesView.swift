import UIKit

/// Root view of the suggestions screen: the list of cards and, at the bottom, the "Adicionar
/// sugestão" button or the limit message, above the link to the terms of use (guideline 1.2).
final class MyWishesView: UIView {
    let collectionView: UICollectionView
    let addButton: PrimaryButton

    private lazy var addFooter = FooterActionView(button: addButton)
    private let limitLabel = UILabel()
    private lazy var limitFooter = makeLimitFooter()
    private let termsButton = UIButton(configuration: .plain())

    /// - Parameters:
    ///   - layout: Built by the ViewController, which owns the swipe actions.
    ///   - onAdd: Called by the add button. Assign it with `[weak self]`.
    ///   - onTerms: Called by the terms line. Assign it with `[weak self]`.
    init(
        layout: UICollectionViewLayout,
        onAdd: @escaping @MainActor () -> Void,
        onTerms: @escaping @MainActor () -> Void
    ) {
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        addButton = PrimaryButton(title: "", image: IconToken.add.image, action: onAdd)
        super.init(frame: .zero)
        setUpTermsButton(action: onTerms)
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; MyWishesView is built in code.")
    }

    /// - Parameter termsTitle: "Ao adicionar sugestões, você concorda com os Termos de uso".
    func setTexts(addTitle: String, limitMessage: String, termsTitle: String) {
        addButton.setTitle(addTitle)
        limitLabel.text = limitMessage
        termsButton.configuration?.title = termsTitle
    }

    /// Hides the list and the bottom area while the screen shows another state.
    func setContentHidden(_ isHidden: Bool) {
        collectionView.isHidden = isHidden
        addFooter.isHidden = isHidden
        limitFooter.isHidden = isHidden
        termsButton.isHidden = isHidden
    }

    /// With 5 suggestions the limit message takes the button's place.
    func setLimitReached(_ isLimitReached: Bool) {
        addFooter.isHidden = isLimitReached
        limitFooter.isHidden = !isLimitReached
    }

    // MARK: - Setup

    private func makeLimitFooter() -> UIView {
        limitLabel.font = TypographyToken.footnote
        limitLabel.textColor = ColorToken.textSecondary
        limitLabel.textAlignment = .center
        limitLabel.adjustsFontForContentSizeCategory = true
        limitLabel.numberOfLines = 0
        let footer = UIView()
        footer.addSubviewsForAutoLayout(limitLabel)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.screenMargin,
            bottom: SpacingToken.small,
            trailing: SpacingToken.screenMargin
        )
        NSLayoutConstraint.activate(limitLabel.constraintsPinningEdges(to: footer, insets: insets))
        return footer
    }

    private func setUpTermsButton(action: @escaping @MainActor () -> Void) {
        var configuration = UIButton.Configuration.plain()
        configuration.baseForegroundColor = ColorToken.textSecondary
        configuration.titleAlignment = .center
        configuration.titleTextAttributesTransformer = TypographyToken.titleTransformer { TypographyToken.footnote }
        termsButton.configuration = configuration
        termsButton.accessibilityTraits = .link
        termsButton.addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        collectionView.backgroundColor = ColorToken.background
        let stack = UIStackView(arrangedSubviews: [collectionView, addFooter, limitFooter, termsButton])
        stack.axis = .vertical
        addSubviewsForAutoLayout(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor),
            termsButton.heightAnchor.constraint(greaterThanOrEqualToConstant: SizeToken.minimumTouchTarget)
        ])
    }
}
