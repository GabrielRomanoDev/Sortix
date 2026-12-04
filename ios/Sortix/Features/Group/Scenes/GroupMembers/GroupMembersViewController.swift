import UIKit

final class GroupMembersViewController: UIViewController {
    private let viewModel: GroupMembersViewModel
    private let membersView = GroupMembersView()

    init(viewModel: GroupMembersViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupMembersViewController is built in code.")
    }

    override func loadView() {
        view = membersView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.applyPlainAppearance()
        setTexts()
        render(viewModel.state)
    }

    private func setTexts() {
        membersView.headerView.setTexts(
            title: String(localized: .groupMembersTitle),
            subtitle: String(localized: .groupMembersSubtitle)
        )
    }

    // MARK: - Rendering

    private func render(_ state: GroupMembersState) {
        let section = FormSectionView(
            header: String(localized: .groupMembersSectionCount(participants: state.members.count)),
            footer: String(localized: .groupMembersFooter)
        )
        for (index, member) in state.members.enumerated() {
            section.addRow(makeRow(for: member, at: index))
        }
        membersView.setSection(section)
    }

    private func makeRow(for member: GroupAccess.Member, at index: Int) -> UIView {
        let row = GroupMemberRow()
        row.configure(
            name: member.name,
            colors: ColorToken.avatarColors(at: index),
            accessibilityHint: String(localized: .groupAccessMemberAccessibilityHint)
        )
        row.addAction(UIAction { [weak self] _ in
            self?.viewModel.didSelectMember(member.id)
        }, for: .touchUpInside)
        return row
    }
}
