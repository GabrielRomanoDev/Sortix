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
        viewModel.onStateChange = { [weak self] state in
            self?.render(state)
        }
        render(viewModel.state)
        viewModel.viewDidLoad()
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
            header: String(localized: .groupMembersSectionCount(participants: state.rows.count)),
            footer: String(localized: .groupMembersFooter),
            cornerRadius: RadiusToken.hero
        )
        for (index, row) in state.rows.enumerated() {
            section.addRow(makeRow(for: row, at: index))
        }
        membersView.setSection(section)
    }

    private func makeRow(for row: GroupMembersState.Row, at index: Int) -> UIView {
        let member = row.member
        let status = row.wishCount.map(statusText(forWishCount:))
        let view = GroupMemberRow()
        view.configure(
            name: member.name,
            status: status,
            showsChevron: (row.wishCount ?? 0) > 0,
            colors: ColorToken.avatarColors(at: index),
            accessibilityLabel: status.map { String(localized: .groupMembersRowAccessibilityLabel(member.name, $0)) }
                ?? member.name,
            accessibilityHint: String(localized: .groupAccessMemberAccessibilityHint)
        )
        view.addAction(UIAction { [weak self] _ in
            self?.viewModel.didSelectMember(member.id)
        }, for: .touchUpInside)
        return view
    }

    private func statusText(forWishCount count: Int) -> String {
        count == 0
            ? String(localized: .groupMembersStatusEmpty)
            : String(localized: .groupMembersStatusCount(suggestions: count))
    }
}
