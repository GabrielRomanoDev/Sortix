import Foundation
import Testing
import UIKit
@testable import Sortix

@MainActor
struct GroupMembersSceneTests {
    private let groupID = GroupID(rawValue: "group")

    private func member(_ name: String) -> GroupAccess.Member {
        GroupAccess.Member(id: ParticipantID(rawValue: name.lowercased()), name: name)
    }

    private func wish(_ description: String) -> Wish {
        Wish(
            id: WishID(rawValue: description),
            description: description,
            size: nil,
            color: nil,
            notes: nil,
            link: nil,
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }

    private let giftValue = GiftValueRange.upTo("R$ 100,00")

    private func makeViewModel(
        members: [GroupAccess.Member],
        wishService: MockWishService = MockWishService()
    ) -> GroupMembersViewModel {
        GroupMembersViewModel(
            members: members,
            groupID: groupID,
            isOrganizer: true,
            giftValue: giftValue,
            wishService: wishService
        )
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel(members: [member("Ana")])
            let viewController = GroupMembersViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func showsTheMembersAtOnceInTheGivenOrder() {
        let viewModel = makeViewModel(members: [member("Ana"), member("Carla")])

        #expect(viewModel.state.rows.map(\.member.name) == ["Ana", "Carla"])
        #expect(viewModel.state.rows.allSatisfy { $0.wishCount == nil })
    }

    @Test func fillsInEachPersonsSuggestionCount() async {
        let wishService = MockWishService(loadResults: [.success([wish("Livro"), wish("Caneca")])])
        let viewModel = makeViewModel(members: [member("Ana"), member("Carla")], wishService: wishService)

        viewModel.viewDidLoad()
        await viewModel.loadingTask?.value

        #expect(viewModel.state.rows.map(\.wishCount) == [2, 2])
        let requested = Set(wishService.requestedMemberIDs.map(\.rawValue))
        #expect(requested == ["ana", "carla"])
    }

    @Test func aFailedCountLeavesTheRowWithoutIt() async {
        let wishService = MockWishService(loadResults: [.failure(.network)])
        let viewModel = makeViewModel(members: [member("Ana")], wishService: wishService)

        viewModel.viewDidLoad()
        await viewModel.loadingTask?.value

        #expect(viewModel.state.rows.map(\.wishCount) == [nil])
    }

    @Test func selectingAMemberOpensTheirSuggestions() {
        let viewModel = makeViewModel(members: [member("Ana"), member("Carla")])
        var opened: (GroupAccess.Member, GroupID, Bool, GiftValueRange?)?
        viewModel.onNavigation = { navigation in
            if case .memberWishes(let member, let groupID, let isOrganizer, let giftValue) = navigation {
                opened = (member, groupID, isOrganizer, giftValue)
            }
        }

        viewModel.didSelectMember(ParticipantID(rawValue: "carla"))

        #expect(opened?.0 == member("Carla"))
        #expect(opened?.1 == groupID)
        #expect(opened?.2 == true)
        #expect(opened?.3 == giftValue)
    }

    @Test func selectingAnUnknownMemberDoesNothing() {
        let viewModel = makeViewModel(members: [member("Ana")])
        var navigated = false
        viewModel.onNavigation = { _ in navigated = true }

        viewModel.didSelectMember(ParticipantID(rawValue: "zoe"))

        #expect(!navigated)
    }
}
