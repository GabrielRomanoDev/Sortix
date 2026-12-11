import UIKit

/// Root view of the other participants' list: the title and its hint, then the people in one
/// grouped card, with a footer that points to the person's own list.
final class GroupMembersView: UIView {
    let headerView = ScreenHeaderView()
    let formView = FormScrollView()

    private let sectionContainer = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpSpacing()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupMembersView is built in code.")
    }

    func setSection(_ section: FormSectionView) {
        sectionContainer.arrangedSubviews.forEach { $0.removeFromSuperview() }
        sectionContainer.addArrangedSubview(section)
    }

    // MARK: - Setup

    /// The subtitle sits halfway between the title and the list. The header already leaves
    /// `SpacingToken.small` below the subtitle, so the form adds nothing.
    private func setUpSpacing() {
        headerView.subtitleSpacing = SpacingToken.small
        formView.topSpacing = 0
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        sectionContainer.axis = .vertical
        formView.addArrangedSubview(sectionContainer)
        let stack = UIStackView(arrangedSubviews: [headerView, formView])
        stack.axis = .vertical
        addSubviewsForAutoLayout(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
}
