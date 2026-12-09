import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct GroupStatusSceneTests {
    private let groupID = GroupID(rawValue: "group")

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        return calendar
    }

    private func makeViewModel(
        groupService: MockGroupService = MockGroupService(),
        crashReporter: MockCrashReporter = MockCrashReporter(),
        settingsStore: MockSettingsStore = MockSettingsStore()
    ) -> GroupStatusViewModel {
        GroupStatusViewModel(
            groupID: groupID,
            groupService: groupService,
            linkBuilder: LinkBuilder(domain: "sortixamigosecreto.com.br"),
            crashReporter: crashReporter,
            settingsStore: settingsStore,
            calendar: calendar,
            locale: Locale(identifier: "pt_BR")
        )
    }

    private func participant(
        _ name: String,
        isOrganizer: Bool = false,
        sharedAt: Date? = nil,
        revealedAt: Date? = nil
    ) -> OrganizerGroup.Participant {
        OrganizerGroup.Participant(
            id: ParticipantID(rawValue: "id-\(name)"),
            name: name,
            isOrganizer: isOrganizer,
            token: AccessToken(rawValue: "token-\(name)"),
            linkSharedAt: sharedAt,
            revealedAt: revealedAt
        )
    }

    private func group(
        _ participants: [OrganizerGroup.Participant],
        rules: GroupRules = GroupRules()
    ) -> OrganizerGroup {
        OrganizerGroup(
            id: groupID,
            name: "Família 2026",
            rules: rules,
            participants: participants,
            recoveryToken: RecoveryToken(rawValue: "recovery")
        )
    }

    /// Gabriel organizes; Ana, Bruno and Carla wait for their links.
    private var family: OrganizerGroup {
        group([
            participant("Carla"),
            participant("Gabriel", isOrganizer: true),
            participant("Ana"),
            participant("Bruno")
        ])
    }

    private func load(_ viewModel: GroupStatusViewModel) async {
        viewModel.viewDidLoad()
        await viewModel.observationTask?.value
    }

    private func status(of name: String, in viewModel: GroupStatusViewModel) -> GroupStatusItem.Status? {
        viewModel.state.participants.first { $0.name == name }?.status
    }

    /// Taps "Enviar" on the row and returns what the coordinator would receive.
    private func share(
        _ name: String,
        with viewModel: GroupStatusViewModel
    ) -> (message: String, onCompleted: @MainActor () -> Void)? {
        var shared: (message: String, onCompleted: @MainActor () -> Void)?
        viewModel.onNavigation = { navigation in
            if case .shareLink(let message, let onCompleted) = navigation {
                shared = (message, onCompleted)
            }
        }
        viewModel.didTapShare(ParticipantID(rawValue: "id-\(name)"))
        return shared
    }

    // MARK: - Recovery link

    @Test func recoveryLinkSharesTheGroupAndTheLink() async {
        let viewModel = makeViewModel(groupService: MockGroupService(groupUpdates: [family]))
        await load(viewModel)
        var message: String?
        viewModel.onNavigation = { navigation in
            if case .shareLink(let text, _) = navigation {
                message = text
            }
        }

        viewModel.didTapSaveRecoveryLink()

        #expect(message?.contains("https://sortixamigosecreto.com.br/r/recovery") == true)
        #expect(message?.contains("Família 2026") == true)
    }

    @Test func recoveryLinkIsHighlightedUntilTheFirstTap() async {
        let settingsStore = MockSettingsStore()
        let viewModel = makeViewModel(
            groupService: MockGroupService(groupUpdates: [family]),
            settingsStore: settingsStore
        )
        await load(viewModel)
        #expect(viewModel.state.highlightsRecoveryLink)

        viewModel.didTapRecoveryLink()

        #expect(viewModel.state.highlightsRecoveryLink == false)
        #expect(settingsStore.hasSeenRecoveryLink(for: groupID))
    }

    @Test func recoveryLinkIsNotHighlightedOnceSeen() async {
        let settingsStore = MockSettingsStore()
        settingsStore.markRecoveryLinkSeen(for: groupID)
        let viewModel = makeViewModel(
            groupService: MockGroupService(groupUpdates: [family]),
            settingsStore: settingsStore
        )
        await load(viewModel)

        #expect(viewModel.state.highlightsRecoveryLink == false)
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel()
            let viewController = GroupStatusViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    // MARK: - Loading

    @Test func startsLoadingAndShowsTheGroup() async {
        let viewModel = makeViewModel(groupService: MockGroupService(groupUpdates: [family]))
        var phases: [GroupStatusState.Phase] = []
        viewModel.onStateChange = { phases.append($0.phase) }

        await load(viewModel)

        #expect(phases.first == .loading)
        #expect(viewModel.state.phase == .loaded)
        #expect(viewModel.state.groupName == "Família 2026")
    }

    @Test func organizerComesFirstThenTheOthersByName() async {
        let viewModel = makeViewModel(groupService: MockGroupService(groupUpdates: [family]))

        await load(viewModel)

        #expect(viewModel.state.participants.map(\.name) == ["Gabriel", "Ana", "Bruno", "Carla"])
        #expect(viewModel.state.participants.map(\.colorIndex) == [0, 1, 2, 3])
    }

    @Test func statusFollowsSendAndReveal() async {
        let now = Date(timeIntervalSince1970: 1_794_315_600)
        let update = group([
            participant("Gabriel", isOrganizer: true),
            participant("Ana", sharedAt: now, revealedAt: now),
            participant("Bruno", sharedAt: now),
            participant("Carla")
        ])
        let viewModel = makeViewModel(groupService: MockGroupService(groupUpdates: [update]))

        await load(viewModel)

        #expect(viewModel.state.participants.map(\.status) == [.organizer, .revealed, .shared, .notShared])
        #expect(viewModel.state.sentCount == 2)
        #expect(viewModel.state.recipientCount == 3)
    }

    @Test func rulesAreFormattedWithTheScreenLocale() async {
        let rules = GroupRules(
            minGiftValue: Money(amountMinor: 5_000, currencyCode: "BRL"),
            maxGiftValue: Money(amountMinor: 10_000, currencyCode: "BRL"),
            eventDate: CalendarDate(year: 2026, month: 12, day: 24),
            location: "Casa da vó",
            notes: "Tema: livros"
        )
        let viewModel = makeViewModel(groupService: MockGroupService(groupUpdates: [group([], rules: rules)]))

        await load(viewModel)

        #expect(viewModel.state.ruleItems.map(\.kind) == [.minGiftValue, .maxGiftValue, .eventDate, .location])
        #expect(viewModel.state.ruleItems.dropFirst(2).map(\.value) == ["24/12/2026", "Casa da vó"])
        #expect(viewModel.state.notes == "Tema: livros")
    }

    @Test func lostOrganizerRoleShowsLostAccessWithoutReporting() async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(
            groupService: MockGroupService(observeError: .notOrganizer),
            crashReporter: crashReporter
        )

        await load(viewModel)

        #expect(viewModel.state.phase == .lostAccess)
        #expect(crashReporter.records.isEmpty)
    }

    @Test(arguments: [ServiceError.network, .groupNotFound])
    func expectedErrorsAreNotReported(error: ServiceError) async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(groupService: MockGroupService(observeError: error), crashReporter: crashReporter)

        await load(viewModel)

        #expect(viewModel.state.phase == .failed(error))
        #expect(crashReporter.records.isEmpty)
    }

    @Test func unexpectedErrorIsReportedWithCodesOnly() async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(
            groupService: MockGroupService(observeError: .unknown),
            crashReporter: crashReporter
        )

        await load(viewModel)

        #expect(viewModel.state.phase == .failed(.unknown))
        #expect(crashReporter.records.first?.context == [
            "operation": "observeGroup",
            "reason": "UNKNOWN",
            "screen": "groupStatus"
        ])
    }

    @Test func backToListCloses() {
        let viewModel = makeViewModel()
        var didClose = false
        viewModel.onNavigation = { navigation in
            if case .close = navigation {
                didClose = true
            }
        }

        viewModel.didTapBackToList()

        #expect(didClose)
    }

    // MARK: - Sending

    @Test func shareMessageHasTheNameTheGroupAndTheLink() {
        let message = ShareMessageBuilder.participantMessage(
            name: "Ana",
            groupName: "Família 2026",
            link: LinkBuilder(domain: "sortixamigosecreto.com.br").participantLink(for: AccessToken(rawValue: "abc")),
            locale: Locale(identifier: "pt_BR")
        )

        #expect(message == "Oi, Ana! Você está no amigo secreto “Família 2026”. Este é o seu link pessoal para "
            + "descobrir quem você tirou. Não encaminhe para ninguém: https://sortixamigosecreto.com.br/g/abc")
    }

    @Test func shareOpensTheSheetWithThePersonsLink() async {
        let viewModel = makeViewModel(groupService: MockGroupService(groupUpdates: [family]))
        await load(viewModel)

        let shared = share("Ana", with: viewModel)

        #expect(shared?.message.contains("https://sortixamigosecreto.com.br/g/token-Ana") == true)
        #expect(shared?.message.contains("Ana") == true)
    }

    @Test func shareUsesTheOrganizersTemplate() async {
        let settingsStore = MockSettingsStore()
        settingsStore.shareMessageTemplate = "{nome}, abra {link} ({grupo})"
        let viewModel = makeViewModel(
            groupService: MockGroupService(groupUpdates: [family]),
            settingsStore: settingsStore
        )
        await load(viewModel)

        let shared = share("Ana", with: viewModel)

        #expect(shared?.message == "Ana, abra https://sortixamigosecreto.com.br/g/token-Ana (Família 2026)")
    }

    @Test func templateWithoutTheLinkTokenGetsTheLinkAtTheEnd() {
        let message = ShareMessageBuilder.participantMessage(
            name: "Ana",
            groupName: "Família 2026",
            link: LinkBuilder(domain: "sortixamigosecreto.com.br").participantLink(for: AccessToken(rawValue: "abc")),
            template: "Oi, {nome}!",
            locale: Locale(identifier: "pt_BR")
        )

        #expect(message == "Oi, Ana!\n\nhttps://sortixamigosecreto.com.br/g/abc")
    }

    @Test func defaultTemplateHasTheTokens() {
        let template = ShareMessageBuilder.defaultTemplate(locale: Locale(identifier: "pt_BR"))

        #expect(template.hasPrefix("Oi, {nome}! Você está no amigo secreto “{grupo}”."))
        #expect(template.hasSuffix(": {link}"))
    }

    @Test func shareMessageMenuOpensTheEditor() {
        let viewModel = makeViewModel()
        var didOpen = false
        viewModel.onNavigation = { navigation in
            if case .editShareMessage = navigation {
                didOpen = true
            }
        }

        viewModel.didTapEditShareMessage()

        #expect(didOpen)
    }

    @Test func whatsAppOpensTheChatAndCountsAsSent() async throws {
        let settingsStore = MockSettingsStore()
        settingsStore.whatsAppNumbers = [ParticipantID(rawValue: "id-Ana"): "5511987654321"]
        let groupService = MockGroupService(groupUpdates: [family])
        let viewModel = makeViewModel(groupService: groupService, settingsStore: settingsStore)
        await load(viewModel)
        var opened: (url: URL, onOpened: @MainActor () -> Void)?
        viewModel.onNavigation = { navigation in
            if case .openWhatsApp(let url, let onOpened) = navigation {
                opened = (url, onOpened)
            }
        }

        #expect(viewModel.state.participants.filter(\.hasWhatsApp).map(\.name) == ["Ana"])
        viewModel.didTapShareOnWhatsApp(ParticipantID(rawValue: "id-Ana"))

        let chat = try #require(opened)
        #expect(chat.url.absoluteString.hasPrefix("https://wa.me/5511987654321?text="))
        #expect(chat.url.absoluteString.contains("token-Ana"))
        chat.onOpened()
        #expect(status(of: "Ana", in: viewModel) == .shared)
    }

    @Test func whatsAppWithoutANumberFallsBackToTheShareSheet() async {
        let viewModel = makeViewModel(groupService: MockGroupService(groupUpdates: [family]))
        await load(viewModel)
        var message: String?
        viewModel.onNavigation = { navigation in
            if case .shareLink(let text, _) = navigation {
                message = text
            }
        }

        viewModel.didTapShareOnWhatsApp(ParticipantID(rawValue: "id-Ana"))

        #expect(message?.contains("token-Ana") == true)
    }

    @Test func cancelledShareChangesNothing() async {
        let groupService = MockGroupService(groupUpdates: [family])
        let viewModel = makeViewModel(groupService: groupService)
        await load(viewModel)

        _ = share("Ana", with: viewModel)

        #expect(status(of: "Ana", in: viewModel) == .notShared)
        #expect(groupService.markedLinks.isEmpty)
    }

    @Test func completedShareShowsSentAtOnceAndRecordsIt() async throws {
        let groupService = MockGroupService(groupUpdates: [family])
        let viewModel = makeViewModel(groupService: groupService)
        await load(viewModel)
        let shared = try #require(share("Ana", with: viewModel))

        shared.onCompleted()

        #expect(status(of: "Ana", in: viewModel) == .shared)
        await viewModel.markTasks[ParticipantID(rawValue: "id-Ana")]?.value
        #expect(groupService.markedLinks == [
            MockGroupService.MarkedLink(groupID: groupID, participantID: ParticipantID(rawValue: "id-Ana"))
        ])
        #expect(status(of: "Ana", in: viewModel) == .shared)
        #expect(!viewModel.state.showsStatusUpdateError)
    }

    @Test func recordingIsRetriedOnce() async throws {
        let groupService = MockGroupService(groupUpdates: [family], markResults: [.failure(.network), .success(())])
        let viewModel = makeViewModel(groupService: groupService)
        await load(viewModel)
        let shared = try #require(share("Ana", with: viewModel))

        shared.onCompleted()
        await viewModel.markTasks[ParticipantID(rawValue: "id-Ana")]?.value

        #expect(groupService.markedLinks.count == 2)
        #expect(status(of: "Ana", in: viewModel) == .shared)
        #expect(!viewModel.state.showsStatusUpdateError)
    }

    @Test func secondFailureRevertsTheRowAndShowsTheError() async throws {
        let groupService = MockGroupService(groupUpdates: [family], markResults: [.failure(.network)])
        let viewModel = makeViewModel(groupService: groupService)
        await load(viewModel)
        let shared = try #require(share("Ana", with: viewModel))

        shared.onCompleted()
        await viewModel.markTasks[ParticipantID(rawValue: "id-Ana")]?.value

        #expect(groupService.markedLinks.count == 2)
        #expect(status(of: "Ana", in: viewModel) == .notShared)
        #expect(viewModel.state.showsStatusUpdateError)

        viewModel.didDismissError()

        #expect(!viewModel.state.showsStatusUpdateError)
    }

    @Test func organizerRowHasNoShare() async {
        let viewModel = makeViewModel(groupService: MockGroupService(groupUpdates: [family]))
        await load(viewModel)

        #expect(share("Gabriel", with: viewModel) == nil)
    }

    @Test func myDrawOpensWithTheOrganizersToken() async {
        let viewModel = makeViewModel(groupService: MockGroupService(groupUpdates: [family]))
        await load(viewModel)
        var openedToken: AccessToken?
        viewModel.onNavigation = { navigation in
            if case .openMyDraw(let token) = navigation {
                openedToken = token
            }
        }

        viewModel.didTapMyDraw()

        #expect(openedToken == AccessToken(rawValue: "token-Gabriel"))
    }

    // MARK: - Deleting

    private func deleteAndWait(_ viewModel: GroupStatusViewModel) async {
        viewModel.didConfirmDelete()
        await viewModel.deletionTask?.value
    }

    @Test func deletionLocksTheScreenThenCloses() async {
        let groupService = MockGroupService(groupUpdates: [family])
        let viewModel = makeViewModel(groupService: groupService)
        await load(viewModel)
        var didClose = false
        viewModel.onNavigation = { navigation in
            if case .close = navigation {
                didClose = true
            }
        }

        viewModel.didConfirmDelete()

        #expect(viewModel.state.isDeleting)
        await viewModel.deletionTask?.value
        #expect(groupService.deletedGroupIDs == [groupID])
        #expect(didClose)
    }

    @Test func deletionForgetsTheWhatsAppNumbers() async {
        let settingsStore = MockSettingsStore()
        let other = ParticipantID(rawValue: "other-group")
        settingsStore.whatsAppNumbers = [ParticipantID(rawValue: "id-Ana"): "5511987654321", other: "5511912345678"]
        let viewModel = makeViewModel(
            groupService: MockGroupService(groupUpdates: [family]),
            settingsStore: settingsStore
        )
        await load(viewModel)

        viewModel.didConfirmDelete()
        await viewModel.deletionTask?.value

        #expect(settingsStore.whatsAppNumbers == [other: "5511912345678"])
    }

    @Test func networkFailureOffersRetryAndTheRetryDeletesAgain() async {
        let groupService = MockGroupService(groupUpdates: [family], deleteResults: [.failure(.network), .success(())])
        let viewModel = makeViewModel(groupService: groupService)
        await load(viewModel)
        var didClose = false
        viewModel.onNavigation = { navigation in
            if case .close = navigation {
                didClose = true
            }
        }

        await deleteAndWait(viewModel)

        #expect(viewModel.state.deletionError == .network)
        #expect(!viewModel.state.isDeleting)
        #expect(!didClose)

        await deleteAndWait(viewModel)

        #expect(groupService.deletedGroupIDs == [groupID, groupID])
        #expect(viewModel.state.deletionError == nil)
        #expect(didClose)
    }

    @Test func dismissingTheDeletionErrorListensAgain() async {
        let groupService = MockGroupService(groupUpdates: [family], deleteResults: [.failure(.network)])
        let viewModel = makeViewModel(groupService: groupService)
        await load(viewModel)
        await deleteAndWait(viewModel)

        viewModel.didDismissDeletionError()
        await viewModel.observationTask?.value

        #expect(viewModel.state.deletionError == nil)
        #expect(viewModel.state.phase == .loaded)
    }

    @Test func deletionByAnotherOrganizerShowsLostAccess() async {
        let groupService = MockGroupService(groupUpdates: [family], deleteResults: [.failure(.notOrganizer)])
        let viewModel = makeViewModel(groupService: groupService)
        await load(viewModel)

        await deleteAndWait(viewModel)

        #expect(viewModel.state.phase == .lostAccess)
        #expect(viewModel.state.deletionError == nil)
    }

    @Test func unexpectedDeletionFailureIsReported() async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(
            groupService: MockGroupService(groupUpdates: [family], deleteResults: [.failure(.unknown)]),
            crashReporter: crashReporter
        )
        await load(viewModel)

        await deleteAndWait(viewModel)

        #expect(viewModel.state.deletionError == .unknown)
        #expect(crashReporter.records.first?.context["operation"] == "deleteGroup")
    }
}
