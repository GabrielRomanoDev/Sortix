import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct DrawReviewSceneTests {
    private let carla = ParticipantID(rawValue: "carla")
    private let ana = ParticipantID(rawValue: "ana")
    private let bruno = ParticipantID(rawValue: "bruno")
    /// 2026-11-10 in São Paulo.
    private let now = Date(timeIntervalSince1970: 1_794_315_600)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        return calendar
    }

    /// A valid draw for Carla, Ana and Bruno, where Bruno cannot draw Ana.
    private var validAssignment: Assignment {
        Assignment(receiverByGiver: [carla: ana, ana: bruno, bruno: carla])
    }

    /// Carla (organizer), Ana and Bruno. Bruno cannot draw Ana.
    private func makeStore(extraParticipants: Int = 0) -> CreateGroupDraftStore {
        let store = CreateGroupDraftStore()
        store.draft.name = " Família "
        store.draft.rules = GroupRules(
            minGiftValue: Money(amountMinor: 5_000, currencyCode: "BRL"),
            maxGiftValue: Money(amountMinor: 10_000, currencyCode: "BRL"),
            eventDate: CalendarDate(year: 2026, month: 12, day: 20),
            location: " Casa da vó ",
            notes: "  "
        )
        store.draft.participants = [
            ParticipantDraft(id: carla, name: "Carla", isOrganizer: true),
            ParticipantDraft(id: ana, name: " Ana ", isOrganizer: false, forbiddenGiverIDs: [bruno]),
            ParticipantDraft(id: bruno, name: "Bruno", isOrganizer: false)
        ]
        for index in 0..<extraParticipants {
            let id = ParticipantID(rawValue: "extra\(index)")
            store.draft.participants.append(ParticipantDraft(id: id, name: "Extra \(index)", isOrganizer: false))
        }
        return store
    }

    private func makeViewModel(
        store: CreateGroupDraftStore? = nil,
        drawResult: Result<Assignment, DrawFailure>? = nil,
        groupService: MockGroupService = MockGroupService(),
        settingsStore: MockSettingsStore = MockSettingsStore(),
        crashReporter: MockCrashReporter = MockCrashReporter()
    ) -> DrawReviewViewModel {
        DrawReviewViewModel(
            draftStore: store ?? makeStore(),
            drawService: MockDrawService(result: drawResult ?? .success(validAssignment)),
            groupService: groupService,
            settingsStore: settingsStore,
            crashReporter: crashReporter,
            calendar: calendar,
            locale: Locale(identifier: "pt_BR"),
            now: now
        )
    }

    /// Opens the screen and waits for the feasibility check.
    private func open(_ viewModel: DrawReviewViewModel) async {
        viewModel.viewDidLoad()
        await viewModel.feasibilityTask?.value
    }

    private func draw(_ viewModel: DrawReviewViewModel) async {
        viewModel.didTapDraw()
        await viewModel.drawTask?.value
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel()
            let viewController = DrawReviewViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    // MARK: - Summary

    @Test func summaryShowsTrimmedNameFilledRulesAndCounts() throws {
        let viewModel = makeViewModel()

        viewModel.viewDidLoad()

        let state = viewModel.state
        #expect(state.groupName == "Família")
        #expect(state.ruleItems.map(\.kind) == [.minGiftValue, .maxGiftValue, .eventDate, .location])
        #expect(try #require(state.ruleItems.first).value.contains("50,00"))
        #expect(state.ruleItems[1].value.contains("100,00"))
        #expect(state.ruleItems[2].value == "20/12/2026")
        #expect(state.ruleItems[3].value == "Casa da vó")
        #expect(state.notes == nil)
        #expect(state.participantCount == 3)
        #expect(state.restrictionCount == 1)
    }

    @Test func threeParticipantsWarningShowsOnlyWithThree() {
        let three = makeViewModel()
        let four = makeViewModel(store: makeStore(extraParticipants: 1))

        three.viewDidLoad()
        four.viewDidLoad()

        #expect(three.state.showsThreeParticipantsWarning)
        #expect(!four.state.showsThreeParticipantsWarning)
    }

    // MARK: - Feasibility

    @Test func drawIsDisabledWhileChecking() async {
        let viewModel = makeViewModel()

        viewModel.viewDidLoad()
        #expect(viewModel.state.feasibility == .checking)
        #expect(!viewModel.state.isDrawEnabled)

        await viewModel.feasibilityTask?.value
        #expect(viewModel.state.feasibility == .possible)
        #expect(viewModel.state.isDrawEnabled)
    }

    @Test func impossibleDrawNamesThePeopleInListOrder() async {
        let failure = DrawFailure.receiversShareTooFewGivers(receivers: [bruno, ana], givers: [carla])
        let groupService = MockGroupService()
        let viewModel = makeViewModel(drawResult: .failure(failure), groupService: groupService)

        await open(viewModel)
        await draw(viewModel)

        let problem = DrawProblem.receiversShareTooFewGivers(receivers: "Ana e Bruno", givers: "Carla")
        #expect(viewModel.state.feasibility == .impossible(problem))
        #expect(!viewModel.state.isDrawEnabled)
        #expect(groupService.requests.isEmpty)
    }

    @Test func drawThatKeepsFailingTheCheckShowsAnErrorAndCanBeRetried() async {
        let groupService = MockGroupService()
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(
            drawResult: .failure(.unverifiedResult),
            groupService: groupService,
            crashReporter: crashReporter
        )

        await open(viewModel)
        #expect(viewModel.state.feasibility == .possible)
        await draw(viewModel)

        #expect(viewModel.state.error == .unknown)
        #expect(!viewModel.state.isDrawing)
        #expect(viewModel.state.isDrawEnabled)
        #expect(groupService.requests.isEmpty)
        #expect(crashReporter.records.map(\.context) == [[
            "operation": "draw",
            "reason": "UNVERIFIED_RESULT",
            "screen": "drawReview"
        ]])
    }

    // MARK: - Draw

    @Test func drawWritesTheGroupAndFinishes() async throws {
        let store = makeStore()
        let groupService = MockGroupService()
        let settingsStore = MockSettingsStore()
        let viewModel = makeViewModel(store: store, groupService: groupService, settingsStore: settingsStore)
        var navigations: [GroupID] = []
        viewModel.onNavigation = { navigation in
            if case .created(let groupID) = navigation {
                navigations.append(groupID)
            }
        }

        await open(viewModel)
        await draw(viewModel)

        let request = try #require(groupService.requests.first)
        #expect(navigations == [request.groupID])
        #expect(request.groupID.rawValue == request.groupID.rawValue.lowercased())
        #expect(request.name == "Família")
        #expect(request.rules.location == "Casa da vó")
        #expect(request.rules.notes == nil)
        #expect(request.participants.map(\.name) == ["Carla", "Ana", "Bruno"])
        #expect(request.assignment == validAssignment)
        #expect(settingsStore.lastOrganizerName == "Carla")
        #expect(!store.isCreatingGroup)
    }

    @Test func drawKeepsTheWhatsAppNumbersOnlyOnTheDevice() async throws {
        let store = makeStore()
        store.draft.participants[1].whatsAppNumber = "5511987654321"
        let groupService = MockGroupService()
        let settingsStore = MockSettingsStore()
        let viewModel = makeViewModel(store: store, groupService: groupService, settingsStore: settingsStore)

        await open(viewModel)
        await draw(viewModel)

        #expect(settingsStore.whatsAppNumbers == [ana: "5511987654321"])
        let request = try #require(groupService.requests.first)
        #expect(!String(describing: request).contains("5511987654321"))
    }

    @Test func requestHasUniqueTokensAndTheExpiration() async throws {
        let groupService = MockGroupService()
        let viewModel = makeViewModel(groupService: groupService)

        await open(viewModel)
        await draw(viewModel)

        let request = try #require(groupService.requests.first)
        let tokens = request.participants.map(\.token.rawValue) + [request.recoveryToken.rawValue]
        #expect(tokens.allSatisfy { $0.count == 43 })
        #expect(Set(tokens).count == 4)
        let expected = ExpiryCalculator.expiresAt(eventDate: CalendarDate(year: 2026, month: 12, day: 20), now: now)
        #expect(request.expiresAt == expected)
    }

    @Test func networkFailureRetriesTheSameRequest() async {
        let groupService = MockGroupService(results: [.failure(.network), .success(())])
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(groupService: groupService, crashReporter: crashReporter)

        await open(viewModel)
        await draw(viewModel)
        #expect(viewModel.state.error == .network)
        #expect(!viewModel.state.isDrawing)

        viewModel.didTapRetry()
        await viewModel.drawTask?.value

        let requests = groupService.requests
        #expect(requests.count == 2)
        #expect(requests.first == requests.last)
        #expect(crashReporter.records.isEmpty)
    }

    @Test func unexpectedFailureStartsOverAndIsReported() async {
        let groupService = MockGroupService(results: [.failure(.unknown), .success(())])
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(groupService: groupService, crashReporter: crashReporter)

        await open(viewModel)
        await draw(viewModel)
        #expect(viewModel.state.error == .unknown)

        viewModel.didTapRetry()
        await viewModel.drawTask?.value

        let requests = groupService.requests
        #expect(requests.count == 2)
        #expect(requests.first?.groupID != requests.last?.groupID)
        #expect(crashReporter.records.map(\.context) == [[
            "operation": "createGroup",
            "reason": "UNKNOWN",
            "screen": "drawReview"
        ]])
    }

    @Test func dismissingTheErrorKeepsTheScreenReady() async {
        let groupService = MockGroupService(results: [.failure(.network)])
        let viewModel = makeViewModel(groupService: groupService)

        await open(viewModel)
        await draw(viewModel)
        viewModel.didDismissError()

        #expect(viewModel.state.error == nil)
        #expect(viewModel.state.isDrawEnabled)
    }

    @Test func editGoesBackToTheRules() {
        let viewModel = makeViewModel()
        var didEdit = false
        viewModel.onNavigation = { navigation in
            if case .editRules = navigation {
                didEdit = true
            }
        }

        viewModel.didTapEditRules()

        #expect(didEdit)
    }
}
