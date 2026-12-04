import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct MemberWishesSceneTests {
    private let member = GroupAccess.Member(id: ParticipantID(rawValue: "carla"), name: "Carla")
    private let groupID = GroupID(rawValue: "group")

    private func makeViewModel(
        results: [Result<[Wish], ServiceError>],
        crashReporter: MockCrashReporter = MockCrashReporter()
    ) -> (MemberWishesViewModel, MockWishService) {
        let wishService = MockWishService(loadResults: results)
        let viewModel = MemberWishesViewModel(
            member: member,
            groupID: groupID,
            wishService: wishService,
            crashReporter: crashReporter
        )
        return (viewModel, wishService)
    }

    private func wish(_ description: String, link: String? = nil) -> Wish {
        Wish(
            id: WishID(rawValue: description),
            description: description,
            size: nil,
            color: nil,
            notes: nil,
            link: link.flatMap(URL.init(string:)),
            createdAt: Date(timeIntervalSince1970: 1_794_315_600)
        )
    }

    private func load(_ viewModel: MemberWishesViewModel) async {
        viewModel.viewDidLoad()
        await viewModel.loadingTask?.value
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let (viewModel, _) = makeViewModel(results: [.success([])])
            let viewController = MemberWishesViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func showsTheMemberSuggestions() async {
        let (viewModel, wishService) = makeViewModel(results: [.success([wish("Livro"), wish("Caneca")])])
        var phases: [MemberWishesState.Phase] = []
        viewModel.onStateChange = { phases.append($0.phase) }

        await load(viewModel)

        #expect(phases.first == .loading)
        #expect(viewModel.state.phase == .loaded)
        #expect(viewModel.state.memberName == "Carla")
        #expect(viewModel.state.wishes.map(\.description) == ["Livro", "Caneca"])
        #expect(wishService.requestedMemberIDs == [member.id])
    }

    @Test func tappingTheLinkOpensIt() async {
        let link = "https://loja.com/livro"
        let (viewModel, _) = makeViewModel(results: [.success([wish("Livro", link: link)])])
        await load(viewModel)
        var openedURL: URL?
        viewModel.onNavigation = { navigation in
            if case .openLink(let url) = navigation {
                openedURL = url
            }
        }

        viewModel.didTapLink(of: WishID(rawValue: "Livro"))

        #expect(openedURL?.absoluteString == link)
    }

    @Test func refreshKeepsTheContentWhenItFails() async {
        let (viewModel, wishService) = makeViewModel(results: [.success([wish("Livro")]), .failure(.network)])
        await load(viewModel)

        viewModel.didPullToRefresh()
        #expect(viewModel.state.isRefreshing)
        await viewModel.loadingTask?.value

        #expect(wishService.requestedMemberIDs.count == 2)
        #expect(viewModel.state.phase == .loaded)
        #expect(viewModel.state.wishes.count == 1)
        #expect(!viewModel.state.isRefreshing)
    }

    @Test func networkErrorIsNotReported() async {
        let crashReporter = MockCrashReporter()
        let (viewModel, _) = makeViewModel(results: [.failure(.network)], crashReporter: crashReporter)

        await load(viewModel)

        #expect(viewModel.state.phase == .failed(.network))
        #expect(crashReporter.records.isEmpty)
    }

    @Test func unexpectedErrorIsReported() async {
        let crashReporter = MockCrashReporter()
        let (viewModel, _) = makeViewModel(results: [.failure(.unknown)], crashReporter: crashReporter)

        await load(viewModel)

        #expect(viewModel.state.phase == .failed(.unknown))
        #expect(crashReporter.records.first?.context["screen"] == "memberWishes")
    }
}
