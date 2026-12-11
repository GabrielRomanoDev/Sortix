import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct WishFormSceneTests {
    private let token = AccessToken(rawValue: "rwObu2GdEBsa046FfMyoaKA1lU6Q8Qh9Wt4P86hynNE")

    private let livro = Wish(
        id: WishID(rawValue: "w1"),
        description: "Livro",
        size: nil,
        color: "Azul",
        notes: nil,
        link: URL(string: "https://loja.com/livro"),
        createdAt: Date(timeIntervalSince1970: 1_794_315_600)
    )

    private func makeViewModel(
        mode: WishFormViewModel.Mode = .add,
        giftValue: GiftValueRange? = nil,
        service: MockWishService = MockWishService()
    ) -> WishFormViewModel {
        let viewModel = WishFormViewModel(
            mode: mode,
            token: token,
            giftValue: giftValue,
            wishService: service,
            crashReporter: MockCrashReporter()
        )
        viewModel.viewDidLoad()
        return viewModel
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel()
            let viewController = WishFormViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func formShowsTheGiftValueWhileEditing() {
        let viewModel = makeViewModel(giftValue: .from("R$ 100,00"))

        #expect(viewModel.state.giftValue == .from("R$ 100,00"))

        viewModel.didChangeDescription("Livro")

        #expect(viewModel.state.giftValue == .from("R$ 100,00"))
    }

    @Test func formHasNoGiftValueWhenTheGroupHasNone() {
        #expect(makeViewModel().state.giftValue == nil)
    }

    @Test func saveIsDisabledUntilTheDescriptionIsFilled() {
        let viewModel = makeViewModel()

        #expect(!viewModel.state.isSaveEnabled)
        #expect(viewModel.state.descriptionError == nil)

        viewModel.didChangeDescription("Livro")

        #expect(viewModel.state.isSaveEnabled)
    }

    @Test func clearedDescriptionShowsTheEmptyError() {
        let viewModel = makeViewModel()

        viewModel.didChangeDescription("L")
        viewModel.didChangeDescription("  ")

        #expect(viewModel.state.descriptionError == .empty)
        #expect(!viewModel.state.isSaveEnabled)
    }

    @Test func invalidLinkBlocksSaving() {
        let viewModel = makeViewModel()

        viewModel.didChangeDescription("Livro")
        viewModel.didChangeLink("mailto:ana@loja.com")

        #expect(viewModel.state.linkError == .invalidLink)
        #expect(!viewModel.state.isSaveEnabled)
    }

    @Test func editModeStartsWithTheWishAndNeedsAChange() {
        let viewModel = makeViewModel(mode: .edit(livro))

        #expect(viewModel.state.draft.description == "Livro")
        #expect(viewModel.state.draft.color == "Azul")
        #expect(viewModel.state.draft.link == "https://loja.com/livro")
        #expect(!viewModel.state.isSaveEnabled)
        #expect(!viewModel.state.hasChanges)

        viewModel.didChangeSize("M")

        #expect(viewModel.state.isSaveEnabled)
        #expect(viewModel.state.hasChanges)
    }

    @Test func savingAddsAndReportsTheWish() async {
        let service = MockWishService(addResult: .success(livro))
        let viewModel = makeViewModel(service: service)
        var savedWish: Wish?
        viewModel.onNavigation = { navigation in
            if case .saved(let wish) = navigation { savedWish = wish }
        }

        viewModel.didChangeDescription("Livro")
        viewModel.didTapSave()
        #expect(viewModel.state.isSaving)
        await viewModel.saveTask?.value

        #expect(service.addedDrafts.map(\.description) == ["Livro"])
        #expect(savedWish == livro)
    }

    @Test func editingUpdatesTheWish() async {
        let service = MockWishService(updateResult: .success(livro))
        let viewModel = makeViewModel(mode: .edit(livro), service: service)

        viewModel.didChangeNotes("Capa dura")
        viewModel.didTapSave()
        await viewModel.saveTask?.value

        #expect(service.updatedWishIDs == [livro.id])
    }

    @Test func networkErrorKeepsTheDataAndStays() async {
        let viewModel = makeViewModel(service: MockWishService(addResult: .failure(.network)))
        var navigations = 0
        viewModel.onNavigation = { _ in navigations += 1 }

        viewModel.didChangeDescription("Livro")
        viewModel.didTapSave()
        await viewModel.saveTask?.value
        viewModel.didDismissSaveError()

        #expect(!viewModel.state.isSaving)
        #expect(viewModel.state.draft.description == "Livro")
        #expect(navigations == 0)
    }

    @Test(arguments: [ServiceError.wishLimitReached, .wishNotFound, .linkNotFound])
    func listErrorsCloseTheFormAfterTheAlert(error: ServiceError) async {
        let viewModel = makeViewModel(service: MockWishService(addResult: .failure(error)))
        var listChanged = false
        viewModel.onNavigation = { navigation in
            if case .listChanged = navigation { listChanged = true }
        }

        viewModel.didChangeDescription("Livro")
        viewModel.didTapSave()
        await viewModel.saveTask?.value

        #expect(viewModel.state.saveError == error)
        #expect(!listChanged)

        viewModel.didDismissSaveError()

        #expect(listChanged)
    }
}
