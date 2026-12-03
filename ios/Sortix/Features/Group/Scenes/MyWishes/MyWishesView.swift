import UIKit

/// Root view of the suggestions screen: the list of cards and, at the bottom, the "Adicionar
/// sugestão" button or the limit message.
final class MyWishesView: UIView {
    let collectionView: UICollectionView
    let addButton: PrimaryButton

    private lazy var addFooter = FooterActionView(button: addButton)
    private let limitLabel = UILabel()
    private lazy var limitFooter = makeLimitFooter()

    /// - Parameters:
    ///   - layout: Built by the ViewController, which owns the swipe actions.
    ///   - onAdd: Called by the add button. Assign it with `[weak self]`.
    init(layout: UICollectionViewLayout, onAdd: @escaping @MainActor () -> Void) {
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        addButton = PrimaryButton(title: "", image: IconToken.add.image, action: onAdd)
        super.init(frame: .zero)
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; MyWishesView is built in code.")
    }

    func setTexts(addTitle: String, limitMessage: String) {
        addButton.setTitle(addTitle)
        limitLabel.text = limitMessage
    }

    /// Hides the list and the bottom area while the screen shows another state.
    func setContentHidden(_ isHidden: Bool) {
        collectionView.isHidden = isHidden
        addFooter.isHidden = isHidden
        limitFooter.isHidden = isHidden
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

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        collectionView.backgroundColor = ColorToken.background
        let stack = UIStackView(arrangedSubviews: [collectionView, addFooter, limitFooter])
        stack.axis = .vertical
        addSubviewsForAutoLayout(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor)
        ])
    }
}
