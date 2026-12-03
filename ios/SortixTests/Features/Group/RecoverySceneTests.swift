import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct RecoverySceneTests {
    private let token = RecoveryToken(rawValue: "_LaQVgaRjkOmnas_me_rUsMGKgwgRTu5cXqikL_vN6s")
    private let groupID = GroupID(rawValue: "group")

    private func preview(isAlreadyOrganizer: Bool = false) -> RecoveryPreview {
        RecoveryPreview(
            groupID: groupID,
            groupName: "Família 2026",
            eventDate: nil,
            isAlreadyOrganizer: isAlreadyOrganizer
        )
    }

    private func makeViewModel(
        service: MockGroupService,
        crashReporter: MockCrashReporter = MockCrashReporter()
    ) -> RecoveryViewModel {
        RecoveryViewModel(token: token, groupService: service, crashReporter: crashReporter)
    }

    private func load(_ viewModel: RecoveryViewModel) async {
        viewModel.viewDidLoad()
        await viewModel.task?.value
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel(service: MockGroupService())
            let viewController = RecoveryViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func previewAsksForConfirmationWithTheGroupName() async {
        let viewModel = makeViewModel(service: MockGroupService(previewResult: .success(preview())))

        await load(viewModel)

        #expect(viewModel.state.phase == .confirming(groupName: "Família 2026"))
    }

    @Test func confirmationClaimsAndOpensTheStatus() async {
        let service = MockGroupService(previewResult: .success(preview()), claimResult: .success(groupID))
        let viewModel = makeViewModel(service: service)
        var openedGroupID: GroupID?
        viewModel.onNavigation = { navigation in
            if case .openStatus(let groupID) = navigation { openedGroupID = groupID }
        }

        await load(viewModel)
        viewModel.didConfirm()
        #expect(viewModel.state.phase == .claiming)
        await viewModel.task?.value

        #expect(service.claimedTokens == [token])
        #expect(openedGroupID == groupID)
    }

    @Test func cancelClaimsNothing() async {
        let service = MockGroupService(previewResult: .success(preview()))
        let viewModel = makeViewModel(service: service)
        var cancelled = false
        viewModel.onNavigation = { navigation in
            if case .cancel = navigation { cancelled = true }
        }

        await load(viewModel)
        viewModel.didCancel()

        #expect(cancelled)
        #expect(service.claimedTokens.isEmpty)
    }

    @Test func alreadyOrganizerSkipsTheClaimAndOpensTheStatus() async {
        let service = MockGroupService(previewResult: .success(preview(isAlreadyOrganizer: true)))
        let viewModel = makeViewModel(service: service)
        var openedGroupID: GroupID?
        viewModel.onNavigation = { navigation in
            if case .openStatus(let groupID) = navigation { openedGroupID = groupID }
        }

        await load(viewModel)
        #expect(viewModel.state.phase == .alreadyOrganizer)
        viewModel.didAcknowledgeAlreadyOrganizer()

        #expect(openedGroupID == groupID)
        #expect(service.claimedTokens.isEmpty)
    }

    @Test func missingLinkShowsTheInvalidLink() async {
        let viewModel = makeViewModel(service: MockGroupService(previewResult: .failure(.linkNotFound)))

        await load(viewModel)

        #expect(viewModel.state.phase == .invalidLink)
    }

    @Test func failedClaimIsRetriedWithoutAskingAgain() async {
        let service = MockGroupService(previewResult: .success(preview()), claimResult: .failure(.network))
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(service: service, crashReporter: crashReporter)

        await load(viewModel)
        viewModel.didConfirm()
        await viewModel.task?.value
        #expect(viewModel.state.phase == .failed(.network))

        viewModel.didTapRetry()
        await viewModel.task?.value

        #expect(service.claimedTokens.count == 2)
        #expect(crashReporter.records.isEmpty)
    }
}
