import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct MyWishesSceneTests {
    private let token = AccessToken(rawValue: "rwObu2GdEBsa046FfMyoaKA1lU6Q8Qh9Wt4P86hynNE")

    private func wish(_ description: String, secondsAfterStart: TimeInterval = 0) -> Wish {
        Wish(
            id: WishID(rawValue: description),
            description: description,
            size: nil,
            color: nil,
            notes: nil,
            link: nil,
            createdAt: Date(timeIntervalSince1970: 1_794_315_600 + secondsAfterStart)
        )
    }

    private func makeViewModel(
        service: MockWishService,
        giftValue: GiftValueRange? = nil,
        crashReporter: MockCrashReporter = MockCrashReporter()
    ) -> MyWishesViewModel {
        MyWishesViewModel(token: token, giftValue: giftValue, wishService: service, crashReporter: crashReporter)
    }

    private func load(_ viewModel: MyWishesViewModel) async {
        viewModel.viewDidLoad()
        await viewModel.loadingTask?.value
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel(service: MockWishService())
            let viewController = MyWishesViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func showsTheGroupGiftValue() {
        let giftValue = GiftValueRange.between(min: "R$ 50,00", max: "R$ 100,00")
        let viewModel = makeViewModel(service: MockWishService(), giftValue: giftValue)

        #expect(viewModel.state.giftValue == giftValue)
    }

    @Test func sceneWithAGiftValueIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel(service: MockWishService(), giftValue: .upTo("R$ 100,00"))
            let viewController = MyWishesViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func loadShowsTheWishes() async {
        let service = MockWishService(loadResults: [.success([wish("Livro"), wish("Caneca")])])
        let viewModel = makeViewModel(service: service)

        await load(viewModel)

        #expect(viewModel.state.phase == .loaded)
        #expect(viewModel.state.wishes.map(\.description) == ["Livro", "Caneca"])
        #expect(!viewModel.state.isLimitReached)
    }

    @Test func fiveWishesReachTheLimit() async {
        let wishes = (0..<5).map { wish("W\($0)", secondsAfterStart: TimeInterval($0)) }
        let viewModel = makeViewModel(service: MockWishService(loadResults: [.success(wishes)]))
        var navigations = 0
        viewModel.onNavigation = { _ in navigations += 1 }

        await load(viewModel)
        viewModel.didTapAdd()

        #expect(viewModel.state.isLimitReached)
        #expect(navigations == 0)
    }

    @Test func linkNotFoundShowsTheInvalidLink() async {
        let viewModel = makeViewModel(service: MockWishService(loadResults: [.failure(.linkNotFound)]))

        await load(viewModel)

        #expect(viewModel.state.phase == .invalidLink)
    }

    @Test func networkErrorIsNotReported() async {
        let crashReporter = MockCrashReporter()
        let viewModel = makeViewModel(
            service: MockWishService(loadResults: [.failure(.network)]),
            crashReporter: crashReporter
        )

        await load(viewModel)

        #expect(viewModel.state.phase == .failed(.network))
        #expect(crashReporter.records.isEmpty)
    }

    @Test func editOpensTheFormWithTheWish() async {
        let livro = wish("Livro")
        let viewModel = makeViewModel(service: MockWishService(loadResults: [.success([livro])]))
        var editedWish: Wish?
        viewModel.onNavigation = { navigation in
            if case .editWish(let wish) = navigation { editedWish = wish }
        }

        await load(viewModel)
        viewModel.didTapEdit(livro.id)

        #expect(editedWish == livro)
    }

    @Test func termsLineOpensTheTerms() {
        let viewModel = makeViewModel(service: MockWishService())
        var openedTerms = false
        viewModel.onNavigation = { navigation in
            if case .openTerms = navigation { openedTerms = true }
        }

        viewModel.didTapTerms()

        #expect(openedTerms)
    }

    @Test func savedWishIsAddedInOrderAndAnnounced() async {
        let viewModel = makeViewModel(service: MockWishService(loadResults: [.success([wish("Livro")])]))
        var announcements: [MyWishesViewModel.Announcement] = []
        viewModel.onAnnouncement = { announcements.append($0) }

        await load(viewModel)
        viewModel.didSaveWish(wish("Caneca", secondsAfterStart: 10))

        #expect(viewModel.state.wishes.map(\.description) == ["Livro", "Caneca"])
        #expect(announcements == [.saved])
    }

    @Test func savedEditReplacesTheWish() async {
        let viewModel = makeViewModel(service: MockWishService(loadResults: [.success([wish("Livro")])]))

        await load(viewModel)
        let edited = Wish(
            id: WishID(rawValue: "Livro"),
            description: "Livro de receitas",
            size: nil,
            color: "Azul",
            notes: nil,
            link: nil,
            createdAt: Date(timeIntervalSince1970: 1_794_315_600)
        )
        viewModel.didSaveWish(edited)

        #expect(viewModel.state.wishes.count == 1)
        #expect(viewModel.state.wishes.first?.description == "Livro de receitas")
        #expect(viewModel.state.wishes.first?.color == "Azul")
    }

    @Test func confirmedRemovalRemovesAndAnnounces() async {
        let service = MockWishService(loadResults: [.success([wish("Livro"), wish("Caneca")])])
        let viewModel = makeViewModel(service: service)
        var announcements: [MyWishesViewModel.Announcement] = []
        viewModel.onAnnouncement = { announcements.append($0) }

        await load(viewModel)
        viewModel.didConfirmRemove(WishID(rawValue: "Livro"))
        await viewModel.removalTask?.value

        #expect(service.removedIDs == [WishID(rawValue: "Livro")])
        #expect(viewModel.state.wishes.map(\.description) == ["Caneca"])
        #expect(announcements == [.removed])
    }

    @Test func failedRemovalKeepsTheWishAndShowsTheError() async {
        let service = MockWishService(loadResults: [.success([wish("Livro")])], removeResult: .failure(.network))
        let viewModel = makeViewModel(service: service)

        await load(viewModel)
        viewModel.didConfirmRemove(WishID(rawValue: "Livro"))
        await viewModel.removalTask?.value

        #expect(viewModel.state.wishes.count == 1)
        #expect(viewModel.state.removalError == .network)

        viewModel.didDismissRemovalError()

        #expect(viewModel.state.removalError == nil)
    }

    @Test func changeElsewhereReloadsSilently() async {
        let service = MockWishService(loadResults: [.success([wish("Livro")]), .success([])])
        let viewModel = makeViewModel(service: service)
        var phases: [MyWishesState.Phase] = []

        await load(viewModel)
        viewModel.onStateChange = { phases.append($0.phase) }
        viewModel.didChangeElsewhere()
        await viewModel.loadingTask?.value

        #expect(!phases.contains(.loading))
        #expect(viewModel.state.wishes.isEmpty)
    }
}
