import UIKit

/// The member suggestions screen: the person's name as a large title, a section title and the
/// cards, in a scroll view that can be pulled to refresh.
final class MemberWishesView: UIView {
    let scrollView = UIScrollView()
    let refreshControl = UIRefreshControl()
    let titleLabel = UILabel()
    let sectionHeader = ListSectionHeaderView()

    private let cardsStack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpScrollView()
        setUpTitle()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; MemberWishesView is built in code.")
    }

    /// Replaces the cards below the section title.
    func setCards(_ cards: [UIView]) {
        cardsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        cards.forEach { cardsStack.addArrangedSubview($0) }
    }

    /// Hides everything while the screen shows a loading or error state.
    func setContentHidden(_ isHidden: Bool) {
        scrollView.isHidden = isHidden
    }

    // MARK: - Setup

    private func setUpScrollView() {
        scrollView.refreshControl = refreshControl
        scrollView.alwaysBounceVertical = true
        cardsStack.axis = .vertical
        cardsStack.spacing = SpacingToken.small
    }

    private func setUpTitle() {
        titleLabel.font = TypographyToken.title
        titleLabel.textColor = ColorToken.textPrimary
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityTraits = .header
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        let contentStack = UIStackView(arrangedSubviews: [titleLabel, sectionHeader, cardsStack])
        contentStack.axis = .vertical
        contentStack.spacing = SpacingToken.xxSmall
        contentStack.setCustomSpacing(SpacingToken.large, after: titleLabel)
        scrollView.addSubviewsForAutoLayout(contentStack)
        addSubviewsForAutoLayout(scrollView)
        let content = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate(scrollView.constraintsPinningEdges(to: self) + [
            contentStack.topAnchor.constraint(equalTo: content.topAnchor, constant: SpacingToken.xSmall),
            contentStack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: SpacingToken.screenMargin),
            contentStack.trailingAnchor.constraint(
                equalTo: content.trailingAnchor,
                constant: -SpacingToken.screenMargin
            ),
            contentStack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -SpacingToken.large),
            contentStack.widthAnchor.constraint(
                equalTo: scrollView.frameLayoutGuide.widthAnchor,
                constant: -2 * SpacingToken.screenMargin
            )
        ])
    }
}
