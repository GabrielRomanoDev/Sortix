import UIKit

/// The access screen: the group card (name, location, date and notes), the link owner notice, the
/// reveal card, the other members' suggestions and "Minhas sugestões de presente" pinned to the bottom.
final class GroupAccessView: UIView {
    let infoCard = GroupInfoCardView()
    let formView = FormScrollView()
    let ownerBanner = NoticeBannerView(style: .warning)
    let revealCard = RevealCardView()
    let myWishesButton: PrimaryButton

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
        [formView, footerView].forEach { $0.isHidden = isHidden }
    }

    // MARK: - Setup

    private func setUpSections() {
        membersContainer.axis = .vertical
        formView.sectionSpacing = SpacingToken.medium
        [infoCard, ownerBanner, revealCard, membersContainer].forEach { formView.addArrangedSubview($0) }
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        let stack = UIStackView(arrangedSubviews: [formView, footerView])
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
