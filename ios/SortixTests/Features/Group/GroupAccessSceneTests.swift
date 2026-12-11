import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct GroupAccessSceneTests {
    private let token = AccessToken(rawValue: "rwObu2GdEBsa046FfMyoaKA1lU6Q8Qh9Wt4P86hynNE")

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        return calendar
    }

    private func makeViewModel(
        accessService: MockAccessService = MockAccessService(),
        wishService: MockWishService = MockWishService(),
        crashReporter: MockCrashReporter = MockCrashReporter()
    ) -> GroupAccessViewModel {
        GroupAccessViewModel(
            token: token,
            accessService: accessService,
            wishService: wishService,
            crashReporter: crashReporter,
            calendar: calendar,
            locale: Locale(identifier: "pt_BR")
        )
    }

    private func makeViewModel(
        result: Result<GroupAccess, ServiceError>,
        crashReporter: MockCrashReporter = MockCrashReporter()
    ) -> GroupAccessViewModel {
        makeViewModel(accessService: MockAccessService(result: result), crashReporter: crashReporter)
    }

    private func access(
        revealedAt: Date? = nil,
        rules: GroupRules = GroupRules(),
        members: [GroupAccess.Member] = [],
        isOrganizer: Bool = false
    ) -> GroupAccess {
        GroupAccess(
            groupID: GroupID(rawValue: "group"),
            participantID: ParticipantID(rawValue: "bruno"),
            groupName: "Família 2026",
            rules: rules,
            participantName: "Bruno",
            isOrganizer: isOrganizer,
            participantCount: 5,
            revealedAt: revealedAt,
            members: members
        )
    }

    private func member(_ name: String) -> GroupAccess.Member {
        GroupAccess.Member(id: ParticipantID(rawValue: name.lowercased()), name: name)
    }

    private func load(_ viewModel: GroupAccessViewModel) async {
        viewModel.viewDidLoad()
        await viewModel.loadingTask?.value
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel()
            let viewController = GroupAccessViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func showsWhoseLinkItIsAndTheGroup() async {
        let accessService = MockAccessService(result: .success(access()))
        let viewModel = makeViewModel(accessService: accessService)
        var phases: [GroupAccessState.Phase] = []
        viewModel.onStateChange = { phases.append($0.phase) }

        await load(viewModel)

        #expect(phases.first == .loading)
        #expect(viewModel.state.phase == .loaded)
        #expect(viewModel.state.ownerName == "Bruno")
        #expect(viewModel.state.groupName == "Família 2026")
        #expect(viewModel.state.firstReveal == nil)
        #expect(accessService.openedTokens == [token])
    }

    @Test func rulesAreFormattedWithTheScreenLocale() async {
        let rules = GroupRules(eventDate: CalendarDate(year: 2026, month: 12, day: 20), location: "Casa da vó")
        let viewModel = makeViewModel(accessService: MockAccessService(result: .success(access(rules: rules))))

        await load(viewModel)

        #expect(viewModel.state.eventDate == "20 de dez. de 2026")
        #expect(viewModel.state.location == "Casa da vó")
        #expect(viewModel.state.giftValue == nil)
        #expect(viewModel.state.notes == nil)
    }

    @Test func firstRevealIsFormattedInTheCalendarTimeZone() async {
        // 2026-12-12 20:14 in São Paulo.
        let revealedAt = Date(timeIntervalSince1970: 1_797_117_240)
        let viewModel = makeViewModel(result: .success(access(revealedAt: revealedAt)))

        await load(viewModel)

        #expect(viewModel.state.firstReveal == GroupAccessState.FirstReveal(date: "12 de dezembro", time: "20:14"))
    }

    @Test(arguments: [ServiceError.invalidToken, .linkNotFound])
    func brokenLinkShowsTheInvalidLinkState(error: ServiceError) async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(result: .failure(error), crashReporter: crashReporter)

        await load(viewModel)

        #expect(viewModel.state.phase == .invalidLink)
        #expect(crashReporter.records.isEmpty)
    }

    @Test func organizerOpeningSomeoneElsesLinkIsBlocked() async {
        let viewModel = makeViewModel(accessService: MockAccessService(result: .failure(.organizerLinkBlocked)))

        await load(viewModel)

        #expect(viewModel.state.phase == .organizerBlocked)
    }

    @Test func networkErrorOffersRetryWithoutReporting() async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(result: .failure(.network), crashReporter: crashReporter)

        await load(viewModel)

        #expect(viewModel.state.phase == .failed(.network))
        #expect(crashReporter.records.isEmpty)
    }

    @Test func unexpectedErrorIsReported() async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(result: .failure(.unknown), crashReporter: crashReporter)

        await load(viewModel)

        #expect(crashReporter.records.first?.context["operation"] == "openLink")
    }

    @Test func revealOpensWithTheToken() async {
        let viewModel = makeViewModel(accessService: MockAccessService(result: .success(access())))
        await load(viewModel)
        var revealedToken: AccessToken?
        viewModel.onNavigation = { navigation in
            if case .reveal(let token) = navigation {
                revealedToken = token
            }
        }

        viewModel.didTapReveal()

        #expect(revealedToken == token)
    }

    @Test func actionsWaitForTheLink() {
        let viewModel = makeViewModel()
        var navigationCount = 0
        viewModel.onNavigation = { _ in navigationCount += 1 }

        viewModel.didTapReveal()
        viewModel.didTapMyWishes()

        #expect(navigationCount == 0)
    }

    @Test func returningToTheScreenReadsTheLinkAgain() async {
        let accessService = MockAccessService(result: .success(access()))
        let viewModel = makeViewModel(accessService: accessService)
        await load(viewModel)
        var phases: [GroupAccessState.Phase] = []
        viewModel.onStateChange = { phases.append($0.phase) }

        viewModel.didReturnToScreen()
        await viewModel.loadingTask?.value

        #expect(accessService.openedTokens.count == 2)
        #expect(!phases.contains(.loading))
    }

    // MARK: - Group suggestions

    @Test func membersLeaveOutTheOwnerAndAreSortedByName() async {
        let members = [member("Carla"), member("Bruno"), member("Ana")]
        let viewModel = makeViewModel(result: .success(access(members: members)))

        await load(viewModel)

        #expect(viewModel.state.members.map(\.name) == ["Ana", "Carla"])
    }

    @Test func tappingTheMembersCardOpensTheOtherParticipants() async {
        let viewModel = makeViewModel(result: .success(access(members: [member("Ana"), member("Bruno")])))
        await load(viewModel)
        var opened: ([GroupAccess.Member], GroupID, Bool)?
        viewModel.onNavigation = { navigation in
            if case .groupMembers(let members, let groupID, let isOrganizer) = navigation {
                opened = (members, groupID, isOrganizer)
            }
        }

        viewModel.didTapMembers()

        #expect(opened?.0 == [member("Ana")])
        #expect(opened?.1 == GroupID(rawValue: "group"))
        #expect(opened?.2 == false)
    }

    @Test func groupCardShowsTheGiftValue() async {
        let rules = GroupRules(
            minGiftValue: Money(amountMinor: 5_000, currencyCode: "BRL"),
            maxGiftValue: Money(amountMinor: 10_000, currencyCode: "BRL")
        )
        let viewModel = makeViewModel(result: .success(access(rules: rules)))
        await load(viewModel)

        guard case .between(let minValue, let maxValue) = viewModel.state.giftValue else {
            Issue.record("Expected a range with a minimum and a maximum")
            return
        }
        #expect(minValue.contains("50,00"))
        #expect(maxValue.contains("100,00"))
    }

    @Test func ownSuggestionsOpenWithTheTokenAndTheGiftValue() async {
        let rules = GroupRules(minGiftValue: Money(amountMinor: 10_000, currencyCode: "BRL"))
        let viewModel = makeViewModel(result: .success(access(rules: rules)))
        await load(viewModel)
        var opened: (token: AccessToken, giftValue: GiftValueRange?)?
        viewModel.onNavigation = { navigation in
            if case .myWishes(let token, let giftValue) = navigation {
                opened = (token, giftValue)
            }
        }

        viewModel.didTapMyWishes()

        guard case .from(let minValue) = opened?.giftValue else {
            Issue.record("Expected a gift value with only a minimum")
            return
        }
        #expect(opened?.token == token)
        #expect(minValue.contains("100,00"))
    }

    @Test func countsTheOwnersSuggestions() async {
        let wish = Wish(
            id: WishID(rawValue: "w1"),
            description: "Livro",
            size: nil,
            color: nil,
            notes: nil,
            link: nil,
            createdAt: Date(timeIntervalSince1970: 0)
        )
        let viewModel = makeViewModel(
            accessService: MockAccessService(result: .success(access())),
            wishService: MockWishService(loadResults: [.success([wish, wish])])
        )

        await load(viewModel)

        #expect(viewModel.state.myWishCount == 2)
    }

    @Test func aFailedSuggestionCountStillOpensTheGroup() async {
        let viewModel = makeViewModel(
            accessService: MockAccessService(result: .success(access())),
            wishService: MockWishService(loadResults: [.failure(.network)])
        )

        await load(viewModel)

        #expect(viewModel.state.phase == .loaded)
        #expect(viewModel.state.myWishCount == nil)
    }

    @Test func linksWithoutTheMemberListShowNoMembers() async {
        let viewModel = makeViewModel(result: .success(access()))

        await load(viewModel)

        #expect(viewModel.state.members.isEmpty)
    }

    // MARK: - Organizer

    @Test func organizerLinkOpensTheStatusScreen() async {
        let viewModel = makeViewModel(result: .success(access(isOrganizer: true)))
        await load(viewModel)
        var openedGroupID: GroupID?
        viewModel.onNavigation = { navigation in
            if case .groupStatus(let groupID) = navigation {
                openedGroupID = groupID
            }
        }

        viewModel.didTapGroupStatus()

        #expect(viewModel.state.isOrganizer)
        #expect(openedGroupID == GroupID(rawValue: "group"))
    }

    @Test func participantLinkHasNoWayToTheStatusScreen() async {
        let viewModel = makeViewModel(result: .success(access()))
        await load(viewModel)
        var navigationCount = 0
        viewModel.onNavigation = { _ in navigationCount += 1 }

        viewModel.didTapGroupStatus()

        #expect(!viewModel.state.isOrganizer)
        #expect(navigationCount == 0)
    }

    @Test func statusButtonShowsOnlyOnTheOrganizersLink() async {
        for isOrganizer in [true, false] {
            let viewModel = makeViewModel(result: .success(access(isOrganizer: isOrganizer)))
            let viewController = GroupAccessViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            await viewModel.loadingTask?.value

            #expect((viewController.navigationItem.rightBarButtonItem != nil) == isOrganizer)
        }
    }
}
