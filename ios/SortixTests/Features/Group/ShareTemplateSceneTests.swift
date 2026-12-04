import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct ShareTemplateSceneTests {
    private let locale = Locale(identifier: "pt_BR")

    private func makeViewModel(settingsStore: MockSettingsStore = MockSettingsStore()) -> ShareTemplateViewModel {
        ShareTemplateViewModel(settingsStore: settingsStore, locale: locale)
    }

    private func closes(_ viewModel: ShareTemplateViewModel, when action: () -> Void) -> Bool {
        var didClose = false
        viewModel.onNavigation = { navigation in
            if case .close = navigation {
                didClose = true
            }
        }
        action()
        return didClose
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let viewModel = makeViewModel()
            let viewController = ShareTemplateViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func startsWithTheDefaultText() {
        let viewModel = makeViewModel()

        #expect(viewModel.state.text == ShareMessageBuilder.defaultTemplate(locale: locale))
        #expect(viewModel.state.isDefault)
        #expect(viewModel.state.includesLink)
        #expect(viewModel.state.isSaveEnabled == false)
    }

    @Test func startsWithTheSavedText() {
        let settingsStore = MockSettingsStore()
        settingsStore.shareMessageTemplate = "Oi, {nome}! {link}"

        let viewModel = makeViewModel(settingsStore: settingsStore)

        #expect(viewModel.state.text == "Oi, {nome}! {link}")
        #expect(viewModel.state.isDefault == false)
    }

    @Test func savesTheNewText() {
        let settingsStore = MockSettingsStore()
        let viewModel = makeViewModel(settingsStore: settingsStore)

        viewModel.didChangeText("  Oi, {nome}! {link}  ")
        #expect(viewModel.state.isSaveEnabled)

        #expect(closes(viewModel) { viewModel.didTapSave() })
        #expect(settingsStore.shareMessageTemplate == "Oi, {nome}! {link}")
    }

    @Test func savingTheDefaultTextForgetsTheCustomOne() {
        let settingsStore = MockSettingsStore()
        settingsStore.shareMessageTemplate = "Oi, {nome}! {link}"
        let viewModel = makeViewModel(settingsStore: settingsStore)

        viewModel.didTapRestoreDefault()
        #expect(viewModel.state.isDefault)

        #expect(closes(viewModel) { viewModel.didTapSave() })
        #expect(settingsStore.shareMessageTemplate == nil)
    }

    @Test func textWithoutTheLinkTokenShowsTheNotice() {
        let viewModel = makeViewModel()

        viewModel.didChangeText("Oi, {nome}!")

        #expect(viewModel.state.includesLink == false)
        #expect(viewModel.state.isSaveEnabled)
    }

    @Test func blankOrTooLongTextCannotBeSaved() {
        let settingsStore = MockSettingsStore()
        let viewModel = makeViewModel(settingsStore: settingsStore)

        viewModel.didChangeText("   ")
        #expect(viewModel.state.isSaveEnabled == false)

        viewModel.didChangeText(String(repeating: "a", count: FieldLimits.shareMessageTemplate + 1))
        #expect(viewModel.state.error == .tooLong(limit: FieldLimits.shareMessageTemplate))
        #expect(viewModel.state.isSaveEnabled == false)

        #expect(closes(viewModel) { viewModel.didTapSave() } == false)
        #expect(settingsStore.shareMessageTemplate == nil)
    }

    @Test func cancelKeepsTheSavedText() {
        let settingsStore = MockSettingsStore()
        let viewModel = makeViewModel(settingsStore: settingsStore)

        viewModel.didChangeText("Oi, {nome}! {link}")

        #expect(closes(viewModel) { viewModel.didTapCancel() })
        #expect(settingsStore.shareMessageTemplate == nil)
    }
}
