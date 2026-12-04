import UIKit

extension UIContentUnavailableConfiguration {
    /// An empty, error or waiting state led by the mascot, as in the mockups. Callers set the texts
    /// and, when the state has one, the button.
    @MainActor
    static func mascot(_ illustration: IllustrationToken) -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = illustration.image
        configuration.imageProperties.maximumSize = CGSize(
            width: SizeToken.mascotState,
            height: SizeToken.mascotState
        )
        configuration.imageToTextPadding = SpacingToken.large
        configuration.textProperties.font = TypographyToken.stateTitle
        configuration.textProperties.color = ColorToken.textPrimary
        configuration.secondaryTextProperties.font = TypographyToken.callout
        configuration.secondaryTextProperties.color = ColorToken.textSecondary
        return configuration
    }
}
