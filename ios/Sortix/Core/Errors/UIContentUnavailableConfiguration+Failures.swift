import UIKit

extension UIContentUnavailableConfiguration {
    /// The mascot state for a failed load: offline on blue for network errors, dizzy on pink for
    /// everything else. Callers set the texts and the retry button.
    @MainActor
    static func mascot(for error: ServiceError) -> UIContentUnavailableConfiguration {
        error == .network
            ? .mascot(.offline, backdrop: ColorToken.accentSoft)
            : .mascot(.dizzy, backdrop: ColorToken.mascotBackdropPink)
    }

    /// Mistyped link, or a deleted or expired group (BR-52): the confused mascot on pink.
    @MainActor
    static func invalidLink() -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.mascot(.confused, backdrop: ColorToken.mascotBackdropPink)
        configuration.text = String(localized: .commonInvalidLinkTitle)
        configuration.secondaryText = String(localized: .commonInvalidLinkMessage)
        return configuration
    }
}
