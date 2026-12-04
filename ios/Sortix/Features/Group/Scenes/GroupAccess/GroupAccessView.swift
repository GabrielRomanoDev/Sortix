import UIKit

/// The access screen, as in the mockups: the group card (name, location, date and notes), the
/// reveal card with the "not you?" note below it, the person's own suggestions card and the card
/// to the other participants' suggestions.
final class GroupAccessView: UIView {
    let infoCard = GroupInfoCardView()
    let formView = FormScrollView()
    let revealCard = RevealCardView()
    let ownerNoteLabel = UILabel()
    let myWishesCard: MyWishesCardView
    let membersCard = MembersCardView()

    /// - Parameter onMyWishes: Called by the button of the suggestions card. Assign it with `[weak self]`.
    init(onMyWishes: @escaping @MainActor () -> Void) {
        myWishesCard = MyWishesCardView(onAction: onMyWishes)
        super.init(frame: .zero)
        setUpOwnerNote()
        setUpSections()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupAccessView is built in code.")
    }

    /// Hides everything while the screen shows a loading, error or blocked state.
    func setContentHidden(_ isHidden: Bool) {
        formView.isHidden = isHidden
    }

    // MARK: - Setup

    private func setUpOwnerNote() {
        ownerNoteLabel.font = TypographyToken.footnote
        ownerNoteLabel.textColor = ColorToken.textSecondary
        ownerNoteLabel.textAlignment = .center
        ownerNoteLabel.adjustsFontForContentSizeCategory = true
        ownerNoteLabel.numberOfLines = 0
    }

    private func setUpSections() {
        let revealStack = UIStackView(arrangedSubviews: [revealCard, ownerNoteLabel])
        revealStack.axis = .vertical
        revealStack.spacing = SpacingToken.xSmall
        formView.sectionSpacing = SpacingToken.medium
        [infoCard, revealStack, myWishesCard, membersCard].forEach { formView.addArrangedSubview($0) }
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        addSubviewsForAutoLayout(formView)
        NSLayoutConstraint.activate([
            formView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            formView.leadingAnchor.constraint(equalTo: leadingAnchor),
            formView.trailingAnchor.constraint(equalTo: trailingAnchor),
            formView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
}
