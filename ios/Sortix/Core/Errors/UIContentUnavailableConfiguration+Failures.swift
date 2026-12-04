import UIKit

extension UIContentUnavailableConfiguration {
    /// The mascot state for a failed load: offline for network errors, dizzy for everything else. Callers set the texts and the retry button.
    @MainActor
    static func mascot(for error: ServiceError) -> UIContentUnavailableConfiguration {
        error == .network
            ? .mascot(.offline)
            : .mascot(.dizzy)
    }

    /// Mistyped link, or a deleted or expired group (BR-52): the confused mascot.
    @MainActor
    static func invalidLink() -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.mascot(.confused)
        configuration.text = String(localized: .commonInvalidLinkTitle)
        configuration.secondaryText = String(localized: .commonInvalidLinkMessage)
        return configuration
    }
}
