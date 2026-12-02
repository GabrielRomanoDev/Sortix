import UIKit

/// The reveal screen: the green header at the top and, below it, the suggestions in a scroll
/// view that can be pulled to refresh.
final class RevealView: UIView {
    let headerView = RevealHeaderView()
    let scrollView = UIScrollView()
    let refreshControl = UIRefreshControl()
    let sectionHeader = ListSectionHeaderView()

    private let cardsStack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpScrollView()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; RevealView is built in code.")
    }

    /// Replaces the cards below the section title.
    func setCards(_ cards: [UIView]) {
        cardsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        cards.forEach { cardsStack.addArrangedSubview($0) }
    }

    /// Hides everything while the screen shows a loading, error or blocked state.
    func setContentHidden(_ isHidden: Bool) {
        headerView.isHidden = isHidden
        scrollView.isHidden = isHidden
    }

    // MARK: - Setup

    private func setUpScrollView() {
        scrollView.refreshControl = refreshControl
        scrollView.alwaysBounceVertical = true
        cardsStack.axis = .vertical
        cardsStack.spacing = SpacingToken.small
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        let contentStack = UIStackView(arrangedSubviews: [sectionHeader, cardsStack])
        contentStack.axis = .vertical
        contentStack.spacing = SpacingToken.xxSmall
        scrollView.addSubviewsForAutoLayout(contentStack)
        addSubviewsForAutoLayout(headerView, scrollView)
        headerView.pinContent(below: safeAreaLayoutGuide)
        let content = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: topAnchor),
            headerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: trailingAnchor),

            scrollView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: content.topAnchor, constant: SpacingToken.medium),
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
