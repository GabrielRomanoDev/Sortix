import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct GroupListSceneTests {
    /// 2026-11-10 in São Paulo.
    private let now = Date(timeIntervalSince1970: 1_794_315_600)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        return calendar
    }

    private func makeViewModel(
        authService: MockAuthService = MockAuthService(),
        membershipService: MockMembershipService = MockMembershipService(),
        crashReporter: MockCrashReporter = MockCrashReporter()
    ) -> GroupListViewModel {
        let now = now
        return GroupListViewModel(
            authService: authService,
            membershipService: membershipService,
            crashReporter: crashReporter,
            calendar: calendar,
            locale: Locale(identifier: "pt_BR"),
            appVersion: "1.0",
            now: { now }
        )
    }

    private func membership(
        _ name: String,
        role: Membership.Role = .organizer,
        eventDate: CalendarDate? = nil,
        joinedSecondsAgo: TimeInterval = 0,
        expiresInDays: Double = 30
    ) -> Membership {
        Membership(
            groupID: GroupID(rawValue: name),
            role: role,
            groupName: name,
            eventDate: eventDate,
            participantCount: 5,
            participantToken: AccessToken(rawValue: "token-\(name)"),
            recoveryToken: nil,
            joinedAt: now.addingTimeInterval(-joinedSecondsAgo),
            expiresAt: now.addingTimeInterval(expiresInDays * 24 * 60 * 60)
        )
    }

    private func load(_ viewModel: GroupListViewModel) async {
        viewModel.viewDidLoad()
        await viewModel.loadingTask?.value
    }

    private func names(in state: GroupListState) -> (organized: [String], participating: [String]) {
        guard case .loaded(let organized, let participating) = state else { return ([], []) }
        return (organized.map(\.name), participating.map(\.name))
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel()
            let viewController = GroupListViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    // MARK: - Loading

    @Test func startsLoadingAndShowsEmptyWithoutGroups() async {
        let viewModel = makeViewModel()
        var states: [GroupListState] = []
        viewModel.onStateChange = { states.append($0) }

        await load(viewModel)

        #expect(states == [.loading, .empty])
    }

    @Test func noInternetShowsTheErrorWithoutReporting() async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(
            authService: MockAuthService(result: .failure(.network)),
            crashReporter: crashReporter
        )

        await load(viewModel)

        #expect(viewModel.state == .failed(.network))
        #expect(crashReporter.records.isEmpty)
    }

    @Test func unexpectedSignInErrorIsReportedWithCodesOnly() async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(
            authService: MockAuthService(result: .failure(.unauthenticated)),
            crashReporter: crashReporter
        )

        await load(viewModel)

        #expect(viewModel.state == .failed(.unauthenticated))
        #expect(crashReporter.records.first?.context == [
            "operation": "signIn",
            "reason": "UNAUTHENTICATED",
            "screen": "groupList"
        ])
    }

    @Test func listenerErrorIsReportedAsTheListOperation() async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(
            membershipService: MockMembershipService(updates: [], error: .unknown),
            crashReporter: crashReporter
        )

        await load(viewModel)

        #expect(viewModel.state == .failed(.unknown))
        #expect(crashReporter.records.first?.context["operation"] == "observeMemberships")
    }

    @Test func retryLoadsAgain() async {
        let viewModel = makeViewModel()
        var states: [GroupListState] = []
        viewModel.onStateChange = { states.append($0) }

        viewModel.didTapRetry()
        await viewModel.loadingTask?.value

        #expect(states == [.loading, .empty])
    }

    @Test func pullToRefreshKeepsTheListWhileLoading() async {
        let viewModel = makeViewModel(membershipService: MockMembershipService(updates: [[membership("Família")]]))
        await load(viewModel)
        var states: [GroupListState] = []
        viewModel.onStateChange = { states.append($0) }

        viewModel.didPullToRefresh()
        await viewModel.loadingTask?.value

        #expect(states.count == 1)
        #expect(names(in: states.first ?? .loading).organized == ["Família"])
    }

    // MARK: - Sections

    @Test func groupsAreSplitByRoleAndSortedByDate() async {
        let memberships = [
            membership("Sem data"),
            membership("Natal", eventDate: CalendarDate(year: 2026, month: 12, day: 24)),
            membership("Firma", eventDate: CalendarDate(year: 2026, month: 12, day: 20)),
            membership("Faculdade", role: .participant, eventDate: CalendarDate(year: 2026, month: 12, day: 18))
        ]
        let viewModel = makeViewModel(membershipService: MockMembershipService(updates: [memberships]))

        await load(viewModel)

        let sections = names(in: viewModel.state)
        #expect(sections.organized == ["Firma", "Natal", "Sem data"])
        #expect(sections.participating == ["Faculdade"])
        guard case .loaded(let organized, _) = viewModel.state else {
            Issue.record("The list did not load")
            return
        }
        #expect(organized.first?.formattedDate == "20 de dezembro")
        #expect(organized.last?.formattedDate == nil)
    }

    @Test func sameDateShowsTheMostRecentFirst() async {
        let memberships = [
            membership("Antigo", joinedSecondsAgo: 600),
            membership("Novo", joinedSecondsAgo: 60)
        ]
        let viewModel = makeViewModel(membershipService: MockMembershipService(updates: [memberships]))

        await load(viewModel)

        #expect(names(in: viewModel.state).organized == ["Novo", "Antigo"])
    }

    @Test func expiredGroupsAreHiddenAndRemoved() async {
        let membershipService = MockMembershipService(updates: [[
            membership("Ativo"),
            membership("Vencido", role: .participant, expiresInDays: -1)
        ]])
        let viewModel = makeViewModel(membershipService: membershipService)

        await load(viewModel)
        await viewModel.removalTask?.value

        #expect(names(in: viewModel.state).organized == ["Ativo"])
        #expect(names(in: viewModel.state).participating.isEmpty)
        #expect(membershipService.removedGroupIDs == [GroupID(rawValue: "Vencido")])
    }

    @Test func listFollowsEveryUpdate() async {
        let membershipService = MockMembershipService(updates: [[membership("Família")], []])
        let viewModel = makeViewModel(membershipService: membershipService)

        await load(viewModel)

        #expect(viewModel.state == .empty)
    }

    // MARK: - Navigation

    @Test func selectingAGroupOpensItByRole() async {
        let memberships = [membership("Família"), membership("Amigos", role: .participant)]
        let viewModel = makeViewModel(membershipService: MockMembershipService(updates: [memberships]))
        var organizedGroups: [GroupID] = []
        var joinedTokens: [AccessToken] = []
        viewModel.onNavigation = { navigation in
            switch navigation {
            case .openOrganizedGroup(let groupID): organizedGroups.append(groupID)
            case .openJoinedGroup(let token): joinedTokens.append(token)
            default: break
            }
        }
        await load(viewModel)

        viewModel.didSelectGroup(GroupID(rawValue: "Família"))
        viewModel.didSelectGroup(GroupID(rawValue: "Amigos"))

        #expect(organizedGroups == [GroupID(rawValue: "Família")])
        #expect(joinedTokens == [AccessToken(rawValue: "token-Amigos")])
    }

    @Test func tappingCreateGroupEmitsNavigation() {
        let viewModel = makeViewModel()
        var events: [GroupListViewModel.Navigation] = []
        viewModel.onNavigation = { events.append($0) }

        viewModel.didTapCreateGroup()

        #expect(events.count == 1)
    }

    @Test func aboutMenuOpensTheWebsitePages() {
        let viewModel = makeViewModel()
        var pages: [WebPage] = []
        viewModel.onNavigation = { navigation in
            if case .openWebPage(let page) = navigation {
                pages.append(page)
            }
        }

        viewModel.didTapPrivacyPolicy()
        viewModel.didTapSupport()

        #expect(pages == [.privacy, .support])
    }
}
