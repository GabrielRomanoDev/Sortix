import Foundation

/// Drives the editor of the text sent with each personal link. The text stays on this device and
/// holds tokens that are replaced when sending: `{nome}`, `{grupo}` and `{link}` (BR-59).
@MainActor
final class ShareTemplateViewModel {
    enum Navigation {
        /// After saving or cancelling.
        case close
    }

    var onStateChange: ((ShareTemplateState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state = ShareTemplateState()
    let tokens: ShareMessageBuilder.Tokens

    private let settingsStore: any LocalSettingsStoreProtocol

    init(settingsStore: any LocalSettingsStoreProtocol, locale: Locale) {
        self.settingsStore = settingsStore
        tokens = ShareMessageBuilder.Tokens(locale: locale)
        let defaultText = ShareMessageBuilder.defaultTemplate(locale: locale)
        let text = settingsStore.shareMessageTemplate ?? defaultText
        state.text = text
        state.savedText = text
        state.defaultText = defaultText
        state.linkToken = tokens.link
    }

    // MARK: - Actions

    func didChangeText(_ text: String) {
        state.text = text
        state.error = text.trimmed.count > FieldLimits.shareMessageTemplate
            ? .tooLong(limit: FieldLimits.shareMessageTemplate)
            : nil
        updateState(state)
    }

    func didTapRestoreDefault() {
        didChangeText(state.defaultText)
    }

    /// The default text is stored as `nil`, so a future change to it reaches this device too.
    func didTapSave() {
        guard state.isSaveEnabled else { return }
        let text = state.text.trimmed
        settingsStore.shareMessageTemplate = text == state.defaultText ? nil : text
        onNavigation?(.close)
    }

    func didTapCancel() {
        onNavigation?(.close)
    }

    private func updateState(_ newState: ShareTemplateState) {
        state = newState
        onStateChange?(newState)
    }
}
