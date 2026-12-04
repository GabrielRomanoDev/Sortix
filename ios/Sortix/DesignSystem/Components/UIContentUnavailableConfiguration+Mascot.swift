import UIKit

extension UIContentUnavailableConfiguration {
    /// An empty, error or waiting state led by the mascot on a tinted circle, as in the mockups.
    /// Callers set the texts and, when the state has one, the button.
    ///
    /// - Parameter backdrop: Color of the circle behind the mascot, such as `accentSoft`.
    @MainActor
    static func mascot(_ illustration: IllustrationToken, backdrop: UIColor) -> UIContentUnavailableConfiguration {
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = illustration.imageOnBackdrop(backdrop)
        configuration.imageProperties.maximumSize = CGSize(
            width: SizeToken.mascotBackdrop,
            height: SizeToken.mascotBackdrop
        )
        configuration.imageToTextPadding = SpacingToken.large
        configuration.textProperties.font = TypographyToken.stateTitle
        configuration.textProperties.color = ColorToken.textPrimary
        configuration.secondaryTextProperties.font = TypographyToken.callout
        configuration.secondaryTextProperties.color = ColorToken.textSecondary
        return configuration
    }
}
