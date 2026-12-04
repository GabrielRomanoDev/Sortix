import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct ParticipantsSceneTests {
    private func makeViewModel(
        store: CreateGroupDraftStore = CreateGroupDraftStore(),
        settingsStore: MockSettingsStore = MockSettingsStore()
    ) -> ParticipantsViewModel {
        ParticipantsViewModel(draftStore: store, settingsStore: settingsStore, locale: Locale(identifier: "pt_BR"))
    }

    private func add(_ name: String, to viewModel: ParticipantsViewModel) {
        viewModel.didChangeNewName(name)
        viewModel.didTapAdd()
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel()
            let viewController = ParticipantsViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func organizerComesFirstWithTheLastNameUsed() {
        let store = CreateGroupDraftStore()
        let settingsStore = MockSettingsStore()
        settingsStore.lastOrganizerName = "Carla"
        let viewModel = makeViewModel(store: store, settingsStore: settingsStore)

        viewModel.viewDidLoad()

        #expect(viewModel.state.organizer?.name == "Carla")
        #expect(store.draft.participants.first?.isOrganizer == true)
    }

    @Test func organizerIsAddedOnlyOnce() {
        let store = CreateGroupDraftStore()
        makeViewModel(store: store).viewDidLoad()
        makeViewModel(store: store).viewDidLoad()

        #expect(store.draft.participants.filter(\.isOrganizer).count == 1)
    }

    @Test func addingClearsTheFieldAndUpdatesTheCount() {
        let viewModel = makeViewModel()
        viewModel.viewDidLoad()

        add("  Ana ", to: viewModel)

        #expect(viewModel.state.participants.map(\.name) == ["Ana"])
        #expect(viewModel.state.newName.isEmpty)
        #expect(viewModel.state.count == 2)
        #expect(viewModel.state.addError == nil)
    }

    @Test func duplicatedContactNameIsNotAdded() {
        let viewModel = makeViewModel()
        var onPicked: (@MainActor (PickedContact) -> Void)?
        viewModel.onNavigation = { navigation in
            if case .pickContact(let callback) = navigation {
                onPicked = callback
            }
        }
        viewModel.viewDidLoad()
        add("Ana", to: viewModel)

        viewModel.didTapAddFromContacts()
        onPicked?(PickedContact(name: "ANA", phoneNumber: nil))

        #expect(viewModel.state.participants.count == 1)
        #expect(viewModel.state.addError == .duplicate)
    }

    @Test func contactPhoneBecomesTheWhatsAppNumber() {
        let store = CreateGroupDraftStore()
        let viewModel = makeViewModel(store: store)
        var onPicked: (@MainActor (PickedContact) -> Void)?
        viewModel.onNavigation = { navigation in
            if case .pickContact(let callback) = navigation {
                onPicked = callback
            }
        }
        viewModel.viewDidLoad()

        viewModel.didTapAddFromContacts()
        onPicked?(PickedContact(name: "Ana", phoneNumber: "(11) 98765-4321"))
        viewModel.didTapAddFromContacts()
        onPicked?(PickedContact(name: "Bruno", phoneNumber: "123"))
        add("Carla", to: viewModel)

        let numbers = store.draft.participants.filter { !$0.isOrganizer }.map(\.whatsAppNumber)
        #expect(numbers == ["5511987654321", nil, nil])
    }

    @Test func typingClearsTheAddError() {
        let viewModel = makeViewModel()
        viewModel.viewDidLoad()
        add("Ana", to: viewModel)
        add("Ana", to: viewModel)

        viewModel.didChangeNewName("Anab")

        #expect(viewModel.state.addError == nil)
    }

    @Test func duplicatedNameIsNotAdded() {
        let viewModel = makeViewModel()
        viewModel.viewDidLoad()

        add("Ana", to: viewModel)
        add(" ANA ", to: viewModel)

        #expect(viewModel.state.participants.count == 1)
        #expect(viewModel.state.addError == .duplicate)
        #expect(viewModel.state.newName == " ANA ")
    }

    @Test func namesThatDifferOnlyByAccentAreBothAdded() {
        let viewModel = makeViewModel()
        viewModel.viewDidLoad()

        add("Vó", to: viewModel)
        add("Vô", to: viewModel)

        #expect(viewModel.state.participants.map(\.name) == ["Vó", "Vô"])
        #expect(viewModel.state.addError == nil)
    }

    @Test func typedNameAboveTheLimitIsNotAdded() {
        let viewModel = makeViewModel()
        viewModel.viewDidLoad()

        add(String(repeating: "a", count: FieldLimits.participantName + 1), to: viewModel)

        #expect(viewModel.state.participants.isEmpty)
        #expect(viewModel.state.addError == .nameTooLong(limit: FieldLimits.participantName))
    }

    @Test func reviewNeedsThreeValidParticipants() {
        let settingsStore = MockSettingsStore()
        settingsStore.lastOrganizerName = "Carla"
        let viewModel = makeViewModel(settingsStore: settingsStore)
        viewModel.viewDidLoad()

        add("Ana", to: viewModel)
        #expect(viewModel.state.isReviewEnabled == false)

        add("Bruno", to: viewModel)
        #expect(viewModel.state.isReviewEnabled)
    }

    @Test func reviewWaitsForTheOrganizerName() {
        let viewModel = makeViewModel()
        viewModel.viewDidLoad()

        add("Ana", to: viewModel)
        add("Bruno", to: viewModel)

        #expect(viewModel.state.organizer?.error == nil)
        #expect(viewModel.state.isReviewEnabled == false)
    }

    @Test func removingAParticipantRemovesTheirRestrictions() throws {
        let store = CreateGroupDraftStore()
        let viewModel = makeViewModel(store: store)
        viewModel.viewDidLoad()
        add("Ana", to: viewModel)
        add("Bruno", to: viewModel)
        let ana = try #require(store.draft.participants.first { $0.name == "Ana" })
        store.draft.participants[2].forbiddenGiverIDs = [ana.id]

        viewModel.didRemove(ana.id)

        #expect(store.draft.participants.map(\.name).contains("Ana") == false)
        #expect(store.draft.participants.allSatisfy { $0.forbiddenGiverIDs.isEmpty })
    }

    @Test func organizerCannotBeRemoved() throws {
        let store = CreateGroupDraftStore()
        let viewModel = makeViewModel(store: store)
        viewModel.viewDidLoad()
        let organizer = try #require(viewModel.state.organizer)

        viewModel.didRemove(organizer.id)

        #expect(viewModel.state.organizer?.id == organizer.id)
    }

    @Test func restrictionsAreListedOnTheRow() throws {
        let store = CreateGroupDraftStore()
        let viewModel = makeViewModel(store: store)
        viewModel.viewDidLoad()
        add("Ana", to: viewModel)
        add("Bruno", to: viewModel)
        let ana = try #require(store.draft.participants.first { $0.name == "Ana" })
        store.draft.participants[2].forbiddenGiverIDs = [ana.id]

        viewModel.viewWillAppear()

        // Bruno cannot be drawn by Ana, so Ana's row says she cannot draw Bruno, in Bruno's colors.
        #expect(viewModel.state.participants.first?.forbiddenReceivers == [ParticipantBadge(name: "Bruno", colorIndex: 2)])
        #expect(viewModel.state.participants.last?.forbiddenReceivers == [])
    }

    @Test func avatarColorsFollowThePositionInTheGroup() {
        let viewModel = makeViewModel()
        viewModel.viewDidLoad()
        add("Ana", to: viewModel)
        add("Bruno", to: viewModel)

        #expect(viewModel.state.organizer?.colorIndex == 0)
        #expect(viewModel.state.participants.map(\.colorIndex) == [1, 2])
    }

    @Test func restrictionsTipShowsUntilConfirmed() throws {
        let settingsStore = MockSettingsStore()
        let viewModel = makeViewModel(settingsStore: settingsStore)
        var onConfirm: (@MainActor () -> Void)?
        var tipCount = 0
        viewModel.onNavigation = { navigation in
            if case .showRestrictionsTip(let callback) = navigation {
                onConfirm = callback
                tipCount += 1
            }
        }
        viewModel.viewDidLoad()

        viewModel.viewDidAppear()
        #expect(tipCount == 1)
        #expect(settingsStore.hasSeenRestrictionsTip == false)

        // Kept in a constant: calling the result of `#require` directly crashes the compiler.
        let confirm = try #require(onConfirm)
        confirm()
        viewModel.viewDidAppear()

        #expect(settingsStore.hasSeenRestrictionsTip)
        #expect(tipCount == 1)
    }

    @Test func restrictionsTipIsNotShownAgain() {
        let settingsStore = MockSettingsStore()
        settingsStore.hasSeenRestrictionsTip = true
        let viewModel = makeViewModel(settingsStore: settingsStore)
        var tipWasShown = false
        viewModel.onNavigation = { navigation in
            if case .showRestrictionsTip = navigation {
                tipWasShown = true
            }
        }
        viewModel.viewDidLoad()

        viewModel.viewDidAppear()

        #expect(!tipWasShown)
    }

    @Test func contactNameIsAddedEvenWhenTooLong() {
        let viewModel = makeViewModel()
        var onPicked: (@MainActor (PickedContact) -> Void)?
        viewModel.onNavigation = { navigation in
            if case .pickContact(let callback) = navigation {
                onPicked = callback
            }
        }
        viewModel.viewDidLoad()

        viewModel.didTapAddFromContacts()
        onPicked?(PickedContact(name: "Maria Aparecida dos Santos Oliveira", phoneNumber: nil))

        #expect(viewModel.state.participants.first?.error == .tooLong(limit: FieldLimits.participantName))
    }

    @Test func contactWithoutNameShowsAWarning() {
        let viewModel = makeViewModel()
        var onPicked: (@MainActor (PickedContact) -> Void)?
        viewModel.onNavigation = { navigation in
            if case .pickContact(let callback) = navigation {
                onPicked = callback
            }
        }
        viewModel.viewDidLoad()

        viewModel.didTapAddFromContacts()
        onPicked?(PickedContact(name: nil, phoneNumber: "(11) 98765-4321"))

        #expect(viewModel.state.participants.isEmpty)
        #expect(viewModel.state.addError == .contactWithoutName)
    }

    @Test func limitDisablesAdding() {
        let store = CreateGroupDraftStore()
        let viewModel = makeViewModel(store: store)
        viewModel.viewDidLoad()

        for index in 1..<FieldLimits.maxParticipants {
            add("Pessoa \(index)", to: viewModel)
        }
        add("Mais uma", to: viewModel)

        #expect(store.draft.participants.count == FieldLimits.maxParticipants)
        #expect(viewModel.state.isAddEnabled == false)
        #expect(viewModel.state.addError == .limitReached)
    }
}
