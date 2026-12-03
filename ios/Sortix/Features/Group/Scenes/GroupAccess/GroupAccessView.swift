import UIKit

/// The access screen: group name and size, the link owner notice, the reveal card, the rules, the
/// other members' suggestions and "Minhas sugestões de presente" pinned to the bottom.
final class GroupAccessView: UIView {
    let headerView = ScreenHeaderView()
    let formView = FormScrollView()
    let ownerBanner = NoticeBannerView(style: .warning)
    let revealCard = RevealCardView()
    let myWishesButton: PrimaryButton

    private let rulesContainer = UIStackView()
    private let membersContainer = UIStackView()
    private let footerView: FooterActionView

    /// - Parameter onMyWishes: Called by the bottom button. Assign it with `[weak self]`.
    init(onMyWishes: @escaping @MainActor () -> Void) {
        myWishesButton = PrimaryButton(title: "", image: IconToken.edit.image, style: .outlined, action: onMyWishes)
        footerView = FooterActionView(button: myWishesButton)
        super.init(frame: .zero)
        setUpSections()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupAccessView is built in code.")
    }

    /// Replaces the rules card. Built again on each call, because the number of rows changes.
    func setRules(_ section: FormSectionView) {
        rulesContainer.arrangedSubviews.forEach { $0.removeFromSuperview() }
        rulesContainer.addArrangedSubview(section)
    }

    /// Replaces the group suggestions card, or hides it when `section` is `nil`.
    func setMembers(_ section: FormSectionView?) {
        membersContainer.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if let section {
            membersContainer.addArrangedSubview(section)
        }
        membersContainer.isHidden = section == nil
    }

    /// Hides everything while the screen shows a loading, error or blocked state.
    func setContentHidden(_ isHidden: Bool) {
        [headerView, formView, footerView].forEach { $0.isHidden = isHidden }
    }

    // MARK: - Setup

    private func setUpSections() {
        rulesContainer.axis = .vertical
        membersContainer.axis = .vertical
        formView.sectionSpacing = SpacingToken.large
        [ownerBanner, revealCard, rulesContainer, membersContainer].forEach { formView.addArrangedSubview($0) }
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        let stack = UIStackView(arrangedSubviews: [headerView, formView, footerView])
        stack.axis = .vertical
        addSubviewsForAutoLayout(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor)
        ])
    }
}
