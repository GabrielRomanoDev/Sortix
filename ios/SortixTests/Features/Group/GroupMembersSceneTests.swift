import Testing
import UIKit
@testable import Sortix

@MainActor
struct GroupMembersSceneTests {
    private let groupID = GroupID(rawValue: "group")

    private func member(_ name: String) -> GroupAccess.Member {
        GroupAccess.Member(id: ParticipantID(rawValue: name.lowercased()), name: name)
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = GroupMembersViewModel(members: [member("Ana")], groupID: groupID)
            let viewController = GroupMembersViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func showsTheMembersInTheGivenOrder() {
        let viewModel = GroupMembersViewModel(members: [member("Ana"), member("Carla")], groupID: groupID)

        #expect(viewModel.state.members.map(\.name) == ["Ana", "Carla"])
    }

    @Test func selectingAMemberOpensTheirSuggestions() {
        let viewModel = GroupMembersViewModel(members: [member("Ana"), member("Carla")], groupID: groupID)
        var opened: (GroupAccess.Member, GroupID)?
        viewModel.onNavigation = { navigation in
            if case .memberWishes(let member, let groupID) = navigation {
                opened = (member, groupID)
            }
        }

        viewModel.didSelectMember(ParticipantID(rawValue: "carla"))

        #expect(opened?.0 == member("Carla"))
        #expect(opened?.1 == groupID)
    }

    @Test func selectingAnUnknownMemberDoesNothing() {
        let viewModel = GroupMembersViewModel(members: [member("Ana")], groupID: groupID)
        var navigated = false
        viewModel.onNavigation = { _ in navigated = true }

        viewModel.didSelectMember(ParticipantID(rawValue: "zoe"))

        #expect(!navigated)
    }
}
